import Foundation
import SwiftUI
import Testing
@testable import ZTronDSPCore
import ZTronDSPTesting

/// A fused plan gives the output of the unfused one also while its values move, not only at
/// rest (F1, F2, F3; fix cycle 1 of M4b, D3; CR-038 item 6).
///
/// Two gains fuse only when their ramps are the same count of frames, since one ramp moves
/// every factor of a cascade; and a command leaves a factor it does not change as it is, ramp
/// and all, as the separate gain would be sent nothing. The unfused plan is the same stages
/// with `Tap { TestGain(2) }` between them: a tap point is a fusion barrier, and an empty tap
/// would be removed.
@Suite("Fusion through an update (F1, F2, F3)")
struct GainFusionRegressionTests {
    /// 24 blocks of 1 024 frames: the engine runs whole blocks, so every block size here
    /// processes all of it.
    let sine = TestSignal.sine(frequency: 1_000, sampleRate: 48_000, count: 24_576, amplitude: 0.5)

    /// The kernels of a pipeline's main line, after fusion.
    private func mainLine(_ pipeline: Pipeline<Samples, Samples>, blockSize: Int) throws -> [KernelSpec] {
        let environment = DSPEnvironment(sampleRate: 48_000, channelCount: 1, blockSize: blockSize)
        let lowered = try PlanCompiler(crossovers: .shipped).lower(pipeline.stages, environment: environment, blockSize: blockSize)
        return lowered.steps.compactMap { step in
            if case .kernel(let kernel) = step { kernel.spec } else { nil }
        }
    }

    /// The output of a session that runs `script[0]` for four blocks and is then updated to
    /// each of the others in turn, one block apart, and the plans it ran: an update of values
    /// keeps the plan.
    private func output(of script: [Pipeline<Samples, Samples>], blockSize: Int) async throws -> (samples: [Float], generation: UInt32, updated: Int) {
        let rig = Rig(blockSize: blockSize)
        let (session, probe) = try await rig.probed(script[0])
        var fed = 4 * blockSize
        rig.feed(Array(sine[..<fed]))
        for next in script.dropFirst() {
            try await session.update(next)
            rig.feed(Array(sine[fed ..< (fed + blockSize)]))
            fed += blockSize
        }
        rig.feed(Array(sine[fed...]))
        await rig.drain()
        let generation = session.core.generation
        session.detach()
        return (probe.samples, generation, 4 * blockSize)
    }

    /// A Hamming-windowed low-pass of `count` taps.
    private func lowPass(_ count: Int, cutoff: Double) -> [Float] {
        (0 ..< count).map { index in
            let m = Double(index) - Double(count - 1) / 2
            let ideal = m == 0 ? 2 * cutoff : sin(2 * .pi * cutoff * m) / (.pi * m)
            return Float(ideal * (0.54 - 0.46 * cos(2 * .pi * Double(index) / Double(count - 1))))
        }
    }

