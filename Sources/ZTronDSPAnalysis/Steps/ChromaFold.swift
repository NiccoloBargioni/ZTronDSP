import Foundation
import ZTronDSPCore

/// How the twelve values of a chroma frame are scaled (§6.8). A strategy (§5.3): pass `.none`, `.l1`, `.l2` or
/// `.max`, or a conformer of your own.
///
/// A strategy is a description: an immutable value, usable on any thread, and part of the description of the step
/// that holds it. `makeNorm()` runs on the control context (§5.11.1) and may allocate; the function it returns
/// belongs to the analysis thread (CR-041 item 5).
public protocol ChromaNormalization: Hashable, Sendable {
    /// The function that computes the norm of a chroma frame. Control context: it may allocate, once, what the
    /// function needs; the function runs on the analysis thread.
    ///
    /// - Throws: `DSPError.invalidParameter` for values of the normalisation that make no norm.
    func makeNorm() throws(DSPError) -> any ChromaNormFunction
}

/// What the twelve pitch-class values of a chroma frame are divided by: what a `ChromaNormalization` makes for the
/// analysis thread.
///
/// Made on the control context by `makeNorm()`; from then on it belongs to the analysis thread, one thread at a
/// time. `norm(of:)` allocates nothing and takes no lock (RT-2).
public protocol ChromaNormFunction: AnyObject {
    /// What the twelve values of one frame are divided by. The values are the sums of the frame's magnitudes per
    /// pitch class, in double precision, each finite. A frame whose norm is not finite, is 0, or lies below the
    /// floor of the step is twelve zeros.
    ///
    /// Analysis thread: it allocates nothing and takes no lock (RT-2).
    func norm(of classes: UnsafeBufferPointer<Double>) -> Double
}

/// No normalisation: the sums of the magnitudes as they are.
///
/// An immutable value. It and every member of it are usable on any thread, but `makeNorm()`, which runs on the
/// control context and allocates the function it returns; no other member allocates.
public struct UnscaledChromaNormalization: ChromaNormalization {
    /// The normalisation that divides by 1.
    public init() {}

    /// The function that returns 1: the values stay as they are.
    public func makeNorm() -> any ChromaNormFunction { UnitChromaNorm() }
}

/// The values divided by their sum: a frame adds up to 1.
///
/// An immutable value. It and every member of it are usable on any thread, but `makeNorm()`, which runs on the
/// control context and allocates the function it returns; no other member allocates.
public struct L1ChromaNormalization: ChromaNormalization {
    /// The normalisation by the sum of the values.
    public init() {}

    /// The function of the sum of the absolute values, saturating at `Double.greatestFiniteMagnitude`.
    public func makeNorm() -> any ChromaNormFunction { SumChromaNorm() }
}

/// The values divided by their Euclidean length: the squares of a frame add up to 1.
///
/// An immutable value. It and every member of it are usable on any thread, but `makeNorm()`, which runs on the
/// control context and allocates the function it returns; no other member allocates.
public struct L2ChromaNormalization: ChromaNormalization {
    /// The normalisation by the Euclidean length.
    public init() {}

    /// The function of the Euclidean length, computed without a square that leaves the range of double precision
    /// and saturating at `Double.greatestFiniteMagnitude`.
    public func makeNorm() -> any ChromaNormFunction { EuclideanChromaNorm() }
}

/// The values divided by the largest of them: the strongest pitch class of a frame reads 1.
///
/// An immutable value. It and every member of it are usable on any thread, but `makeNorm()`, which runs on the
/// control context and allocates the function it returns; no other member allocates.
public struct MaximumChromaNormalization: ChromaNormalization {
    /// The normalisation by the largest value.
    public init() {}

    /// The function of the largest absolute value; 0 for an empty frame.
    public func makeNorm() -> any ChromaNormFunction { LargestChromaNorm() }
}

extension ChromaNormalization where Self == UnscaledChromaNormalization {
    /// No normalisation. Usable on any thread; it does not allocate.
    public static var none: UnscaledChromaNormalization { UnscaledChromaNormalization() }
}

