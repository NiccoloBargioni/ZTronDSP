import Foundation
import Testing
@testable import ZTronDSPCore
@testable import ZTronDSPDesign
import ZTronDSPTesting

/// Fix cycle 1 of M4a, G-1 (CR-029): `RollOffRounding` is a protocol (§5.3). A rule written
/// outside the package is accepted by every API that takes a roll-off; a stage keeps the order
/// the rule gives, not the rule; a rule that gives no order, or throws, is refused when the plan
/// is compiled, with the stage's path.
@Suite("Roll-off rounding as a protocol (G-1)")
struct RollOffRoundingTests {
    private let format = SignalFormat(sampleRate: 48_000)

    private func rejected(_ pipeline: Pipeline<Samples, Samples>) -> DSPError? {
        thrownError { _ = try pipeline.process(TestSignal.silence(count: 64), format: format) }
    }

    /// The number of sections the compiled plan of a one-filter pipeline runs, or `nil` when it
    /// runs no cascade.
    private func loweredSections(_ pipeline: Pipeline<Samples, Samples>) throws -> Int? {
        guard let kernel = try loweredKernels(pipeline).first, case .biquad(let sections, _) = kernel else { return nil }
        return sections.count
    }

    @Test func aRuleWrittenOutsideThePackageIsAcceptedEverywhere() throws {
        let rule = NextEvenOrderRounding()
        let rate = 48_000.0
        for (slope, order) in [(25.0, 6), (24.0, 4)] {
            let rollOff = RollOff.decibelsPerOctave(slope)
            // The two designs.
            #expect(try IIRDesign(.butterworth, .lowPass(cutoff: 1_000), rollOff: rollOff, rounding: rule, domain: .digital(sampleRate: rate)).order == order)
            let boost = try EqualizerDesign.bandBoost(center: 1_000, gain: .decibels(6), bandwidth: .hertz(300), rollOff: rollOff, rounding: rule, sampleRate: rate)
            #expect(boost.secondOrderSections.sections.count == order, "a band-boost of order N runs as N biquads")

            // The five stages: the order each designs.
            let lowPass = LowPass(.butterworth, cutoff: .hertz(1_000), rollOff: rollOff, rounding: rule)
            let highPass = HighPass(.butterworth, cutoff: .hertz(1_000), rollOff: rollOff, rounding: rule)
            let bandPass = BandPass(.butterworth, from: .hertz(500), to: .hertz(2_000), rollOff: rollOff, rounding: rule)
            let bandStop = BandStop(.butterworth, from: .hertz(500), to: .hertz(2_000), rollOff: rollOff, rounding: rule)
            let bandBoost = BandBoost(center: .hertz(1_000), gain: .decibels(6), bandwidth: .hertz(300), rollOff: rollOff, rounding: rule)
            #expect(try lowPass.design(sampleRate: rate).iir?.order == order)
            #expect(try highPass.design(sampleRate: rate).iir?.order == order)
            #expect(try bandPass.design(sampleRate: rate).iir?.order == order)
            #expect(try bandStop.design(sampleRate: rate).iir?.order == order)
            #expect(try bandBoost.design(sampleRate: rate).secondOrderSections.sections.count == order)

            // The five modifiers append the same stages, and the compiled plans run the sections
            // of that order: N/2 for a low-pass or a high-pass, N for a band.
            let pipelines: [(String, Pipeline<Samples, Samples>, Pipeline<Samples, Samples>, Int)] = [
                ("LowPass", Pipeline { lowPass }, Pipeline().lowPass(.butterworth, cutoff: .hertz(1_000), rollOff: rollOff, rounding: rule), order / 2),
                ("HighPass", Pipeline { highPass }, Pipeline().highPass(.butterworth, cutoff: .hertz(1_000), rollOff: rollOff, rounding: rule), order / 2),
                ("BandPass", Pipeline { bandPass },
                 Pipeline().bandPass(.butterworth, from: .hertz(500), to: .hertz(2_000), rollOff: rollOff, rounding: rule), order),
                ("BandStop", Pipeline { bandStop },
                 Pipeline().bandStop(.butterworth, from: .hertz(500), to: .hertz(2_000), rollOff: rollOff, rounding: rule), order),
                ("BandBoost", Pipeline { bandBoost },
                 Pipeline().bandBoost(center: .hertz(1_000), gain: .decibels(6), bandwidth: .hertz(300), rollOff: rollOff, rounding: rule), order),
            ]
            for (name, built, fluent, sections) in pipelines {
                #expect(fluent == built, "\(name): the modifier appends the same stage")
                #expect(try loweredSections(built) == sections, "\(name), \(slope) dB per octave")
                #expect(try loweredSections(fluent) == sections, "\(name), \(slope) dB per octave, by the modifier")
            }
        }
    }

