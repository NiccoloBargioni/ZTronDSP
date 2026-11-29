import Foundation

/// The rule that turns a roll-off into a filter order: what to do when a slope is not a whole
/// number of orders (§5.3, §6.3.4).
///
/// The stock rules are ``exact(relativeTolerance:)`` (the default), ``nearest`` and ``up``. A
/// rule of your own answers the one question, `order(for:)`, and is passed the same way:
/// every API that takes a roll-off takes `some RollOffRounding`. `RollOff.order(rounding:)`
/// refuses a slope that is not positive and finite, or that asks for an order above 4 096,
/// before it asks the rule, and refuses an answer outside 1 … 4 096 after.
///
/// A conformer is a value, usable on any thread; `order(for:)` does not allocate, except the
/// error it throws.
public protocol RollOffRounding: Hashable, Sendable {
    /// The filter order for `rollOff`. Usable on any thread; it does not allocate, except the
    /// error it throws.
    ///
    /// - Throws: `DSPError.invalidParameter` for a slope the rule does not round.
    func order(for rollOff: RollOff) throws(DSPError) -> Int
}

/// The default rule: a slope within `relativeTolerance` of a whole order is that order, and
/// any other slope is an error that names the two nearest slopes that are.
///
/// An immutable value, usable on any thread; it does not allocate, except the error it throws.
public struct ExactRollOffRounding: RollOffRounding {
    /// The largest relative distance from a whole order that is accepted: 2 % by default.
    /// Usable on any thread.
    public let relativeTolerance: Double

    /// The rule with the given tolerance, 2 % by default. Usable on any thread; it does not
    /// allocate.
    public init(relativeTolerance: Double = 0.02) {
        self.relativeTolerance = relativeTolerance
    }

    /// The whole order within the tolerance of `rollOff`. Usable on any thread; it does not
    /// allocate, except the error it throws.
    ///
    /// - Throws: `DSPError.invalidParameter`: `relativeTolerance` when the tolerance is not
    ///   finite or is negative; `rollOff` when the slope is not positive and finite, asks for
    ///   an order above 4 096, or is not within the tolerance of a whole order.
    public func order(for rollOff: RollOff) throws(DSPError) -> Int {
        guard relativeTolerance.isFinite, relativeTolerance >= 0 else {
            throw .invalidParameter(stage: .none, parameter: "relativeTolerance",
                                    reason: "a relative tolerance must be finite and not negative, not \(relativeTolerance)")
        }
        let orders = try rollOff.checkedOrders()
        let nearest = orders.rounded()
        guard nearest >= 1, abs(orders - nearest) <= relativeTolerance * nearest else {
            let below = max(1, orders.rounded(.down))
            let above = max(1, orders.rounded(.up))
            let lower = String(format: "%.2f", below * RollOff.decibelsPerOctavePerOrder)
            let upper = String(format: "%.2f", above * RollOff.decibelsPerOctavePerOrder)
            throw .invalidParameter(
                stage: .none, parameter: "rollOff",
                reason: "\(rollOff) is not a whole number of orders: the nearest slopes are \(lower) and \(upper) dB per octave (orders \(Int(below)) and \(Int(above))); pass a rounding of .nearest or .up to accept one")
        }
        return Int(nearest)
    }
}

/// The rule that takes the nearest whole order.
///
/// An immutable value, usable on any thread; it does not allocate, except the error it throws.
public struct NearestRollOffRounding: RollOffRounding {
    /// The rule. Usable on any thread; it does not allocate.
    public init() {}

    /// The nearest whole order to `rollOff`. Usable on any thread; it does not allocate, except
    /// the error it throws.
    ///
    /// - Throws: `DSPError.invalidParameter` (`rollOff`) when the slope is not positive and
    ///   finite, asks for an order above 4 096, or is less than half an order.
    public func order(for rollOff: RollOff) throws(DSPError) -> Int {
        let nearest = try rollOff.checkedOrders().rounded()
        guard nearest >= 1 else {
            throw .invalidParameter(stage: .none, parameter: "rollOff", reason: "\(rollOff) is less than half an order: the smallest filter has order 1 (\(String(format: "%.2f", RollOff.decibelsPerOctavePerOrder)) dB per octave)")
        }
        return Int(nearest)
    }
}

/// The rule that takes the smallest whole order whose slope is at least the one requested. A
/// slope within 10⁻⁶ relative of a whole order is that order, so that the rounded figure 6.0206
/// dB per octave is order 1 (CR-029 item 1).
///
/// An immutable value, usable on any thread; it does not allocate, except the error it throws.
public struct UpwardRollOffRounding: RollOffRounding {
    /// The rule. Usable on any thread; it does not allocate.
    public init() {}

    /// The smallest whole order whose slope is at least `rollOff`, at least 1. Usable on any
    /// thread; it does not allocate, except the error it throws.
    ///
    /// - Throws: `DSPError.invalidParameter` (`rollOff`) when the slope is not positive and
    ///   finite, or asks for an order above 4 096.
    public func order(for rollOff: RollOff) throws(DSPError) -> Int {
        let orders = try rollOff.checkedOrders()
        let nearest = orders.rounded()
        return Int(abs(orders - nearest) <= 1e-6 * nearest ? nearest : orders.rounded(.up))
    }
}

extension RollOffRounding where Self == ExactRollOffRounding {
    /// Accept the slope only when it lies within `relativeTolerance` of a whole order;
    /// otherwise the request is an error. The default, with a tolerance of 2 %. Usable on any
    /// thread; it does not allocate.
    public static func exact(relativeTolerance: Double = 0.02) -> ExactRollOffRounding {
        ExactRollOffRounding(relativeTolerance: relativeTolerance)
    }
}

