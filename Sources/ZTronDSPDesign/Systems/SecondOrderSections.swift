import ZTronDSPCore

/// A linear time-invariant system as a cascade of second-order sections: the only form an
/// IIR system is ever run in (REAL-1).
///
/// A digital section is the five numbers the run-time kernel takes, with `a₀ = 1`:
///
///     H(z) = (b0 + b1·z⁻¹ + b2·z⁻²) / (1 + a1·z⁻¹ + a2·z⁻²)
///     y[n] = b0·x[n] + b1·x[n−1] + b2·x[n−2] − a1·y[n−1] − a2·y[n−2]
///
/// An analog cascade reads the same five numbers as
/// `(b0·s² + b1·s + b2) / (s² + a1·s + a2)`. It can be written down and analysed, but a
/// zero-pole-gain system is converted to sections only when it is digital: an analog system
/// of odd order has a first-order factor, which a section with `a₀ = 1` cannot hold.
///
/// Zeros, poles and gain are read from each section in closed form; no polynomial is
/// expanded and no root finder runs (§6.3.8). A section always has two poles; a zero and a
/// pole at the origin, which the pairing adds to fill a section, cancel when the cascade is
/// read.
///
/// The response of a cascade is that of the coefficients it holds. A design whose edge lies
/// within a few hertz of 0 Hz, or a hundredth of a hertz of the Nyquist frequency, rounds its
/// coefficients coarsely, and its sections follow them: for a Butterworth low-pass of order 8
/// at 48 kHz the level at 0 Hz misses 1 by 4.2·10⁻³, 2.1·10⁻⁵, 8.2·10⁻⁷ and 1.6·10⁻⁹ for
/// edges at 10⁻³, 10⁻², 0.1 and 1 Hz, where the zero-pole form is within 4·10⁻⁹
/// (`iir-design-digital.md`, "Known limit").
///
/// Construction never fails, and the coefficients are kept as they were given. What is read
/// from them is checked: every member that analyses the cascade throws
/// `DSPError.invalidParameter` (`sections`) for a coefficient that is not finite, and a
/// value that no double holds is refused, never returned as NaN or infinity (NUM-1). An
/// immutable value, usable on any thread; its analysis allocates (see `LTISystem`).
public struct SecondOrderSections: LTISystem, Hashable, Sendable {
    /// One second-order section. An immutable value, usable on any thread; it does not
    /// allocate.
    public struct Section: Hashable, Sendable {
        /// The numerator coefficient of `x[n]` (of `s²` for an analog section). Usable on any
        /// thread.
        public let b0: Double
        /// The numerator coefficient of `x[n − 1]` (of `s`). Usable on any thread.
        public let b1: Double
        /// The numerator coefficient of `x[n − 2]` (the constant term). Usable on any thread.
        public let b2: Double
        /// The denominator coefficient of `y[n − 1]` (of `s`), with `a0 = 1`. Usable on any thread.
        public let a1: Double
        /// The denominator coefficient of `y[n − 2]` (the constant term), with `a0 = 1`. Usable
        /// on any thread.
        public let a2: Double

        /// Usable on any thread.
        public init(b0: Double, b1: Double, b2: Double, a1: Double, a2: Double) {
            self.b0 = b0
            self.b1 = b1
            self.b2 = b2
            self.a1 = a1
            self.a2 = a2
        }

        /// The section that passes a signal unchanged. Usable on any thread.
        public static let identity = Section(b0: 1, b1: 0, b2: 0, a1: 0, a2: 0)

        /// `[b0, b1, b2, a1, a2]`. Usable on any thread; allocates.
        public var coefficients: [Double] { [b0, b1, b2, a1, a2] }

        /// The section's zeros, poles and gain in closed form: the roots of
        /// `b0·x² + b1·x + b2` and of `x² + a1·x + a2`, and the first non-zero numerator
        /// coefficient. Roots at the origin are reported as they are; the cascade cancels them.
        func roots() -> (zeros: [Complex], poles: [Complex], gain: Double) {
            let gain = b0 != 0 ? b0 : (b1 != 0 ? b1 : b2)
            return (QuadraticRoots.roots(b0, b1, b2), QuadraticRoots.roots(1, a1, a2), gain)
        }

