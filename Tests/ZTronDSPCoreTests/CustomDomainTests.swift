import Testing
import ZTronDSPCore
import ZTronDSPTesting

// A port of Verifier A's probes of WP-110a (A-21). Under CR-036 a domain of the app's own leaves
// `tag` to the default, so the probes' two lines that wrote `.custom("…")` by hand are gone. The
// domains are internal and at file scope, so that `String(reflecting:)` gives
// `ZTronDSPCoreTests.<Name>`; a private type gives "(unknown context …)".

/// A loudness curve of the app's own: four real values per block.
enum AppLoudness: RealVectorDomain {}
/// A control signal of the app's own: one value per block, which sequence stages may follow.
enum AppControl: SampledSequence, ScalarValuedDomain {}
/// A domain that writes its own tag, and so keeps it.
enum HandTagged: RealVectorDomain { static var tag: DomainTag { .custom("Hand") } }

/// Four real values per block: the block's mean square times 1, 2, 3 and 4.
struct AppLoudnessStep: PipelineStage {
    typealias Input = Samples
    typealias Output = AppLoudness

    func lower(_ context: inout LoweringContext) throws(DSPError) {
        context.emit(.analysis(AnalysisStep(name: "AppLoudnessStep", key: self, output: .real(count: 4), scope: .axis(.indices(count: 4))) {
            () throws(DSPError) -> any AnalysisNode in AppLoudnessNode()
        }))
    }
}

final class AppLoudnessNode: AnalysisNode {
    var latencyFrames: Int { 0 }
    var settlingFrames: Int { 0 }

    func process(_ input: FrameView, _ output: inout FrameWriter) {
        guard let block = input.samples, block.frameCount > 0 else { return }
        let values = output.real
        let level = Vector.meanSquare(UnsafePointer(block.channel(0)), count: block.frameCount)
        var index = 0
        while index < 4 {
            values[index] = level * Float(index + 1)
            index += 1
        }
        output.emit(count: 4)
    }

    func reset() {}
}

/// One value per block, its largest sample: a sequence at the rate of the blocks.
struct AppControlStep: PipelineStage {
    typealias Input = Samples
    typealias Output = AppControl

    func lower(_ context: inout LoweringContext) throws(DSPError) {
        let rate = context.environment.sampleRate / Double(context.environment.blockSize)
        context.emit(.analysis(AnalysisStep(name: "AppControlStep", key: self, output: .scalar, scope: .featureSequence(rate: rate)) {
            () throws(DSPError) -> any AnalysisNode in AppControlNode()
        }))
    }
}

final class AppControlNode: AnalysisNode {
    var latencyFrames: Int { 0 }
    var settlingFrames: Int { 0 }

    func process(_ input: FrameView, _ output: inout FrameWriter) {
        guard let block = input.samples, block.frameCount > 0 else { return }
        output.emit(scalar: ScalarFrame(value: Vector.maximum(UnsafePointer(block.channel(0)), count: block.frameCount), confidence: 1))
    }

    func reset() {}
}

/// ORD-2: "Tier 1 and tier 2 MUST agree", for a domain defined outside the package (A-21).
@Suite("A domain of the app's own (§5.2, ORD-2, CR-036)")
struct CustomDomainTests {
    @Test func theTagOfADomainOfTheAppsOwnSaysWhatItsTypeSays() {
        #expect(AppLoudness.tag == .custom("ZTronDSPCoreTests.AppLoudness", sampledSequence: false, realVector: true, scalarValued: false))
        #expect(AppLoudness.tag.frameKind == .real)
        #expect(AppControl.tag == .custom("ZTronDSPCoreTests.AppControl", sampledSequence: true, realVector: false, scalarValued: true))
        #expect(AppControl.tag.frameKind == .scalar)
        // What the rules read from the tag (tier 2) is what the compiler reads from the type (tier 1).
        #expect((AppLoudness.tag.isSampledSequence, AppLoudness.tag.isRealVector, AppLoudness.tag.isScalarValued) == (false, true, false))
        #expect((AppControl.tag.isSampledSequence, AppControl.tag.isRealVector, AppControl.tag.isScalarValued) == (true, false, true))
        // A tag the domain writes is kept, with the answers it gives.
        #expect(HandTagged.tag == .custom("Hand"))
        #expect(!HandTagged.tag.isRealVector)
        #expect(AppLoudness.tag.description == "ZTronDSPCoreTests.AppLoudness")
    }

    @Test func aPipelineOverADomainOfTheAppsOwnRunsAsItCompiles() throws {
        let samples = TestSignal.whiteNoise(count: 2_048, seed: 7)
        let format = SignalFormat(sampleRate: 48_000)
        // A real-vector domain of the app's own into a heat map (tier 1: `emit(to: HeatmapFeed)`).
        #expect(throws: Never.self) { try Pipeline { AppLoudnessStep() }.emit(to: HeatmapFeed(history: 16)).run(on: samples, format: format) }
        // A sequence stage behind a sampled sequence of the app's own (tier 1: `Output: SampledSequence`).
        let values = try Pipeline { AppControlStep() }.process(samples, format: format, blockSize: 512)
        let halved = try Pipeline { AppControlStep() }.testGain(0.5).process(samples, format: format, blockSize: 512)
        let halves = halved.map { (frame: ScalarFrame) -> Float in frame.value }
        let expected = values.map { (frame: ScalarFrame) -> Float in frame.value / 2 }
        #expect(halved.count == 4 && values.count == 4, "one value per block of 512: \(halved.count), \(values.count)")
        #expect(halves == expected, "the gain halves each value exactly")
    }
}
