import Foundation
import Testing
import ZTronDSPCore
@testable import ZTronDSPDesign
import ZTronDSPTesting

/// Fix cycle 1 of M4a, D9: non-finite and extreme input at every public entry of WP-408, 409,
/// 412, 413, 418a, 418b, 419, 421 and 430 that takes a number (brief 47's rule). What holds: a
/// typed `DSPError`, which for NaN and ±∞ is an `invalidParameter` naming the parameter that
/// was given the value; or a result whose every value is finite. Never a trap.
@Suite("Extreme input at every entry (fix cycle 1 of M4a)")
struct ExtremeInputTests {
    /// NaN, ±∞, ±the largest double, ±the smallest subnormal, ±the smallest normal, ±0.
    static let doubles: [Double] = [
        .nan, .infinity, -.infinity, .greatestFiniteMagnitude, -.greatestFiniteMagnitude,
        .leastNonzeroMagnitude, -.leastNonzeroMagnitude, .leastNormalMagnitude, -.leastNormalMagnitude, 0, -0.0,
    ]
    static let integers: [Int] = [.max, .min, 0, -1]

    /// One call under the rule. `value` is the extreme double given, or `nil` for an extreme
    /// integer. A value that is not finite must be refused by an `invalidParameter` naming
    /// `parameter`; any other is refused by a `DSPError` or comes back with every value finite.
    static func expectRefusedOrFinite(
        _ label: String, _ value: Double?, parameter: String, _ body: () throws(DSPError) -> [Double],
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        let isFinite = value?.isFinite ?? true
        do throws(DSPError) {
            let values = try body()
            #expect(isFinite, "\(label): came back with \(values.count) values where \(parameter) was to be refused", sourceLocation: sourceLocation)
            let notFinite = values.filter { !$0.isFinite }.count
            #expect(notFinite == 0, "\(label): \(notFinite) of \(values.count) values are not finite", sourceLocation: sourceLocation)
        } catch {
            if !isFinite {
                #expect(error.invalidParameterName == parameter, "\(label): \(error)", sourceLocation: sourceLocation)
            }
        }
    }

    /// The numbers of a system: the parts of its zeros and poles, and its gain.
    static func values(_ system: ZeroPoleGain) -> [Double] {
        system.zeros.flatMap { [$0.real, $0.imaginary] } + system.poles.flatMap { [$0.real, $0.imaginary] } + [system.gain]
    }

    /// The numbers of an equaliser design: its zeros, poles and gain, and its sections.
    static func values(_ design: EqualizerDesign) -> [Double] {
        values(design.zeroPoleGain) + design.secondOrderSections.sections.flatMap(\.coefficients)
    }

    /// An extreme amplification in both of its units.
    static func amplifications(_ value: Double) -> [Amplification] { [.decibels(value), .linear(value)] }

    /// `IIRDesign` by order for a family held as an existential.
    static func design(_ family: any FilterFamily, _ response: FilterResponse, order: Int, domain: IIRDesign.Domain) throws(DSPError) -> IIRDesign {
        func open(_ family: some FilterFamily) throws(DSPError) -> IIRDesign {
            try IIRDesign(family, response, order: order, domain: domain)
        }
        return try open(family)
    }

    // MARK: WP-408, WP-409: the elliptic functions and the elliptic prototype

