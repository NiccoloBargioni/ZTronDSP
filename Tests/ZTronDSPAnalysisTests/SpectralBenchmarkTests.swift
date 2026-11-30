import Testing
import ZTronDSPCore
@testable import ZTronDSPAnalysis
import ZTronDSPTesting

/// A-14 and B-14 (WP-502 … 536): the spectral front end, benchmarked so that later work has a
/// baseline. PERF-1 asks for a benchmark only behind a performance claim, and these steps make
/// none: no row is held against a budget of §5.7, and no baseline holds them yet. Recorded when
/// the run records benchmarks (`Scripts/benchmarks.sh`); without recording, each workload runs
/// once.
@Suite("Spectral front-end benchmarks (A-14, B-14)", .serialized)
struct SpectralBenchmarkTests {
    /// Every workload: the framer alone, then pipelines run through `run(on:format:blockSize:)` in
    /// blocks of 512, so that each figure includes one compile; the last row is that compile alone.
    @Test func theSpectralFrontEndIsBenchmarked() throws {
        let recording = Benchmark.isRecording
        let samples = recording ? 11 : 1, warmUp = recording ? 2 : 0, iterations = recording ? 5 : 1
        let format = SignalFormat(sampleRate: 48_000)
        // 2 s at 48 kHz of a harmonic tone at 220 Hz: 16 partials of amplitude 1/k, scaled by 0.3.
        let signal = TestSignal.harmonic(fundamental: 220, amplitudes: (1 ... 16).map { 1 / Double($0) }, sampleRate: 48_000, count: 96_000)
            .map { $0 * 0.3 }
        /// Frames of `frame` samples every `hop` in causal framing.
        func frames(_ frame: Int, _ hop: Int) -> Int { (signal.count - frame) / hop + 1 }

        let framer = try Framer(frameSize: 2_048, hopSize: 512)
        /// Feeds the framer the signal in blocks of 512 and takes every frame; returns how many.
        func frameAll() -> Int {
            framer.reset()
            var taken = 0
            signal.withUnsafeBufferPointer { buffer in
                guard let base = buffer.baseAddress else { return }
                var start = 0
                while start < buffer.count {
                    let count = Swift.min(512, buffer.count - start)
                    var offset = 0
                    while offset < count {
                        offset += framer.append(base + start + offset, count: count - offset)
                        while let frame = framer.frame {
                            Benchmark.blackHole(frame)
                            taken += 1
                            framer.advance()
                        }
                    }
                    start += count
                }
            }
            return taken
        }

        typealias Workload = (name: String, pipeline: Pipeline<Samples, Samples>, emitted: () -> Int, frames: Int)
        var pipelines: [Workload] = []
        let stft = CountingSink<Spectrum<LinearFrequency, ComplexValues>>()
        let stftPipeline: Pipeline<Samples, Samples> = Pipeline { Tap { STFT(frame: 2_048, hop: 512); Emit(to: stft) } }
        pipelines.append((name: "analysis.stft.2048-512", pipeline: stftPipeline, emitted: { stft.frames }, frames: frames(2_048, 512)))
        let inverse = CountingSink<Samples>()
        let inversePipeline: Pipeline<Samples, Samples> = Pipeline { Tap { STFT(frame: 1_024, hop: 256); InverseSTFT(); Emit(to: inverse) } }
        // The inverse writes a block for each frame, after its delay of 768 zeros in blocks of one hop.
        let preroll = (InverseSTFT.delay(frame: 1_024, hop: 256, alignment: .causal).total + 255) / 256
        pipelines.append((name: "analysis.inverse-stft.1024-256", pipeline: inversePipeline, emitted: { inverse.frames }, frames: frames(1_024, 256) + preroll))
        let level = CountingSink<Scalar>()
        let levelPipeline: Pipeline<Samples, Samples> = Pipeline { Tap { Level(.rms); Emit(to: level) } }
        // The default window of 50 ms and hop of 10 ms: 2 400 and 480 samples.
        pipelines.append((name: "analysis.level.rms", pipeline: levelPipeline, emitted: { level.frames }, frames: frames(2_400, 480)))
        let centroid = CountingSink<Scalar>()
        let centroidPipeline: Pipeline<Samples, Samples> = Pipeline {
            Tap { STFT(frame: 2_048, hop: 512, normalization: .amplitude); Power(); SpectralCentroid(); Emit(to: centroid) }
        }
        pipelines.append((name: "analysis.spectral-centroid.2048-512", pipeline: centroidPipeline, emitted: { centroid.frames }, frames: frames(2_048, 512)))
        let cepstrum = CountingSink<Quefrency>()
        let cepstrumPipeline: Pipeline<Samples, Samples> = Pipeline { Tap { STFT(frame: 4_096, hop: 512); Cepstrum(.real); Emit(to: cepstrum) } }
        pipelines.append((name: "analysis.cepstrum.real-4096-512", pipeline: cepstrumPipeline, emitted: { cepstrum.frames }, frames: frames(4_096, 512)))
        let coefficients = CountingSink<MelCepstrum>()
        let coefficientsPipeline: Pipeline<Samples, Samples> = Pipeline {
            Tap { STFT(frame: 2_048, hop: 512); Power(); MelScale(bands: 40); Decibels(); CepstralCoefficients(count: 13); Emit(to: coefficients) }
        }
        pipelines.append((name: "analysis.cepstral-coefficients.13", pipeline: coefficientsPipeline, emitted: { coefficients.frames }, frames: frames(2_048, 512)))
        let mel = CountingSink<Spectrum<MelFrequency, PowerValues>>()
        let melPipeline: Pipeline<Samples, Samples> = Pipeline { Tap { STFT(frame: 2_048, hop: 512); Power(); MelScale(bands: 128); Emit(to: mel) } }
        pipelines.append((name: "analysis.mel.128", pipeline: melPipeline, emitted: { mel.frames }, frames: frames(2_048, 512)))
        let compiled = CountingSink<Spectrum<LinearFrequency, ComplexValues>>()
        let compile: Pipeline<Samples, Samples> = Pipeline { Tap { STFT(frame: 2_048, hop: 512); Emit(to: compiled) } }

        // Each workload once outside the timing, where a failure is seen: the frames it gives.
        #expect(frameAll() == frames(2_048, 512), "analysis.framer.2048-512")
        for workload in pipelines {
            let before = workload.emitted()
            try workload.pipeline.run(on: signal, format: format, blockSize: 512)
            #expect(workload.emitted() - before == workload.frames, "\(workload.name): \(workload.emitted() - before) frames")
        }
        try compile.run(on: [], format: format, blockSize: 512)
        #expect(compiled.frames == 0, "the compile alone runs no frame")

        var results: [BenchmarkResult] = []
        results.append(Benchmark.measure("analysis.framer.2048-512", warmUp: warmUp, samples: samples, iterations: iterations) {
            Benchmark.blackHole(frameAll())
        })
        for workload in pipelines {
            results.append(Benchmark.measure(workload.name, warmUp: warmUp, samples: samples, iterations: iterations) {
                Benchmark.blackHole(try? workload.pipeline.run(on: signal, format: format, blockSize: 512))
            })
        }
        results.append(Benchmark.measure("analysis.compile.stft.2048-512", warmUp: warmUp, samples: samples, iterations: iterations) {
            Benchmark.blackHole(try? compile.run(on: [], format: format, blockSize: 512))
        })
        Benchmark.record(results)
        for result in results { print("measured A-14, B-14: \(result.name): median \(result.median) ns, least \(result.minimum) ns") }
        #expect(results.map { $0.name } == ["analysis.framer.2048-512", "analysis.stft.2048-512", "analysis.inverse-stft.1024-256", "analysis.level.rms",
                                            "analysis.spectral-centroid.2048-512", "analysis.cepstrum.real-4096-512", "analysis.cepstral-coefficients.13",
                                            "analysis.mel.128", "analysis.compile.stft.2048-512"])
        #expect(results.allSatisfy { $0.median > 0 })
    }
}
