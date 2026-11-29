import Foundation
import Testing
import ZTronDSPCore
@testable import ZTronDSPDesign
import ZTronDSPTesting

/// WP-404: zeros and poles paired into second-order sections by the nearest rule, the poles
/// closest to the unit circle last. Acceptance: parity with the reference pairing,
/// `scipy.signal.zpk2sos(pairing='nearest')`, section for section.
@Suite("ZPK → SOS: nearest pairing and ordering (WP-404)")
struct SectionPairingTests {
    /// A golden section is SciPy's row `b0 b1 b2 a0 a1 a2` with `a0 = 1`. Each coefficient is
    /// held to 1e-9 of the largest coefficient of its own section.
    static func compare(_ sections: SecondOrderSections, _ golden: GoldenCase, key: String = "sos", label: String) throws {
        let rows = try golden.real(key)
        try #require(rows.count % 6 == 0)
        let count = rows.count / 6
        guard sections.sections.count == count else {
            Issue.record("\(golden.name): \(sections.sections.count) sections, \(count) expected")
            return
        }
        for index in 0 ..< count {
            let row = Array(rows[index * 6 ..< index * 6 + 6])
            #expect(row[3] == 1, "the reference normalises a0")
            let expected = [row[0], row[1], row[2], row[4], row[5]]
            let actual = sections.sections[index].coefficients
            let peak = expected.map { abs($0) }.max() ?? 0
            for (a, e) in zip(actual, expected) {
                Measurements.shared.record(label, peak > 0 ? abs(a - e) / peak : abs(a - e), bound: 1e-9)
            }
            expectClose(actual, expected, .relativeToMaximum(1e-9), "\(golden.name), section \(index)")
        }
    }

    @Test func thePairingMatchesTheReferenceSectionForSection() throws {
        let file = try Golden.sectionPairing.get()
        #expect(file.cases.count == 27)
        for golden in file.cases {
            let system = ZeroPoleGain(zeros: try golden.complexes("zeros"), poles: try golden.complexes("poles"),
                                      gain: try golden.scalar("gain"), domain: .digital)
            let sections = try system.secondOrderSections()
            #expect(sections.sections.count == (try golden.integer("sections")), "\(golden.name)")
            try Self.compare(sections, golden, label: "WP-404 section coefficients against zpk2sos, relative to the section's largest")
        }
    }

    @Test func theCascadeIsTheSystemItWasMadeFrom() throws {
        let file = try Golden.sectionPairing.get()
        let frequencies = (1 ..< 200).map { Double($0) * .pi / 200 }
        for golden in file.cases {
            let system = ZeroPoleGain(zeros: try golden.complexes("zeros"), poles: try golden.complexes("poles"),
                                      gain: try golden.scalar("gain"), domain: .digital)
            let sections = try system.secondOrderSections()
            // Padding with roots at the origin changes the delay, not the magnitude.
            let fromRoots = try system.magnitudeResponse(at: frequencies)
            let fromSections = try sections.magnitudeResponse(at: frequencies)
            let peak = try #require(fromRoots.max())
            for (a, e) in zip(fromSections, fromRoots) {
                #expect(abs(a - e) <= 1e-10 * peak, "\(golden.name)")
            }
        }
    }

    @Test func thePolesClosestToTheUnitCircleComeLast() throws {
        let file = try Golden.sectionPairing.get()
        for golden in file.cases where try golden.string("family") != "hand-made" {
            let system = ZeroPoleGain(zeros: try golden.complexes("zeros"), poles: try golden.complexes("poles"),
                                      gain: try golden.scalar("gain"), domain: .digital)
            let sections = try system.secondOrderSections()
            // The distance of each section's nearest pole from the unit circle never grows.
            let distances = try sections.sections.map { section in
                try SecondOrderSections(sections: [section]).poles.map { abs(1 - $0.magnitude) }.min() ?? 1
            }
            for (earlier, later) in zip(distances, distances.dropFirst()) {
                #expect(later <= earlier + 1e-15, "\(golden.name): \(distances)")
            }
        }
    }