    /// The public entries that reach the elliptic helpers: the prototype, the family
    /// `.elliptic(ripple:stopband:)` by order, and `IIRDesign` by tolerance scheme with an
    /// elliptic family, whose order comes from the elliptic integrals.
    @Test func theEllipticEntriesRefuseOrDesign() throws {
        let ripple = Amplification.decibels(1), stopband = Amplification.decibels(60)
        for order in Self.integers {
            Self.expectRefusedOrFinite("elliptic family, order \(order)", nil, parameter: "order") { () throws(DSPError) -> [Double] in
                Self.values(try IIRDesign(.elliptic(ripple: ripple, stopband: stopband), .lowPass(cutoff: 1), order: order, domain: .analog).zeroPoleGain)
            }
        }
        for value in Self.doubles {
            for amplification in Self.amplifications(value) {
                Self.expectRefusedOrFinite("elliptic prototype, ripple \(amplification)", value, parameter: "ripple") { () throws(DSPError) -> [Double] in
                    Self.values(try AnalogPrototype.elliptic(order: 4, ripple: amplification, stopband: stopband))
                }
                Self.expectRefusedOrFinite("elliptic prototype, stop band \(amplification)", value, parameter: "stopband") { () throws(DSPError) -> [Double] in
                    Self.values(try AnalogPrototype.elliptic(order: 4, ripple: ripple, stopband: amplification))
                }
                for domain in [IIRDesign.Domain.analog, .digital(sampleRate: 48_000)] {
                    let cutoff = domain == .analog ? 1.0 : 1_000
                    Self.expectRefusedOrFinite("elliptic family, \(domain), ripple \(amplification)", value, parameter: "ripple") { () throws(DSPError) -> [Double] in
                        Self.values(try IIRDesign(.elliptic(ripple: amplification, stopband: stopband), .lowPass(cutoff: cutoff), order: 4, domain: domain).zeroPoleGain)
                    }
                    Self.expectRefusedOrFinite("elliptic family, \(domain), stop band \(amplification)", value, parameter: "stopband") { () throws(DSPError) -> [Double] in
                        Self.values(try IIRDesign(.elliptic(ripple: ripple, stopband: amplification), .lowPass(cutoff: cutoff), order: 4, domain: domain).zeroPoleGain)
                    }
                    Self.expectRefusedOrFinite("elliptic scheme, \(domain), maximum loss \(amplification)", value, parameter: "maximumLoss") { () throws(DSPError) -> [Double] in
                        Self.values(try IIRDesign(.elliptic(ripple: ripple, stopband: stopband), passband: .lowPass(cutoff: cutoff), stopband: .lowPass(cutoff: 1.5 * cutoff),
                                                  maximumLoss: amplification, minimumAttenuation: .decibels(40), domain: domain).zeroPoleGain)
                    }
                    Self.expectRefusedOrFinite("elliptic scheme, \(domain), minimum attenuation \(amplification)", value, parameter: "minimumAttenuation") { () throws(DSPError) -> [Double] in
                        Self.values(try IIRDesign(.elliptic(ripple: ripple, stopband: stopband), passband: .lowPass(cutoff: cutoff), stopband: .lowPass(cutoff: 1.5 * cutoff),
                                                  maximumLoss: .decibels(1), minimumAttenuation: amplification, domain: domain).zeroPoleGain)
                    }
                }
            }
            for domain in [IIRDesign.Domain.analog, .digital(sampleRate: 48_000)] {
                let cutoff = domain == .analog ? 1.0 : 1_000
                Self.expectRefusedOrFinite("elliptic scheme, \(domain), pass-band edge \(value)", value, parameter: "passband") { () throws(DSPError) -> [Double] in
                    Self.values(try IIRDesign(.elliptic(ripple: ripple, stopband: stopband), passband: .lowPass(cutoff: value), stopband: .lowPass(cutoff: 1.5 * cutoff),
                                              maximumLoss: .decibels(1), minimumAttenuation: .decibels(40), domain: domain).zeroPoleGain)
                }
                Self.expectRefusedOrFinite("elliptic scheme, \(domain), stop-band edge \(value)", value, parameter: "stopband") { () throws(DSPError) -> [Double] in
                    Self.values(try IIRDesign(.elliptic(ripple: ripple, stopband: stopband), passband: .lowPass(cutoff: cutoff), stopband: .lowPass(cutoff: value),
                                              maximumLoss: .decibels(1), minimumAttenuation: .decibels(40), domain: domain).zeroPoleGain)
                }
            }
        }
    }

    @Test func theEllipticPrototypeRefusesOrDesigns() throws {
        for order in Self.integers + [1, 2, 3, 512, 513] {
            Self.expectRefusedOrFinite("elliptic prototype, order \(order)", nil, parameter: "order") { () throws(DSPError) -> [Double] in
                Self.values(try AnalogPrototype.elliptic(order: order, ripple: .decibels(1), stopband: .decibels(60)))
            }
        }
        for value in Self.doubles {
            for amplification in Self.amplifications(value) {
                for order in [1, 2, 5] {
                    Self.expectRefusedOrFinite("elliptic prototype, order \(order), ripple \(amplification)", value, parameter: "ripple") { () throws(DSPError) -> [Double] in
                        Self.values(try AnalogPrototype.elliptic(order: order, ripple: amplification, stopband: .decibels(60)))
                    }
                    Self.expectRefusedOrFinite("elliptic prototype, order \(order), stop band \(amplification)", value, parameter: "stopband") { () throws(DSPError) -> [Double] in
                        Self.values(try AnalogPrototype.elliptic(order: order, ripple: .decibels(1), stopband: amplification))
                    }
                }
            }
        }
    }

