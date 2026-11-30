import Foundation
import ZTronDSPCore
import ZTronDSPDesign

// The inversion reports of the rate changers without a filter of their own (§6.12, §6.13): `Upsample` is undone by
// `Subsample`, bit for bit; `Subsample` is undone by `Interpolate` as far as the sampling theorem holds for the signal,
// and to within what the interpolator's filter adds. The functions `DSP.inversionReport(ofUpsampling:…)` and
// `(ofSubsampling:…)` return these stages' reports (CR-040 item 9). `RateChangeBound` is the bound these reports and
// `Decimate`'s predict.

extension DSP {
    /// The inversion report of `upsampled(_:by:)`, which `subsampled(_:by:)` undoes (§6.13): the report of
    /// `Upsample(by: factor)` on `signal`, which this function returns. Every sample is kept: the stage states no
    /// condition of its own, and the round trip is exact bit for bit.
    ///
    /// The call may be made from any context; the work runs on the background executor (BG-1),
    /// allocates, and can be cancelled (BG-3).
    ///
    /// - Throws: `DSPError.invalidParameter` for a factor outside 1 … `DSP.maximumRateChangeFactor`, the bound of the
    ///   stages, a sample rate that is not positive and finite or that leaves no Nyquist frequency after the change, or a
    ///   value of `signal` that is not finite (named by its index; NUM-1); `DSPError.resourceAllocationFailed` for a
    ///   signal that upsampled holds more than the 2²⁸ samples a buffer holds.
    public static func inversionReport(ofUpsampling signal: [Float], by factor: Int, sampleRate: Double = 48_000) async throws(DSPError) -> InversionReport {
        try RateReport.check(factor: factor, sampleRate: sampleRate)
        try FiniteValues.check(signal, named: "signal", because: "a report is made of finite values (NUM-1)")
        return try await Upsample(by: factor).report(samples: signal, sampleRate: sampleRate, upstream: [])
    }

    /// The inversion report of `subsampled(_:by:phase:)`, which interpolation undoes as far as
    /// the sampling theorem holds (§6.13): the report of `Subsample(by: factor, phase: phase)` on `signal`, which this
    /// function returns. The signal must hold no energy at or above `sampleRate / (2·factor)`, the Nyquist frequency
    /// after subsampling: the report states the share of its energy that lies there, which subsampling folds into the
    /// band, where it can no longer be told from what belongs, and bounds the error of the round trip through
    /// `Interpolate(by: factor)`, which it measures.
    ///
    /// The call may be made from any context; the work runs on the background executor (BG-1),
    /// allocates, and can be cancelled (BG-3).
    ///
    /// - Throws: `DSPError.invalidParameter` for a factor outside 1 … `DSP.maximumRateChangeFactor`, the bound of the
    ///   stages, a sample rate that is not positive and finite or that leaves no Nyquist frequency after the change, or a
    ///   value of `signal` that is not finite (named by its index; NUM-1).
    public static func inversionReport(
        ofSubsampling signal: [Float], by factor: Int, phase: Int = 0, sampleRate: Double = 48_000
    ) async throws(DSPError) -> InversionReport {
        try RateReport.check(factor: factor, sampleRate: sampleRate)
        try FiniteValues.check(signal, named: "signal", because: "a report is made of finite values (NUM-1)")
        return try await Subsample(by: factor, phase: phase).report(samples: signal, sampleRate: sampleRate, upstream: [])
    }
}

// MARK: Subsample ↔ Interpolate (§6.13, D9)

extension Subsample: InvertibleStage {
    /// The stage that undoes this one as far as the sampling theorem holds: `Interpolate` by the same factor, the stock
    /// interpolator of §6.12 (80 dB, a pass band of 0.8) (INV-1). Usable on any thread; it does not allocate.
    public var inverse: Interpolate { Interpolate(by: factor) }