        /// The section as factors of its response at a point `x` of the frequency axis
        /// (`x = e^{jω}` or `jω`): `g·Π(x − zₖ) / Π(x − pₖ)` with its roots in closed form. In `z`
        /// the numerator `b0·z² + b1·z + b2` is `g·Π(z − zₖ)`, and a shorter numerator carries
        /// the delay, so this is the rational function the kernel runs. A zero and a pole that
        /// both lie exactly at the origin cancel. A section whose zeros are not all finite (a
        /// leading coefficient far below the others) keeps its numerator expanded,
        /// `(b0·x + b1)·x + b2`, a trailing zero coefficient cancelling a pole at the origin.
        func factors() -> Factors {
            let roots = roots()
            var zeros = roots.zeros
            var poles = roots.poles
            guard zeros.allSatisfy(\.isFinite) else {
                var coefficients = [b0, b1, b2]
                while coefficients.count > 1, coefficients.last == 0, let pole = poles.firstIndex(of: .zero) {
                    coefficients.removeLast()
                    poles.remove(at: pole)
                }
                return Factors(numerator: .expanded(coefficients), poles: poles)
            }
            while let zero = zeros.firstIndex(of: .zero), let pole = poles.firstIndex(of: .zero) {
                zeros.remove(at: zero)
                poles.remove(at: pole)
            }
            return Factors(numerator: .roots(gain: roots.gain, zeros: zeros), poles: poles)
        }

        /// A section's response as ``factors()`` gives it.
        struct Factors {
            /// How the numerator is evaluated.
            enum Numerator {
                /// `g·Π(x − zₖ)`.
                case roots(gain: Double, zeros: [Complex])
                /// The coefficients, highest power first, by Horner's rule.
                case expanded([Double])
            }

            let numerator: Numerator
            let poles: [Complex]

            /// `value` times the section's response at `x`, kept as a scaled product.
            func multiplying(_ value: ScaledComplex, at x: Complex) -> ScaledComplex {
                var result: ScaledComplex
                switch numerator {
                case .roots(let gain, let zeros):
                    result = value.times(Complex(gain))
                    for zero in zeros { result = result.times(x - zero) }
                case .expanded(let coefficients):
                    result = value.times(coefficients.reduce(Complex.zero) { $0 * x + $1 })
                }
                for pole in poles { result = result.dividedBy(x - pole) }
                return result
            }
        }

        /// For each pole, in the order of ``roots()``, its radius and its real part. A complex
        /// pair has the radius `√a2` and the real part `−a1/2` exactly, so a pair that was
        /// written onto the unit circle (`a2 = 1`) is reported there, not a rounding error to
        /// either side of it.
        func poleExtents() -> [(radius: Double, realPart: Double)] {
            let poles = QuadraticRoots.roots(1, a1, a2)
            if poles[0].imaginary != 0 {
                let extent = (radius: a2.squareRoot(), realPart: -a1 / 2)
                return [extent, extent]
            }
            return poles.map { (radius: abs($0.real), realPart: $0.real) }
        }
    }

    /// The sections, in the order the signal passes through them. Usable on any thread.
    public let sections: [Section]
    /// The plane the sections are written in. Usable on any thread.
    public let domain: SystemDomain

    /// A cascade of the given sections. No sections is the identity. Usable on any thread.
    public init(sections: [Section], domain: SystemDomain = .digital) {
        self.sections = sections
        self.domain = domain
    }

    /// The coefficients of all sections in one list, five per section: `b0 b1 b2 a1 a2`, the
    /// layout the run-time kernels take. Usable on any thread; allocates.
    public var coefficients: [Double] {
        var result: [Double] = []
        result.reserveCapacity(sections.count * 5)
        for section in sections {
            result.append(section.b0)
            result.append(section.b1)
            result.append(section.b2)
            result.append(section.a1)
            result.append(section.a2)
        }
        return result
    }

    // MARK: Roots, in closed form per section

    /// Refuses a cascade with a coefficient that is not finite, naming the first such section.
    private func requireFiniteCoefficients() throws(DSPError) {
        for (index, section) in sections.enumerated() where !section.coefficients.allSatisfy(\.isFinite) {
            throw .invalidParameter(stage: .none, parameter: "sections", reason: "every coefficient of a cascade must be finite: section \(index) is \(section.coefficients)")
        }
    }

