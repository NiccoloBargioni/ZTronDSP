import Accelerate
import ZTronDSPCore
import ZTronDSPDesign

/// What a correlation is divided by (§6.7). With `r[ℓ] = Σₙ x[n + ℓ]·y[n]` the sum of the
/// products at lag `ℓ`:
///
/// | Case | Value | A reading |
/// |---|---|---|
/// | `.none` | `r[ℓ]` | The sum as it is. |
/// | `.biased` | `r[ℓ] / N` | `N` is the length of the longer input. The estimate of the correlation function whose variance is least; it falls off towards the ends, where fewer products are summed. |
/// | `.unbiased` | `r[ℓ] / (products at lag ℓ)` | Each lag divided by the number of products it sums: `N − |ℓ|` for inputs of one length. A lag without products is 0. |
/// | `.coefficient` | `r[ℓ] / √(Σx²·Σy²)` | Between −1 and 1; an autocorrelation reads 1 at lag 0. Where the denominator does not exceed the floor, every value is 0 (NUM-1). |
///
/// An immutable value, usable on any thread; it does not allocate.
public enum CorrelationNormalization: Hashable, Sendable, CaseIterable {
    /// The sums as they are.
    case none
    /// Divided by the length of the longer input.
    case biased
    /// Each lag divided by the number of products it sums.
    case unbiased
    /// Divided by the root of the product of the two energies: between −1 and 1.
    case coefficient
}

extension DSP {
    /// The least denominator a `.coefficient` normalisation divides by: the root of the
    /// product of the two energies, far below anything a signal that is not silence gives
    /// (two inputs of a hundred samples at an RMS level 220 dB under full scale just reach it).
    /// A constant, readable on any thread; it does not allocate.
    public static let correlationFloor: Double = 1e-20

    /// The cross-correlation of `x` and `y`: `r[ℓ] = Σₙ x[n + ℓ]·y[n]` for every lag at which
    /// the two overlap (§6.7).
    ///
    /// ```swift
    /// let r = try DSP.correlate(received, sent)                 // lags −(M − 1) … N − 1
    /// let delay = r.indices.max { r[$0] < r[$1] }! - (sent.count - 1)
    /// ```
    ///
    /// The full result has `N + M − 1` values; value `j` is lag `j − (M − 1)`, so lag 0 sits at
    /// index `M − 1`. It is the convolution of `x` with `y` back to front, and `mode` cuts it as
    /// it cuts a convolution.
    ///
    /// A one-shot computation: synchronous, it runs where it is called, on any thread, and
    /// allocates (§9.2).
    ///
    /// The operands are scaled by powers of two so that the largest magnitude of each lies
    /// between 1 and 2, and the result is scaled back, with the normalisation: this changes no
    /// value that single precision holds, and keeps every method within its range. A value of
    /// an operand more than 2¹²⁶ below the largest of its operand loses digits to that range; a
    /// result beyond it is ±`Float.greatestFiniteMagnitude`. The denominator of `.coefficient`
    /// is computed from the operands as given, in double precision.
    ///
    /// - Parameters:
    ///   - x: the first input, `N` values.
    ///   - y: the second input, `M` values: the one the lag shifts against `x`.
    ///   - mode: which part of the result is returned; `.full` by default.
    ///   - normalization: `.none` by default.
    ///   - strategy: as for ``convolve(_:_:mode:strategy:crossovers:)``; the FFT method
    ///     conjugates the spectrum of `y`. Its floor is that of the sums: `.unbiased` divides
    ///     the sums of the outermost lags by one or two products and leaves the floor as it
    ///     is, so there the quotients are right to that floor and not to 10⁻⁶ of the largest
    ///     of them, unless the method is `.direct` (§7.5, row 10).
    ///   - floor: the least denominator `.coefficient` divides by.
    ///   - crossovers: the measured crossovers `.automatic` follows (§7.4).
    /// - Throws: `DSPError.invalidParameter` for an empty input, a value of `x` or `y` that is not
    ///   finite (the input and the index are named; NUM-1), a floor that is negative or not a
    ///   number, a result of more than 2²⁸ values, or `.fft` where its transform would take more
    ///   than 2²⁴ points; `DSPError.resourceAllocationFailed` when a transform cannot be set up.
    public static func correlate(
        _ x: [Float], _ y: [Float], mode: ConvolutionMode = .full, normalization: CorrelationNormalization = .none,
        strategy: ConvolutionStrategy = .automatic, floor: Double = DSP.correlationFloor, crossovers: CrossoverTable = .shipped
    ) throws(DSPError) -> [Float] {
        try OneShotCorrelation.checkFloor(floor)
        var result = try OneShotConvolution.run(x, y, isCorrelation: true, mode: mode, strategy: strategy, crossovers: crossovers, names: ("x", "y"))
        let n = x.count, m = y.count
        let first = OneShotConvolution.span(mode, n, m).lowerBound
        // The sums are those of the scaled operands: each is scaled back once, the normalisation folded in.
        switch normalization {
        case .none:
            OneShotCorrelation.scale(&result.values, by: 1, timesPowerOfTwo: result.exponent)
        case .biased:
            OneShotCorrelation.scale(&result.values, by: 1 / Double(Swift.max(n, m)), timesPowerOfTwo: result.exponent)
        case .unbiased:
            let power = Double(sign: .plus, exponent: result.exponent, significand: 1)
            for index in result.values.indices {
                let lag = first + index - (m - 1)
                // The products at this lag: y[k]·x[k + lag] for every k both inputs hold.
                let products = Swift.min(m - 1, n - 1 - lag) - Swift.max(0, -lag) + 1
                result.values[index] = products > 0 ? OneShotCorrelation.narrowed(Double(result.values[index]) / Double(products) * power) : 0
            }
        case .coefficient:
            let denominator = (OneShotCorrelation.energy(x) * OneShotCorrelation.energy(y)).squareRoot()
            // 0/0 on silence: zeros, not a number that is none (NUM-1).
            OneShotCorrelation.scale(&result.values, by: denominator > floor && denominator.isFinite ? 1 / denominator : 0, timesPowerOfTwo: result.exponent)
        }
        return result.values
    }

