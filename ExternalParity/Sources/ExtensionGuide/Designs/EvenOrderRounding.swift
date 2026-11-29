import Foundation
import ZTronDSP

// The extension guide, row 7 of §5.11.1: a design or a strategy (Docs/ExtensionGuide.md).

// snippet:begin even-order
/// A rounding rule that takes the next even order, so that the cascade of a low-pass or a
/// high-pass has no first-order section: 25 dB per octave is order 6, 24 dB per octave order 4.
///
/// A rule answers one question, the order for a roll-off; every stage, modifier and design that
/// takes a roll-off asks it. An immutable value, usable on any thread; it does not allocate,
/// except the error it throws.
public struct EvenOrderRounding: RollOffRounding {
    public init() {}

    /// The order the stock rule `.up` gives, or the next one when that is odd. A slope the stock
    /// rule refuses (not positive and finite, or above 4 096 orders) is refused with it, as
    /// `rollOff`.
    public func order(for rollOff: RollOff) throws(DSPError) -> Int {
        let order = try UpwardRollOffRounding().order(for: rollOff)
        return order.isMultiple(of: 2) ? order : order + 1
    }
}

extension RollOffRounding where Self == EvenOrderRounding {
    /// The next even order. Usable on any thread.
    public static var evenOrder: EvenOrderRounding { EvenOrderRounding() }
}
// snippet:end even-order