    /// The roots of the whole cascade, and the product of the sections' gains with its power
    /// of two kept apart (`ScaledProduct.swift`), so that a long cascade's gain does not
    /// underflow on the way. A zero and a pole that both sit exactly at the origin cancel,
    /// wherever in the cascade they are: the pairing of an odd order adds one of each, and
    /// they are not part of the system. `unboundedZeros` is the index of the first section
    /// whose closed-form zeros are not finite: finite coefficients whose leading one is far
    /// below the others.
    private func cascadeRoots() throws(DSPError) -> (
        zeros: [Complex], poles: [Complex], gain: ScaledComplex, extents: [(radius: Double, realPart: Double)], unboundedZeros: Int?
    ) {
        try requireFiniteCoefficients()
        var zeros: [Complex] = []
        var poles: [Complex] = []
        var extents: [(radius: Double, realPart: Double)] = []
        var gain = ScaledComplex.one
        var unboundedZeros: Int?
        for (index, section) in sections.enumerated() {
            let roots = section.roots()
            if unboundedZeros == nil, !roots.zeros.allSatisfy(\.isFinite) { unboundedZeros = index }
            zeros += roots.zeros
            poles += roots.poles
            extents += section.poleExtents()
            gain = gain.times(Complex(roots.gain))
        }
        var cancelled = min(zeros.filter { $0 == .zero }.count, poles.filter { $0 == .zero }.count)
        while cancelled > 0 {
            if let zero = zeros.firstIndex(of: .zero) { zeros.remove(at: zero) }
            if let pole = poles.firstIndex(of: .zero) {
                poles.remove(at: pole)
                extents.remove(at: pole)
            }
            cancelled -= 1
        }
        return (zeros, poles, gain, extents, unboundedZeros)
    }

    /// Refuses the zeros of a cascade one of whose sections has a zero beyond the range of a
    /// double.
    private static func requireBoundedZeros(_ section: Int?) throws(DSPError) {
        if let section {
            throw .invalidParameter(stage: .none, parameter: "sections", reason: "a zero of section \(section) lies beyond the range of a double: its leading coefficient is too small beside the others")
        }
    }

    /// The product of the sections' gains, rounded to a double once.
    private static func rounded(_ gain: ScaledComplex) throws(DSPError) -> Double {
        try gain.roundedOrRefused("the gain of the cascade, the product of the sections' gains", parameter: "sections").real
    }

    /// The zeros of the cascade, read from each section in closed form. Zeros at the origin
    /// that are matched by poles at the origin are not reported. Usable on any thread;
    /// allocates.
    ///
    /// - Throws: `DSPError.invalidParameter` (`sections`) for a coefficient that is not
    ///   finite, and for a zero that lies beyond the range of a double: a section whose
    ///   leading numerator coefficient is too small beside the others.
    public var zeros: [Complex] {
        get throws(DSPError) {
            let roots = try cascadeRoots()
            try Self.requireBoundedZeros(roots.unboundedZeros)
            return roots.zeros
        }
    }

    /// The poles of the cascade, read from each section in closed form. Poles at the origin
    /// that are matched by zeros at the origin are not reported. Usable on any thread;
    /// allocates.
    ///
    /// - Throws: `DSPError.invalidParameter` (`sections`) for a coefficient that is not
    ///   finite. The poles of a section with finite coefficients are finite.
    public var poles: [Complex] {
        get throws(DSPError) { try cascadeRoots().poles }
    }

    /// The product of the sections' gains: of the first non-zero numerator coefficient of
    /// each, formed with its power of two kept apart and rounded once. A subnormal product is
    /// returned, and a section whose numerator is zero makes it 0. Usable on any thread;
    /// allocates.
    ///
    /// - Throws: `DSPError.invalidParameter` (`sections`) for a coefficient that is not
    ///   finite, and for a product that lies beyond the range of a double or, not being zero,
    ///   below the smallest positive double.
    public var gain: Double {
        get throws(DSPError) { try Self.rounded(try cascadeRoots().gain) }
    }

    /// The zero-pole-gain form, read section by section. Usable on any thread; allocates.
    ///
    /// - Throws: what ``zeros`` and ``gain`` throw.
    public func zeroPoleGain() throws(DSPError) -> ZeroPoleGain {
        let roots = try cascadeRoots()
        try Self.requireBoundedZeros(roots.unboundedZeros)
        return ZeroPoleGain(zeros: roots.zeros, poles: roots.poles, gain: try Self.rounded(roots.gain), domain: domain)
    }