    /// F1: through every kind of change (one factor; the other while the first still ramps;
    /// both in one update; a factor re-targeted in the middle of its ramp) the cascade of two
    /// gains with the same ramp gives the output of the two gains, bit for bit, in blocks on
    /// both sides of the gain kernel's crossover. Gains whose ramps differ stay two kernels,
    /// and give it too.
    @Test func fusedGainsMoveAsTheSeparateGainsThroughEveryUpdate() async throws {
        let values: [(Float, Float)] = [(0.5, 2), (0.25, 2), (0.25, 1.5), (0.75, 0.5), (0.1, 0.5)]
        for (first, second) in [(0.0, 0.0), (0.010, 0.010), (0.050, 0.050), (0.0, 0.010), (0.010, 0.050)] {
            let fused = values.map { a, b in Pipeline { TestGain(a, ramp: first); TestGain(b, ramp: second) } }
            let apart = values.map { a, b in Pipeline { TestGain(a, ramp: first); Tap { TestGain(2) }; TestGain(b, ramp: second) } }
            for blockSize in [64, 512, 1_024] {
                let name = "ramps of \(first) s and \(second) s, blocks of \(blockSize)"
                let together = try mainLine(fused[0], blockSize: blockSize), separate = try mainLine(apart[0], blockSize: blockSize)
                if first == second {
                    #expect(together == [.gainCascade(factors: [0.5, 2], ramp: first)], "\(name): one cascade (F1)")
                } else {
                    #expect(together.count == 2, "\(name): ramps of different counts of frames are not fused")
                }
                #expect(separate.count == 2, "\(name): the tap keeps the gains apart")
                let fusedRun = try await output(of: fused, blockSize: blockSize)
                let apartRun = try await output(of: apart, blockSize: blockSize)
                #expect(fusedRun.generation == 1 && apartRun.generation == 1, "\(name): every update was one of values")
                let differing = zip(fusedRun.samples, apartRun.samples).filter { $0 != $1 }.count
                #expect(fusedRun.samples.count == sine.count && fusedRun.samples == apartRun.samples,
                        "\(name): fused and unfused, bit for bit; \(differing) samples differ")
            }
        }
    }

    /// F2: a biquad command sets its coefficients at a block boundary, with no fade, fused or
    /// not; so one cascade of two sections moves as two cascades do, bit for bit.
    @Test func fusedBiquadsMoveAsTheSeparateCascadesThroughAnUpdate() async throws {
        let first = BiquadSection(b0: 0.2, b1: 0.4, b2: 0.2, a1: -0.3, a2: 0.1)
        let second = BiquadSection(b0: 0.5, b1: -0.2, b2: 0.1, a1: 0.4, a2: 0.2)
        let changed = BiquadSection(b0: 0.3, b1: 0.1, b2: -0.05, a1: -0.5, a2: 0.3)
        let fused = [Pipeline { TestBiquad(first); TestBiquad(second) }, Pipeline { TestBiquad(first); TestBiquad(changed) }]
        let apart = [Pipeline { TestBiquad(first); Tap { TestGain(2) }; TestBiquad(second) },
                     Pipeline { TestBiquad(first); Tap { TestGain(2) }; TestBiquad(changed) }]
        for blockSize in [64, 512, 1_024] {
            let together = try mainLine(fused[0], blockSize: blockSize), separate = try mainLine(apart[0], blockSize: blockSize)
            #expect(together.count == 1 && separate.count == 2, "blocks of \(blockSize): one cascade (F2), and two with the tap between")
            let fusedRun = try await output(of: fused, blockSize: blockSize)
            let apartRun = try await output(of: apart, blockSize: blockSize)
            #expect(fusedRun.generation == 1 && apartRun.generation == 1, "blocks of \(blockSize): the update was one of values")
            #expect(fusedRun.samples.count == sine.count && fusedRun.samples == apartRun.samples, "blocks of \(blockSize): fused and unfused, bit for bit")
        }
    }

    /// F3, measured: the direct FIR kernel fades a change of taps of one length over 10 ms. The
    /// fused filter fades the convolution of the old taps into that of the new, the unfused
    /// pair each filter. Before the update, and once the change has passed through, the two
    /// agree as fused and unfused filters at rest do (`StockKernelTests`, −100 dB: their sums
    /// round in another order, so not bit for bit); the largest difference in between is
    /// printed, with no bound claimed (CR-038 item 6). The change has passed through at the end
    /// of the fade, 480 frames, and, when the first filter changed too, 15 frames later: the
    /// second filter of the unfused pair holds 15 frames of what the first gave during its fade.
    @Test func fusedFIRFiltersAgreeOutsideTheFadeOfAnUpdate() async throws {
        let a = lowPass(16, cutoff: 0.2), b = lowPass(16, cutoff: 0.3), c = lowPass(16, cutoff: 0.1), d = lowPass(16, cutoff: 0.25)
        // One filter's taps change, and then both filters' in one update.
        for (name, changedFirst) in [("one filter's taps", a), ("both filters' taps", d)] {
            let fused = [Pipeline { TestFIR(a); TestFIR(b) }, Pipeline { TestFIR(changedFirst); TestFIR(c) }]
            let apart = [Pipeline { TestFIR(a); Tap { TestGain(2) }; TestFIR(b) }, Pipeline { TestFIR(changedFirst); Tap { TestGain(2) }; TestFIR(c) }]
            for blockSize in [64, 512, 1_024] {
                let together = try mainLine(fused[0], blockSize: blockSize)
                guard together.count == 1, case .fir(let taps, _) = together[0], taps.count == 31 else {
                    Issue.record("\(name), blocks of \(blockSize): one direct FIR of 31 taps was due (F3), not \(together)")
                    continue
                }
                let fusedRun = try await output(of: fused, blockSize: blockSize)
                let apartRun = try await output(of: apart, blockSize: blockSize)
                #expect(fusedRun.generation == 1 && apartRun.generation == 1, "\(name), blocks of \(blockSize): the update was one of values")
                let update = fusedRun.updated, settled = update + 480 + (changedFirst == a ? 0 : 15)
                expectClose(Array(fusedRun.samples[..<update]), Array(apartRun.samples[..<update]), .deviationBelow(decibels: -100),
                            "\(name), blocks of \(blockSize): before the update")
                expectClose(Array(fusedRun.samples[settled...]), Array(apartRun.samples[settled...]), .deviationBelow(decibels: -100),
                            "\(name), blocks of \(blockSize): once the change has passed through")
                let fade = zip(fusedRun.samples[update ..< settled], apartRun.samples[update ..< settled]).map { abs(Double($0) - Double($1)) }.max() ?? 0
                // The Core target's tests print their figures (`ProcessorCostTests`); no bound is claimed.
                let label = changedFirst == a ? "Core F3 fused against unfused during a fade of taps, absolute"
                    : "Core F3 fused against unfused during a fade of both filters' taps, absolute"
                print("[measured] \(label), blocks of \(blockSize): \(fade)")
            }
        }
    }
}
