import Accelerate   // for the C maths library only: no LAPACK is called outside LinearAlgebra/ (LA-1)
import ZTronDSPCore

/// A transformation of an analog low-pass prototype, whose edge sits at 1 rad/s, into the
/// response that is wanted (§6.3.2). It acts on the zeros and the poles, never on
/// coefficients. Frequencies are angular, in radians per second.
///
/// An immutable value, usable on any thread; it does not allocate.
public enum FrequencyTransformation: Hashable, Sendable {
    /// Low-pass with its edge at `cutoff`: `s → s / cutoff`. Oracle: `lp2lp_zpk`.
    case lowPass(cutoff: Double)
    /// High-pass with its edge at `cutoff`: `s → cutoff / s`. Zeros at infinity move to the
    /// origin. Oracle: `lp2hp_zpk`.
    case highPass(cutoff: Double)
    /// Band-pass centred on `center` (the geometric mean of the two edges) and `bandwidth`
    /// wide (their difference): `s → (s² + center²) / (bandwidth·s)`. The order doubles.
    /// `center²` must be a normal double: the centre lies between about 1.5·10⁻¹⁵⁴ and
    /// 1.3·10¹⁵⁴ rad/s. Oracle: `lp2bp_zpk`.
    case bandPass(center: Double, bandwidth: Double)
    /// Band-stop centred on `center` and `bandwidth` wide:
    /// `s → bandwidth·s / (s² + center²)`. The order doubles; zeros at infinity move to
    /// `±j·center`. The centre lies in the range of a band-pass centre. Oracle: `lp2bs_zpk`.
    case bandStop(center: Double, bandwidth: Double)
}

extension ZeroPoleGain {
    /// The system that results from substituting the transformation for `s`.
    ///
    /// The receiver is an analog low-pass prototype: at least as many poles as zeros. The
    /// gain is adjusted so that the transformed response takes the prototype's values at the
    /// corresponding frequencies. For the band transformations each root `r` becomes the two
    /// roots of a quadratic; the larger is formed directly and the smaller from their
    /// product, `center²`, so a wide band costs no accuracy.
    ///
    /// The gain is formed as one product whose significand and power of two are kept apart,
    /// and rounded to a double once: it is refused only when its exact value lies outside the
    /// range of a double, and a subnormal gain is returned. Control or background context;
    /// allocates.
    ///
    /// - Throws: `DSPError.invalidParameter`, checked in this order:
    ///   - `system` when the system is not analog or has more zeros than poles;
    ///   - `zeros`, `poles` or `gain` when one of them is not finite;
    ///   - `cutoff`, `center` or `bandwidth` when it is not positive and finite;
    ///   - `center` when `center²`, which the band transformations form, is not a normal
    ///     double: a centre outside about 1.5·10⁻¹⁵⁴ … 1.3·10¹⁵⁴ rad/s would give images of
    ///     0 or ∞;
    ///   - `transformation` when a high-pass or a band-stop meets a zero or a pole at the
    ///     origin, which it would send to infinity; when a zero or a pole of the result, or a
    ///     step of its computation, lies beyond the range of a double; and when the gain of
    ///     the result lies beyond the range of a double or, not being zero, below the
    ///     smallest positive double. The reason names the size of such a gain.
    public func transformed(by transformation: FrequencyTransformation) throws(DSPError) -> ZeroPoleGain {
        let result = try scaledTransformation(by: transformation)
        let gain = try result.gain.roundedOrRefused("the gain of the result", parameter: "transformation")
        return ZeroPoleGain(zeros: result.zeros, poles: result.poles, gain: gain.real, domain: .analog)
    }

