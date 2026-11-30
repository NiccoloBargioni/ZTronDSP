import Accelerate
import ZTronDSPCore

// The two implementations of the pseudo constant-Q projection (WP-523, §7.4): banded dot
// products, and one dense product. Which one a plan holds is decided when it is compiled
// (SEL-3), by the crossover of a band projection. A frame with a band beyond the range of
// single precision is projected again, scaled by a power of two.
//
// Analysis thread: nothing here allocates, locks or logs after an initialiser returns.

/// A band is a run of weights around its centre: one dot product per band. The bands are
/// sorted, when the node is made, by the implementation the length of their run is bound to,
/// so the loops below hold no test of a size.
final class BandedConstantQNode: AnalysisNode {
    private let binCount: Int
    private let bandCount: Int
    private let weights: AlignedBuffer<Float>
    private let offsets: AlignedBuffer<Int32>
    private let firstBins: AlignedBuffer<Int32>
    private let counts: AlignedBuffer<Int32>
    /// The bands in the order they are computed: a scalar loop, the 8-lane loop, vDSP.
    private let order: AlignedBuffer<Int32>
    private let scalarEnd: Int
    private let laneEnd: Int
    /// The spectrum times 2^−e, and the bands of it scaled back: the pass of a frame with a band beyond the range.
    private let scaled: AlignedBuffer<Float>
    private let rescued: AlignedBuffer<Float>

    var latencyFrames: Int { 0 }
    var settlingFrames: Int { 0 }

    init(_ projection: ConstantQProjection, crossovers: CrossoverTable, requested: Implementation) throws(DSPError) {
        binCount = projection.binCount
        bandCount = projection.bandCount
        var total = 0
        var band = 0
        while band < projection.bandCount {
            total += projection.bands[band].weights.count
            band += 1
        }
        weights = try AlignedBuffer<Float>(count: total)
        offsets = try AlignedBuffer<Int32>(count: projection.bandCount)
        firstBins = try AlignedBuffer<Int32>(count: projection.bandCount)
        counts = try AlignedBuffer<Int32>(count: projection.bandCount)
        order = try AlignedBuffer<Int32>(count: projection.bandCount)
        scaled = try AlignedBuffer<Float>(count: projection.binCount)
        rescued = try AlignedBuffer<Float>(count: projection.bandCount)

        var offset = 0
        band = 0
        while band < projection.bandCount {
            let run = projection.bands[band]
            offsets.baseAddress[band] = Int32(offset)
            firstBins.baseAddress[band] = Int32(run.firstBin)
            counts.baseAddress[band] = Int32(run.weights.count)
            var index = 0
            while index < run.weights.count {
                weights.baseAddress[offset + index] = run.weights[index]
                index += 1
            }
            offset += run.weights.count
            band += 1
        }

        // 0: the scalar loop; 1: the 8-lane loop; 2: vDSP.
        var placed = 0
        var kind = 0
        var ends = (0, 0)
        while kind < 3 {
            band = 0
            while band < projection.bandCount {
                let length = projection.bands[band].weights.count
                let implementation = crossovers.implementation(for: .reduction, size: length, requested: requested)
                let own = implementation == .accelerate ? 2 : (crossovers.reductionUsesSIMD(count: length) ? 1 : 0)
                if own == kind {
                    order.baseAddress[placed] = Int32(band)
                    placed += 1
                }
                band += 1
            }
            if kind == 0 { ends.0 = placed }
            if kind == 1 { ends.1 = placed }
            kind += 1
        }
        scalarEnd = ends.0
        laneEnd = ends.1
    }

    func process(_ input: FrameView, _ output: inout FrameWriter) {
        guard let frame = input.real, frame.count >= binCount, let spectrum = frame.values.baseAddress,
              let result = output.real.baseAddress
        else { return }
        bands(of: spectrum, into: result)
        if !FloatScaling.sumIsFinite(result, count: bandCount) {
            // A band beyond the range of single precision (NUM-1, CR-040 item 1). The bands of the spectrum times 2^−e,
            // e the exponent of its largest value, scaled back, saturating, take the place of the bands that are not
            // finite; every finite band keeps its bits.
            let exponent = FloatScaling.exponent(ofLargestIn: spectrum, count: binCount) ?? 0
            FloatScaling.scale(spectrum, byPowerOfTwo: -exponent, into: scaled.baseAddress, count: binCount)
            bands(of: scaled.baseAddress, into: rescued.baseAddress)
            FloatScaling.scale(rescued.baseAddress, byPowerOfTwo: exponent, into: rescued.baseAddress, count: bandCount)
            FloatScaling.replaceNonFinite(in: result, from: rescued.baseAddress, count: bandCount)
        }
        output.emit(count: bandCount)
    }