    /// What the round trip through `Subsample` and `Interpolate` depends on (§6.13). It runs in the background with the
    /// report, never on the analysis thread, and allocates: it designs the interpolator's low-pass and transforms the
    /// signal.
    ///
    /// - **The sampling theorem**, tested on the signal: the share of its energy at or above `f_s / 2M`, the Nyquist
    ///   frequency after the stage. `Subsample` folds that share into the band, where it can no longer be told from
    ///   what belongs: it is lost, and its alias is added.
    /// - **The transition band**, tested on the signal: the share of its energy between 0.8 of `f_s / 2M` and
    ///   `f_s / 2M`, which the interpolator's low-pass attenuates as it falls.
    /// - **The pass-band ripple**, measured on the taps: the interpolator returns the band to within its ripple and
    ///   leaves images of it at most its rejection down. Exactness in the sense of `isExactlyInvertible` does not depend
    ///   on it.
    /// - **Above the state floor**: the interpolator takes a sample below 10⁻²⁰ as zero as it enters (RT-6); a signal
    ///   that lies there comes back as silence.
    /// - **A signal longer than the filters reach**: the round trip is compared only where the interpolator and the
    ///   analysis of the bound have the signal on both sides.
    ///
    /// The predicted error is an upper bound on the measured relative error (CR-040 item 9): the round trip is linear
    /// and reaches `(K − 1) / 2` samples to either side, so its error at a sample is at most the magnitude spectrum of
    /// the signal around it, band by band, times the pair's error gain there (`2 + ρ` from `f_s / 2M` up, `1 + ρ` in the
    /// transition band, `ρ = δ + (M − 1)·10^(−rejection / 20)` in the pass band, `δ` the ripple), held against the peak
    /// of what is compared. The spectrum is read from Hann-weighted segments that lie inside the signal, so the
    /// measured round trip leaves out the start and the end of the signal, where the filter or the analysis have the
    /// signal on one side only.
    ///
    /// Without a signal the report holds the ripple alone, which then predicts `ρ` and round-off: the bound for a
    /// signal whose amplitudes add up to its peak. A factor of 1 keeps every sample: the sampling theorem alone, with
    /// nothing above the band. The stage is examined on samples: with `after:`, the pipeline has to end in samples.
    ///
    /// - Throws: `DSPError.invalidParameter` for a factor outside 1 … `DSP.maximumRateChangeFactor` or a sample rate
    ///   that leaves no Nyquist frequency after the change; `DSPError.cancelled`.
    public func inversionConditions(in context: InversionContext) throws(DSPError) -> [InversionCondition] {
        try RateReport.check(factor: factor, sampleRate: context.sampleRate)
        let filter = inverse
        let taps = try DSP.rateChangeTaps(by: factor)
        // In cycles per sample of the rate the stage is given.
        let nyquist = 0.5 / Double(factor)
        let edge = filter.passband * nyquist
        let place = context.upstream.isEmpty
            ? "\(context.sampleRate * nyquist) Hz"
            : "1/\(2 * factor) of the sample rate the stage is given"
        let negligible = SamplingTheorem.negligibleShare
        let theorem = "a signal that holds no energy at or above f_s / 2M is determined by every M-th of its samples (Shannon 1949). What lies there is folded into the band by subsampling and lost"
        let quantity = "the share of the signal's energy at or above \(place); the margin is how far it lies below the negligible share of \(negligible), in decibels"

        guard factor > 1 else {
            // Every sample is kept: nothing lies above the band, and there is no filter.
            guard context.samples != nil else { return [] }
            let above = try SamplingTheorem.shareOfEnergy(of: try context.samples(), atOrAbove: nyquist, checkpoint: context.checkpoint)
            return [InversionCondition(
                name: "sampling theorem", theorem: theorem, quantity: quantity,
                observed: above, holds: above <= negligible, margin: 10 * log10(negligible / Swift.max(above, 1e-40)))]
        }

        try context.check()
        let ripple = try RateChangeFilter.ripple(of: taps, upTo: edge, context: context)
        let tolerance = pow(10, -abs(filter.rejection.decibels(floor: -10_000)) / 20)
        // The error gain of the pair in the pass band: the ripple of one filter, and the M − 1 images it leaves.
        let rho = ripple + Double(factor - 1) * tolerance
        let roundOff = InversionRoundOff.transform(length: taps.count)
        func rippleCondition(predicting predicted: Double) -> InversionCondition {
            InversionCondition(
                name: "pass-band ripple",
                theorem: "a windowed sinc deviates from 1 in its pass band about as much as it leaves in its stop band, δ ≈ 10^(−rejection / 20) (Kaiser 1974). The round trip filters once, to interpolate, so it returns a signal within the pass band to within δ, not to round-off, and leaves each of the M − 1 images of the band at most 10^(−rejection / 20) of it",
                quantity: "the largest deviation of the low-pass's gain from 1 over its pass band; the margin is how far it lies below the stop-band tolerance of \(tolerance), in decibels",
                observed: ripple, holds: ripple <= tolerance, margin: 20 * log10(tolerance / Swift.max(ripple, 1e-300)), isNecessary: false,
                predictedError: predicted)
        }
        guard context.samples != nil else { return [rippleCondition(predicting: rho + roundOff)] }

        let signal = try context.samples()
        // The interpolator's delay, a multiple of the factor, and its reach to either side.
        let reach = (taps.count - 1) / 2
        let range = RateChangeBound.comparedRange(count: signal.count, reach: reach)
        // Nothing compared, nothing bounded: every band term is 0 (D9.3).
        let sums = try range.isEmpty
            ? RateChangeBound.Sums()
            : RateChangeBound.largestSums(of: signal, factor: factor, passband: filter.passband, reach: reach, checkpoint: context.checkpoint)
        let peak = RateChangeBound.peak(of: signal, in: range)
        try context.check()
        let above = try SamplingTheorem.shareOfEnergy(of: signal, atOrAbove: nyquist, checkpoint: context.checkpoint)
        try context.check()
        let beyond = try SamplingTheorem.shareOfEnergy(of: signal, atOrAbove: edge, checkpoint: context.checkpoint)
        let transition = Swift.max(beyond - above, 0)
        return [
            InversionCondition(
                name: "sampling theorem", theorem: theorem, quantity: quantity,
                observed: above, holds: above <= negligible, margin: 10 * log10(negligible / Swift.max(above, 1e-40)),
                // What lies above is missing, and its alias is added; the filter adds its own gain.
                predictedError: RateChangeBound.term(sums.above, times: 2 + rho, peak: peak)),
            InversionCondition(
                name: "transition band",
                theorem: "a low-pass of finite length needs a band to fall in: between \(filter.passband) of the new Nyquist frequency and the new Nyquist frequency itself the filter of the interpolator attenuates the signal. A signal that holds no energy there is passed whole",
                quantity: "the share of the signal's energy from \(filter.passband) of \(place) up to it; the margin is how far it lies below the negligible share of \(negligible), in decibels",
                observed: transition, holds: transition <= negligible, margin: 10 * log10(negligible / Swift.max(transition, 1e-40)),
                // At most all of it is lost, and the filter adds its own gain.
                predictedError: RateChangeBound.term(sums.transition, times: 1 + rho, peak: peak)),
            rippleCondition(predicting: RateChangeBound.term(sums.pass, times: rho, peak: peak) + roundOff),
            .aboveTheStateFloor(peak: peak, gain: RateChangeBound.interpolatorGain(of: taps, factor: factor)),
            .longerThanTheReach(compared: range.count, of: signal.count),
        ]
    }

