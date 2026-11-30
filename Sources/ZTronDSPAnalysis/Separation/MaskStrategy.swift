import Accelerate
import ZTronDSPCore

/// Which part of a harmonic–percussive separation is kept (§6.10).
///
/// A value, usable on any thread; it does not allocate.
public enum HarmonicPercussiveComponent: Hashable, Sendable, CaseIterable {
    /// What lasts in time and is narrow in frequency: partials, sustained tones.
    case harmonic
    /// What is short in time and broad in frequency: onsets, drums, noise bursts.
    case percussive
    /// What the two masks leave: nothing with margins of 1 and a soft mask, more as the
    /// margins grow.
    case residual
}

/// How the medians of a harmonic–percussive separation become a mask, as a strategy (§5.3,
/// §6.10): pass `.soft(power:)` or `.hard`, or a conformer of your own, where a separation is
/// declared.
///
/// A mask says, bin by bin, which share of the spectrum goes to a component: the share of a
/// component whose median is `c` against a competitor whose median, times its margin, is `k`.
/// The harmonic mask is that of the time median against the frequency median times the
/// harmonic margin, and the percussive mask the other way round with the percussive margin;
/// what they leave is the residual.
///
/// A strategy is a description: an immutable value, usable on any thread, and part of the
/// description of the stage that holds it; the stock ones do not allocate. `validate` and
/// `makeMask` run on the control context (§5.11.1); the function `makeMask` returns belongs to
/// the analysis thread.
public protocol MaskStrategy: Hashable, Sendable {
    /// Whether the strategy's own values make a mask. Control context; the default has
    /// nothing to check.
    ///
    /// - Throws: `DSPError.invalidParameter` for values that do not.
    func validate() throws(DSPError)

    /// The function that computes the masks of spectra of `binCount` bins. Control context: it may allocate, once,
    /// what the function needs; the function runs on the analysis thread.
    ///
    /// - Throws: `DSPError.invalidParameter` for a number of bins outside 1 … 2²⁴, or for values of the strategy that
    ///   make no mask; `DSPError.resourceAllocationFailed` when its memory cannot be had.
    func makeMask(binCount: Int) throws(DSPError) -> any MaskFunction
}

extension MaskStrategy {
    /// Nothing to check: the default for a strategy without values of its own. Usable on any
    /// thread; it does not allocate.
    public func validate() throws(DSPError) {}
}

/// The share of each bin of a spectrum that goes to a component of a harmonic–percussive separation: what a
/// `MaskStrategy` makes for the analysis thread.
///
/// Made on the control context by `makeMask(binCount:)`; from then on it belongs to the analysis thread, one
/// thread at a time. `mask` allocates nothing and takes no lock (RT-2).
public protocol MaskFunction: AnyObject {
    /// The share of each of `count` bins that goes to the component, `count` at most the `binCount` the function
    /// was made for: that of `component`, the component's medians, against `margin` times `competitor`, the other
    /// component's medians (§6.10). The medians are finite and not negative, `margin` finite and at least 1.
    /// Where neither the component's median nor the competitor's times the margin reaches `floor`, the share is 0
    /// (NUM-1); no share written is NaN, infinite or outside 0 … 1. `mask` does not overlap the inputs.
    ///
    /// Analysis thread: it allocates nothing and takes no lock (RT-2).
    func mask(_ component: UnsafePointer<Float>, against competitor: UnsafePointer<Float>, margin: Float, floor: Float, into mask: UnsafeMutablePointer<Float>, count: Int)
}

/// The soft mask (§6.10; Fitzgerald 2010, Driedger et al. 2014): `M = cᵖ / (cᵖ + kᵖ)`, a
/// Wiener-like share. A power of 2 weighs by energies; 1 weighs by magnitudes; larger powers
/// move it towards the hard mask. With margins of 1 the harmonic and the percussive mask add
/// up to 1 wherever either median reaches the floor.
///
/// The share is computed as `1 / (1 + (k / c)ᵖ)`, the ratio taken first (§7.5). The margin
/// multiplies the ratio, not a median; where a median is 0 or subnormal, or the ratio leaves
/// the normal range of single precision, the share is the definition in double precision.
///
/// An immutable value, usable on any thread; it does not allocate. `makeMask` allocates its function on the
/// control context; the function's `mask` allocates nothing.
public struct SoftMask: MaskStrategy {
    /// The exponent `p`: positive, and representable in single precision: between
    /// `Float.leastNormalMagnitude` and `Float.greatestFiniteMagnitude`.
    public let power: Double