    /// The autocorrelation of `x`: `r[ℓ] = Σₙ x[n]·x[n + ℓ]` for the lags `0 … maxLag` (§6.7).
    /// An autocorrelation is even in the lag, so the negative lags are not returned.
    ///
    /// ```swift
    /// let r = try DSP.autocorrelate(frame, maxLag: 2_048, normalization: .coefficient)
    /// ```
    ///
    /// A one-shot computation: synchronous, it runs where it is called, on any thread, and
    /// allocates (§9.2). For a stream, the step is `Autocorrelation`.
    ///
    /// The signal is scaled by a power of two so that its largest magnitude lies between 1 and
    /// 2, and the result is scaled back, with the normalisation: this changes no value that
    /// single precision holds, and keeps every method within its range. A value more than
    /// 2¹²⁶ below the largest of the signal loses digits to that range; a result beyond it is
    /// ±`Float.greatestFiniteMagnitude`. `.coefficient` holds the value at lag 0 as given
    /// against `floor`.
    ///
    /// - Parameters:
    ///   - x: the signal, `N` values.
    ///   - maxLag: the last lag returned; `nil`, the default, is `x.count − 1`, the last lag
    ///     that has a product. A lag past it is 0.
    ///   - normalization: `.none` by default. `.coefficient` divides by the value at lag 0.
    ///   - strategy: `.direct` sums the products; `.fft` and `.partitioned` use the
    ///     Wiener–Khinchin relation on the signal zero-padded to a fast length at or above
    ///     `N + maxLag`, so that the result is the linear autocorrelation and not the circular
    ///     one; `.automatic` chooses by the crossover of `crossovers`. A transform takes at most
    ///     2²⁴ points (`DSP.longestTransformLength`): past it `.fft` is refused, and the lags of
    ///     `.partitioned` and `.automatic` come from the partitioned correlation, whose cost grows
    ///     with the square of the length of `x`; for few lags `.direct` costs less.
    ///   - floor: the least value at lag 0 that `.coefficient` divides by.
    ///   - crossovers: the measured crossovers `.automatic` follows (§7.4).
    /// - Returns: `maxLag + 1` values. With the Wiener–Khinchin relation each is right to the
    ///   floor of a single-precision transform under the value at lag 0, about 10⁻⁷ of it
    ///   (§7.5, row 11): a lag that should read 0 reads that much, with either sign.
    /// - Throws: `DSPError.invalidParameter` for an empty input, a value of `x` that is not finite
    ///   (its index is named; NUM-1), a negative `maxLag` or one above 2²⁸, a floor that is
    ///   negative or not a number, or `.fft` where its transform would take more than 2²⁴ points;
    ///   `DSPError.resourceAllocationFailed` when a transform cannot be set up.
    public static func autocorrelate(
        _ x: [Float], maxLag: Int? = nil, normalization: CorrelationNormalization = .none, strategy: ConvolutionStrategy = .automatic,
        floor: Double = DSP.correlationFloor, crossovers: CrossoverTable = .shipped
    ) throws(DSPError) -> [Float] {
        try OneShotCorrelation.checkFloor(floor)
        guard !x.isEmpty else { throw .invalidParameter(stage: .none, parameter: "x", reason: "there is nothing to correlate: x is empty") }
        let n = x.count
        let last = maxLag ?? n - 1
        guard last >= 0, last <= OneShotConvolution.longestResult, n <= OneShotConvolution.longestResult else {
            throw .invalidParameter(stage: .none, parameter: "maxLag", reason: "the lags run from 0 to a last lag between 0 and \(OneShotConvolution.longestResult), not to \(last)")
        }
        try FiniteValues.check(x, named: "x", because: "a one-shot function takes finite values only (NUM-1)")
        // Lags that have a product; the rest are 0.
        let known = Swift.min(last, n - 1) + 1
        var result = [Float](repeating: 0, count: last + 1)
        // CR-040 item 1: the lags of the signal scaled so that its largest magnitude lies in [1, 2) are those of the
        // signal times 2^−2e, on every branch; they are scaled back once, with the normalisation. A signal that is 0
        // everywhere is left as it is.
        let ex = FloatScaling.exponent(ofLargestIn: x) ?? 0
        var scaled = x
        if ex != 0 { OneShotCorrelation.scale(&scaled, by: 1, timesPowerOfTwo: -ex) }
        let chosen = OneShotConvolution.method(strategy, n, known, crossovers: crossovers)
        if chosen == .direct {
            // C[ℓ] = Σₚ padded[ℓ + p]·x[p], the signal followed by zeros.
            var padded = [Float](repeating: 0, count: n + known - 1)
            padded.replaceSubrange(0 ..< n, with: scaled)
            padded.withUnsafeBufferPointer { source in
                scaled.withUnsafeBufferPointer { weights in
                    result.withUnsafeMutableBufferPointer { target in
                        guard let from = source.baseAddress, let taps = weights.baseAddress, let to = target.baseAddress else { return }
                        vDSP_conv(from, 1, taps, 1, to, 1, vDSP_Length(known), vDSP_Length(n))
                    }
                }
            }
        } else {
            result.replaceSubrange(0 ..< known, with: try OneShotCorrelation.transformLags(of: scaled, count: known, method: chosen, crossovers: crossovers))
        }
        let exponent = 2 * ex
        switch normalization {
        case .none:
            OneShotCorrelation.scale(&result, by: 1, timesPowerOfTwo: exponent)
        case .biased:
            OneShotCorrelation.scale(&result, by: 1 / Double(n), timesPowerOfTwo: exponent)
        case .unbiased:
            let power = Double(sign: .plus, exponent: exponent, significand: 1)
            for lag in 0 ..< known { result[lag] = OneShotCorrelation.narrowed(Double(result[lag]) / Double(n - lag) * power) }
        case .coefficient:
            // The value at lag 0 as given is held against the floor; the quotients are those of the scaled lags,
            // 1 / r′[0] being 2^2e / energy.
            let energy = Double(sign: .plus, exponent: exponent, significand: Double(result[0]))
            OneShotCorrelation.scale(&result, by: energy > floor && energy.isFinite ? 1 / Double(result[0]) : 0, timesPowerOfTwo: 0)
        }
        return result
    }
}

