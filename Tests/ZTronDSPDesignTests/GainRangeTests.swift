import Foundation
import Testing
import ZTronDSPCore
@testable import ZTronDSPDesign
import ZTronDSPTesting

/// Fix cycle 1 of M4a, D2: a gain is formed once, with its exponent kept apart, and rounded once
/// (A-2, A-3, A-NB4, N-4). The references are `log₁₀|k|` computed here as sums of logarithms over
/// the package's prototypes, so a gain far outside the range of a double is still measured.
@Suite("Gains formed once, with their exponent kept apart (WP-412, 413, 414, 418a, 418b)")
struct GainRangeTests {
    private static let orders = [64, 128, 256, 395, 405, 512]
    private static let rates = [44_100.0, 48_000, 96_000]
    private static let chebyshevLevel = pow(10, -1.0 / 20)

    private static let families: [(name: String, family: any FilterFamily)] = [
        ("Butterworth", ButterworthFamily()), ("Chebyshev I 1 dB", Chebyshev1Family(ripple: .decibels(1))),
    ]

    /// The level a design of `family` keeps in its pass band: 1, or 10^(−1/20) for an even
    /// Chebyshev order.
    private static func passBandLevel(_ name: String, order: Int) -> Double {
        name == "Butterworth" || order % 2 == 1 ? 1 : chebyshevLevel
    }

    /// `ω = 4·tan(π·f/fs)`: the edge on the analog axis of the internal sample rate of 2.
    private static func warped(_ hertz: Double, _ sampleRate: Double) -> Double {
        4 * tan(Double.pi * hertz / sampleRate)
    }

    /// `log₁₀|k|` of the digital low-pass at `ω`: the prototype's roots `ω·r`, then the bilinear
    /// transform at fs = 2.
    private static func lowPassReference(_ prototype: ZeroPoleGain, omega: Double) -> Double {
        var sum = log10(abs(prototype.gain)) + Double(prototype.poles.count - prototype.zeros.count) * log10(omega)
        for zero in prototype.zeros { sum += log10((Complex(4) - omega * zero).magnitude) }
        for pole in prototype.poles { sum -= log10((Complex(4) - omega * pole).magnitude) }
        return sum
    }

    /// `log₁₀|k|` of the digital high-pass at `ω`: the roots `ω/r` and `np − nz` zeros at the
    /// origin, then the bilinear transform at fs = 2.
    private static func highPassReference(_ prototype: ZeroPoleGain, omega: Double) -> Double {
        var sum = log10(abs(prototype.gain)) + Double(prototype.poles.count - prototype.zeros.count) * log10(4.0)
        for zero in prototype.zeros { sum += log10(zero.magnitude) + log10((Complex(4) - omega / zero).magnitude) }
        for pole in prototype.poles { sum -= log10(pole.magnitude) + log10((Complex(4) - omega / pole).magnitude) }
        return sum
    }

    private enum Outcome: Equatable {
        case normal
        case subnormal
        case refused
    }

