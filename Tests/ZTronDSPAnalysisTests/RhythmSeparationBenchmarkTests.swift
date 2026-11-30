import Accelerate
import Testing
import ZTronDSPCore
@testable import ZTronDSPAnalysis
import ZTronDSPDesign
import ZTronDSPTesting

/// BL-5 and BL-9 (WP-513 … 532, WP-612): the rhythm and separation batch, benchmarked so that later work has a
/// baseline. PERF-1 asks for a benchmark only behind a performance claim, and these workloads make none: no row is
/// held against a budget of §5.7, and no baseline holds them yet. Recorded when the run records benchmarks
/// (`Scripts/benchmarks.sh`); without recording, each workload runs once. The last three rows time `vDSP_vswmax`, the
/// sliding maximum of `OnsetStrength`, at three widths: how its cost grows with the width (BL-9).
@Suite("Rhythm and separation benchmarks (BL-5, BL-9)", .serialized)
struct RhythmSeparationBenchmarkTests {
    @Test func theBatchIsBenchmarked() throws {
        let recording = Benchmark.isRecording
        let samples = recording ? 11 : 1, warmUp = recording ? 2 : 0, iterations = recording ? 5 : 1
        let format = SignalFormat(sampleRate: 48_000)
        // 2 s at 48 kHz of a harmonic tone at 220 Hz: 16 partials of amplitude 1/k, scaled by 0.3.
        let signal = TestSignal.harmonic(fundamental: 220, amplitudes: (1 ... 16).map { 1 / Double($0) }, sampleRate: 48_000, count: 96_000)
            .map { $0 * 0.3 }
        // A tempogram's window holds 384 values of the curve, one per hop of 512 samples: 2 s give 184, and no column.
        // Its two rows run over 10 s of the same tone.
        let long = TestSignal.harmonic(fundamental: 220, amplitudes: (1 ... 16).map { 1 / Double($0) }, sampleRate: 48_000, count: 480_000)
            .map { $0 * 0.3 }
        /// Frames of `frame` samples every `hop` in causal framing, of `count` samples.
        func frames(_ frame: Int, _ hop: Int, of count: Int = 96_000) -> Int { (count - frame) / hop + 1 }

        // WP-513: the one-shot convolution by each method.
        let x = Array(signal[..<1_024]), h = TestSignal.whiteNoise(count: 255, seed: 513)
        for strategy in [ConvolutionStrategy.direct, .fft, .partitioned] {
            #expect(try DSP.convolve(x, h, strategy: strategy).count == 1_278, "analysis.convolve.1024-255.\(strategy)")
        }
        // WP-515: the autocorrelation step.
        let lags = CountingSink<Lags>()
        let autocorrelation: Pipeline<Samples, Samples> = Pipeline { Tap { Autocorrelation(window: 2_048, hop: 512, maxLag: 1_024); Emit(to: lags) } }
        try autocorrelation.run(on: signal, format: format, blockSize: 512)
        #expect(lags.frames == frames(2_048, 512), "analysis.autocorrelation.2048-512-lag-1024: \(lags.frames) frames")
        // WP-516: the stage, by the plan's direct FIR and by its partitioned FIR.
        let short = TestSignal.whiteNoise(count: 31, seed: 516).map { $0 / 31 }, longKernel = TestSignal.whiteNoise(count: 4_096, seed: 516).map { $0 / 4_096 }
        let convolve31: Pipeline<Samples, Samples> = Pipeline { Convolve(kernel: short) }
        let convolve4096: Pipeline<Samples, Samples> = Pipeline { Convolve(kernel: longKernel) }
        for (name, pipeline) in [("analysis.convolve-stage.31", convolve31), ("analysis.convolve-stage.4096", convolve4096)] {
            let output = try pipeline.process(signal, format: format, blockSize: 512)
            #expect(output.count == signal.count && output.contains { $0 != 0 }, "\(name): \(output.count) samples")
        }
        // WP-525, 526, 527: the onset strength, and the two tempograms after it.
        let novelty = CountingSink<Novelty>(), autocorrelationTempo = CountingSink<TempoSpectrum>(), fourierTempo = CountingSink<TempoSpectrum>()
        let onset: Pipeline<Samples, Samples> = Pipeline {
            Tap { STFT(frame: 2_048, hop: 512); Power(); MelScale(bands: 128); Decibels(); OnsetStrength(); Emit(to: novelty) }
        }
        let autocorrelationTempogram: Pipeline<Samples, Samples> = Pipeline {
            Tap { STFT(frame: 2_048, hop: 512); Power(); MelScale(bands: 128); Decibels(); OnsetStrength(); Tempogram(.autocorrelation); Emit(to: autocorrelationTempo) }
        }
        let fourierTempogram: Pipeline<Samples, Samples> = Pipeline {
            Tap { STFT(frame: 2_048, hop: 512); Power(); MelScale(bands: 128); Decibels(); OnsetStrength(); Tempogram(.fourier); Emit(to: fourierTempo) }
        }
        try onset.run(on: signal, format: format, blockSize: 512)
        #expect(novelty.frames == frames(2_048, 512), "analysis.onset-strength.128: \(novelty.frames) values")
        try autocorrelationTempogram.run(on: long, format: format, blockSize: 512)
        try fourierTempogram.run(on: long, format: format, blockSize: 512)
        let columns = frames(2_048, 512, of: long.count) - 384 + 1
        #expect(autocorrelationTempo.frames == columns && fourierTempo.frames == columns,
                "analysis.tempogram.*.384: \(autocorrelationTempo.frames) and \(fourierTempo.frames) columns, \(columns) expected")
        // WP-529, 530: the medians of the CPU lanes over the magnitudes of the signal, and the soft mask over them.
        let spectra = try Pipeline { STFT(frame: 2_048, hop: 512); Magnitude() }.process(signal, format: format, blockSize: 512)
        #expect(spectra.count == frames(2_048, 512) && spectra.allSatisfy { $0.count == 1_025 }, "\(spectra.count) frames of magnitudes")
        let magnitudes = spectra.flatMap { $0 }, frameCount = spectra.count
        let median = SelectionNetworkMedian()
        let harmonicMedian = try median.filter(magnitudes, rowCount: 1_025, kernel: 17, along: .time)
        let percussiveMedian = try median.filter(magnitudes, rowCount: 1_025, kernel: 17, along: .frequency)
        #expect(harmonicMedian.count == magnitudes.count && percussiveMedian.count == magnitudes.count, "analysis.median-lanes.17-1025")
        let function = try SoftMask().makeMask(binCount: 1_025)
        var shares = [Float](repeating: 0, count: magnitudes.count)
        /// The soft mask of the harmonic medians against the percussive ones, frame by frame.
        func maskAll() {
            harmonicMedian.withUnsafeBufferPointer { component in
                percussiveMedian.withUnsafeBufferPointer { competitor in
                    shares.withUnsafeMutableBufferPointer { mask in
                        guard let c = component.baseAddress, let k = competitor.baseAddress, let m = mask.baseAddress else { return }
                        var frame = 0
                        while frame < frameCount {
                            function.mask(c + frame * 1_025, against: k + frame * 1_025, margin: 1, floor: 1e-10, into: m + frame * 1_025, count: 1_025)
                            frame += 1
                        }
                    }
                }
            }
        }
        maskAll()
        #expect(shares.contains { $0 > 0 } && shares.allSatisfy { $0 >= 0 && $0 <= 1 }, "analysis.mask.soft-2.1025")
        // WP-531a, 531b, 532: the live step, the offline separation, the recipe.
        let separated = CountingSink<Spectrum<LinearFrequency, ComplexValues>>()
        let harmonicPercussive: Pipeline<Samples, Samples> = Pipeline {
            Tap { STFT(frame: 2_048, hop: 512); HarmonicPercussive(select: .harmonic, timeKernel: 17, frequencyKernel: 17); Emit(to: separated) }
        }
        try harmonicPercussive.run(on: signal, format: format, blockSize: 512)
        #expect(separated.frames == frames(2_048, 512), "analysis.harmonic-percussive.17-17: \(separated.frames) frames")
        /// The harmonic component of the magnitudes, offline, on the CPU lanes.
        func offline() throws(DSPError) -> [Float] {
            try OfflineSeparation(
                magnitudes, binCount: 1_025, timeKernel: 17, frequencyKernel: 17, mask: SoftMask(), harmonicMargin: 1, percussiveMargin: 1, floor: 1e-10,
                median: SelectionNetworkMedian(), crossovers: .shipped, checkpoint: nil
            ).masked(.harmonic, applied: true, checkpoint: nil)
        }
        #expect(try offline().count == magnitudes.count, "analysis.harmonic-percussive.offline.17-17")
        let hpss: Pipeline<Samples, Samples> = Pipeline { HPSS(select: .harmonic) }
        let component = try hpss.process(signal, format: format, blockSize: 512)
        // The recipe returns the samples its frames cover: 184 frames of 2 048 every 512, 95 744 of the 96 000.
        let covered = (frames(2_048, 512) - 1) * 512 + 2_048
        #expect(component.count == covered && component.contains { $0 != 0 }, "analysis.hpss.2048-512-31-31: \(component.count) samples, \(covered) expected")
        // BL-9: the sliding maximum of OnsetStrength, 131 072 outputs at widths 3, 9 and 81.
        let outputs = 131_072
        let curve = TestSignal.whiteNoise(count: outputs + 80, seed: 525)
        var maxima = [Float](repeating: 0, count: outputs)
        /// `vDSP_vswmax` of the curve over windows of `width`.
        func slide(_ width: Int) {
            curve.withUnsafeBufferPointer { input in
                maxima.withUnsafeMutableBufferPointer { output in
                    guard let source = input.baseAddress, let target = output.baseAddress else { return }
                    vDSP_vswmax(source, 1, target, 1, vDSP_Length(outputs), vDSP_Length(width))
                }
            }
        }
        for width in [3, 9, 81] {
            slide(width)
            let first = curve[0 ..< width].max() ?? 0, last = curve[outputs - 1 ..< outputs - 1 + width].max() ?? 0
            #expect(maxima[0] == first && maxima[outputs - 1] == last, "analysis.onset-strength.vswmax.131072-\(width)")
        }