    /// The soft mask with the exponent `power`, which `validate()` checks.
    public init(power: Double = 2) {
        self.power = power
    }

    /// Throws `DSPError.invalidParameter` for a power that is not positive and finite, or that
    /// single precision, in which the mask is computed, does not hold.
    public func validate() throws(DSPError) {
        guard power > 0, power.isFinite else {
            throw .invalidParameter(stage: .none, parameter: "mask", reason: "the power of a soft mask is positive and finite, not \(power); the limit of a large power is .hard")
        }
        _ = try StageValidation.singlePrecision(power, named: "mask")
    }

    /// The function of the soft mask for spectra of `binCount` bins, once `validate()` passes. Control context; it
    /// allocates the function's memory.
    ///
    /// - Throws: `DSPError.invalidParameter` for a power `validate()` refuses, or for a number of bins outside
    ///   1 … 2²⁴.
    public func makeMask(binCount: Int) throws(DSPError) -> any MaskFunction {
        try validate()
        return try SoftMaskFunction(power: power, binCount: binCount)
    }
}

/// The hard mask (§6.10): 1 where the component's median exceeds the competitor's times the
/// margin, 0 elsewhere. Away from a tie it is the limit of the soft mask for a growing power; at
/// a tie, where the soft mask gives ½ to each side, it gives neither side anything (§6.10: hard
/// masks “flip on ties”).
///
/// An immutable value, usable on any thread; it does not allocate. `makeMask` allocates its function on the
/// control context; the function's `mask` allocates nothing.
public struct HardMask: MaskStrategy {
    /// The hard mask; there is nothing to set.
    public init() {}

    /// The function of the hard mask for spectra of `binCount` bins. Control context; it allocates the function's
    /// memory.
    ///
    /// - Throws: `DSPError.invalidParameter` for a number of bins outside 1 … 2²⁴.
    public func makeMask(binCount: Int) throws(DSPError) -> any MaskFunction {
        try HardMaskFunction(binCount: binCount)
    }
}

extension MaskStrategy where Self == SoftMask {
    /// The soft mask with the exponent `power`; 2, the default of the separation, weighs by
    /// energies. Usable on any thread; it does not allocate.
    public static func soft(power: Double) -> SoftMask { SoftMask(power: power) }
}

extension MaskStrategy where Self == HardMask {
    /// The hard mask. Usable on any thread; it does not allocate.
    public static var hard: HardMask { HardMask() }
}

/// `binCount`, when a mask function can be made for spectra of that many bins: 1 … 2²⁴, the bound of the CPU lanes of
/// the offline separation (D3); a live spectrum has at most 2²³ + 1 (D2.3).
private func maskBinCount(_ binCount: Int) throws(DSPError) -> Int {
    guard binCount >= 1, binCount <= 1 << 24 else {
        throw .invalidParameter(stage: .none, parameter: "binCount", reason: "a mask is made for spectra of 1 to 16 777 216 bins (2²⁴), not \(binCount)")
    }
    return binCount
}

/// The function of ``SoftMask`` for spectra of up to `binCount` bins: `1 / (1 + (m · k / c)ᵖ)` for every bin by vDSP,
/// the ratio of the competitor's median `k` to the component's `c` taken first and then multiplied by the margin `m`,
/// so that no product of a median and a margin is formed in single precision (B-17). One pass then writes 0 where
/// neither `c` nor `m · k` reaches the floor (NUM-1), and the definition in double precision where a median is 0 or
/// subnormal, or the ratio leaves the normal range of single precision (A-18, B-18); both medians 0 under a floor
/// of 0 share the bin equally, and so do two infinite medians, outside the contract, whose ratio has no value.
///
/// Made on the control context; from then on it belongs to the analysis thread, one thread at a time, and `mask`
/// allocates nothing and takes no lock (RT-2).
final class SoftMaskFunction: MaskFunction {
    private let power: Double
    private let binCount: Int