    /// The signal through the subsampler and the interpolator. The interpolator delays it by `(K − 1) / 2` samples and
    /// reaches as far to either side, `K` being the length of its low-pass: the sample `x[i]` comes back at
    /// `i + (K − 1) / 2 − phase`, the phase taken modulo the factor. The comparison leaves out the start and the end of
    /// the signal, where the filter or the analysis of the bound have the signal on one side only; a factor of 1
    /// compares the signal whole.
    ///
    /// It runs in the background with the report, never on the analysis thread, and allocates. `nil` without a signal.
    ///
    /// - Throws: what attaching the two stages throws; `DSPError.cancelled`.
    public func inversionRoundTrip(in context: InversionContext) throws(DSPError) -> InversionRoundTrip? {
        guard context.samples != nil else { return nil }
        let original = try context.samples()
        let restored = try context.samples(after: stageDescriptions + inverse.stageDescriptions)
        guard factor > 1 else { return InversionRoundTrip(original: original, reconstruction: restored) }
        // The interpolator's delay; the stage keeps x[k·M + offset], which comes back delayed by it.
        let taps = try DSP.rateChangeTaps(by: factor)
        let reach = (taps.count - 1) / 2
        let remainder = phase % factor
        let offset = remainder < 0 ? remainder + factor : remainder
        let shift = reach - offset
        let range = RateChangeBound.comparedRange(count: original.count, reach: reach)
        let upper = Swift.min(range.upperBound, restored.count - shift)
        guard range.lowerBound < upper else { return InversionRoundTrip(original: [], reconstruction: []) }
        return InversionRoundTrip(original: Array(original[range.lowerBound ..< upper]),
                                  reconstruction: Array(restored[(range.lowerBound + shift) ..< (upper + shift)]))
    }
}