extension ChromaNormalization where Self == L1ChromaNormalization {
    /// A frame adds up to 1. Usable on any thread; it does not allocate.
    public static var l1: L1ChromaNormalization { L1ChromaNormalization() }
}

extension ChromaNormalization where Self == L2ChromaNormalization {
    /// The squares of a frame add up to 1. Usable on any thread; it does not allocate.
    public static var l2: L2ChromaNormalization { L2ChromaNormalization() }
}

extension ChromaNormalization where Self == MaximumChromaNormalization {
    /// The strongest pitch class of a frame reads 1: the default. Usable on any thread; it does not
    /// allocate.
    public static var max: MaximumChromaNormalization { MaximumChromaNormalization() }
}

/// The function of `UnscaledChromaNormalization`.
final class UnitChromaNorm: ChromaNormFunction {
    func norm(of classes: UnsafeBufferPointer<Double>) -> Double { 1 }
}

/// The function of `L1ChromaNormalization`.
final class SumChromaNorm: ChromaNormFunction {
    func norm(of classes: UnsafeBufferPointer<Double>) -> Double { ChromaNorms.sum(of: classes) }
}

/// The function of `L2ChromaNormalization`: `largest · √(Σ (x / largest)²)`, so that no square leaves the range of
/// double precision; the root is taken here, outside the annotated loop, which the attributes refuse.
final class EuclideanChromaNorm: ChromaNormFunction {
    func norm(of classes: UnsafeBufferPointer<Double>) -> Double {
        let (largest, shares) = ChromaNorms.sumOfSquares(of: classes)
        return Swift.min(largest * shares.squareRoot(), .greatestFiniteMagnitude)
    }
}

/// The function of `MaximumChromaNormalization`.
final class LargestChromaNorm: ChromaNormFunction {
    func norm(of classes: UnsafeBufferPointer<Double>) -> Double { ChromaNorms.largest(of: classes) }
}

/// The leaf loops of the stock norms (RT-7, layer 2). Each allocates nothing and takes no lock.
enum ChromaNorms {
    /// The sum of the absolute values, saturating at `Double.greatestFiniteMagnitude`.
    #if ZTRONDSP_PERF_ANNOTATIONS
    @_noAllocation @_noLocks
    #endif
    static func sum(of values: UnsafeBufferPointer<Double>) -> Double {
        var sum = 0.0
        var index = 0
        while index < values.count {
            sum += values[index].magnitude
            index &+= 1
        }
        return Swift.min(sum, .greatestFiniteMagnitude)
    }

    /// The largest absolute value; 0 for an empty frame.
    #if ZTRONDSP_PERF_ANNOTATIONS
    @_noAllocation @_noLocks
    #endif
    static func largest(of values: UnsafeBufferPointer<Double>) -> Double {
        var largest = 0.0
        var index = 0
        while index < values.count {
            if values[index].magnitude > largest { largest = values[index].magnitude }
            index &+= 1
        }
        return largest
    }

    /// The largest absolute value, and the sum of the squares of the values divided by it, from 1 to the count;
    /// (0, 0) for a frame of zeros.
    #if ZTRONDSP_PERF_ANNOTATIONS
    @_noAllocation @_noLocks
    #endif
    static func sumOfSquares(of values: UnsafeBufferPointer<Double>) -> (largest: Double, shares: Double) {
        let largest = ChromaNorms.largest(of: values)
        guard largest > 0 else { return (0, 0) }
        var shares = 0.0
        var index = 0
        while index < values.count {
            let share = values[index].magnitude / largest
            shares += share * share
            index &+= 1
        }
        return (largest, shares)
    }
}

