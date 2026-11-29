import Testing
import ZTronDSPCore
@testable import ZTronDSPDesign
import ZTronDSPTesting

/// BL-3 (WP-433, WP-439): the design target's two costly calls, benchmarked. Recorded when the
/// run records benchmarks (`Scripts/benchmarks.sh`, PERF-1); without recording, each workload
/// runs once. No row is held against a budget of §5.7, and no baseline holds them yet.
@Suite("Design benchmarks (BL-3)", .serialized)
struct DesignBenchmarkTests {
    /// The design both workloads take: an order-8 Butterworth band-pass at 48 kHz.
    private static let bandPass = BandPass(.butterworth, from: .hertz(500), to: .hertz(2_000), order: 8)

    /// Compiling a pipeline of the band-pass under `.automatic`, which measures the precision
    /// of its cascade (REAL-3), as an attachment compiles it; and the analysis of the same
    /// design, the work that `analysis(sampleRate:)` runs on the background executor.
    @Test func theDesignTargetIsBenchmarked() throws {
        let recording = Benchmark.isRecording
        let samples = recording ? 11 : 1, warmUp = recording ? 2 : 0, iterations = recording ? 5 : 1
        let pipeline = Pipeline { Self.bandPass }
        let format = SignalFormat(sampleRate: 48_000)
        let system = IIRSystem { Self.bandPass }
        // Each workload is called once outside the timing, where a failure is seen: the plan
        // compiles, and its cascade runs in the precision the analysis recommends.
        let first = try DrivenPipeline(pipeline, format: format, blockSize: 512, crossovers: .shipped)
        first.finish()
        let report = try SystemAnalysis.analyse(system, sampleRate: 48_000)
        guard case .biquad(_, let chosen)? = try loweredKernels(pipeline).first else {
            Issue.record("the band-pass did not lower to a cascade")
            return
        }
        #expect(report.order == 16 && chosen == report.recommendedPrecision)

        var results: [BenchmarkResult] = []
        results.append(Benchmark.measure("design.compile.automatic-precision.order8", warmUp: warmUp, samples: samples, iterations: iterations) {
            guard let driven = try? DrivenPipeline(pipeline, format: format, blockSize: 512, crossovers: .shipped) else { return }
            driven.finish()
            Benchmark.blackHole(driven)
        })
        results.append(Benchmark.measure("design.analysis.order8", warmUp: warmUp, samples: samples, iterations: iterations) {
            Benchmark.blackHole(try? SystemAnalysis.analyse(system, sampleRate: 48_000))
        })
        Benchmark.record(results)
        #expect(results.map { $0.name } == ["design.compile.automatic-precision.order8", "design.analysis.order8"])
        #expect(results.allSatisfy { $0.median > 0 })
    }
}