// MARK: Upsample ↔ Subsample (§6.13, D9)

extension Upsample: InvertibleStage {
    /// The stage that undoes this one: `Subsample` by the same factor, which keeps the samples this one spread out
    /// (INV-1). Usable on any thread; it does not allocate.
    public var inverse: Subsample { Subsample(by: factor) }

    /// No condition of its own: every sample is kept, and the round trip is exact bit for bit (§6.13). The factor and
    /// the rate are checked as the rate reports check them. It runs in the background with the report, never on the
    /// analysis thread; it allocates only the error it throws.
    ///
    /// - Throws: `DSPError.invalidParameter` for a factor outside 1 … `DSP.maximumRateChangeFactor` or a sample rate
    ///   that leaves no Nyquist frequency after the change.
    public func inversionConditions(in context: InversionContext) throws(DSPError) -> [InversionCondition] {
        try RateReport.check(factor: factor, sampleRate: context.sampleRate)
        return []
    }

    /// The signal through the stage and `Subsample`, compared whole: nothing is delayed and nothing is lost. A signal
    /// that upsampled would hold more than the 2²⁸ samples a buffer holds is refused before anything is allocated
    /// (CR-024 item 8).
    ///
    /// It runs in the background with the report, never on the analysis thread, and allocates. `nil` without a signal.
    ///
    /// - Throws: `DSPError.invalidParameter` for a factor outside 1 … `DSP.maximumRateChangeFactor` or a sample rate
    ///   that leaves no Nyquist frequency after the change; `DSPError.resourceAllocationFailed` for a stretch no buffer
    ///   holds; `DSPError.cancelled`.
    public func inversionRoundTrip(in context: InversionContext) throws(DSPError) -> InversionRoundTrip? {
        guard context.samples != nil else { return nil }
        // The factor first: the bound on the stretch multiplies by it.
        try RateReport.check(factor: factor, sampleRate: context.sampleRate)
        let original = try context.samples()
        _ = try RateReport.stretchedCount(of: original.count, by: factor)
        let restored = try context.samples(after: stageDescriptions + inverse.stageDescriptions)
        return InversionRoundTrip(original: original, reconstruction: restored)
    }
}