    /// Digital: `1 − max|p|`. Analog: `−max Re p`. Read from the coefficients of each section in
    /// closed form: a complex pole pair has the radius `√a2` and the real part `−a1/2` exactly.
    /// A zero beyond the range of a double does not prevent it, so a cascade that runs always
    /// has a margin. Usable on any thread; it may allocate.
    ///
    /// - Throws: `DSPError.invalidParameter` (`sections`) for a coefficient that is not
    ///   finite.
    public var stabilityMargin: Double {
        get throws(DSPError) {
            let extents = try cascadeRoots().extents
            switch domain {
            case .digital:
                return 1 - (extents.map(\.radius).max() ?? 0)
            case .analog:
                guard let rightmost = extents.map(\.realPart).max() else { return .greatestFiniteMagnitude }
                return -rightmost
            }
        }
    }

    // MARK: Analysis

    /// The product of the section responses, each in factored form: `g·Π(x − zₖ) / Π(x − pₖ)`
    /// from the section's roots in closed form (§6.3.8), so that the response beside a pole on
    /// or near the unit circle is not lost to the cancellation of `1 + a1·z⁻¹ + a2·z⁻²`. A
    /// section whose zeros lie beyond the range of a double keeps its numerator expanded. The
    /// product is kept with its power of two apart and rounded once, so a long cascade whose
    /// running product would leave the range of a double is evaluated: a value beyond the
    /// range is reported as at a pole. Control or background context; allocates.
    ///
    /// - Throws: `DSPError.invalidParameter` for a frequency that is not finite, and
    ///   (`sections`) for a coefficient that is not finite.
    public func frequencyResponse(at frequencies: [Double]) throws(DSPError) -> [Complex] {
        try LTIAnalysis.validate(frequencies)
        try requireFiniteCoefficients()
        let factors = sections.map { $0.factors() }
        return frequencies.map { frequency in
            let x = LTIAnalysis.point(frequency, domain)
            var value = ScaledComplex.one
            for section in factors { value = section.multiplying(value, at: x) }
            return LTIAnalysis.reported(value)
        }
    }

    /// The sum of the sections' delays, each in closed form from its coefficients (§6.3.8).
    /// Next to a pole on or near the unit circle the delay is ill-conditioned in any form,
    /// factored or expanded: for a pole pair on the circle whose delay there is −1 sample,
    /// this form gives −118 at 10⁻⁹ rad from the pole and is within 4·10⁻⁵ at 10⁻⁶. Control
    /// or background context; allocates.
    ///
    /// - Throws: what ``frequencyResponse(at:)`` throws.
    public func groupDelay(at frequencies: [Double]) throws(DSPError) -> [Double?] {
        let response = try frequencyResponse(at: frequencies)
        let delays = frequencies.map { frequency -> Double in
            var total = 0.0
            switch domain {
            case .digital:
                // For B(z⁻¹) = Σ bₖ·z⁻ᵏ the delay is Re[Σ k·bₖ·z⁻ᵏ / B].
                let delay = Complex(magnitude: 1, phase: -frequency)
                for section in sections {
                    let numerator = (section.b2 * delay + section.b1) * delay + section.b0
                    let numeratorSlope = (2 * section.b2 * delay + section.b1) * delay
                    let denominator = (section.a2 * delay + section.a1) * delay + 1
                    let denominatorSlope = (2 * section.a2 * delay + section.a1) * delay
                    total += (numeratorSlope / numerator).real - (denominatorSlope / denominator).real
                }
            case .analog:
                // For H = N/D on s = jω the delay is Re[D′/D] − Re[N′/N].
                let s = Complex(0, frequency)
                for section in sections {
                    let numerator = (section.b0 * s + section.b1) * s + section.b2
                    let numeratorSlope = 2 * section.b0 * s + section.b1
                    let denominator = (s + section.a1) * s + section.a2
                    let denominatorSlope = 2 * s + section.a1
                    total += (denominatorSlope / denominator).real - (numeratorSlope / numerator).real
                }
            }
            return total
        }
        return LTIAnalysis.masked(delays, by: response)
    }
}