    /// The body of ``transformed(by:)``, with the gain kept as a scaled product: every check
    /// but the range of the gain. `IIRDesign` carries the gain on into the bilinear transform
    /// without rounding it. Control or background context; allocates.
    func scaledTransformation(by transformation: FrequencyTransformation) throws(DSPError) -> (zeros: [Complex], poles: [Complex], gain: ScaledComplex) {
        guard domain == .analog else {
            throw .invalidParameter(stage: .none, parameter: "system", reason: "a frequency transformation acts on an analog prototype, not on a digital system")
        }
        let degree = relativeDegree
        guard degree >= 0 else {
            throw .invalidParameter(stage: .none, parameter: "system", reason: "the prototype has \(zeros.count) zeros and only \(poles.count) poles: it is improper")
        }
        try LTIAnalysis.requireFinite(zeros, "zeros")
        try LTIAnalysis.requireFinite(poles, "poles")
        try LTIAnalysis.requireFinite(gain: gain)
        let scaledGain = ScaledComplex(gain)
        let result: (zeros: [Complex], poles: [Complex], gain: ScaledComplex)
        switch transformation {
        case .lowPass(let cutoff):
            try Self.requirePositive(cutoff, "cutoff")
            result = (zeros.map { $0 * cutoff }, poles.map { $0 * cutoff }, scaledGain.times(.power(cutoff, degree)))

        case .highPass(let cutoff):
            try Self.requirePositive(cutoff, "cutoff")
            try requireNoRootAtTheOrigin()
            result = (zeros.map { cutoff / $0 } + [Complex](repeating: .zero, count: degree),
                      poles.map { cutoff / $0 },
                      scaledGain.times(ScaledComplex.ratio(of: zeros.map { -$0 }, to: poles.map { -$0 }).real))

        case .bandPass(let center, let bandwidth):
            try Self.requirePositive(center, "center")
            try Self.requirePositive(bandwidth, "bandwidth")
            try Self.requireNormalSquare(center)
            let half = bandwidth / 2
            result = (Self.split(zeros.map { $0 * half }, around: center) + [Complex](repeating: .zero, count: degree),
                      Self.split(poles.map { $0 * half }, around: center),
                      scaledGain.times(.power(bandwidth, degree)))

        case .bandStop(let center, let bandwidth):
            try Self.requirePositive(center, "center")
            try Self.requirePositive(bandwidth, "bandwidth")
            try Self.requireNormalSquare(center)
            try requireNoRootAtTheOrigin()
            let half = bandwidth / 2
            result = (Self.split(zeros.map { half / $0 }, around: center)
                        + [Complex](repeating: Complex(0, center), count: degree)
                        + [Complex](repeating: Complex(0, -center), count: degree),
                      Self.split(poles.map { half / $0 }, around: center),
                      scaledGain.times(ScaledComplex.ratio(of: zeros.map { -$0 }, to: poles.map { -$0 }).real))
        }
        guard result.zeros.allSatisfy(\.isFinite), result.poles.allSatisfy(\.isFinite) else {
            throw .invalidParameter(stage: .none, parameter: "transformation", reason: "a zero or a pole of the result, or a step of its computation, lies beyond the range of a double")
        }
        return result
    }

    private static func requirePositive(_ value: Double, _ parameter: String) throws(DSPError) {
        guard value.isFinite, value > 0 else {
            throw .invalidParameter(stage: .none, parameter: parameter, reason: "an angular frequency must be positive and finite, not \(value)")
        }
    }

    /// The band transformations form `center²` (in `split(_:around:)`): outside about
    /// 1.5·10⁻¹⁵⁴ … 1.3·10¹⁵⁴ rad/s it under- or overflows, and the smaller images would come
    /// back as 0 or ∞.
    private static func requireNormalSquare(_ center: Double) throws(DSPError) {
        guard (center * center).isNormal else {
            throw .invalidParameter(
                stage: .none, parameter: "center",
                reason: "the band transformations need center², which leaves the range of a double for a centre of \(center) rad/s: a centre lies between about 1.5·10⁻¹⁵⁴ and 1.3·10¹⁵⁴ rad/s")
        }
    }

    /// A high-pass and a band-stop divide by each root: one at the origin has no image.
    private func requireNoRootAtTheOrigin() throws(DSPError) {
        guard !zeros.contains(.zero), !poles.contains(.zero) else {
            throw .invalidParameter(stage: .none, parameter: "transformation", reason: "a zero or a pole at the origin is sent to infinity by this transformation")
        }
    }

    /// Each root `r` becomes `r ± √(r² − center²)`: first all the larger members, then all
    /// the smaller ones. The two multiply to `center²`, so the smaller is the quotient,
    /// which avoids the cancellation of the direct form.
    private static func split(_ roots: [Complex], around center: Double) -> [Complex] {
        let centerSquared = center * center
        var larger: [Complex] = []
        var smaller: [Complex] = []
        larger.reserveCapacity(roots.count)
        smaller.reserveCapacity(roots.count)
        for root in roots {
            let radical = Complex.sqrt(root * root - centerSquared)
            let plus = root + radical
            let minus = root - radical
            let first = plus.squaredMagnitude >= minus.squaredMagnitude ? plus : minus
            larger.append(first)
            smaller.append(centerSquared / first)
        }
        return larger + smaller
    }
}

extension TransferFunction {
    /// The transformation applied to the coefficient form *by conversion*: the roots are
    /// found, transformed in zero-pole-gain form and multiplied out again (Appendix A). The
    /// result is as accurate as its root finding; transform the `ZeroPoleGain` when there is
    /// one. Control or background context; allocates.
    public func transformed(by transformation: FrequencyTransformation) throws(DSPError) -> TransferFunction {
        try zeroPoleGain().transformed(by: transformation).transferFunction()
    }
}