/// The checks of a rate change's report, in this order (§9.3): the factor of the stages, and a rate at which the
/// changed rate is a positive number.
enum RateReport {
    static func check(factor: Int, sampleRate: Double) throws(DSPError) {
        guard factor >= 1, factor <= DSP.maximumRateChangeFactor else {
            throw .invalidParameter(stage: .none, parameter: "factor", reason: "a rate changes by a whole factor between 1 and \(DSP.maximumRateChangeFactor), not \(factor)")
        }
        guard sampleRate > 0, sampleRate.isFinite else {
            throw .invalidParameter(stage: .none, parameter: "sampleRate", reason: "a sample rate is positive and finite, not \(sampleRate)")
        }
        guard sampleRate / Double(2 * factor) > 0 else {
            throw .invalidParameter(stage: .none, parameter: "sampleRate", reason: "a rate of \(sampleRate) per second leaves no Nyquist frequency after a change by \(factor): it is 0 in double precision")
        }
    }

    /// The samples of a signal of `count` samples upsampled by `factor`, refused before anything is allocated where
    /// they would pass the 2²⁸ samples a buffer holds (CR-024 item 8), or an `Int`.
    static func stretchedCount(of count: Int, by factor: Int) throws(DSPError) -> Int {
        let (stretched, overflow) = count.multipliedReportingOverflow(by: factor)
        guard !overflow, stretched <= 1 << 28 else {
            throw .resourceAllocationFailed(what: "a signal of \(count) samples upsampled by \(factor): more than the 2²⁸ samples a buffer holds")
        }
        return stretched
    }
}

/// The test of the sampling theorem on a signal (§7.2 row 22): how much of its energy lies at
/// or above a frequency.
enum SamplingTheorem {
    /// The share of energy below which a band counts as empty: −100 dB.
    static let negligibleShare = 1e-10

    /// The share of the energy of `signal` at or above `frequency`, in cycles per sample
    /// (0.5 is the Nyquist frequency). The spectrum is averaged over segments under a Kaiser
    /// window whose side lobes lie below anything single-precision samples can hold, so what
    /// is counted above the frequency is the signal's and not the window's.
    static func shareOfEnergy(of signal: [Float], atOrAbove frequency: Double, checkpoint: BackgroundWork.Checkpoint?) throws(DSPError) -> Double {
        guard !signal.isEmpty, frequency < 0.5 else { return 0 }
        guard frequency > 0 else { return 1 }
        let segment = Swift.min(DSP.nextFastLength(signal.count), 1 << 16)
        let hop = segment / 2
        let window = try Window.kaiser(beta: 24).doubleSamples(count: segment)
        let transform = try DoubleDFT(length: segment)
        let bins = segment / 2 + 1
        var power = [Double](repeating: 0, count: bins)
        var buffer = [Double](repeating: 0, count: segment), real = [Double](repeating: 0, count: bins), imaginary = real
        var start = 0
        repeat {
            for index in 0 ..< segment {
                let position = start + index
                buffer[index] = position < signal.count ? Double(signal[position]) * window[index] : 0
            }
            buffer.withUnsafeBufferPointer { source in
                real.withUnsafeMutableBufferPointer { re in
                    imaginary.withUnsafeMutableBufferPointer { im in
                        guard let from = source.baseAddress, let toReal = re.baseAddress, let toImaginary = im.baseAddress else { return }
                        transform.forward(from, real: toReal, imaginary: toImaginary)
                    }
                }
            }
            for bin in 0 ..< bins { power[bin] += real[bin] * real[bin] + imaginary[bin] * imaginary[bin] }
            start += hop
            try checkpoint?.check()
        } while start + segment <= signal.count
        // One-sided: every bin but the first and the last stands for two.
        var total = 0.0, above = 0.0
        let first = Int((frequency * Double(segment)).rounded(.up))
        for bin in 0 ..< bins {
            let weight = bin == 0 || bin == bins - 1 ? 1.0 : 2.0
            total += weight * power[bin]
            if bin >= first { above += weight * power[bin] }
        }
        return total > 0 ? above / total : 0
    }
}

/// The error a rate change's round trip can make, bounded from the signal (§6.13, CR-040 item 9). The signal is cut
/// into Hann-weighted segments inside it, which sum to one where they meet; the round trip is linear, so its error
/// at a sample is at most the sum, over the segments whose reach covers it, of Σₖ g(fₖ)·|Xₖ| / L on each. Background
/// work: it allocates and transforms.
enum RateChangeBound {
    /// Below this magnitude the kernels of the rate changers take a sample as zero as it enters (RT-6,
    /// `ZTD_STATE_FLOOR` in `ztd_base.h`).
    static let stateFloor = 1e-20