/// Chroma from a constant-Q spectrum (§6.8): the magnitudes of the bins folded onto the twelve
/// pitch classes, C first.
///
/// ```swift
/// ConstantQ(); Magnitude()
/// ChromaFold(normalization: .max)
/// Emit(to: chromagram)
/// ```
///
/// - With `B` bins per octave, bin `k` belongs to the pitch class `round(12 · k / B)` semitones
///   above that of bin 0, modulo 12: a class collects the `B / 12` bins nearest to its
///   semitone in every octave. The class of bin 0 is that of the semitone nearest to it, so a
///   transform that starts on a C starts on class 0 and one that starts on an A on class 9.
///   Tuning belongs to the transform: it has already moved the bins.
/// - The magnitudes of a class are summed in double precision. A sum below `threshold` is
///   discarded, as 0. The twelve values are then divided by their norm under `normalization`,
///   and each quotient is rounded to single precision; under `.none` a sum beyond its range is
///   `Float.greatestFiniteMagnitude`.
/// - A frame whose norm lies below `floor`, or is 0, is twelve zeros: silence is no pitch class,
///   and nothing is divided by next to nothing (NUM-1).
/// - It follows the magnitudes of a constant-Q spectrum, from `ConstantQ` and `Magnitude` or
///   from `ConstantQScale`: the bins of an STFT are not spaced by semitones (O-7). When the
///   pipeline is attached, bins per octave that are no multiple of 12 from 12 to 1 200 are
///   refused, and so is an axis of more bins than 32 octaves of them.
///
/// Downstream the axis is the twelve pitch classes. There is no way back from here (§6.13).
/// Switched off, it suspends the rest of its branch (ACT-3). An immutable value. It and every
/// member of it are usable on any thread, but `lower(_:)`, which runs on the control context and
/// allocates. Its normalisation is kept boxed (`AnyStrategy`): creating one, and reading
/// `normalization`, allocate only for a normalisation larger than three words, which no stock one
/// is; no other member allocates.
public struct ChromaFold: PipelineStage {
    /// The magnitudes of a constant-Q spectrum (O-7).
    public typealias Input = Spectrum<ConstantQFrequency, MagnitudeValues>
    /// Twelve pitch-class values, C first.
    public typealias Output = Chroma

    let normalizationBox: AnyStrategy
    /// The least sum of magnitudes a pitch class keeps; a smaller one is discarded.
    public let threshold: Double
    /// The least norm a frame is divided by; below it the frame is twelve zeros.
    public let floor: Double
    /// The step's switch: off, it suspends the rest of its branch (ACT-3).
    public let activation: StageActivation

    /// Chroma scaled by `normalization`, a class whose sum lies below `threshold` discarded, a
    /// frame whose norm lies below `floor` set to zeros. Nothing is checked here: `lower(_:)`
    /// requires a threshold and a floor that are finite and not negative, and bins per octave
    /// that are a multiple of 12, when the plan is compiled.
    public init(
        normalization: some ChromaNormalization = .max, threshold: Double = 0, floor: Double = 1e-10, isActive: some ActivationSource = .active
    ) {
        normalizationBox = AnyStrategy(normalization)
        self.threshold = threshold
        self.floor = floor
        activation = isActive.stageActivation
    }

    /// The normalisation the step was declared with.
    public var normalization: any ChromaNormalization {
        normalizationBox.value(as: (any ChromaNormalization).self) ?? MaximumChromaNormalization()
    }

    struct Key: Hashable, Sendable {
        let classes: [Int32]
        let threshold: Double
        let floor: Double
        let normalization: AnyStrategy
    }

    /// Refuses, before anything is computed from it, a constant-Q axis the fold cannot use: bins per octave that are no
    /// multiple of 12 from 12 to `ConstantQGeometry.mostBinsPerOctave`, and more bins than
    /// `ConstantQGeometry.mostOctaves` octaves of them, the most a constant-Q step declares (§9.3, CR-041 item 3).
    /// Control context; it allocates only the error it throws.
    static func checkAxis(binsPerOctave: Int, binCount: Int, in context: LoweringContext) throws(DSPError) {
        let most = ConstantQGeometry.mostBinsPerOctave
        guard binsPerOctave >= 12, binsPerOctave <= most, binsPerOctave % 12 == 0 else {
            // The legal multiples of 12 nearest to the value, computed from a value between 12 and the most.
            let nearest: String
            if binsPerOctave < 12 {
                nearest = "the nearest is 12"
            } else if binsPerOctave > most {
                nearest = "the nearest is \(most)"
            } else {
                let below = binsPerOctave / 12 * 12
                nearest = "the nearest are \(below) and \(below + 12)"
            }
            throw context.invalid(
                "binsPerOctave", "\(binsPerOctave) bins per octave do not fold onto twelve pitch classes: chroma need a multiple of 12 from 12 to \(most), so that every semitone has as many bins; \(nearest)")
        }
        let mostBins = ConstantQGeometry.mostOctaves * binsPerOctave
        guard binCount <= mostBins else {
            throw DSPError.unsupportedConfiguration(
                reason: "ChromaFold folds at most \(ConstantQGeometry.mostOctaves) octaves of \(binsPerOctave) bins, \(mostBins) bins, the most a constant-Q axis has: the axis at this position has \(binCount)", stage: context.path)
        }
    }

