import Darwin

extension DSP {
    /// Whether the transform backend accepts a length (§6.4.1): a power of two from 2 on, or
    /// `f · 2ⁿ` with `f` of 3, 5 or 15 and `n ≥ 4`, as `vDSP.h` lists the lengths of
    /// `vDSP_DFT_zrop_CreateSetup`. The answer is arithmetic. A transform setup is never created
    /// to find out: doing so crashes for some lengths (E-09).
    ///
    /// The DCT behind the cepstral coefficients (§6.6) takes fewer: `vDSP.h` lists `f · 2ⁿ` with
    /// `f` of 1, 3, 5 or 15 and `n ≥ 4`, that is, a fast length of at least 16. Usable on any
    /// thread, the analysis thread included; it does not allocate.
    public static func isFastLength(_ length: Int) -> Bool {
        guard length >= 2 else { return false }
        let twos = length.trailingZeroBitCount
        let odd = length >> twos
        if odd == 1 { return true }
        return twos >= 4 && (odd == 3 || odd == 5 || odd == 15)
    }

    /// The longest transform the package computes: 2²⁴ points (§6.4.1). Its buffers then hold at most 2²⁸ values in all,
    /// the most one plan is asked to hold (CR-024 item 8); a longer frame is refused when the stage is attached.
    /// A constant, usable on any thread; it does not allocate.
    public static let longestTransformLength = 1 << 24

    /// The smallest fast length at or above `length`; 2 for anything smaller. Above 15 · 2⁵⁹,
    /// the largest fast length an `Int` holds, there is none, and it returns `Int.max`, which
    /// is not one. Usable on any thread, the analysis thread included; it does not allocate.
    public static func nextFastLength(_ length: Int) -> Int {
        guard length > 2 else { return 2 }
        // The candidates are the first doubling of 2, 3 · 16, 5 · 16 and 15 · 16 that reaches `length`.
        return min(min(firstDoubling(of: 2, reaching: length), firstDoubling(of: 48, reaching: length)),
                   min(firstDoubling(of: 80, reaching: length), firstDoubling(of: 240, reaching: length)))
    }

    /// The largest fast length at or below `length`, or `nil` below 2. Usable on any thread, the
    /// analysis thread included; it does not allocate.
    public static func previousFastLength(_ length: Int) -> Int? {
        guard length >= 2 else { return nil }
        return max(max(lastDoubling(of: 2, notAbove: length), lastDoubling(of: 48, notAbove: length)),
                   max(lastDoubling(of: 80, notAbove: length), lastDoubling(of: 240, notAbove: length)))
    }

    /// The first of `start`, `2 · start`, `4 · start`, … at or above `length`, or `Int.max` when
    /// the next doubling would not fit in an `Int`.
    private static func firstDoubling(of start: Int, reaching length: Int) -> Int {
        var candidate = start
        while candidate < length {
            let (doubled, overflow) = candidate.multipliedReportingOverflow(by: 2)
            if overflow { return .max }
            candidate = doubled
        }
        return candidate
    }

    /// The last of `start`, `2 · start`, `4 · start`, … at or below `length`, or 0 when `start`
    /// is above it.
    private static func lastDoubling(of start: Int, notAbove length: Int) -> Int {
        guard start <= length else { return 0 }
        var candidate = start
        while candidate <= length / 2 { candidate &*= 2 }
        return candidate
    }
}

/// Where the zeros go when a frame is padded (§6.12).
/// A value, usable on any thread; it does not allocate.
public enum ZeroPadding: Hashable, Sendable {
    /// After the samples.
    case trailing
    /// Split around the samples: `(count − n) / 2` zeros before (rounded down), the rest after.
    case centered
}

/// Pads `samples` with zeros to `count` elements. Finer bins when the result is transformed;
/// no new information (§6.12). A `count` at or below the current length returns the samples
/// unchanged. Allocates a new array; not for the analysis thread.
public func zeroPadded<Element: AdditiveArithmetic>(_ samples: [Element], to count: Int, placement: ZeroPadding = .trailing) -> [Element] {
    guard count > samples.count else { return samples }
    let leading = placement == .centered ? (count - samples.count) / 2 : 0
    var result = [Element](repeating: .zero, count: count)
    result.replaceSubrange(leading ..< leading + samples.count, with: samples)
    return result
}

/// Copies `count` samples into `destination` and fills the rest of its `paddedCount` elements
/// with zeros. `paddedCount` below `count` copies only what fits. Source and destination must
/// not overlap. Does not allocate; callable on the analysis thread.
@inlinable
public func zeroPad(
    _ source: UnsafePointer<Float>, count: Int, into destination: UnsafeMutablePointer<Float>, paddedCount: Int,
    placement: ZeroPadding = .trailing
) {
    guard paddedCount > 0 else { return }
    let copied = min(max(count, 0), paddedCount)
    let leading = placement == .centered ? (paddedCount - copied) / 2 : 0
    let stride = MemoryLayout<Float>.stride
    if leading > 0 { memset(destination, 0, leading * stride) }
    if copied > 0 { memcpy(destination + leading, source, copied * stride) }
    let trailing = paddedCount - leading - copied
    if trailing > 0 { memset(destination + leading + copied, 0, trailing * stride) }
}