    /// The largest three-segment sum of each band.
    struct Sums: Equatable {
        var above = 0.0, transition = 0.0, pass = 0.0
    }

    /// The length `S` of a segment: a power of two at least four times the reach, so that a sample is covered by at
    /// most three segments' reach, and at least `min(4 096, the largest power of two ≤ count / 2)`.
    static func segment(count: Int, reach: Int) -> Int {
        Swift.max(powerOfTwo(atLeast: 4 * reach), Swift.min(4_096, powerOfTwo(atMost: count / 2)))
    }

    /// The samples `i` whose `[i − reach, i + reach]` lies where the segments' weights sum to one, `[S/2, B·S/2)`:
    /// `[S/2 + reach, B·S/2 − reach)`, `B = (count − S) / (S/2) + 1` segments (0 when `count < S`); `0 ..< 0` when that
    /// is empty.
    static func comparedRange(count: Int, reach: Int) -> Range<Int> {
        let size = segment(count: count, reach: reach)
        guard size >= 2, count >= size else { return 0 ..< 0 }
        let half = size / 2
        let segments = (count - size) / half + 1
        let lower = half + reach, upper = segments * half - reach
        return lower < upper ? lower ..< upper : 0 ..< 0
    }

    /// Each band's largest sum, over three neighbouring segments, of `Σ wₖ·|Xₖ| / L` over its bins: the segments start
    /// at `b·S/2`, are weighted by `sin²(π·t/S)` and placed at offset `2·reach` in a frame of
    /// `L = DSP.nextFastLength(S + 4·reach)` zeros; `wₖ` is 1 at 0 and `L/2`, else 2. A bin at or above `0.5 / factor`
    /// cycles per sample is `above`, one at or above `passband` of that `transition`, the rest `pass`.
    static func largestSums(of signal: [Float], factor: Int, passband: Double, reach: Int,
                            checkpoint: BackgroundWork.Checkpoint?) throws(DSPError) -> Sums {
        let size = segment(count: signal.count, reach: reach)
        guard size >= 2, signal.count >= size else { return Sums() }
        let half = size / 2
        let segments = (signal.count - size) / half + 1
        let length = DSP.nextFastLength(size + 4 * reach)
        let transform = try DoubleDFT(length: length)
        let bins = transform.binCount
        var window = [Double](repeating: 0, count: size)
        for index in 0 ..< size {
            let value = sin(Double.pi * Double(index) / Double(size))
            window[index] = value * value
        }
        let nyquist = 0.5 / Double(factor), edge = passband * nyquist
        var frame = [Double](repeating: 0, count: length)
        var real = [Double](repeating: 0, count: bins), imaginary = real
        var perSegment = [Sums](repeating: Sums(), count: segments)
        for segmentIndex in 0 ..< segments {
            let start = segmentIndex * half
            for index in 0 ..< size { frame[2 * reach + index] = Double(signal[start + index]) * window[index] }
            frame.withUnsafeBufferPointer { source in
                real.withUnsafeMutableBufferPointer { re in
                    imaginary.withUnsafeMutableBufferPointer { im in
                        guard let from = source.baseAddress, let toReal = re.baseAddress, let toImaginary = im.baseAddress else { return }
                        transform.forward(from, real: toReal, imaginary: toImaginary)
                    }
                }
            }
            var sums = Sums()
            for bin in 0 ..< bins {
                let weight = bin == 0 || bin == bins - 1 ? 1.0 : 2.0
                let value = weight * (real[bin] * real[bin] + imaginary[bin] * imaginary[bin]).squareRoot() / Double(length)
                let frequency = Double(bin) / Double(length)
                if frequency >= nyquist {
                    sums.above += value
                } else if frequency >= edge {
                    sums.transition += value
                } else {
                    sums.pass += value
                }
            }
            perSegment[segmentIndex] = sums
            try checkpoint?.check()
        }
        var largest = Sums()
        for segmentIndex in 0 ..< segments {
            var three = perSegment[segmentIndex]
            for neighbour in [segmentIndex - 1, segmentIndex + 1] where neighbour >= 0 && neighbour < segments {
                three.above += perSegment[neighbour].above
                three.transition += perSegment[neighbour].transition
                three.pass += perSegment[neighbour].pass
            }
            largest.above = Swift.max(largest.above, three.above)
            largest.transition = Swift.max(largest.transition, three.transition)
            largest.pass = Swift.max(largest.pass, three.pass)
        }
        return largest
    }

