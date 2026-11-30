import Foundation
import Testing
import ZTronDSPAnalysis
@testable import ZTronDSPCore
import ZTronDSPTesting

/// RT-3's second half on the stock full-analysis pipeline (WP-541, GA-1): a plan is "freed when it is retired, off the
/// analysis thread". The audit of `FullAnalysisAuditTests` runs the engine's own threads and imports nothing
/// `@testable`; here the plan is turned by hand, block by block, as the analysis thread turns it, and the control
/// context's service is run as that context runs it, so that the exchange falls inside the audited turns whatever the
/// host's load.
@Suite("Full-analysis retirement (RT-3)", .serialized)
struct FullAnalysisRetirementTests {
    @Test(.disabled(if: AllocationAudit.isUnderThreadSanitizer, "the sanitizer's allocator hides the heap from the probe"))
    func aRetiredPlanOfTheStockFullAnalysisIsFreedOffTheThreadThatRanIt() async throws {
        let rig = SessionRig(blockSize: 512)
        let outputs = FullAnalysisOutputs(), probe = AuditProbe(warmUp: .max, audited: 0)   // its own audit never opens
        let session = try await rig.start(FullAnalysisAuditTests.fullAnalysis(into: outputs, probe: probe))
        let runner = try #require(rig.engine.core.rootRunners().first)
        let block = try AudioBuffer(channels: [TestSignal.whiteNoise(count: 512, seed: 541, amplitude: 0.25)])
        func turns(_ count: Int) {
            var turned = 0
            while turned < count {
                rig.source.write(block.block())
                _ = runner.turn(now: 0)
                turned += 1
            }
        }
        turns(640)                                  // every history full, every ring wrapped (as the audit's warm-up)
        weak let retired: ExecutionPlan? = try rig.engine.core.control.sync { session.core.installedPlan }
        try await session.update(FullAnalysisAuditTests.fullAnalysis(into: outputs, probe: probe, component: .percussive))
        // The thread that runs the plan takes the new one, pre-rolls it, fades it in and retires the old one.
        let counts = try countAllocations { turns(200) }
        #expect(counts.allocations == 0 && counts.deallocations == 0, "the exchange, on the thread that runs the plan: \(counts)")
        #expect(session.core.runner.installedGeneration == 2 && !session.core.runner.isInTransition)
        #expect(retired != nil, "retired, the old plan is still held: that thread did not free it")
        rig.engine.core.runTurn(now: 0)             // the control context's service books the exchange
        rig.engine.core.flush()
        #expect(retired == nil, "the control context freed the retired plan")
        weak let last: ExecutionPlan? = try rig.engine.core.control.sync { session.core.installedPlan }
        session.detach()
        rig.engine.core.flush()
        #expect(last == nil, "detached, the plan is freed by the control context")
    }
}