    // MARK: WP-412, WP-413: the frequency transformations

    @Test func theLowPassAndHighPassTransformationsRefuseOrDesign() throws {
        let prototype = try AnalogPrototype.elliptic(order: 3, ripple: .decibels(1), stopband: .decibels(40))
        for value in Self.doubles {
            for transformation in [FrequencyTransformation.lowPass(cutoff: value), .highPass(cutoff: value)] {
                Self.expectRefusedOrFinite("\(transformation)", value, parameter: "cutoff") { () throws(DSPError) -> [Double] in
                    Self.values(try prototype.transformed(by: transformation))
                }
            }
            // The system the transformations act on: its gain, a pole and a zero.
            let systems: [(String, ZeroPoleGain)] = [
                ("gain", ZeroPoleGain(zeros: prototype.zeros, poles: prototype.poles, gain: value, domain: .analog)),
                ("poles", ZeroPoleGain(zeros: prototype.zeros, poles: [Complex(value)] + prototype.poles.dropFirst(), gain: 1, domain: .analog)),
                ("zeros", ZeroPoleGain(zeros: [Complex(0, value)] + prototype.zeros.dropFirst(), poles: prototype.poles, gain: 1, domain: .analog)),
            ]
            for (parameter, system) in systems {
                for transformation in [FrequencyTransformation.lowPass(cutoff: 2), .highPass(cutoff: 2)] {
                    Self.expectRefusedOrFinite("\(transformation), \(parameter) \(value)", value, parameter: parameter) { () throws(DSPError) -> [Double] in
                        Self.values(try system.transformed(by: transformation))
                    }
                }
            }
        }
    }

    @Test func theBandTransformationsRefuseOrDesign() throws {
        let prototype = try AnalogPrototype.elliptic(order: 3, ripple: .decibels(1), stopband: .decibels(40))
        for value in Self.doubles {
            let transformations: [(String, FrequencyTransformation)] = [
                ("center", .bandPass(center: value, bandwidth: 1)), ("bandwidth", .bandPass(center: 1, bandwidth: value)),
                ("center", .bandStop(center: value, bandwidth: 1)), ("bandwidth", .bandStop(center: 1, bandwidth: value)),
            ]
            for (parameter, transformation) in transformations {
                Self.expectRefusedOrFinite("\(transformation)", value, parameter: parameter) { () throws(DSPError) -> [Double] in
                    Self.values(try prototype.transformed(by: transformation))
                }
            }
        }
        // A centre whose square leaves the range of a double is refused with `center`, not
        // turned into images of 0 or ∞; one whose square is normal is transformed.
        for center in [1e-200, 1e200, 1e-155, 1.4e154] {
            for transformation in [FrequencyTransformation.bandPass(center: center, bandwidth: center), .bandStop(center: center, bandwidth: center)] {
                let outcome = refusal { try prototype.transformed(by: transformation) }
                let expected = "center: the band transformations need center², which leaves the range of a double for a centre of \(center) rad/s: "
                    + "a centre lies between about 1.5·10⁻¹⁵⁴ and 1.3·10¹⁵⁴ rad/s"
                #expect(outcome == expected, "\(transformation)")
            }
        }
        for center in [1e-150, 1e150] {
            for transformation in [FrequencyTransformation.bandPass(center: center, bandwidth: center), .bandStop(center: center, bandwidth: center)] {
                let system = try prototype.transformed(by: transformation)
                let values = Self.values(system)
                #expect(values.allSatisfy { $0.isFinite }, "\(transformation)")
                #expect(system.poles.allSatisfy { $0 != .zero }, "\(transformation): \(system.poles)")
            }
        }
    }

    // MARK: WP-418a, WP-418b: IIRDesign