/// What the correlations share.
enum OneShotCorrelation {
    /// The lags `0 ..< count` of the autocorrelation of `x` by `method`, which is not `.direct`: the
    /// Wiener–Khinchin relation on one transform where it takes at most `longestTransform` points; past it, the
    /// partitioned correlation of `x` with itself, whose values `n − 1 ..< n − 1 + count` are those lags, and a refusal
    /// where `.fft` was forced. Past 2²⁴ points the lags come from the partitioned correlation, whose cost grows with
    /// the square of the length of `x`; for few lags `.direct` costs less. The bound is a parameter so that a test
    /// reaches the partitioned path without a transform of 2²⁴ points. Control or background context; it allocates.
    static func transformLags(
        of x: [Float], count: Int, method: ConvolutionStrategy, crossovers: CrossoverTable, longestTransform: Int = DSP.longestTransformLength
    ) throws(DSPError) -> [Float] {
        let n = x.count
        var lags = [Float](repeating: 0, count: count)
        if WienerKhinchin.transformLength(frame: n, lagCount: count) <= longestTransform {
            let transform = try WienerKhinchin(frame: n, lagCount: count)
            var shift = 0
            x.withUnsafeBufferPointer { source in
                lags.withUnsafeMutableBufferPointer { target in
                    guard let from = source.baseAddress, let to = target.baseAddress else { return }
                    shift = transform.autocorrelate(from, into: to)
                }
            }
            // The lags of x times 2^−shift; 0 for the operands `autocorrelate` hands over, whose largest magnitude
            // lies in [1, 2), below the ceiling of every length the backend takes (D2.3). The term keeps the two
            // correct together.
            if shift != 0 { scale(&lags, by: 1, timesPowerOfTwo: 2 * shift) }
            return lags
        }
        if method == .fft { try OneShotConvolution.admitTransform(of: n + count - 1, longest: longestTransform) }
        let full = try OneShotConvolution.run(x, x, isCorrelation: true, mode: .full, strategy: .partitioned, crossovers: crossovers, names: ("x", "x"))
        lags.replaceSubrange(0 ..< count, with: full.values[n - 1 ..< n - 1 + count])
        // The correlation of the operand scaled by a power of two: the lags kept are scaled back.
        scale(&lags, by: 1, timesPowerOfTwo: full.exponent)
        return lags
    }

