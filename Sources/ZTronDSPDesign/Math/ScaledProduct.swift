import Accelerate   // for the C maths library only: no LAPACK is called outside LinearAlgebra/ (LA-1)
import ZTronDSPCore

/// A complex number kept as a significand and a power of two, `significand · 2^exponent`, so
/// that a long product neither overflows nor underflows on the way (A-2). Internal; design
/// time only.
///
/// - A finite, non-zero significand is normalised after every operation: the larger of its
///   two parts is brought into [1, 2) by a power of two, which the exponent takes up. A factor
///   is normalised the same way before it is applied, so no product of two significands can
///   overflow. A part more than 2¹⁰²² times smaller than the other loses precision in the
///   scaling, down to zero beyond 2¹⁰⁷⁴; the norm-wise relative error is unchanged.
/// - A zero stays exactly zero, with exponent 0.
/// - A significand that is not finite is kept as it came: a division by a zero factor, which
///   is a pole on the axis.
///
/// Scaling by a power of two is exact, so wherever the plain product of the same factors stays
/// a normal double, the scaled one is that product to the bit.
///
/// An immutable value, usable on any thread; it does not allocate.
struct ScaledComplex: Sendable {
    /// The significand: zero, not finite, or with its larger part in [1, 2).
    let significand: Complex
    /// The power of two the significand is scaled by.
    let exponent: Int

    /// The value one.
    static let one = ScaledComplex(Complex.one)

    /// `value`, normalised. Usable on any thread.
    init(_ value: Complex) {
        self.init(normalising: value, exponent: 0)
    }

    /// The real number `value`, normalised. Usable on any thread.
    init(_ value: Double) {
        self.init(Complex(value))
    }

    private init(normalising value: Complex, exponent: Int) {
        let larger = max(abs(value.real), abs(value.imaginary))
        guard value.isFinite, larger > 0 else {
            // A zero stays exactly zero, with exponent 0; a value that is not finite is kept.
            significand = value
            self.exponent = value.isFinite ? 0 : exponent
            return
        }
        let shift = Int(larger.exponent)
        significand = Complex(scalbn(value.real, -shift), scalbn(value.imaginary, -shift))
        self.exponent = exponent + shift
    }

    /// The product with `factor`, which is normalised first. Usable on any thread.
    func times(_ factor: Complex) -> ScaledComplex {
        times(ScaledComplex(factor))
    }

    /// The quotient by `factor`, which is normalised first. A zero factor gives a value that is
    /// not finite. Usable on any thread.
    func dividedBy(_ factor: Complex) -> ScaledComplex {
        let divisor = ScaledComplex(factor)
        return ScaledComplex(normalising: significand / divisor.significand, exponent: exponent - divisor.exponent)
    }

    /// The product of two scaled values. Usable on any thread.
    func times(_ other: ScaledComplex) -> ScaledComplex {
        ScaledComplex(normalising: significand * other.significand, exponent: exponent + other.exponent)
    }

    /// `Π nᵢ / Π dᵢ`, the factors alternating, a numerator's first, as the plain products of
    /// the transformations took them. Usable on any thread.
    static func ratio(of numerator: [Complex], to denominator: [Complex]) -> ScaledComplex {
        var value = ScaledComplex.one
        for index in 0 ..< max(numerator.count, denominator.count) {
            if index < numerator.count { value = value.times(numerator[index]) }
            if index < denominator.count { value = value.dividedBy(denominator[index]) }
        }
        return value
    }

    /// `base^count` for a positive, finite base and a count that is not negative.
    ///
    /// The base is split as `m·2^k` with `m` in [1, 2), which holds for a subnormal base too:
    /// `m^count` is taken once when it is finite (always up to count 1023), and otherwise in
    /// chunks of at most 512; the exponent is `k·count`. Usable on any thread.
    static func power(_ base: Double, _ count: Int) -> ScaledComplex {
        let mantissa = base.significand
        let exponent = Int(base.exponent) * count
        let whole = pow(mantissa, Double(count))
        if whole.isFinite { return ScaledComplex(normalising: Complex(whole), exponent: exponent) }
        var result = ScaledComplex(normalising: .one, exponent: exponent)
        var remaining = count
        while remaining > 0 {
            let chunk = min(remaining, 512)
            result = result.times(Complex(pow(mantissa, Double(chunk))))
            remaining -= chunk
        }
        return result
    }

    /// The real part, normalised again. Usable on any thread.
    var real: ScaledComplex {
        ScaledComplex(normalising: Complex(significand.real), exponent: exponent)
    }

    /// `log₁₀` of the magnitude, without overflow: `log₁₀ max(|re|, |im|)` of the significand
    /// plus `exponent·log₁₀ 2`. Usable on any thread.
    var decimalExponent: Double {
        log10(max(abs(significand.real), abs(significand.imaginary))) + Double(exponent) * log10(2.0)
    }

    /// The value rounded to a double once.
    enum Rounded: Hashable, Sendable {
        /// A value a double holds: finite, subnormal included, or not finite as it came (a pole
        /// on the axis).
        case value(Complex)
        /// The value lies beyond the range of a double; about 10 to this power.
        case aboveRange(Int)
        /// The value is not zero and lies below the smallest positive double; about 10 to this
        /// power.
        case belowRange(Int)
    }

    /// The value, rounded once: each part by `scalbn(part, exponent)`. A subnormal result is
    /// within one unit of the least subnormal of the exact value: it may be rounded twice.
    /// Usable on any thread.
    var rounded: Rounded {
        guard significand.isFinite else { return .value(significand) }
        let real = scalbn(significand.real, exponent)
        let imaginary = scalbn(significand.imaginary, exponent)
        if !real.isFinite || !imaginary.isFinite { return .aboveRange(Int(decimalExponent.rounded())) }
        if real == 0, imaginary == 0, significand != .zero { return .belowRange(Int(decimalExponent.rounded())) }
        return .value(Complex(real, imaginary))
    }

    /// The value rounded once, or the refusal of a value that no double holds: a
    /// `DSPError.invalidParameter` naming `parameter`, whose reason names `what` and its size,
    /// followed by `consequence` when one is given. A significand that is not finite is refused
    /// as well. Usable on any thread; it allocates only the error it throws.
    func roundedOrRefused(_ what: String, parameter: String, consequence: String? = nil) throws(DSPError) -> Complex {
        let suffix = consequence.map { ": \($0)" } ?? ""
        switch rounded {
        case .value(let value):
            guard value.isFinite else {
                throw .invalidParameter(stage: .none, parameter: parameter, reason: "\(what) is not a finite number" + suffix)
            }
            return value
        case .aboveRange(let decimalExponent):
            throw .invalidParameter(stage: .none, parameter: parameter, reason: Self.reason(what, decimalExponent, beyondRange: true) + suffix)
        case .belowRange(let decimalExponent):
            throw .invalidParameter(stage: .none, parameter: parameter, reason: Self.reason(what, decimalExponent, beyondRange: false) + suffix)
        }
    }

    /// The one message for a value that no double holds: "<what>, about 10^e, lies beyond the
    /// range of a double", or "… lies below the smallest positive double".
    static func reason(_ what: String, _ decimalExponent: Int, beyondRange: Bool) -> String {
        beyondRange
            ? "\(what), about 10^\(decimalExponent), lies beyond the range of a double"
            : "\(what), about 10^\(decimalExponent), lies below the smallest positive double"
    }
}