    /// The pitch class of each bin of a constant-Q axis, C as 0. Defined for every positive finite lowest
    /// frequency.
    static func pitchClasses(minimumFrequency: Double, binsPerOctave: Int, binCount: Int) -> [Int32] {
        // The semitone nearest to bin 0, as a MIDI note: note 60 is a C, and so is every multiple of 12. Below
        // 440 · 2⁻¹⁰²² Hz the ratio to 440 Hz is no normal number, and its logarithm is taken as a difference.
        let ratio = minimumFrequency / 440
        let octaves = ratio >= .leastNormalMagnitude ? log2(ratio) : log2(minimumFrequency) - log2(440)
        let note = Int((69 + 12 * octaves).rounded())
        let first = ((note % 12) + 12) % 12
        return (0 ..< binCount).map { bin in
            Int32((first + Int((12 * Double(bin) / Double(binsPerOctave)).rounded())) % 12)
        }
    }

    /// Checks the values and the constant-Q axis at the step's position, finds the pitch class of
    /// every bin and emits the node. Control context; allocates.
    public func lower(_ context: inout LoweringContext) throws(DSPError) {
        guard case .constantQ(let minimum, let binsPerOctave, let bins)? = context.environment.frequencyAxis, bins >= 1, minimum > 0, minimum.isFinite else {
            throw DSPError.unsupportedConfiguration(
                reason: "ChromaFold needs the bins of a constant-Q spectrum: there is no constant-Q axis at this position", stage: context.path)
        }
        try ChromaFold.checkAxis(binsPerOctave: binsPerOctave, binCount: bins, in: context)
        guard threshold >= 0, threshold.isFinite else { throw context.invalid("threshold", "the threshold is a sum of magnitudes of 0 or more, not \(threshold)") }
        guard floor >= 0, floor.isFinite else { throw context.invalid("floor", "the floor is a norm of 0 or more, not \(floor)") }
        // The normalisation's own refusal belongs to the step: when the plan is compiled. The node makes its own function.
        let normalization = normalization
        _ = try normalization.makeNorm()
        let classes = ChromaFold.pitchClasses(minimumFrequency: minimum, binsPerOctave: binsPerOctave, binCount: bins)
        context.emit(.analysis(AnalysisStep(
            name: "ChromaFold", key: Key(classes: classes, threshold: threshold, floor: floor, normalization: normalizationBox),
            output: .real(count: 12), scope: .axis(.pitchClasses)
        ) { [threshold, floor] () throws(DSPError) -> any AnalysisNode in
            try ChromaFoldNode(classes: classes, threshold: threshold, floor: floor, function: normalization.makeNorm())
        }))
    }
}

extension Pipeline where Output == Spectrum<ConstantQFrequency, MagnitudeValues> {
    /// The constant-Q magnitudes folded onto the twelve pitch classes: see ``ChromaFold``.
    /// Usable on any thread; allocates the pipeline it returns.
    public func chromaFold(
        normalization: some ChromaNormalization = .max, threshold: Double = 0, floor: Double = 1e-10, isActive: some ActivationSource = .active
    ) -> Pipeline<Input, Chroma> {
        appending(ChromaFold(normalization: normalization, threshold: threshold, floor: floor, isActive: isActive))
    }
}
