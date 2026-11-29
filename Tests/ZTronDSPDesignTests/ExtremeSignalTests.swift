import Foundation
import Testing
@testable import ZTronDSPCore
import ZTronDSPDesign
import ZTronDSPTesting

/// Fix cycle 1 of M4b, D7.9 (Audit A's GA-1: the edge cases of lens N, §11.5): silence, DC, full
/// scale and non-finite input through a design of each family of every filter stage of
/// WP-432a … c, each equaliser, `Filter` of an IIR and of an FIR system, `SavitzkyGolay`,
/// `AlphaBeta`, `Gain` and the four rate changers, each through `StageRig` at 48 kHz in blocks of
/// 512, with designs that settle in well under one second.
///
/// - Silence gives exact zeros, from the start and again after an impulse and 10 s of silence:
///   every kernel flushes its state below `ZTD_STATE_FLOOR` (RT-6, `ztd_kernels.h`).
/// - DC of 0.5, fed for 2 s, ends within 10⁻⁴·max(1, |g|) of 0.5·g, `g` the response at 0 Hz.
/// - ±1 alternating and a full-scale step stay finite and within the ℓ1 norm of the impulse
///   response at the output rate, plus 10⁻⁴ of it.
/// - NaN and ±∞ are zeros where they enter, bit for bit, and are counted (NUM-1).
///
/// Pins of NUM-1, RT-6 and the designs' DC gains.
@Suite("Extreme signals through every stage (fix cycle 1 of M4b)")
struct ExtremeSignalTests {
    static let rate = 48_000.0
    static let blockSize = 512

    /// One stage, and what it does to the rate and to DC.
    struct StageCase: Sendable, CustomTestStringConvertible {
        let name: String
        let pipeline: Pipeline<Samples, Samples>
        /// The response at 0 Hz: what DC of 1 becomes. `nil` for `Upsample`, which puts DC out
        /// every `up`-th sample and 0 between.
        let dcGain: @Sendable () throws -> Double?
        /// The factor the stage divides the rate by: the phases its impulse response is
        /// measured at, as each output of a decimating stage sees every tap.
        let down: Int
        /// The factor the stage multiplies the rate by.
        let up: Int

        var testDescription: String { name }
    }

    /// The response of a digital system at 0 Hz.
    static func dc(_ system: ZeroPoleGain) throws -> Double {
        try system.frequencyResponse(at: [0])[0].real
    }

    static func iir<Stage: SequenceStage & IIRSystemElement>(_ name: String, _ stage: Stage) -> StageCase {
        StageCase(name: name, pipeline: Pipeline { stage }, dcGain: { try dc(stage.zeroPoleGain(sampleRate: rate)) }, down: 1, up: 1)
    }

    static func fir<Stage: SequenceStage & FIRSystemElement>(_ name: String, _ stage: Stage) -> StageCase {
        StageCase(name: name, pipeline: Pipeline { stage }, dcGain: { try stage.taps(sampleRate: rate).reduce(0, +) }, down: 1, up: 1)
    }

    static func other<Stage: SequenceStage>(_ name: String, _ stage: Stage, dcGain: Double?, down: Int = 1, up: Int = 1) -> StageCase {
        StageCase(name: name, pipeline: Pipeline { stage }, dcGain: { dcGain }, down: down, up: up)
    }

    /// A resonator with a zero at the Nyquist frequency, scaled; and a three-tap smoother.
    static let resonator = IIRSystem { Zero(at: Complex(-1)); Pole(radius: 0.9, frequency: .hertz(1_000)); Section(b: [0.05]) }
    static let smoother = FIRSystem { Taps([0.25, 0.5, 0.25]) }