        var results: [BenchmarkResult] = []
        /// Times `body` under `name`.
        func measure(_ name: String, _ body: () -> Void) {
            results.append(Benchmark.measure(name, warmUp: warmUp, samples: samples, iterations: iterations, body))
        }
        measure("analysis.convolve.1024-255.direct") { Benchmark.blackHole(try? DSP.convolve(x, h, strategy: .direct)) }
        measure("analysis.convolve.1024-255.fft") { Benchmark.blackHole(try? DSP.convolve(x, h, strategy: .fft)) }
        measure("analysis.convolve.1024-255.partitioned") { Benchmark.blackHole(try? DSP.convolve(x, h, strategy: .partitioned)) }
        measure("analysis.autocorrelation.2048-512-lag-1024") { Benchmark.blackHole(try? autocorrelation.run(on: signal, format: format, blockSize: 512)) }
        measure("analysis.convolve-stage.31") { Benchmark.blackHole(try? convolve31.run(on: signal, format: format, blockSize: 512)) }
        measure("analysis.convolve-stage.4096") { Benchmark.blackHole(try? convolve4096.run(on: signal, format: format, blockSize: 512)) }
        measure("analysis.onset-strength.128") { Benchmark.blackHole(try? onset.run(on: signal, format: format, blockSize: 512)) }
        measure("analysis.tempogram.autocorrelation.384") { Benchmark.blackHole(try? autocorrelationTempogram.run(on: long, format: format, blockSize: 512)) }
        measure("analysis.tempogram.fourier.384") { Benchmark.blackHole(try? fourierTempogram.run(on: long, format: format, blockSize: 512)) }
        measure("analysis.median-lanes.17-1025") { Benchmark.blackHole(try? median.filter(magnitudes, rowCount: 1_025, kernel: 17, along: .time)) }
        measure("analysis.median-lanes.31-1025") { Benchmark.blackHole(try? median.filter(magnitudes, rowCount: 1_025, kernel: 31, along: .time)) }
        measure("analysis.mask.soft-2.1025") { maskAll() }
        measure("analysis.harmonic-percussive.17-17") { Benchmark.blackHole(try? harmonicPercussive.run(on: signal, format: format, blockSize: 512)) }
        measure("analysis.harmonic-percussive.offline.17-17") { Benchmark.blackHole(try? offline()) }
        measure("analysis.hpss.2048-512-31-31") { Benchmark.blackHole(try? hpss.run(on: signal, format: format, blockSize: 512)) }
        for width in [3, 9, 81] {
            measure("analysis.onset-strength.vswmax.131072-\(width)") { slide(width) }
        }
        Benchmark.record(results)
        for result in results { print("measured BL-5: \(result.name): median \(result.median) ns, least \(result.minimum) ns") }
        #expect(results.map { $0.name } == [
            "analysis.convolve.1024-255.direct", "analysis.convolve.1024-255.fft", "analysis.convolve.1024-255.partitioned",
            "analysis.autocorrelation.2048-512-lag-1024", "analysis.convolve-stage.31", "analysis.convolve-stage.4096", "analysis.onset-strength.128",
            "analysis.tempogram.autocorrelation.384", "analysis.tempogram.fourier.384", "analysis.median-lanes.17-1025", "analysis.median-lanes.31-1025",
            "analysis.mask.soft-2.1025", "analysis.harmonic-percussive.17-17", "analysis.harmonic-percussive.offline.17-17", "analysis.hpss.2048-512-31-31",
            "analysis.onset-strength.vswmax.131072-3", "analysis.onset-strength.vswmax.131072-9", "analysis.onset-strength.vswmax.131072-81",
        ])
        #expect(results.allSatisfy { $0.median > 0 })
    }
}