    static func checkFloor(_ floor: Double) throws(DSPError) {
        guard floor >= 0, floor.isFinite else {
            throw .invalidParameter(stage: .none, parameter: "floor", reason: "the floor of a denominator is finite and not negative, not \(floor)")
        }
    }

    /// `Σ x²`, in double precision.
    static func energy(_ x: [Float]) -> Double {
        var sum = 0.0
        for value in x { sum += Double(value) * Double(value) }
        return sum
    }

    /// Every value times `factor · 2^exponent`, the product taken in double precision and returned as the nearest
    /// `Float`, or as ±`Float.greatestFiniteMagnitude` where it lies beyond (CR-040 item 1). A factor of 0 gives zeros.
    static func scale(_ values: inout [Float], by factor: Double, timesPowerOfTwo exponent: Int) {
        guard factor != 0 else {
            for index in values.indices { values[index] = 0 }
            return
        }
        let multiplier = factor * Double(sign: .plus, exponent: exponent, significand: 1)
        for index in values.indices {
            values[index] = narrowed(Double(values[index]) * multiplier)
        }
    }

    /// A value computed in double precision as the nearest `Float`, or as ±`Float.greatestFiniteMagnitude` where it
    /// lies beyond the range of single precision (CR-040 item 1).
    static func narrowed(_ value: Double) -> Float {
        let largest = Double(Float.greatestFiniteMagnitude)
        return Float(Swift.min(Swift.max(value, -largest), largest))
    }
}