    init(power: Double, binCount: Int) throws(DSPError) {
        self.binCount = try maskBinCount(binCount)
        self.power = power
    }

    func mask(_ component: UnsafePointer<Float>, against competitor: UnsafePointer<Float>, margin: Float, floor: Float, into mask: UnsafeMutablePointer<Float>, count: Int) {
        let count = Swift.min(count, binCount)
        guard count > 0 else { return }
        let length = vDSP_Length(count)
        // k / c first, then times the margin: the product of a median and a margin is never formed in
        // single precision (B-17).
        vDSP_vdiv(component, 1, competitor, 1, mask, 1, length)
        if margin != 1 {
            var factor = margin
            vDSP_vsmul(mask, 1, &factor, mask, 1, length)
        }
        if power == 2 {
            vDSP_vsq(mask, 1, mask, 1, length)
        } else if power != 1 {
            var exponent = Float(power)
            // At most 2²⁴ bins (D7): the count is an Int32 (A-NB6).
            var elements = Int32(count)
            vvpowsf(mask, &exponent, mask, &elements)
        }
        var one: Float = 1
        vDSP_vsadd(mask, 1, &one, mask, 1, length)
        vDSP_svdiv(&one, mask, 1, mask, 1, length)
        let least = Double(floor), m = Double(margin)
        var index = 0
        while index < count {
            let own = component[index], other = competitor[index]
            let c = Double(own), k = m * Double(other)
            if !(c >= least || k >= least) {
                // Neither side reaches the floor: no share for the bin (NUM-1, §6.10).
                mask[index] = 0
            } else if !(own >= .leastNormalMagnitude
                        && (other == 0 || (other >= .leastNormalMagnitude && Double(other) >= c * 0x1p-126 && k <= c * 0x1p126))) {
                // A median that is 0 or subnormal, or a ratio outside the normal range: the definition in
                // double precision. Both medians 0 under a floor of 0 share the bin equally.
                let share = 1 / (1 + pow(k / c, power))
                mask[index] = share.isNaN ? 0.5 : Float(share)
            } else if !(mask[index] >= 0) {
                // Two infinite medians, outside the contract: ∞ / ∞ has no value. Equal shares, so that no
                // share written is NaN.
                mask[index] = 0.5
            }
            index &+= 1
        }
    }
}

/// The function of ``HardMask`` for spectra of up to `binCount` bins.
///
/// Made on the control context; from then on it belongs to the analysis thread, one thread at a time, and `mask`
/// allocates nothing and takes no lock (RT-2).
final class HardMaskFunction: MaskFunction {
    private let binCount: Int

    init(binCount: Int) throws(DSPError) {
        self.binCount = try maskBinCount(binCount)
    }

    func mask(_ component: UnsafePointer<Float>, against competitor: UnsafePointer<Float>, margin: Float, floor: Float, into mask: UnsafeMutablePointer<Float>, count: Int) {
        HardMaskFunction.hardShares(component, competitor, margin: margin, floor: floor, into: mask, count: Swift.min(count, binCount))
    }

    /// 1 where the component's median exceeds the competitor's times the margin and reaches `floor`, 0 elsewhere. The
    /// product of two `Float`s is exact in `Double`: the comparison is the definition's (D8).
    #if ZTRONDSP_PERF_ANNOTATIONS
    @_noAllocation @_noLocks
    #endif
    static func hardShares(_ component: UnsafePointer<Float>, _ competitor: UnsafePointer<Float>, margin: Float, floor: Float, into mask: UnsafeMutablePointer<Float>, count: Int) {
        let m = Double(margin)
        var index = 0
        while index < count {
            let own = component[index]
            mask[index] = Double(own) > m * Double(competitor[index]) && own >= floor ? 1 : 0
            index &+= 1
        }
    }
}