    @Test func anAnalogDesignRefusesOrDesigns() throws {
        let families: [any FilterFamily] = [ButterworthFamily(), Chebyshev1Family(ripple: .decibels(1)), EllipticFamily(ripple: .decibels(1), stopband: .decibels(40))]
        for order in Self.integers {
            for family in families {
                Self.expectRefusedOrFinite("analog design, \(family), order \(order)", nil, parameter: "order") { () throws(DSPError) -> [Double] in
                    Self.values(try Self.design(family, .lowPass(cutoff: 1), order: order, domain: .analog).zeroPoleGain)
                }
            }
        }
        for value in Self.doubles {
            let responses: [(String, FilterResponse)] = [
                ("cutoff", .lowPass(cutoff: value)), ("cutoff", .highPass(cutoff: value)),
                ("response", .bandPass(from: value, to: 2)), ("response", .bandPass(from: 1, to: value)),
                ("response", .bandStop(from: value, to: 2)), ("response", .bandStop(from: 1, to: value)),
            ]
            for (parameter, response) in responses {
                for family in families {
                    Self.expectRefusedOrFinite("analog \(response), \(family)", value, parameter: parameter) { () throws(DSPError) -> [Double] in
                        Self.values(try Self.design(family, response, order: 3, domain: .analog).zeroPoleGain)
                    }
                }
            }
        }
        // A band whose edges multiply beyond the range of a double is refused with `response`,
        // not with a parameter the design does not have.
        for (lower, upper) in [(1e-200, 2e-200), (1e200, 2e200)] {
            for response in [FilterResponse.bandPass(from: lower, to: upper), .bandStop(from: lower, to: upper)] {
                let outcome = refusal { try IIRDesign(.butterworth, response, order: 2, domain: .analog) }
                #expect(outcome == "response: the product of the band's edges, \(lower) and \(upper) rad/s, leaves the range of a double", "\(response)")
            }
        }
    }

    @Test func aDigitalDesignRefusesOrDesigns() throws {
        for order in Self.integers {
            Self.expectRefusedOrFinite("digital design, order \(order)", nil, parameter: "order") { () throws(DSPError) -> [Double] in
                Self.values(try IIRDesign(.butterworth, .lowPass(cutoff: 1_000), order: order, domain: .digital(sampleRate: 48_000)).zeroPoleGain)
            }
        }
        for value in Self.doubles {
            // The sample rate, the largest double and the smallest subnormal among them.
            for response in [FilterResponse.lowPass(cutoff: 1_000), .highPass(cutoff: 1_000), .bandPass(from: 500, to: 2_000), .bandStop(from: 500, to: 2_000)] {
                Self.expectRefusedOrFinite("digital \(response), sample rate \(value)", value, parameter: "sampleRate") { () throws(DSPError) -> [Double] in
                    Self.values(try IIRDesign(.butterworth, response, order: 4, domain: .digital(sampleRate: value)).zeroPoleGain)
                }
            }
            let responses: [(String, FilterResponse)] = [
                ("cutoff", .lowPass(cutoff: value)), ("cutoff", .highPass(cutoff: value)),
                ("response", .bandPass(from: value, to: 2_000)), ("response", .bandPass(from: 500, to: value)),
                ("response", .bandStop(from: value, to: 2_000)), ("response", .bandStop(from: 500, to: value)),
            ]
            for (parameter, response) in responses {
                Self.expectRefusedOrFinite("digital \(response)", value, parameter: parameter) { () throws(DSPError) -> [Double] in
                    Self.values(try IIRDesign(.butterworth, response, order: 4, domain: .digital(sampleRate: 48_000)).zeroPoleGain)
                }
            }
        }
    }

    // MARK: WP-419: the roll-off

    @Test func aRollOffInEveryUnitRefusesOrNamesAnOrder() throws {
        let rules: [any RollOffRounding] = [ExactRollOffRounding(), NearestRollOffRounding(), UpwardRollOffRounding()]
        var slopes: [(RollOff, Double?)] = Self.doubles.flatMap { value -> [(RollOff, Double?)] in
            [(.decibelsPerOctave(value), value), (.decibelsPerDecade(value), value)]
        }
        slopes += Self.integers.map { order -> (RollOff, Double?) in (.order(order), nil) }
        for (slope, value) in slopes {
            for rule in rules {
                Self.expectRefusedOrFinite("\(slope) under \(rule)", value, parameter: "rollOff") { () throws(DSPError) -> [Double] in
                    let order = try slope.order(rounding: rule)
                    #expect((1 ... 4_096).contains(order), "\(slope) under \(rule): order \(order)")
                    return [Double(order)]
                }
                Self.expectRefusedOrFinite("\(slope), \(rule) called directly", value, parameter: "rollOff") { () throws(DSPError) -> [Double] in
                    [Double(try rule.order(for: slope))]
                }
            }
        }
        for tolerance in Self.doubles {
            for slope in [RollOff.order(4), .decibelsPerOctave(24)] {
                let result = Result { () throws(DSPError) -> Int in try slope.order(rounding: .exact(relativeTolerance: tolerance)) }
                switch result {
                case .success(let order):
                    #expect(tolerance >= 0 && tolerance.isFinite && order == 4, "\(slope), tolerance \(tolerance): order \(order)")
                case .failure(let error):
                    let expected = tolerance.isFinite && tolerance >= 0 ? "rollOff" : "relativeTolerance"
                    #expect(error.invalidParameterName == expected, "\(slope), tolerance \(tolerance): \(error)")
                }
            }
        }
    }