    /// The design against its reference `log₁₀|k|`.
    ///
    /// - A normal reference: the gain within 10⁻¹⁰ relative, and `level(design)` within 10⁻⁹ of
    ///   `expectedLevel`.
    /// - A subnormal reference: within 10⁻¹⁰ relative plus one least subnormal.
    /// - Below the least subnormal: refused with `order`, the reason naming the size.
    @discardableResult
    private static func expectGain(
        _ make: () throws -> IIRDesign, reference: Double, level: (IIRDesign) throws -> Double, expectedLevel: Double,
        _ label: String, measure: String, sourceLocation: SourceLocation = #_sourceLocation
    ) -> Outcome {
        let outcome: Outcome = reference < log10(Double.leastNonzeroMagnitude) ? .refused
            : reference < log10(Double.leastNormalMagnitude) ? .subnormal : .normal
        let design: IIRDesign
        do {
            design = try make()
        } catch let error as DSPError {
            guard outcome == .refused else {
                Issue.record("\(label): refused (\(error)) where the reference 10^\(reference) is \(outcome)", sourceLocation: sourceLocation)
                return outcome
            }
            guard case .invalidParameter(_, let parameter, let reason) = error else {
                Issue.record("\(label): \(error) is not an invalid parameter", sourceLocation: sourceLocation)
                return outcome
            }
            #expect(parameter == "order", "\(label)", sourceLocation: sourceLocation)
            #expect(reason.contains("10^\(Int(reference.rounded()))"), "\(label): \(reason)", sourceLocation: sourceLocation)
            #expect(reason.contains("below the smallest positive double"), "\(label): \(reason)", sourceLocation: sourceLocation)
            return outcome
        } catch {
            Issue.record("\(label): \(error)", sourceLocation: sourceLocation)
            return outcome
        }
        guard outcome != .refused else {
            Issue.record("\(label): designed with gain \(design.zeroPoleGain.gain) where the reference 10^\(reference) lies below the least subnormal", sourceLocation: sourceLocation)
            return outcome
        }
        let gain = abs(design.zeroPoleGain.gain)
        let exact = pow(10, reference)
        let deviation = abs(gain - exact)
        if outcome == .normal {
            let relative = deviation / exact
            #expect(relative <= 1e-10, "\(label): gain \(gain), reference 10^\(reference)", sourceLocation: sourceLocation)
            Measurements.shared.record(measure, relative, bound: 1e-10)
            do {
                let measured = try level(design)
                #expect(abs(measured - expectedLevel) <= 1e-9, "\(label): level \(measured), expected \(expectedLevel)", sourceLocation: sourceLocation)
                Measurements.shared.record("\(measure) (level)", abs(measured - expectedLevel), bound: 1e-9)
            } catch {
                Issue.record("\(label): the level could not be measured: \(error)", sourceLocation: sourceLocation)
            }
        } else {
            #expect(!gain.isNormal && gain > 0, "\(label): gain \(gain) is not subnormal", sourceLocation: sourceLocation)
            #expect(deviation <= 1e-10 * exact + Double.leastNonzeroMagnitude, "\(label): gain \(gain), reference 10^\(reference)", sourceLocation: sourceLocation)
        }
        return outcome
    }

    private struct Key: Hashable, CustomStringConvertible {
        let family: String
        let order: Int
        let sampleRate: Double
        var description: String { "\(family) \(order) at \(sampleRate) Hz" }
    }

    // MARK: The exponent kept apart