    /// One dot product per band, in the order of `order`: the scalar loop, the 8-lane loop, vDSP.
    @inline(__always)
    private func bands(of spectrum: UnsafePointer<Float>, into result: UnsafeMutablePointer<Float>) {
        let table = UnsafePointer(weights.baseAddress)
        var position = 0
        while position < scalarEnd {
            let band = Int(order.baseAddress[position])
            result[band] = Vector.Native.dot(table + Int(offsets.baseAddress[band]), spectrum + Int(firstBins.baseAddress[band]), count: Int(counts.baseAddress[band]))
            position &+= 1
        }
        while position < laneEnd {
            let band = Int(order.baseAddress[position])
            result[band] = Vector.Native.dotSIMD(table + Int(offsets.baseAddress[band]), spectrum + Int(firstBins.baseAddress[band]), count: Int(counts.baseAddress[band]))
            position &+= 1
        }
        while position < bandCount {
            let band = Int(order.baseAddress[position])
            result[band] = Vector.Accelerated.dot(table + Int(offsets.baseAddress[band]), spectrum + Int(firstBins.baseAddress[band]), count: Int(counts.baseAddress[band]))
            position &+= 1
        }
    }

    func reset() {}
}

/// The whole projection as one matrix and one `cblas_sgemv`: what pays when bands × bins is
/// large.
final class DenseConstantQNode: AnalysisNode {
    private let binCount: Int
    private let bandCount: Int
    private let matrix: AlignedBuffer<Float>
    /// The spectrum times 2^−e, and the bands of it scaled back: the pass of a frame with a band beyond the range.
    private let scaled: AlignedBuffer<Float>
    private let rescued: AlignedBuffer<Float>

    var latencyFrames: Int { 0 }
    var settlingFrames: Int { 0 }

    init(_ projection: ConstantQProjection) throws(DSPError) {
        binCount = projection.binCount
        bandCount = projection.bandCount
        matrix = try AlignedBuffer<Float>(copying: projection.denseWeights())
        scaled = try AlignedBuffer<Float>(count: projection.binCount)
        rescued = try AlignedBuffer<Float>(count: projection.bandCount)
    }

    func process(_ input: FrameView, _ output: inout FrameWriter) {
        guard let frame = input.real, frame.count >= binCount, let spectrum = frame.values.baseAddress,
              let result = output.real.baseAddress
        else { return }
        bands(of: spectrum, into: result)
        if !FloatScaling.sumIsFinite(result, count: bandCount) {
            // A band beyond the range of single precision (NUM-1, CR-040 item 1). The bands of the spectrum times 2^−e,
            // e the exponent of its largest value, scaled back, saturating, take the place of the bands that are not
            // finite; every finite band keeps its bits.
            let exponent = FloatScaling.exponent(ofLargestIn: spectrum, count: binCount) ?? 0
            FloatScaling.scale(spectrum, byPowerOfTwo: -exponent, into: scaled.baseAddress, count: binCount)
            bands(of: scaled.baseAddress, into: rescued.baseAddress)
            FloatScaling.scale(rescued.baseAddress, byPowerOfTwo: exponent, into: rescued.baseAddress, count: bandCount)
            FloatScaling.replaceNonFinite(in: result, from: rescued.baseAddress, count: bandCount)
        }
        output.emit(count: bandCount)
    }

    /// The whole projection as one matrix-vector product (`cblas_sgemv`).
    @inline(__always)
    private func bands(of spectrum: UnsafePointer<Float>, into result: UnsafeMutablePointer<Float>) {
        cblas_sgemv(CblasRowMajor, CblasNoTrans, Int32(bandCount), Int32(binCount), 1, matrix.baseAddress, Int32(binCount), spectrum, 1, 0, result, 1)
    }

    func reset() {}
}