    // MARK: WP-421: the band boost

    /// The design by order and by roll-off, and the stage. The stage's centre is a `Frequency`:
    /// one that is not finite is refused, as everywhere in the package, by
    /// `Frequency.hertz(sampleRate:)`, which names it `frequency`.
    @Test func aBandBoostRefusesOrDesigns() throws {
        let rate = 48_000.0
        for order in Self.integers {
            Self.expectRefusedOrFinite("band boost, order \(order)", nil, parameter: "order") { () throws(DSPError) -> [Double] in
                Self.values(try EqualizerDesign.bandBoost(center: 1_000, gain: .decibels(6), bandwidth: .octaves(1), order: order, sampleRate: rate))
            }
            Self.expectRefusedOrFinite("BandBoost, order \(order)", nil, parameter: "order") { () throws(DSPError) -> [Double] in
                Self.values(try BandBoost(center: .hertz(1_000), gain: .decibels(6), bandwidth: .octaves(1), order: order).design(sampleRate: rate))
            }
        }
        for value in Self.doubles {
            for order in [1, 4] {
                Self.expectRefusedOrFinite("band boost, order \(order), centre \(value)", value, parameter: "center") { () throws(DSPError) -> [Double] in
                    Self.values(try EqualizerDesign.bandBoost(center: value, gain: .decibels(6), bandwidth: .octaves(1), order: order, sampleRate: rate))
                }
                Self.expectRefusedOrFinite("BandBoost, order \(order), centre \(value) Hz", value, parameter: "frequency") { () throws(DSPError) -> [Double] in
                    Self.values(try BandBoost(center: .hertz(value), gain: .decibels(6), bandwidth: .octaves(1), order: order).design(sampleRate: rate))
                }
                for gain in Self.amplifications(value) {
                    Self.expectRefusedOrFinite("band boost, order \(order), gain \(gain)", value, parameter: "gain") { () throws(DSPError) -> [Double] in
                        Self.values(try EqualizerDesign.bandBoost(center: 1_000, gain: gain, bandwidth: .octaves(1), order: order, sampleRate: rate))
                    }
                    Self.expectRefusedOrFinite("BandBoost, order \(order), gain \(gain)", value, parameter: "gain") { () throws(DSPError) -> [Double] in
                        Self.values(try BandBoost(center: .hertz(1_000), gain: gain, bandwidth: .octaves(1), order: order).design(sampleRate: rate))
                    }
                }
                for bandwidth in [Bandwidth.hertz(value), .octaves(value), .q(value)] {
                    Self.expectRefusedOrFinite("band boost, order \(order), bandwidth \(bandwidth)", value, parameter: "bandwidth") { () throws(DSPError) -> [Double] in
                        Self.values(try EqualizerDesign.bandBoost(center: 1_000, gain: .decibels(6), bandwidth: bandwidth, order: order, sampleRate: rate))
                    }
                    Self.expectRefusedOrFinite("BandBoost, order \(order), bandwidth \(bandwidth)", value, parameter: "bandwidth") { () throws(DSPError) -> [Double] in
                        Self.values(try BandBoost(center: .hertz(1_000), gain: .decibels(6), bandwidth: bandwidth, order: order).design(sampleRate: rate))
                    }
                }
                Self.expectRefusedOrFinite("band boost, order \(order), sample rate \(value)", value, parameter: "sampleRate") { () throws(DSPError) -> [Double] in
                    Self.values(try EqualizerDesign.bandBoost(center: 1_000, gain: .decibels(6), bandwidth: .octaves(1), order: order, sampleRate: value))
                }
                Self.expectRefusedOrFinite("BandBoost, order \(order), sample rate \(value)", value, parameter: "sampleRate") { () throws(DSPError) -> [Double] in
                    Self.values(try BandBoost(center: .hertz(1_000), gain: .decibels(6), bandwidth: .octaves(1), order: order).design(sampleRate: value))
                }
            }
            // By roll-off, under each stock rule.
            for slope in [RollOff.decibelsPerOctave(value), .decibelsPerDecade(value)] {
                Self.expectRefusedOrFinite("band boost, roll-off \(slope)", value, parameter: "rollOff") { () throws(DSPError) -> [Double] in
                    Self.values(try EqualizerDesign.bandBoost(center: 1_000, gain: .decibels(6), bandwidth: .octaves(1), rollOff: slope, rounding: .up, sampleRate: rate))
                }
                Self.expectRefusedOrFinite("band boost, roll-off \(slope), nearest", value, parameter: "rollOff") { () throws(DSPError) -> [Double] in
                    Self.values(try EqualizerDesign.bandBoost(center: 1_000, gain: .decibels(6), bandwidth: .octaves(1), rollOff: slope, rounding: .nearest, sampleRate: rate))
                }
                Self.expectRefusedOrFinite("BandBoost, roll-off \(slope)", value, parameter: "rollOff") { () throws(DSPError) -> [Double] in
                    Self.values(try BandBoost(center: .hertz(1_000), gain: .decibels(6), bandwidth: .octaves(1), rollOff: slope, rounding: .up).design(sampleRate: rate))
                }
                Self.expectRefusedOrFinite("BandBoost, roll-off \(slope), exact", value, parameter: "rollOff") { () throws(DSPError) -> [Double] in
                    Self.values(try BandBoost(center: .hertz(1_000), gain: .decibels(6), bandwidth: .octaves(1), rollOff: slope).design(sampleRate: rate))
                }
            }
        }
    }