    static let cases: [StageCase] = [
        // WP-432a: each IIR family, for each of the four responses.
        iir("LowPass, Butterworth", LowPass(.butterworth, cutoff: .hertz(1_000), order: 4)),
        iir("LowPass, Chebyshev I", LowPass(.chebyshev1(ripple: .decibels(1)), cutoff: .hertz(1_000), order: 4)),
        iir("LowPass, Chebyshev II", LowPass(.chebyshev2(stopband: .decibels(40)), cutoff: .hertz(1_000), order: 4)),
        iir("LowPass, elliptic", LowPass(.elliptic(ripple: .decibels(1), stopband: .decibels(40)), cutoff: .hertz(1_000), order: 4)),
        iir("LowPass, Bessel", LowPass(.bessel(), cutoff: .hertz(1_000), order: 4)),
        iir("HighPass, Butterworth", HighPass(.butterworth, cutoff: .hertz(1_000), order: 4)),
        iir("HighPass, Chebyshev I", HighPass(.chebyshev1(ripple: .decibels(1)), cutoff: .hertz(1_000), order: 4)),
        iir("HighPass, Chebyshev II", HighPass(.chebyshev2(stopband: .decibels(40)), cutoff: .hertz(1_000), order: 4)),
        iir("HighPass, elliptic", HighPass(.elliptic(ripple: .decibels(1), stopband: .decibels(40)), cutoff: .hertz(1_000), order: 4)),
        iir("HighPass, Bessel", HighPass(.bessel(), cutoff: .hertz(1_000), order: 4)),
        iir("BandPass, Butterworth", BandPass(.butterworth, from: .hertz(1_000), to: .hertz(4_000), order: 2)),
        iir("BandPass, Chebyshev I", BandPass(.chebyshev1(ripple: .decibels(1)), from: .hertz(1_000), to: .hertz(4_000), order: 2)),
        iir("BandPass, Chebyshev II", BandPass(.chebyshev2(stopband: .decibels(40)), from: .hertz(1_000), to: .hertz(4_000), order: 2)),
        iir("BandPass, elliptic", BandPass(.elliptic(ripple: .decibels(1), stopband: .decibels(40)), from: .hertz(1_000), to: .hertz(4_000), order: 2)),
        iir("BandPass, Bessel", BandPass(.bessel(), from: .hertz(1_000), to: .hertz(4_000), order: 2)),
        iir("BandStop, Butterworth", BandStop(.butterworth, from: .hertz(1_000), to: .hertz(4_000), order: 2)),
        iir("BandStop, Chebyshev I", BandStop(.chebyshev1(ripple: .decibels(1)), from: .hertz(1_000), to: .hertz(4_000), order: 2)),
        iir("BandStop, Chebyshev II", BandStop(.chebyshev2(stopband: .decibels(40)), from: .hertz(1_000), to: .hertz(4_000), order: 2)),
        iir("BandStop, elliptic", BandStop(.elliptic(ripple: .decibels(1), stopband: .decibels(40)), from: .hertz(1_000), to: .hertz(4_000), order: 2)),
        iir("BandStop, Bessel", BandStop(.bessel(), from: .hertz(1_000), to: .hertz(4_000), order: 2)),
        // WP-432c: each FIR method, for each of the four responses.
        fir("LowPass, windowed sinc", LowPass(.windowedSinc(), cutoff: .hertz(4_000), length: 63)),
        fir("LowPass, least squares", LowPass(.leastSquares, cutoff: .hertz(4_000), transition: .hertz(2_000), length: 63)),
        fir("HighPass, windowed sinc", HighPass(.windowedSinc(), cutoff: .hertz(4_000), length: 63)),
        fir("HighPass, least squares", HighPass(.leastSquares, cutoff: .hertz(4_000), transition: .hertz(2_000), length: 63)),
        fir("BandPass, windowed sinc", BandPass(.windowedSinc(), from: .hertz(2_000), to: .hertz(8_000), length: 63)),
        fir("BandPass, least squares", BandPass(.leastSquares, from: .hertz(2_000), to: .hertz(8_000), transition: .hertz(1_000), length: 63)),
        fir("BandStop, windowed sinc", BandStop(.windowedSinc(), from: .hertz(2_000), to: .hertz(8_000), length: 63)),
        fir("BandStop, least squares", BandStop(.leastSquares, from: .hertz(2_000), to: .hertz(8_000), transition: .hertz(1_000), length: 63)),
        // WP-432b and WP-422: the equalisers.
        iir("BandBoost", BandBoost(center: .hertz(1_000), gain: .decibels(6), bandwidth: .octaves(1))),
        iir("BandBoost of order 4", BandBoost(center: .hertz(1_000), gain: .decibels(6), bandwidth: .octaves(1), order: 4)),
        iir("LowShelf", LowShelf(midpoint: .hertz(1_000), gain: .decibels(6))),
        iir("HighShelf", HighShelf(midpoint: .hertz(1_000), gain: .decibels(-6))),
        iir("MatchedPeak", MatchedPeak(center: .hertz(1_000), gain: .decibels(6), bandwidth: .octaves(1))),
        // WP-432c: Filter of an IIR and of an FIR system.
        StageCase(name: "Filter of an IIRSystem", pipeline: Pipeline { Filter(resonator) },
                  dcGain: { try dc(resonator.zeroPoleGain(sampleRate: rate)) }, down: 1, up: 1),
        StageCase(name: "Filter of an FIRSystem", pipeline: Pipeline { Filter(smoother) },
                  dcGain: { try smoother.taps(sampleRate: rate).reduce(0, +) }, down: 1, up: 1),
        // WP-434, WP-437: the smoothers and the gain.
        other("SavitzkyGolay", SavitzkyGolay(window: 31, polynomialOrder: 3), dcGain: 1),
        other("AlphaBeta, position", AlphaBeta(alpha: 0.5, beta: 0.1), dcGain: 1),
        other("AlphaBeta, velocity", AlphaBeta(alpha: 0.5, beta: 0.1, output: .velocity), dcGain: 0),
        other("Gain", Gain(.decibels(-6)), dcGain: Amplification.decibels(-6).linear),
        // WP-436, WP-438a, WP-438b: the rate changers.
        other("Decimate by 2", Decimate(by: 2), dcGain: 1, down: 2),
        other("Subsample by 3", Subsample(by: 3), dcGain: 1, down: 3),
        other("Upsample by 2", Upsample(by: 2), dcGain: nil, up: 2),
        other("Interpolate by 2", Interpolate(by: 2), dcGain: 1, up: 2),
    ]

