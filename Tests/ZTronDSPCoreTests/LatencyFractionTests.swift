import Foundation
import SwiftUI
import Testing
@testable import ZTronDSPCore
import ZTronDSPTesting

/// REAL-5 for a delay that is no whole number of frames (fix cycle 1 of M4b, D1; CR-038 item 2).
///
/// The kernel ABI counts whole frames (§5.11.1), and so do the delay line of a bypass (ACT-8)
/// and the pre-roll (ACT-7, SWAP-2). An even-length linear-phase FIR delays by a half frame
/// more than its kernel can state. The stage adds that half to the environment
/// (`LoweringContext.addLatency(_:)`): the environment states the exact time, and the engine
/// counts the frames the kernels state.
@Suite("A latency that is no whole number of frames (REAL-5, ACT-8, SWAP-2)")
struct LatencyFractionTests {
    let format = SignalFormat(sampleRate: 48_000)
    let noise = TestSignal.whiteNoise(count: 64 * 60, seed: 4_321)

    private func compiled(_ pipeline: Pipeline<Samples, Samples>) throws(DSPError) -> LoweredPipeline {
        try PlanCompiler(crossovers: .shipped)
            .lower(pipeline.stages, environment: DSPEnvironment(sampleRate: 48_000, channelCount: 1, blockSize: 64), blockSize: 64)
    }

    /// The typed error `body` throws, or `nil` when it throws none.
    private func refusal(_ body: () throws(DSPError) -> Void) -> DSPError? {
        do throws(DSPError) {
            try body()
            return nil
        } catch {
            return error
        }
    }

    /// The stage and the parameter an `invalidParameter` names.
    private func named(_ error: DSPError?) -> String {
        guard case .invalidParameter(let stage, let parameter, _)? = error else { return "not an invalid parameter: \(String(describing: error))" }
        return "\(stage).\(parameter)"
    }