    /// The largest magnitude of `signal[range]`, in double precision; 0 for an empty range.
    static func peak(of signal: [Float], in range: Range<Int>) -> Double {
        var largest = 0.0
        for index in range { largest = Swift.max(largest, abs(Double(signal[index]))) }
        return largest
    }

    /// The ℓ∞ gain of the interpolator: the largest, over its `factor` phases, of Σ |factor·taps[phase + k·factor]|.
    static func interpolatorGain(of taps: [Double], factor: Int) -> Double {
        var largest = 0.0
        for phase in 0 ..< Swift.max(factor, 1) {
            var sum = 0.0
            var index = phase
            while index < taps.count {
                sum += abs(Double(factor) * taps[index])
                index += factor
            }
            largest = Swift.max(largest, sum)
        }
        return largest
    }

    /// `factor · sum / peak`: 0 when `sum` is 0, +∞ when only `peak` is (a relative error held against silence).
    static func term(_ sum: Double, times factor: Double, peak: Double) -> Double {
        guard sum > 0 else { return 0 }
        guard peak > 0 else { return .infinity }
        return factor * sum / peak
    }

    private static func powerOfTwo(atLeast value: Int) -> Int {
        var power = 1
        while power < value { power <<= 1 }
        return power
    }

    /// The largest power of two at or below `value`; 1 below 1.
    private static func powerOfTwo(atMost value: Int) -> Int {
        guard value >= 1 else { return 1 }
        var power = 1
        while power <= value / 2 { power <<= 1 }
        return power
    }
}

extension InversionCondition {
    /// "above the state floor" (D9.3): what a rate change's kernels lose by taking a sample below 10⁻²⁰ as zero, at
    /// most `gain` times the floor, against `peak`, the largest magnitude of the samples compared.
    static func aboveTheStateFloor(peak: Double, gain: Double) -> InversionCondition {
        let resolution = 0x1p-24
        let loss = peak > 0 ? gain * RateChangeBound.stateFloor / peak : 0
        return InversionCondition(
            name: "above the state floor",
            theorem: "the kernels of a rate change take a sample below 10⁻²⁰ in magnitude as zero as it enters (RT-6): what lies below that is lost, at most 10⁻²⁰ times the gain of the filters, and a signal that lies there entirely comes back as silence",
            quantity: "the largest magnitude of the samples compared; the margin is how far the loss the floor can cause lies below the resolution of single precision, 2⁻²⁴, in decibels",
            observed: peak, holds: loss <= resolution, margin: peak > 0 ? 20 * log10(resolution / loss) : 0,
            predictedError: loss)
    }

    /// "a signal longer than the filters reach" (D9.3): `compared` samples of `count` compared.
    static func longerThanTheReach(compared: Int, of count: Int) -> InversionCondition {
        InversionCondition(
            name: "a signal longer than the filters reach",
            theorem: "the round trip is compared where the filters, which reach r samples to either side, and the analysis of the bound have the signal on both sides: a signal shorter than that leaves nothing to compare, and nothing is said about its round trip",
            quantity: "the samples compared (\(compared) of \(count))",
            observed: Double(compared), holds: compared >= 1, margin: Double(compared) - 1,
            predictedError: compared >= 1 ? 0 : 1)
    }
}