    @Test func theGainGoesIntoTheFirstSection() throws {
        let system = try IIRDesign(.butterworth, .lowPass(cutoff: 1_000), order: 6, domain: .digital(sampleRate: 48_000)).zeroPoleGain
        let sections = try system.secondOrderSections().sections
        #expect(sections.count == 3)
        #expect(sections[0].b0 == system.gain)
        expectClose([sections[0].b1, sections[0].b2], [2 * system.gain, system.gain], .relative(1e-15))
        for section in sections.dropFirst() {
            expectClose([section.b0, section.b1, section.b2], [1, 2, 1], .relative(1e-15))
        }
    }

    @Test func aSystemWithoutRootsIsOneGainSection() throws {
        let sections = try ZeroPoleGain(zeros: [], poles: [], gain: -2.5, domain: .digital).secondOrderSections()
        #expect(sections.sections == [.init(b0: -2.5, b1: 0, b2: 0, a1: 0, a2: 0)])
    }

    @Test func anOddOrderGetsAFirstOrderSection() throws {
        let system = ZeroPoleGain(zeros: [Complex(-1)], poles: [Complex(0.5)], gain: 0.25, domain: .digital)
        let sections = try system.secondOrderSections().sections
        // (z + 1)·z / ((z − 0.5)·z): the padding roots at the origin leave b2 = a2 = 0.
        #expect(sections == [.init(b0: 0.25, b1: 0.25, b2: 0, a1: -0.5, a2: 0)])
        let back = try SecondOrderSections(sections: sections).zeroPoleGain()
        #expect(back == system, "and they cancel again when the section is read")
    }