    // MARK: WP-430: the time responses and the group delay of a report

    /// The impulse response (`impulse`) or the step response of `report`, of `count` samples.
    static func response(_ name: String, of report: SystemAnalysis, count: Int) throws(DSPError) -> [Float] {
        name == "impulse" ? try report.impulseResponse(count: count) : try report.stepResponse(count: count)
    }

    /// The trap test: before fix cycle 1 of M4a `impulseResponse(count: .max)` allocated
    /// `Int.max` samples before the count was checked, which traps.
    @Test func aResponseOfAnyCountIsATypedErrorOrSamples() throws {
        let system = ZeroPoleGain(zeros: [Complex(-1)], poles: [Complex(0.5)], gain: 0.25, domain: .digital)
        let report = try SystemAnalysis.analyse(system, sampleRate: 48_000)
        let names = ["impulse", "step"]
        for count in [Int.max, .min, -1, (1 << 24) + 1] {
            for name in names {
                let error = thrownError { _ = try Self.response(name, of: report, count: count) }
                #expect(error?.invalidParameterName == "count", "\(name) response of \(count) samples: \(String(describing: error))")
            }
        }
        for name in names {
            let limit = thrownError { _ = try Self.response(name, of: report, count: .max) }
            #expect(limit?.invalidParameterReason == "a response has at most 16 777 216 samples (2²⁴), not \(Int.max)", "\(name)")
            let negative = thrownError { _ = try Self.response(name, of: report, count: -1) }
            #expect(negative?.invalidParameterReason == "a response has a number of samples that is not negative, not -1", "\(name)")
            #expect(try Self.response(name, of: report, count: 0).isEmpty, "\(name)")
            let samples = try Self.response(name, of: report, count: 4_096)
            #expect(samples.count == 4_096, "\(name)")
            #expect(samples.allSatisfy { $0.isFinite }, "\(name)")
        }
        // The group delay at each extreme frequency: refused, or a delay that is finite where
        // it is defined.
        for value in Self.doubles {
            Self.expectRefusedOrFinite("group delay at \(value) rad/sample", value, parameter: "frequencies") { () throws(DSPError) -> [Double] in
                try report.groupDelay(at: [value]).compactMap { $0 }
            }
            Self.expectRefusedOrFinite("group delay at \(value) Hz", value, parameter: "frequency") { () throws(DSPError) -> [Double] in
                try report.groupDelay(at: [Frequency.hertz(value)]).compactMap { $0 }
            }
        }
    }
}
