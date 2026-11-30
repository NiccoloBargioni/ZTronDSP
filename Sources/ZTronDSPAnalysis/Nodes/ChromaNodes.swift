import ZTronDSPCore

// The analysis-thread half of `ChromaFold` (WP-524). Nothing here allocates, locks or logs
// after its initialiser returns; loops are `while` loops (RT-2, CR-002). The sums, the norm
// and the quotients are computed in double precision.

/// Folds the magnitudes of a constant-Q frame onto the twelve pitch classes, discards what
/// lies below the threshold, and divides by the frame's norm.
final class ChromaFoldNode: AnalysisNode {
    private let binCount: Int
    /// The pitch class of each bin, 0 … 11.
    private let classes: AlignedBuffer<Int32>
    /// The twelve sums of a frame, in double precision.
    private let sums: AlignedBuffer<Double>
    private let threshold: Double
    private let floor: Double
    /// The norm the step's normalisation made for this node (CR-041 item 5).
    private let function: any ChromaNormFunction

    var latencyFrames: Int { 0 }
    var settlingFrames: Int { 0 }

    /// Pitch classes of an octave.
    static let classCount = 12

    init(classes: [Int32], threshold: Double, floor: Double, function: any ChromaNormFunction) throws(DSPError) {
        binCount = classes.count
        self.classes = try AlignedBuffer<Int32>(count: classes.count)
        var bin = 0
        while bin < classes.count {
            // A class outside 0 … 11 has no row to be summed into.
            self.classes.baseAddress[bin] = Swift.min(Swift.max(classes[bin], 0), Int32(ChromaFoldNode.classCount - 1))
            bin += 1
        }
        sums = try AlignedBuffer<Double>(count: ChromaFoldNode.classCount)
        self.threshold = threshold
        self.floor = floor
        self.function = function
    }

    func process(_ input: FrameView, _ output: inout FrameWriter) {
        guard let frame = input.real, frame.count >= binCount, let magnitudes = frame.values.baseAddress,
              let chroma = output.real.baseAddress, output.real.count >= ChromaFoldNode.classCount
        else { return }
        let count = ChromaFoldNode.classCount
        let sums = self.sums.baseAddress
        ChromaFoldNode.fold(magnitudes, classes: classes.baseAddress, binCount: binCount, into: sums, count: count)
        let total = ChromaFoldNode.keep(sums, threshold: threshold, count: count)
        // A frame with a sum that is no number is twelve zeros, and its norm is not asked for; so is a frame whose norm
        // is no number, is 0 or lies below the floor: nothing is divided by next to nothing (NUM-1).
        let norm = total.isFinite ? function.norm(of: UnsafeBufferPointer(start: sums, count: count)) : 0
        let isDivisible = total.isFinite && norm.isFinite && norm >= floor && norm > 0
        ChromaFoldNode.divide(sums, by: isDivisible ? norm : 0, into: chroma, count: count)
        output.emit(count: count)
    }

    /// The twelve sums of a frame: each bin's magnitude added, in double precision, to the sum of its class.
    #if ZTRONDSP_PERF_ANNOTATIONS
    @_noAllocation @_noLocks
    #endif
    static func fold(_ magnitudes: UnsafePointer<Float>, classes: UnsafePointer<Int32>, binCount: Int, into sums: UnsafeMutablePointer<Double>, count: Int) {
        var index = 0
        while index < count {
            sums[index] = 0
            index &+= 1
        }
        var bin = 0
        while bin < binCount {
            sums[Int(classes[bin])] += Double(magnitudes[bin])
            bin &+= 1
        }
    }

    /// Every sum below `threshold` set to 0; returns the total of what is left.
    #if ZTRONDSP_PERF_ANNOTATIONS
    @_noAllocation @_noLocks
    #endif
    static func keep(_ sums: UnsafeMutablePointer<Double>, threshold: Double, count: Int) -> Double {
        var total = 0.0
        var index = 0
        while index < count {
            if sums[index] < threshold { sums[index] = 0 }
            total += sums[index]
            index &+= 1
        }
        return total
    }

    /// The sums divided by `norm`, each the nearest single-precision value and at most ±`Float.greatestFiniteMagnitude`;
    /// a norm of 0 writes zeros. A division, so that the value the norm was read from comes out as exactly 1.
    #if ZTRONDSP_PERF_ANNOTATIONS
    @_noAllocation @_noLocks
    #endif
    static func divide(_ sums: UnsafePointer<Double>, by norm: Double, into chroma: UnsafeMutablePointer<Float>, count: Int) {
        let largest = Double(Float.greatestFiniteMagnitude)
        var index = 0
        while index < count {
            let quotient = norm > 0 ? sums[index] / norm : 0
            chroma[index] = Float(Swift.min(Swift.max(quotient, -largest), largest))
            index &+= 1
        }
    }

    func reset() {}
}