    /// The stress test of §7.5 row 3/4 for the pairing: a low cutoff at high order, drawn from
    /// the fixture library. Forming the cascade keeps the poles; expanding the same system
    /// into one polynomial and finding its roots again loses them. That is what the pairing
    /// in zero-pole form is for.
    @Test func stressSectionsKeepThePolesThatAnExpandedPolynomialLoses() throws {
        let fixture = try #require(StressFixture.filtersNearZero.first { $0.name == "hp-20Hz-96k-order8" })
        let design = try IIRDesign(.butterworth, .highPass(cutoff: fixture.cutoff), order: fixture.order,
                                   domain: .digital(sampleRate: fixture.sampleRate))
        let system = design.zeroPoleGain
        let sections = try system.secondOrderSections()

        // Read back from the sections, in closed form: the poles are those of the design.
        let fromSections = try #require(expectRootsClose(sections.poles, system.poles, relative: 1e-9, "poles read from the sections",
                                                         measure: "WP-404 stress hp-20Hz-96k-order8: poles read back from sections, relative"))
        #expect(fromSections < 1e-12)

        // The hazard: the same poles through an expanded denominator.
        let expanded = try system.transferFunction().poles
        let fromPolynomial = RootMatching.bottleneck(expanded, system.poles)
        Measurements.shared.record("WP-404 stress hp-20Hz-96k-order8: poles through the expanded polynomial, relative (hazard)", fromPolynomial, bound: 1e-9)
        #expect(fromPolynomial > 1e-6, "an expanded order-8 denominator at 20 Hz / 96 kHz cannot return its poles: off by \(fromPolynomial)")

        // And the cascade is stable where it matters, with the margin of the design.
        #expect(try sections.isStable)
        expectClose(try sections.stabilityMargin, try system.stabilityMargin, .relative(1e-9))
    }

    /// Ordering: with the sections in the order the pairing gives, no partial cascade has a
    /// gain above the filter's own peak; with the order reversed the sharpest resonance comes
    /// first and overshoots.
    @Test func stressTheOrderingKeepsPartialCascadesBelowThePeak() throws {
        let fixture = try #require(StressFixture.filtersNearZero.first { $0.name == "hp-90Hz-48k-order8" })
        let design = try IIRDesign(.butterworth, .highPass(cutoff: fixture.cutoff), order: fixture.order,
                                   domain: .digital(sampleRate: fixture.sampleRate))
        let sections = try design.secondOrderSections.sections
        // Normalise each section's gain so that the comparison is about resonances only.
        let frequencies = (1 ... 2_000).map { fixture.normalizedAngle * 4 * Double($0) / 2_000 }
        func worstPartialPeak(_ order: [SecondOrderSections.Section]) throws -> Double {
            var worst = 0.0
            for count in 1 ... order.count {
                let partial = order.prefix(count).map { SecondOrderSections.Section(b0: 1, b1: $0.b1 / $0.b0, b2: $0.b2 / $0.b0, a1: $0.a1, a2: $0.a2) }
                let cascade = SecondOrderSections(sections: Array(partial))
                // A high-pass section with b = [1, −2, 1] has gain 4/(1 − a1 + a2) at Nyquist.
                let nyquist = try cascade.magnitudeResponse(at: [.pi])[0]
                let peak = try #require(try cascade.magnitudeResponse(at: frequencies).max())
                worst = max(worst, peak / nyquist)
            }
            return worst
        }
        let asPaired = try worstPartialPeak(sections)
        let reversed = try worstPartialPeak(sections.reversed())
        Measurements.shared.record("WP-404 stress hp-90Hz-48k-order8: worst partial-cascade peak, as ordered", asPaired, bound: 1.01)
        Measurements.shared.record("WP-404 stress hp-90Hz-48k-order8: worst partial-cascade peak, order reversed (hazard)", reversed, bound: 1.01)
        #expect(asPaired <= 1.01, "a partial cascade overshoots by \(asPaired)")
        #expect(reversed > 2, "with the sharpest section first the overshoot is \(reversed)")
    }

    // MARK: Edge cases, and coefficients beyond the range of a double (fix cycle 1 of M4a, D5)

    /// The system as the pairing pads it, roots at the origin until there are as many zeros as
    /// poles and an even number of each, with the zeros and poles at the origin then cancelled
    /// as reading the sections cancels them.
    static func padded(_ system: ZeroPoleGain) -> ZeroPoleGain {
        var count = max(system.zeros.count, system.poles.count)
        if count % 2 == 1 { count += 1 }
        var zeros = system.zeros + [Complex](repeating: .zero, count: count - system.zeros.count)
        var poles = system.poles + [Complex](repeating: .zero, count: count - system.poles.count)
        while let zero = zeros.firstIndex(of: .zero), let pole = poles.firstIndex(of: .zero) {
            zeros.remove(at: zero)
            poles.remove(at: pole)
        }
        return ZeroPoleGain(zeros: zeros, poles: poles, gain: system.gain, domain: system.domain)
    }

    /// The round trip: the sections read back as the padded system, every root and the gain
    /// within `tolerance` relative, and their response is the padded system's at 16
    /// frequencies within `responseTolerance` of its peak. Returns the two worst deviations.
    @discardableResult
    static func expectRoundTrip(
        _ system: ZeroPoleGain, roots tolerance: Double, response responseTolerance: Double, _ name: String,
        sourceLocation: SourceLocation = #_sourceLocation
    ) throws -> (roots: Double, response: Double) {
        let sections = try system.secondOrderSections()
        let back = try sections.zeroPoleGain()
        let expected = padded(system)
        let zeros = expectRootsClose(back.zeros, expected.zeros, relative: tolerance, "\(name): zeros", sourceLocation: sourceLocation)
        let poles = expectRootsClose(back.poles, expected.poles, relative: tolerance, "\(name): poles", sourceLocation: sourceLocation)
        expectClose(back.gain, expected.gain, .relative(tolerance), "\(name): gain", sourceLocation: sourceLocation)
        let frequencies = (0 ..< 16).map { Double($0) * .pi / 15 }
        let response = expectResponseClose(try sections.frequencyResponse(at: frequencies), try expected.frequencyResponse(at: frequencies),
                                           relativeToPeak: responseTolerance, "\(name): response", sourceLocation: sourceLocation)
        return (max(zeros ?? .infinity, poles ?? .infinity), response ?? .infinity)
    }

    @Test func theEdgeCasesOfThePairing() throws {
        func pair(_ real: Double, _ imaginary: Double) -> [Complex] { [Complex(real, imaginary), Complex(real, -imaginary)] }
        // No zeros and no poles: one section of the gain.
        let gainOnly = try ZeroPoleGain(zeros: [], poles: [], gain: 1.5, domain: .digital).secondOrderSections()
        #expect(gainOnly.sections == [.init(b0: 1.5, b1: 0, b2: 0, a1: 0, a2: 0)])
        // The round trip. A repeated real pole is 0.5, whose section 1 − z⁻¹ + 0.25·z⁻² is exact:
        // a double root is read back from rounded coefficients only to √ε.
        let cases: [(String, ZeroPoleGain)] = [
            ("zeros only", ZeroPoleGain(zeros: [Complex(0.5), Complex(-0.3)] + pair(0.2, 0.9), poles: [], gain: 1.5, domain: .digital)),
            ("poles only", ZeroPoleGain(zeros: [], poles: pair(0.5, 0.3) + [Complex(-0.6)], gain: 0.8, domain: .digital)),
            ("an odd order, three poles and two zeros",
             ZeroPoleGain(zeros: pair(0.1, 0.8), poles: [Complex(0.5)] + pair(0.2, 0.6), gain: 2, domain: .digital)),
            ("a repeated pole", ZeroPoleGain(zeros: [Complex(-1), Complex(-1), Complex(1), Complex(1)],
                                             poles: [Complex(0.5), Complex(0.5)] + pair(0.4, 0.4) + pair(0.4, 0.4), gain: 0.1, domain: .digital)),
            ("real roots only, an odd count", ZeroPoleGain(zeros: [Complex(-0.8), Complex(0.6), Complex(0.1)],
                                                            poles: [Complex(0.9), Complex(-0.5), Complex(0.3)], gain: 0.7, domain: .digital)),
            ("real roots only, an even count", ZeroPoleGain(zeros: [Complex(-0.8), Complex(0.6), Complex(0.1), Complex(-0.2)],
                                                             poles: [Complex(0.9), Complex(-0.5), Complex(0.3), Complex(-0.1)], gain: 0.7, domain: .digital)),
            ("more poles than zeros", ZeroPoleGain(zeros: [Complex(-1)], poles: pair(0.6, 0.5) + [Complex(0.2), Complex(-0.4)], gain: 0.3, domain: .digital)),
            ("more zeros than poles", ZeroPoleGain(zeros: [Complex(-1), Complex(1)] + pair(0.3, 0.4) + [Complex(1.5)],
                                                   poles: [Complex(0.5), Complex(-0.5)], gain: 0.3, domain: .digital)),
            ("roots at the origin", ZeroPoleGain(zeros: [.zero, Complex(0.5), .zero], poles: [.zero, Complex(0.3)] + pair(0.1, 0.7), gain: 1, domain: .digital)),
        ]
        for (name, system) in cases {
            try Self.expectRoundTrip(system, roots: 1e-12, response: 1e-12, name)
        }
        // Gain 0: the numerator of the head is 0, and so is the response.
        let silent = try ZeroPoleGain(zeros: [Complex(-1)] + pair(0.2, 0.7), poles: [Complex(0.5)] + pair(0.3, 0.5), gain: 0, domain: .digital)
            .secondOrderSections()
        let head = silent.sections[0]
        #expect(head.b0 == 0 && head.b1 == 0 && head.b2 == 0, "\(head.coefficients)")
        let response = try silent.frequencyResponse(at: (0 ..< 16).map { Double($0) * .pi / 15 })
        #expect(response.allSatisfy { $0.magnitude == 0 }, "\(response)")
        // What is refused, and with which parameter.
        let refused: [(String, ZeroPoleGain, String)] = [
            ("a complex zero without its conjugate", ZeroPoleGain(zeros: [Complex(0.5, 0.5)], poles: [Complex(0.3), Complex(0.2)], gain: 1, domain: .digital), "zeros"),
            ("a complex pole without its conjugate", ZeroPoleGain(zeros: [Complex(-1)], poles: [Complex(0.3, 0.2)], gain: 1, domain: .digital), "poles"),
            ("a NaN gain", ZeroPoleGain(zeros: [Complex(-1)], poles: [Complex(0.5)], gain: .nan, domain: .digital), "gain"),
            ("a NaN pole", ZeroPoleGain(zeros: [Complex(-1)], poles: [Complex(.nan)], gain: 1, domain: .digital), "poles"),
            ("an infinite zero", ZeroPoleGain(zeros: [Complex(-.infinity)], poles: [Complex(0.5)], gain: 1, domain: .digital), "zeros"),
        ]
        for (name, system, parameter) in refused {
            let outcome = refusal { try system.secondOrderSections() }
            #expect(outcome.hasPrefix("\(parameter): "), "\(name): \(outcome)")
        }
        let analog = ZeroPoleGain(zeros: [], poles: [Complex(-1)], gain: 1, domain: .analog)
        #expect(thrownError { _ = try analog.secondOrderSections() }?.isUnsupportedConfiguration == true, "an analog system")
    }

    @Test func aCoefficientBeyondTheRangeIsRefused() throws {
        // Finite roots and gain whose sections are not doubles (N-2).
        let cases: [(String, ZeroPoleGain, String)] = [
            ("a double zero at −10²⁰⁰: b2 = 10⁴⁰⁰",
             ZeroPoleGain(zeros: [Complex(-1e200), Complex(-1e200)], poles: [Complex(0.5), Complex(0.25)], gain: 1, domain: .digital), "[1.0, 2e+200, inf, -0.75, 0.125]"),
            ("a gain of 10¹⁰ with a zero at −10³⁰⁰: b1 = 10³¹⁰",
             ZeroPoleGain(zeros: [Complex(-1e300)], poles: [Complex(0.5)], gain: 1e10, domain: .digital), "[10000000000.0, inf, -0.0, -0.5, 0.0]"),
            ("a double pole at 10²⁰⁰: a2 = 10⁴⁰⁰",
             ZeroPoleGain(zeros: [], poles: [Complex(1e200), Complex(1e200)], gain: 1, domain: .digital), "[1.0, -0.0, 0.0, -2e+200, inf]"),
        ]
        for (name, system, coefficients) in cases {
            #expect(refusal { try system.secondOrderSections() }
                    == "system: a coefficient of section 0 lies beyond the range of a double: \(coefficients)", "\(name)")
        }
    }

    @Test func seededSystemsSurviveTheRoundTrip() throws {
        var generator = SeededGenerator(seed: 0x404_D5)
        // Real roots and conjugate pairs within `radius`. Two roots that nearly coincide are
        // ill-conditioned in the coefficients of their section, whatever the pairing does, so a
        // pair keeps at least 0.05 rad from the real axis and real roots stay 0.01 apart.
        func roots(_ count: Int, radius: Double) -> [Complex] {
            var result: [Complex] = []
            var reals: [Double] = []
            while result.count < count {
                if count - result.count >= 2, generator.nextUnit() < 0.6 {
                    let root = Complex(magnitude: radius * (0.05 + 0.95 * generator.nextUnit()),
                                       phase: 0.05 + (Double.pi - 0.1) * generator.nextUnit())
                    result += [root, root.conjugate]
                } else {
                    let value = radius * (2 * generator.nextUnit() - 1)
                    guard reals.allSatisfy({ abs($0 - value) >= 0.01 }) else { continue }
                    reals.append(value)
                    result.append(Complex(value))
                }
            }
            return result
        }
        var worst = (roots: 0.0, response: 0.0)
        for index in 0 ..< 200 {
            let order = 1 + index % 12
            let zeroCount = Int(generator.next() % UInt64(order + 1))
            let system = ZeroPoleGain(zeros: roots(zeroCount, radius: 2), poles: roots(order, radius: 0.99),
                                      gain: 0.1 + generator.nextUnit(), domain: .digital)
            let deviation = try Self.expectRoundTrip(system, roots: 1e-12, response: 1e-10, "seeded system \(index), order \(order)")
            worst = (max(worst.roots, deviation.roots), max(worst.response, deviation.response))
        }
        Measurements.shared.record("WP-404 D5 seeded round trip through the sections, relative root error", worst.roots, bound: 1e-12)
        Measurements.shared.record("WP-404 D5 seeded round trip through the sections, response relative to the peak", worst.response, bound: 1e-10)
    }
}