    /// The environment behind a stage holds what the stage added; its kernel states the whole
    /// frames. Switched off for good, the stage leaves neither (ACT-4).
    @Test func anAddedLatencyReachesTheEnvironmentBehindTheStageAndNoKernel() throws {
        let lowered = try compiled(Pipeline { TestLinearPhase(count: 100) })
        expectClose(lowered.output.environment.latency, 49.5 / 48_000, .absolute(1e-15), "the environment behind the stage: 49.5 frames")
        let kernels = IRStep.kernels(of: lowered.steps)
        guard kernels.count == 1, case .fir(let taps, let latency) = kernels[0].spec else {
            Issue.record("one FIR kernel was due, not \(kernels.map(\.spec))")
            return
        }
        #expect(taps.count == 100 && latency == 49 && kernels[0].spec.latencyFrames == 49, "the kernel counts the whole frames")
        // An odd count is whole: nothing is added.
        #expect(try compiled(Pipeline { TestLinearPhase(count: 99) }).output.environment.latency == 49.0 / 48_000)
        // Behind two of them the two halves make a frame, and the stages behind read it.
        expectClose(try compiled(Pipeline { TestLinearPhase(count: 100); TestGain(2); TestLinearPhase(count: 64) }).output.environment.latency,
                    81.0 / 48_000, .absolute(1e-15), "49.5 + 31.5 frames")
        #expect(try compiled(Pipeline { TestLinearPhase(count: 100, isActive: false) }).output.environment.latency == 0,
                "switched off for good, the stage leaves no latency")
    }

    /// ACT-8: the unprocessed path of a switched group is a delay line of the frames its
    /// kernels state, whichever way the group is built: as one nested kernel (A), whose kernel
    /// sums its kernels' frames, or in line between its markers (B), whose delay line the
    /// compiler sizes from the group's latency less what no kernel counts.
    @Test func aSwitchedGroupIsBypassedThroughTheFramesItsKernelsState() async throws {
        for nested in [true, false] {
            let name = nested ? "A, one nested kernel" : "B, in line between its markers"
            let rig = Rig()
            let on = StateBox(true), inner = StateBox(true)
            let pipeline = nested
                ? Pipeline { ZTronDSPCore.Group(isActive: on.binding) { TestLinearPhase(count: 100); TestBiquad(); TestLinearPhase(count: 64) } }
                : Pipeline { ZTronDSPCore.Group(isActive: on.binding) { TestLinearPhase(count: 100); TestBiquad(isActive: inner.binding); TestLinearPhase(count: 64) } }
            let (session, probe) = try await rig.probed(pipeline)
            #expect(session.core.plan.lowered.skeleton.first?.isKernelRegion == nested, "\(name): the group is built as named")
            expectClose(session.environment.latency, 81.0 / 48_000, .absolute(1e-15), "\(name): the environment says 49.5 + 0 + 31.5 frames")
            rig.feed(Array(noise[..<(64 * 10)]))
            await rig.set(on, to: false, of: session)
            rig.feed(Array(noise[(64 * 10)...]))
            #expect(probe.samples.count == noise.count)
            // Once the fade of 10 ms is over, the group is bypassed: the input, 49 + 0 + 31 frames late.
            let settled = 64 * 10 + 480 + 64
            #expect(Array(probe.samples[settled...]) == Array(noise[(settled - 80) ..< (noise.count - 80)]),
                    "\(name): bypassed, the input delayed by the 80 frames the kernels state, bit for bit")
            expectClose(session.environment.latency, 81.0 / 48_000, .absolute(1e-15), "\(name): switching never changes the session's latency")
            session.detach()
        }
    }

    /// SWAP-2 cross-fades an exchange only when the output's latency is unchanged. A change of
    /// half a frame, which no kernel states, is a change: the session reports it, and the new
    /// plan takes over at a block boundary.
    @Test func aChangeOfHalfAFrameInTheOutputLatencyIsAnExchangeAtABlockBoundary() async throws {
        let rig = Rig()
        let (session, probe) = try await rig.probed(Pipeline { TestLinearPhase(count: 100) })
        let log = EventLog(session)
        expectClose(session.environment.latency, 49.5 / 48_000, .absolute(1e-15))
        let signal = Array(noise[..<(64 * 30)])
        rig.feed(Array(signal[..<640]))
        try await session.update(Pipeline { TestLinearPhase(count: 99) })
        rig.feed(Array(signal[640...]))
        await rig.drain()
        #expect(log.contains(.outputChanged), "the output's latency moved by half a frame, and the session says so (SWAP-2)")
        expectClose(session.environment.latency, 49.0 / 48_000, .absolute(1e-15))
        #expect(session.core.generation == 2 && session.core.runner.installedGeneration == 2)
        let old = try Pipeline { TestLinearPhase(count: 100) }.process(signal, format: format, blockSize: 64)
        let new = try Pipeline { TestLinearPhase(count: 99) }.process(signal, format: format, blockSize: 64)
        let output = probe.samples
        #expect(output.count == signal.count)
        let boundary = stride(from: 640, to: output.count, by: 64).first { at in
            Array(output[..<at]) == Array(old[..<at]) && Array(output[at...]) == Array(new[at ..< output.count])
        }
        #expect(boundary != nil, "the old plan's output up to a block boundary, the new plan's from it on, bit for bit: no cross-fade")
    }

    /// `addLatency(_:)` takes a time: what is not finite or is negative is refused, by the
    /// stage's name; nothing is accepted and changes nothing.
    @Test func anAddedLatencyThatIsNoTimeIsRefused() throws {
        for seconds in [Double.nan, -0.001, .infinity] {
            let error = refusal { () throws(DSPError) in _ = try compiled(Pipeline { TestGain(2); TestAddedLatency(seconds: seconds) }) }
            #expect(named(error) == "TestAddedLatency[1].latency", "\(seconds) s: \(String(describing: error))")
        }
        let none = try compiled(Pipeline { TestGain(2); TestAddedLatency(seconds: 0) })
        #expect(none.output.environment.latency == 0 && IRStep.kernels(of: none.steps).count == 1, "0 s is accepted and changes nothing")
        // A positive time is added as it is.
        #expect(try compiled(Pipeline { TestAddedLatency(seconds: 0.25) }).output.environment.latency == 0.25)
    }
}