extension RollOffRounding where Self == NearestRollOffRounding {
    /// Take the nearest whole order. Usable on any thread; it does not allocate.
    public static var nearest: NearestRollOffRounding { NearestRollOffRounding() }
}

extension RollOffRounding where Self == UpwardRollOffRounding {
    /// Take the smallest whole order whose slope is at least the one requested; a slope within
    /// 10⁻⁶ relative of a whole order is that order (CR-029). Usable on any thread; it does not
    /// allocate.
    public static var up: UpwardRollOffRounding { UpwardRollOffRounding() }
}

/// The steepness of a filter's skirt: decibels per octave, decibels per decade, or the order
/// itself (§6.3.4). One order contributes 20·log₁₀2 ≈ 6.0206 dB per octave, 20 dB per decade.
///
/// What the slope means for a given design (exact, bounded or nominal) is stated in the table
/// of §6.3.4 and in the documentation of each filter. An immutable value, usable on any thread.
/// It does not allocate, except ``description`` and the error a conversion to an order throws.
public struct RollOff: Hashable, Sendable, CustomStringConvertible {
    @usableFromInline
    enum Unit: Hashable, Sendable {
        case decibelsPerOctave
        case decibelsPerDecade
        case order
    }

    @usableFromInline let unit: Unit
    /// The number as it was stated.
    public let value: Double

    @usableFromInline
    init(unit: Unit, value: Double) {
        self.unit = unit
        self.value = value
    }

    /// The slope one filter order contributes, in decibels per octave: 20·log₁₀2.
    public static let decibelsPerOctavePerOrder = 20 * log10(2.0)
    /// The slope one filter order contributes, in decibels per decade.
    public static let decibelsPerDecadePerOrder = 20.0

    /// A slope in decibels per octave.
    public static func decibelsPerOctave(_ slope: Double) -> RollOff { RollOff(unit: .decibelsPerOctave, value: slope) }
    /// A slope in decibels per decade.
    public static func decibelsPerDecade(_ slope: Double) -> RollOff { RollOff(unit: .decibelsPerDecade, value: slope) }
    /// The slope of a filter of this order: `order · 6.0206` dB per octave.
    public static func order(_ order: Int) -> RollOff { RollOff(unit: .order, value: Double(order)) }

    /// The slope in decibels per octave.
    public var decibelsPerOctave: Double {
        switch unit {
        case .decibelsPerOctave: value
        case .decibelsPerDecade: value * Self.decibelsPerOctavePerOrder / Self.decibelsPerDecadePerOrder
        case .order: value * Self.decibelsPerOctavePerOrder
        }
    }

    /// The slope in decibels per decade.
    public var decibelsPerDecade: Double {
        switch unit {
        case .decibelsPerOctave: value * Self.decibelsPerDecadePerOrder / Self.decibelsPerOctavePerOrder
        case .decibelsPerDecade: value
        case .order: value * Self.decibelsPerDecadePerOrder
        }
    }

    /// The slope as a number of orders, not rounded.
    public var fractionalOrder: Double {
        switch unit {
        case .decibelsPerOctave: value / Self.decibelsPerOctavePerOrder
        case .decibelsPerDecade: value / Self.decibelsPerDecadePerOrder
        case .order: value
        }
    }

    /// The filter order for this slope, under `rounding`.
    ///
    /// 12, 24, 48 and 96 dB per octave give 2, 4, 8 and 16. 25 dB per octave is an error under
    /// `.exact()` and gives 5 under `.up`. Usable on any thread; it does not allocate, except
    /// the error it throws.
    ///
    /// - Throws: `DSPError.invalidParameter`: `rollOff` when the slope is not positive and
    ///   finite or asks for an order above 4 096, before the rule is asked; what the rule
    ///   throws (the stock rules: `rollOff` for a slope that is less than half an order, or,
    ///   under `.exact()`, not within tolerance of a whole order, the reason naming the two
    ///   nearest slopes that are); `rounding` when the rule answers an order outside 1 … 4 096.
    public func order(rounding: some RollOffRounding = .exact()) throws(DSPError) -> Int {
        _ = try checkedOrders()
        let order = try rounding.order(for: self)
        guard (1 ... 4_096).contains(order) else {
            throw .invalidParameter(stage: .none, parameter: "rounding",
                                    reason: "the rounding \(rounding) gave order \(order) for \(self): an order lies in 1 … 4 096")
        }
        return order
    }

    /// The slope as a number of orders, positive and below 4 096, for a rule to round. A
    /// positive slope is a positive number of orders, even when its quotient underflows.
    ///
    /// - Throws: `DSPError.invalidParameter` (`rollOff`) when the slope is not positive and
    ///   finite, or asks for an order above 4 096.
    func checkedOrders() throws(DSPError) -> Double {
        guard value.isFinite, value > 0 else {
            throw .invalidParameter(stage: .none, parameter: "rollOff", reason: "a roll-off must be positive and finite, not \(self)")
        }
        let orders = max(fractionalOrder, .leastNonzeroMagnitude)
        guard orders < 4_096 else {
            throw .invalidParameter(stage: .none, parameter: "rollOff", reason: "\(self) asks for an order above 4 096")
        }
        return orders
    }

    /// The slope as it was stated: `12.0 dB per octave`, `40.0 dB per decade` or `order 2`.
    public var description: String {
        switch unit {
        case .decibelsPerOctave: "\(value) dB per octave"
        case .decibelsPerDecade: "\(value) dB per decade"
        case .order: Int(exactly: value).map { "order \($0)" } ?? "order \(String(format: "%.0f", value))"
        }
    }
}