    /// Whole blocks for at least `seconds`.
    static func frames(seconds: Double) -> Int {
        Int((seconds * rate / Double(blockSize)).rounded(.up)) * blockSize
    }

    /// The main-line output of `input` through a fresh rig.
    static func output(of stage: StageCase, _ input: [Float]) async throws -> [Float] {
        let rig = StageRig(blockSize: blockSize, sampleRate: rate)
        let (session, probe) = try await rig.run(stage.pipeline)
        rig.feed(input)
        await rig.drain()
        session.detach()
        return probe.samples
    }

    // MARK: Silence (RT-6)

    @Test(arguments: ExtremeSignalTests.cases)
    func silenceGivesExactZerosAndAnImpulseLeavesNothingBehind(_ stage: StageCase) async throws {
        let rig = StageRig(blockSize: Self.blockSize, sampleRate: Self.rate)
        let (session, probe) = try await rig.run(stage.pipeline)
        rig.feed([Float](repeating: 0, count: Self.frames(seconds: 0.5)))
        let start = probe.samples
        let startPeak = start.map { abs($0) }.max() ?? 0
        #expect(!start.isEmpty && startPeak == 0, "\(stage.name): silence from the start gives \(start.count) outputs peaking at \(startPeak)")
        var impulse = [Float](repeating: 0, count: Self.blockSize + Self.frames(seconds: 10))
        impulse[0] = 1
        rig.feed(impulse)
        await rig.drain()
        session.detach()
        // Every frame fed was run: the impulse among them.
        let fed = Self.frames(seconds: 0.5) + impulse.count
        #expect(abs(probe.samples.count - fed * stage.up / stage.down) <= 1, "\(stage.name): \(probe.samples.count) outputs for \(fed) frames")
        let blockOut = Self.blockSize * stage.up / stage.down
        let lastBlock = probe.samples.suffix(blockOut)
        let peak = lastBlock.map { abs($0) }.max() ?? 0
        #expect(lastBlock.count == blockOut && peak == 0, "\(stage.name): the last block after an impulse and 10 s of silence peaks at \(peak) (RT-6)")
    }

    // MARK: DC