    @Test func aRuleThatGivesNoOrderIsRefusedWithThePath() throws {
        let error = rejected(Pipeline {
            Gain(.decibels(-3))
            LowPass(.butterworth, cutoff: .hertz(1_000), rollOff: .decibelsPerOctave(24), rounding: ZeroOrderRounding())
        })
        #expect(error?.invalidParameterName == "rounding")
        #expect(error?.stage?.description == "LowPass[1]")
        #expect(error?.invalidParameterReason == "the rounding \(ZeroOrderRounding()) gave order 0 for 24.0 dB per octave: an order lies in 1 … 4 096")
        // The design by itself refuses it the same way.
        let design = thrownError {
            _ = try IIRDesign(.butterworth, .lowPass(cutoff: 1_000), rollOff: .decibelsPerOctave(24), rounding: ZeroOrderRounding(), domain: .digital(sampleRate: 48_000))
        }
        #expect(design?.invalidParameterName == "rounding")
    }

    @Test func aRuleThatThrowsSurfacesWithThePath() throws {
        let reason = "this rule takes no slope: 24.0 dB per octave"
        // By itself the design throws the rule's own error, unchanged.
        #expect(throws: DSPError.invalidParameter(stage: .none, parameter: "slope", reason: reason)) {
            try IIRDesign(.butterworth, .lowPass(cutoff: 1_000), rollOff: .decibelsPerOctave(24), rounding: RefusingRounding(), domain: .digital(sampleRate: 48_000))
        }
        // In a pipeline it reaches the caller when the plan is compiled, with the stage's path.
        let error = rejected(Pipeline {
            Gain(.decibels(-3))
            LowPass(.butterworth, cutoff: .hertz(1_000), rollOff: .decibelsPerOctave(24), rounding: RefusingRounding())
        })
        #expect(error?.invalidParameterName == "slope")
        #expect(error?.invalidParameterReason == reason)
        #expect(error?.stage?.description == "LowPass[1]")
    }

    @Test func stagesAreEqualWhenTheirOrdersAre() throws {
        let cutoff = Frequency.hertz(1_000)
        // 24 dB per octave is order 4 to the nearest and up: the same stage, whatever rule gave it.
        #expect(LowPass(.butterworth, cutoff: cutoff, rollOff: .decibelsPerOctave(24), rounding: .nearest)
                == LowPass(.butterworth, cutoff: cutoff, rollOff: .decibelsPerOctave(24), rounding: .up))
        #expect(LowPass(.butterworth, cutoff: cutoff, rollOff: .decibelsPerOctave(24), rounding: NextEvenOrderRounding())
                == LowPass(.butterworth, cutoff: cutoff, rollOff: .decibelsPerOctave(24), rounding: .up))
        #expect(BandBoost(center: cutoff, gain: .decibels(6), bandwidth: .hertz(300), rollOff: .decibelsPerOctave(24), rounding: .nearest)
                == BandBoost(center: cutoff, gain: .decibels(6), bandwidth: .hertz(300), rollOff: .decibelsPerOctave(24), rounding: .up))
        // 25 dB per octave is an error under `.exact()` and order 5 under `.up`: two stages.
        #expect(LowPass(.butterworth, cutoff: cutoff, rollOff: .decibelsPerOctave(25), rounding: .exact())
                != LowPass(.butterworth, cutoff: cutoff, rollOff: .decibelsPerOctave(25), rounding: .up))
        #expect(BandBoost(center: cutoff, gain: .decibels(6), bandwidth: .hertz(300), rollOff: .decibelsPerOctave(25), rounding: .exact())
                != BandBoost(center: cutoff, gain: .decibels(6), bandwidth: .hertz(300), rollOff: .decibelsPerOctave(25), rounding: .up))
        // The slope as it was stated counts too: 24 dB per octave and order 4 are two stages.
        #expect(LowPass(.butterworth, cutoff: cutoff, rollOff: .decibelsPerOctave(24), rounding: .nearest)
                != LowPass(.butterworth, cutoff: cutoff, rollOff: .order(4), rounding: .nearest))
    }
}

/// A rule written outside the package: the next even order, so that the cascade has no
/// first-order section.
private struct NextEvenOrderRounding: RollOffRounding {
    func order(for rollOff: RollOff) throws(DSPError) -> Int {
        let orders = rollOff.fractionalOrder
        guard orders.isFinite, orders > 0, orders <= 4_096 else {
            throw .invalidParameter(stage: .none, parameter: "rollOff", reason: "\(rollOff) has no even order")
        }
        let order = Int(orders.rounded(.up))
        return order + order % 2
    }
}

/// A rule that gives no order at all.
private struct ZeroOrderRounding: RollOffRounding {
    func order(for rollOff: RollOff) throws(DSPError) -> Int { 0 }
}

/// A rule that refuses every slope with an error of its own.
private struct RefusingRounding: RollOffRounding {
    func order(for rollOff: RollOff) throws(DSPError) -> Int {
        throw .invalidParameter(stage: .none, parameter: "slope", reason: "this rule takes no slope: \(rollOff)")
    }
}