    @Test func aScaledProductKeepsItsExponentApart() throws {
        let ten = ScaledComplex(1e300).times(Complex(1e300)).dividedBy(Complex(1e300)).dividedBy(Complex(1e299))
        guard case .value(let tenValue) = ten.rounded else {
            Issue.record("10³⁰⁰ · 10³⁰⁰ / 10⁵⁹⁹ is \(ten.rounded)")
            return
        }
        expectClose(tenValue.real, 10, .relative(1e-14), "10³⁰⁰ · 10³⁰⁰ / 10⁵⁹⁹")
        #expect(tenValue.imaginary == 0)
        let one = ScaledComplex(1e-300).times(Complex(1e-300)).times(.power(10, 600))
        guard case .value(let oneValue) = one.rounded else {
            Issue.record("10⁻³⁰⁰ · 10⁻³⁰⁰ · 10⁶⁰⁰ is \(one.rounded)")
            return
        }
        expectClose(oneValue.real, 1, .relative(1e-14), "10⁻³⁰⁰ · 10⁻³⁰⁰ · 10⁶⁰⁰")
        // Zero stays exactly zero, with exponent 0.
        let zero = ScaledComplex(1e300).times(Complex(1e300)).times(.zero)
        #expect(zero.significand == .zero)
        #expect(zero.exponent == 0)
        #expect(zero.rounded == .value(.zero))
        #expect(ScaledComplex(0).times(.power(10, 600)).rounded == .value(.zero))
        // A zero divisor gives a value that is not finite, which rounding keeps.
        let pole = ScaledComplex(2).times(.power(2, 1_500)).dividedBy(.zero)
        #expect(!pole.significand.isFinite)
        if case .value(let value) = pole.rounded { #expect(!value.isFinite) } else { Issue.record("a pole rounds to \(pole.rounded)") }
        // Beyond and below the range, with the size.
        #expect(ScaledComplex.power(2, 2_000).rounded == .aboveRange(602))
        #expect(ScaledComplex.power(0.5, 2_000).rounded == .belowRange(-602))
        // A power too large for one `pow` is taken in chunks.
        let chunked = ScaledComplex.power(1.5, 2_000)
        expectClose(chunked.decimalExponent, 2_000 * log10(1.5), .relative(1e-13), "1.5²⁰⁰⁰")
        #expect(chunked.rounded == .aboveRange(352))
        // A subnormal base: 2⁻¹⁰⁷⁴ squared is 2⁻²¹⁴⁸.
        let tiny = ScaledComplex.power(Double.leastNonzeroMagnitude, 2)
        #expect(tiny.significand == .one)
        #expect(tiny.exponent == -2_148)
        // The real part, normalised again; a subnormal result is returned.
        #expect(ScaledComplex(Complex(3, 4)).real.rounded == .value(Complex(3)))
        #expect(ScaledComplex(Complex(0, 4)).real.rounded == .value(.zero))
        guard case .value(let subnormal) = ScaledComplex(1e-300).times(Complex(1e-20)).rounded else {
            Issue.record("10⁻³²⁰ is not returned")
            return
        }
        #expect(abs(subnormal.real - 1e-320) <= Double.leastNonzeroMagnitude)
        #expect(!subnormal.real.isNormal)
    }

    @Test func aValueNoDoubleHoldsIsRefusedWithWhatItIs() throws {
        let above = thrownError { _ = try ScaledComplex.power(10, 400).roundedOrRefused("the thing", parameter: "p") }
        #expect(above == .invalidParameter(stage: .none, parameter: "p", reason: "the thing, about 10^400, lies beyond the range of a double"))
        let below = thrownError { _ = try ScaledComplex.power(0.1, 400).roundedOrRefused("the thing", parameter: "p", consequence: "so") }
        #expect(below == .invalidParameter(stage: .none, parameter: "p", reason: "the thing, about 10^-400, lies below the smallest positive double: so"))
        let pole = thrownError { _ = try ScaledComplex.one.dividedBy(.zero).roundedOrRefused("the thing", parameter: "p") }
        #expect(pole == .invalidParameter(stage: .none, parameter: "p", reason: "the thing is not a finite number"))
        #expect(try ScaledComplex(Complex(0.5, -2)).roundedOrRefused("the thing", parameter: "p") == Complex(0.5, -2))
    }

    // MARK: Digital designs to order 512

    @Test func aDigitalLowPassKeepsItsGainToOrder512() throws {
        var outcomes: [Key: Outcome] = [:]
        for (name, family) in Self.families {
            for order in Self.orders {
                let prototype = try family.prototype(order: order)
                for rate in Self.rates {
                    let reference = Self.lowPassReference(prototype, omega: Self.warped(10_000, rate))
                    let key = Key(family: name, order: order, sampleRate: rate)
                    outcomes[key] = Self.expectGain(
                        { try design(family, .lowPass(cutoff: 10_000), order: order, domain: .digital(sampleRate: rate)) },
                        reference: reference, level: { try $0.zeroPoleGain.magnitudeResponse(at: [0])[0] },
                        expectedLevel: Self.passBandLevel(name, order: order), "low-pass, \(key)",
                        measure: "D2 digital low-pass 10 kHz, orders 64…512, gain relative to its reference")
                }
            }
        }
        #expect(Set(outcomes.filter { $0.value == .refused }.keys) == [Key(family: "Chebyshev I 1 dB", order: 512, sampleRate: 96_000)])
        #expect(Set(outcomes.filter { $0.value == .subnormal }.keys)
                == [Key(family: "Chebyshev I 1 dB", order: 395, sampleRate: 96_000), Key(family: "Chebyshev I 1 dB", order: 405, sampleRate: 96_000)])
    }