    @Test(arguments: ExtremeSignalTests.cases)
    func dcSettlesOnTheResponseAtZeroHertz(_ stage: StageCase) async throws {
        let output = try await Self.output(of: stage, [Float](repeating: 0.5, count: Self.frames(seconds: 2)))
        let tail = Array(output.suffix(4_096))
        try #require(tail.count == 4_096, "\(stage.name): \(output.count) outputs")
        if let gain = try stage.dcGain() {
            let expected = 0.5 * gain
            let tolerance = 1e-4 * max(1, abs(gain))
            let worst = tail.map { abs(Double($0) - expected) }.max() ?? .infinity
            #expect(worst <= tolerance, "\(stage.name): DC of 0.5 is to give \(expected); the last 4 096 samples are up to \(worst) from it (tolerance \(tolerance))")
        } else {
            // Upsample: 0.5 every `up`-th sample, and 0 between.
            let first = tail.firstIndex(where: { abs($0 - 0.5) <= 1e-4 })
            let phase = try #require(first, "\(stage.name): no sample of 0.5 in the last 4 096")
            let worst = tail.indices.map { index in
                let expected: Float = (index - phase) % stage.up == 0 ? 0.5 : 0
                return abs(Double(tail[index] - expected))
            }.max() ?? .infinity
            #expect(phase < stage.up && worst <= 1e-4, "\(stage.name): 0.5 every \(stage.up)-th sample from \(phase), 0 between: up to \(worst) from it")
        }
    }

    // MARK: Full scale

    @Test(arguments: ExtremeSignalTests.cases)
    func fullScaleStaysWithinTheNormOfTheImpulseResponse(_ stage: StageCase) async throws {
        // The ℓ1 norm of the impulse response at the output rate; for a stage that divides the
        // rate, summed over the phases an impulse can arrive at, which is the norm of all its taps.
        var norm = 0.0
        for phase in 0 ..< stage.down {
            var impulse = [Float](repeating: 0, count: Self.frames(seconds: 1))
            impulse[2_048 + phase] = 1
            norm += try await Self.output(of: stage, impulse).reduce(0) { $0 + abs(Double($1)) }
        }
        let bound = norm * (1 + 1e-4)
        let count = Self.frames(seconds: 1)
        let alternating = (0 ..< count).map { $0 % 2 == 0 ? Float(1) : -1 }
        let step = (0 ..< count).map { $0 < 4_800 ? Float(0) : 1 }
        for (name, input) in [("±1 alternating", alternating), ("a full-scale step", step)] {
            let output = try await Self.output(of: stage, input)
            let notFinite = output.filter { !$0.isFinite }.count
            let largest = output.map { abs(Double($0)) }.max() ?? 0
            #expect(!output.isEmpty && notFinite == 0 && largest <= bound,
                    "\(stage.name), \(name): \(notFinite) of \(output.count) outputs not finite, the largest magnitude \(largest) against the ℓ1 norm \(norm)")
        }
    }

    // MARK: Non-finite input (NUM-1)

    @Test(arguments: ExtremeSignalTests.cases)
    func nonFiniteInputIsZeroWhereItEntersAndIsCounted(_ stage: StageCase) async throws {
        let fixture = StressFixture.nonFiniteSignal(count: Self.frames(seconds: 1))
        let rig = StageRig(blockSize: Self.blockSize, sampleRate: Self.rate)
        let (session, probe) = try await rig.run(stage.pipeline)
        let log = EventLog(session)
        rig.feed(fixture.samples)
        await rig.drain()
        session.detach()
        let counted = await log.finished().reduce(0) { total, event in
            if case .nonFiniteInput(let count) = event { total + count } else { total }
        }
        let reference = try await Self.output(of: stage, fixture.samples.map { $0.isFinite ? $0 : 0 })
        let output = probe.samples
        let same = output.map { $0.bitPattern } == reference.map { $0.bitPattern }
        #expect(!output.isEmpty && same,
                "\(stage.name): the output with NaN and ±∞ in the input is not, bit for bit, the output with zeros in their place")
        #expect(counted == fixture.nonFiniteCount, "\(stage.name): \(counted) non-finite samples counted, \(fixture.nonFiniteCount) injected")
    }
}

/// Collects the events of a session: a private copy of the Core tests' `EventLog`
/// (`ZTronDSPCoreTests/EngineSupport.swift:40–57`), with `finished()` to read them once the
/// session is detached and its streams have ended, without waiting on a clock.
private final class EventLog: Sendable {
    // Threading: the collecting task appends under the lock; any thread reads under it.
    private let events: Locked<[SessionEvent]>
    private let task: Task<Void, Never>

    init(_ session: PipelineSession) {
        let stream = session.events
        let events = Locked<[SessionEvent]>([])
        self.events = events
        task = Task.detached {
            for await event in stream { events.withLock { $0.append(event) } }
        }
    }

    var all: [SessionEvent] { events.get() }

    /// The events, once the stream has ended: after the session is detached.
    func finished() async -> [SessionEvent] {
        await task.value
        return all
    }
}