    @Test func aDigitalHighPassKeepsItsGainToOrder512() throws {
        var refused: Set<Key> = []
        let cases = Self.rates.map { (hertz: 15_000.0, sampleRate: $0) } + [(hertz: 20_000.0, sampleRate: 48_000.0)]
        for (name, family) in Self.families {
            for order in Self.orders {
                let prototype = try family.prototype(order: order)
                for (hertz, rate) in cases {
                    let reference = Self.highPassReference(prototype, omega: Self.warped(hertz, rate))
                    let key = Key(family: name, order: order, sampleRate: rate)
                    let outcome = Self.expectGain(
                        { try design(family, .highPass(cutoff: hertz), order: order, domain: .digital(sampleRate: rate)) },
                        reference: reference, level: { try $0.zeroPoleGain.magnitudeResponse(at: [Double.pi])[0] },
                        expectedLevel: Self.passBandLevel(name, order: order), "high-pass \(hertz) Hz, \(key)",
                        measure: "D2 digital high-pass 15 and 20 kHz, orders 64…512, gain relative to its reference")
                    if hertz == 15_000 { #expect(outcome == .normal, "high-pass 15 kHz, \(key)") }
                    if outcome == .refused { refused.insert(key) }
                }
            }
        }
        #expect(refused == [Key(family: "Butterworth", order: 512, sampleRate: 48_000),
                            Key(family: "Chebyshev I 1 dB", order: 395, sampleRate: 48_000),
                            Key(family: "Chebyshev I 1 dB", order: 405, sampleRate: 48_000),
                            Key(family: "Chebyshev I 1 dB", order: 512, sampleRate: 48_000)])
        // The size is named: "10^-330" for the Butterworth of order 512.
        let error = thrownError { _ = try IIRDesign(.butterworth, .highPass(cutoff: 20_000), order: 512, domain: .digital(sampleRate: 48_000)) }
        guard case .invalidParameter(_, let parameter, let reason) = error else {
            Issue.record("the Butterworth high-pass of order 512 at 20 kHz: \(String(describing: error))")
            return
        }
        #expect(parameter == "order")
        #expect(reason.contains("10^-330"), "\(reason)")
    }

    @Test func aDigitalDesignIsNotRefusedForAnAnalogGainItNeverReturns() throws {
        // Low-passes at 48 kHz whose analog gain lies beyond the range of a double, and one whose
        // running ratio underflowed although its analog gain is in range.
        let cases: [(name: String, family: any FilterFamily, fraction: Double, order: Int)] = [
            ("Butterworth", ButterworthFamily(), 0.3, 512), ("Butterworth", ButterworthFamily(), 0.45, 256),
            ("Butterworth", ButterworthFamily(), 0.45, 512),
            ("Chebyshev I 1 dB", Chebyshev1Family(ripple: .decibels(1)), 0.45, 395),
            ("Chebyshev I 1 dB", Chebyshev1Family(ripple: .decibels(1)), 0.45, 512),
            ("Butterworth", ButterworthFamily(), 0.3, 390),
        ]
        for (name, family, fraction, order) in cases {
            let prototype = try family.prototype(order: order)
            let hertz = fraction * 48_000
            let omega = Self.warped(hertz, 48_000)
            let analogGain = log10(abs(prototype.gain)) + Double(prototype.poles.count - prototype.zeros.count) * log10(omega)
            #expect((analogGain > log10(Double.greatestFiniteMagnitude)) == (order != 390),
                    "\(name) \(order) at \(fraction)·fs: analog gain 10^\(analogGain)")
            let outcome = Self.expectGain(
                { try design(family, .lowPass(cutoff: hertz), order: order, domain: .digital(sampleRate: 48_000)) },
                reference: Self.lowPassReference(prototype, omega: omega), level: { try $0.zeroPoleGain.magnitudeResponse(at: [0])[0] },
                expectedLevel: Self.passBandLevel(name, order: order), "\(name) low-pass of order \(order) at \(fraction)·fs",
                measure: "D2 digital low-pass whose analog gain no double holds, gain relative to its reference")
            #expect(outcome == .normal)
        }
    }

    // MARK: Refusals

    private static func expectRefusal(
        _ body: () throws -> Void, _ parameter: String, _ size: String, _ words: String,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        let error = thrownError(body)
        guard case .invalidParameter(_, let named, let reason) = error else {
            Issue.record("expected a refusal naming \(parameter), got \(String(describing: error))", sourceLocation: sourceLocation)
            return
        }
        #expect(named == parameter, "\(reason)", sourceLocation: sourceLocation)
        #expect(reason.contains(size), "\(reason)", sourceLocation: sourceLocation)
        #expect(reason.contains(words), "\(reason)", sourceLocation: sourceLocation)
    }

    @Test func aGainThatNoDoubleHoldsIsRefusedWithItsSize() throws {
        let prototype = try AnalogPrototype.butterworth(order: 128)
        // The five calls of A-3, each a filter of gain 0 before.
        Self.expectRefusal({ _ = try prototype.transformed(by: .lowPass(cutoff: 0.001)) },
                           "transformation", "10^-384", "below the smallest positive double")
        Self.expectRefusal({ _ = try prototype.transformed(by: .bandPass(center: 1_000, bandwidth: 0.001)) },
                           "transformation", "10^-384", "below the smallest positive double")
        Self.expectRefusal({ _ = try AnalogPrototype.butterworth(order: 512).transformed(by: .lowPass(cutoff: 0.4)).bilinear(sampleRate: 2) },
                           "system", "10^-526", "below the smallest positive double")
        Self.expectRefusal({ _ = try IIRDesign(.butterworth, .lowPass(cutoff: 100), order: 256, domain: .digital(sampleRate: 48_000)) },
                           "order", "10^-560", "below the smallest positive double: no filter of order 256 with these edges")
        Self.expectRefusal({ _ = try IIRDesign(.butterworth, .lowPass(cutoff: 0.001), order: 128, domain: .analog) },
                           "order", "10^-384", "below the smallest positive double: no filter of order 128 with these edges")
        // The control: a gain above the range.
        Self.expectRefusal({ _ = try prototype.transformed(by: .lowPass(cutoff: 1_000)) },
                           "transformation", "10^384", "beyond the range of a double")
    }

    @Test func aSubnormalGainIsReturned() throws {
        let family = Chebyshev1Family(ripple: .decibels(1))
        let reference = Self.lowPassReference(try family.prototype(order: 128), omega: Self.warped(100, 48_000))
        expectClose(reference, -317.503, .absolute(5e-4), "the reference")
        let gain = try IIRDesign(family, .lowPass(cutoff: 100), order: 128, domain: .digital(sampleRate: 48_000)).zeroPoleGain.gain
        #expect(gain > 0)
        #expect(!gain.isNormal)
        let exact = pow(10, reference)
        #expect(abs(gain - exact) <= 1e-10 * exact + Double.leastNonzeroMagnitude, "gain \(gain), reference \(exact)")
    }

    @Test func eachRefusalOfATransformationSaysWhatFailed() throws {
        func refusal(_ body: () throws -> Void) -> String {
            guard case .invalidParameter(_, let parameter, let reason) = thrownError(body) else { return "no refusal" }
            return "\(parameter): \(reason)"
        }
        let nanPole = ZeroPoleGain(zeros: [], poles: [Complex(.nan)], gain: 1, domain: .analog)
        let infiniteGain = ZeroPoleGain(zeros: [], poles: [Complex(-1)], gain: .infinity, domain: .analog)
        let integrator = ZeroPoleGain(zeros: [], poles: [.zero], gain: 1, domain: .analog)
        let pole = ZeroPoleGain(zeros: [], poles: [Complex(-10)], gain: 1, domain: .analog)
        let prototype = try AnalogPrototype.butterworth(order: 128)
        let unlucky = ZeroPoleGain(zeros: [], poles: [Complex(2)], gain: 1, domain: .analog)
        let besideTwice = ZeroPoleGain(zeros: [], poles: [Complex(2, 1e-320)], gain: 1, domain: .analog)
        let reasons: [(kind: String, reason: String)] = [
            ("a NaN pole, transformed", refusal { _ = try nanPole.transformed(by: .lowPass(cutoff: 1)) }),
            ("a NaN pole, bilinear", refusal { _ = try nanPole.bilinear(sampleRate: 1) }),
            ("an infinite gain, transformed", refusal { _ = try infiniteGain.transformed(by: .lowPass(cutoff: 1)) }),
            ("an infinite gain, bilinear", refusal { _ = try infiniteGain.bilinear(sampleRate: 1) }),
            ("the integrator's high-pass", refusal { _ = try integrator.transformed(by: .highPass(cutoff: 1)) }),
            ("the integrator's band-stop", refusal { _ = try integrator.transformed(by: .bandStop(center: 1, bandwidth: 1)) }),
            ("a root sent beyond the range", refusal { _ = try pole.transformed(by: .lowPass(cutoff: 1e308)) }),
            ("the gain overflow", refusal { _ = try prototype.transformed(by: .lowPass(cutoff: 1_000)) }),
            ("unlucky", refusal { _ = try unlucky.bilinear(sampleRate: 1) }),
            ("a mapped root beyond the range", refusal { _ = try besideTwice.bilinear(sampleRate: 1) }),
            ("the largest sample rate", refusal { _ = try pole.bilinear(sampleRate: .greatestFiniteMagnitude) }),
        ]
        let expected = [
            "poles: every value must be finite",
            "poles: every value must be finite",
            "gain: the gain must be finite, not inf",
            "gain: the gain must be finite, not inf",
            "transformation: a zero or a pole at the origin is sent to infinity by this transformation",
            "transformation: a zero or a pole at the origin is sent to infinity by this transformation",
            "transformation: a zero or a pole of the result, or a step of its computation, lies beyond the range of a double",
            "transformation: the gain of the result, about 10^384, lies beyond the range of a double",
            "system: a root at s = 2·fs has no image under the bilinear transform",
            "system: a zero or a pole of the result lies beyond the range of a double",
            "sampleRate: 2·fs overflows for a sample rate of 1.7976931348623157e+308: a sample rate is at most half the largest double",
        ]
        for (index, entry) in reasons.enumerated() {
            #expect(entry.reason == expected[index], "\(entry.kind)")
        }
        // One message per failure: the same failure through either function reads the same, and
        // no two of the eight failures share a message.
        #expect(Set(reasons.map { $0.reason }).count == 8)
    }

    // MARK: Bit identity in range

    /// A value of the old computation, and whether every partial value of it so far was zero or a
    /// normal double.
    private struct Plain {
        var value: Complex
        var inRange: Bool

        init(value: Complex) {
            self.value = value
            inRange = (value.real == 0 || value.real.isNormal) && (value.imaginary == 0 || value.imaginary.isNormal)
        }

        private mutating func check(_ parts: Double...) {
            for part in parts where !(part == 0 || part.isNormal) { inRange = false }
        }

        mutating func times(_ factor: Complex) {
            let a = value
            check(factor.real, factor.imaginary, a.real * factor.real, a.imaginary * factor.imaginary,
                  a.real * factor.imaginary, a.imaginary * factor.real)
            value = a * factor
            check(value.real, value.imaginary)
        }

        mutating func dividedBy(_ factor: Complex) {
            let a = value
            check(factor.real, factor.imaginary)
            if abs(factor.real) >= abs(factor.imaginary) {
                let ratio = factor.imaginary / factor.real
                check(ratio, factor.imaginary * ratio, factor.real + factor.imaginary * ratio,
                      a.imaginary * ratio, a.real + a.imaginary * ratio, a.real * ratio, a.imaginary - a.real * ratio)
            } else {
                let ratio = factor.real / factor.imaginary
                check(ratio, factor.real * ratio, factor.real * ratio + factor.imaginary,
                      a.real * ratio, a.real * ratio + a.imaginary, a.imaginary * ratio, a.imaginary * ratio - a.real)
            }
            value = a / factor
            check(value.real, value.imaginary)
        }

        mutating func scaled(by factor: Double) {
            value = Complex(value.real * factor)
            check(factor, value.real)
        }
    }

    /// `Re[Π(−nᵢ) / Π(−dᵢ)]` as `AnalogPrototype.realRatio` forms it, alternating.
    private static func plainRatio(_ numerator: [Complex], _ denominator: [Complex]) -> Plain {
        var ratio = Plain(value: .one)
        for index in 0 ..< max(numerator.count, denominator.count) {
            if index < numerator.count { ratio.times(numerator[index]) }
            if index < denominator.count { ratio.dividedBy(denominator[index]) }
        }
        ratio.value = Complex(ratio.value.real)
        return ratio
    }

    /// The analog gain of the old `transformed(by:)`: `FrequencyTransformation.swift:52, 59, 69, 80`.
    private static func plainTransformationGain(_ prototype: ZeroPoleGain, _ transformation: FrequencyTransformation) -> Plain {
        let degree = Double(prototype.relativeDegree)
        var gain = Plain(value: Complex(prototype.gain))
        switch transformation {
        case .lowPass(let cutoff): gain.scaled(by: pow(cutoff, degree))
        case .bandPass(_, let bandwidth): gain.scaled(by: pow(bandwidth, degree))
        case .highPass, .bandStop:
            let ratio = plainRatio(prototype.zeros.map { -$0 }, prototype.poles.map { -$0 })
            gain.inRange = gain.inRange && ratio.inRange
            gain.scaled(by: ratio.value.real)
        }
        return gain
    }

    /// The transformation `IIRDesign` makes of a response, as it makes it.
    private static func transformation(_ response: FilterResponse, _ domain: IIRDesign.Domain) -> FrequencyTransformation {
        var edges = response.edges
        if case .digital(let sampleRate) = domain {
            edges = edges.map { 4 * tan(Double.pi * (2 * $0 / sampleRate) / 2) }
        }
        switch response {
        case .lowPass: return .lowPass(cutoff: edges[0])
        case .highPass: return .highPass(cutoff: edges[0])
        case .bandPass: return .bandPass(center: (edges[0] * edges[1]).squareRoot(), bandwidth: edges[1] - edges[0])
        case .bandStop: return .bandStop(center: (edges[0] * edges[1]).squareRoot(), bandwidth: edges[1] - edges[0])
        }
    }

    /// The gain of `design` against the old formulas: `nil` where a partial value of the old
    /// computation was not a normal double, else whether the two are equal to the bit.
    private static func sameToTheBit(_ design: IIRDesign, _ family: any FilterFamily) throws -> Bool? {
        let prototype = try family.prototype(order: design.order)
        let transformation = Self.transformation(design.response, design.domain)
        var gain = plainTransformationGain(prototype, transformation)
        if case .digital = design.domain {
            let analog = try prototype.scaledTransformation(by: transformation)
            let ratio = plainRatio(analog.zeros.map { 4 - $0 }, analog.poles.map { 4 - $0 })
            gain.inRange = gain.inRange && ratio.inRange
            gain.scaled(by: ratio.value.real)
        }
        guard gain.inRange else { return nil }
        return design.zeroPoleGain.gain.bitPattern == gain.value.real.bitPattern
    }

    @Test func theGainIsTheSameToTheBitWhereTheRunningProductStaysInRange() throws {
        var compared = 0
        var outOfRange = 0
        for analog in [false, true] {
            for golden in try DesignCase.all(analog: analog) {
                let family = try family(named: golden.familyName, golden.golden)
                switch try Self.sameToTheBit(golden.design, family) {
                case .some(let same):
                    #expect(same, "golden \(golden.golden.name)")
                    compared += 1
                case .none:
                    outOfRange += 1
                }
            }
        }
        let families: [any FilterFamily] = [
            ButterworthFamily(), Chebyshev1Family(ripple: .decibels(1)), Chebyshev2Family(stopband: .decibels(40)),
            EllipticFamily(ripple: .decibels(1), stopband: .decibels(40)), BesselFamily(normalization: .phase),
        ]
        for family in families {
            for order in 1 ... 64 {
                guard (try? family.prototype(order: order)) != nil else { continue }
                for fraction in [0.01, 0.05, 0.1, 0.2, 0.3, 0.4, 0.45] {
                    for response in [FilterResponse.lowPass(cutoff: fraction * 48_000), .highPass(cutoff: fraction * 48_000)] {
                        let built = try design(family, response, order: order, domain: .digital(sampleRate: 48_000))
                        switch try Self.sameToTheBit(built, family) {
                        case .some(let same):
                            #expect(same, "\(family) \(response) order \(order)")
                            compared += 1
                        case .none:
                            outOfRange += 1
                        }
                    }
                }
            }
        }
        #expect(compared > 3_000)
        Measurements.shared.record("D2 gains equal to the bit where the old product stayed in range (cases compared)", Double(compared), bound: Double(compared + outOfRange))
    }

    // MARK: N-4

    @Test func thePrewarpedFrequencyIsFiniteAtTheLargestSampleRate() throws {
        let largest = Double.greatestFiniteMagnitude
        #expect(try DSP.prewarpedAngularFrequency(hertz: 0, sampleRate: largest) == 0)
        expectClose(try DSP.prewarpedAngularFrequency(hertz: 1, sampleRate: largest), 2 * Double.pi, .relative(1e-15), "1 Hz")
        let error = thrownError { _ = try DSP.prewarpedAngularFrequency(hertz: largest / 4, sampleRate: largest) }
        #expect(error?.invalidParameterName == "sampleRate")
        // In range, the value is the old one to the bit.
        for (hertz, rate) in [(1_000.0, 48_000.0), (20_000, 44_100), (0.25, 1), (3, 7)] {
            #expect(try DSP.prewarpedAngularFrequency(hertz: hertz, sampleRate: rate) == 2 * rate * tan(Double.pi * hertz / rate))
        }
    }
}
