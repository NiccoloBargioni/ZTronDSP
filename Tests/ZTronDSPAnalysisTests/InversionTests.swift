import Foundation
import Testing
@testable import ZTronDSPAnalysis
@testable import ZTronDSPCore
import ZTronDSPDesign
import ZTronDSPTesting

/// `InvertibleStage` and `InversionReport` (WP-537), the report of `STFT` (WP-538), and the
/// reports of subsampling, `Decibels`, `Cepstrum` and `CepstralCoefficients` (WP-539).
@Suite("Inversion reports")
struct InversionTests {
    private let noise = TestSignal.gaussianNoise(count: 24_000, seed: 537, standardDeviation: 0.2)

    private func fixture(_ name: String) throws -> (samples: [Float], rate: Double) {
        let golden = try GoldenFile(named: "fixtures", in: .module).require(name)
        return (try golden.floats("samples"), try golden.number("sampleRate"))
    }

    // MARK: An exact pair (WP-537)

    @Test func theReportOfAnExactPairIsExact() async throws {
        let onBackground = Observed()
        let report = try await DSP.inversionReport(ofUpsampling: noise, by: 3, sampleRate: 44_100)
        #expect(report.stage == "Upsample" && report.inverse == "Subsample" && report.conditions.map { $0.name } == ["a finite round trip", "values in the normal range"]
                && report.conditions.allSatisfy { $0.holds } && report.isExactlyInvertible, "no condition of its own: every sample is kept")
        #expect(report.predictedError == 0)
        let measured = try #require(report.measuredError)
        #expect(measured.signalToNoiseRatio == .infinity && measured.largestError == 0 && measured.relativeError == 0 && measured.count == 24_000, "bit for bit")
        #expect(report.roundTrip?.original == noise && report.roundTrip?.reconstruction == noise && report.sampleRate == 44_100)
        await #expect(throws: DSPError.self) { _ = try await DSP.inversionReport(ofUpsampling: noise, by: 0) }

        // A stage outside the package gets the same report through the public protocol, and
        // its work runs on the background executor (BG-1).
        let own = try await Negate(probe: onBackground).inversionReport(for: noise, sampleRate: 48_000)
        #expect(own.stage == "Negate" && own.inverse == "Negate" && own.isExactlyInvertible && own.measuredError?.largestError == 0)
        #expect(own.conditions.map { $0.name } == ["an involution", "a finite round trip", "values in the normal range"] && onBackground.lengths == [1, 1],
                "conditions and round trip, both off the main thread")
        let bare = try await Negate(probe: nil).inversionReport()
        #expect(bare.measuredError == nil && bare.roundTrip == nil && bare.conditions.count == 1, "without a signal: the conditions alone")
    }

    @Test func aReportCanBeCancelledAndRefusesNonsense() async {
        let signal = noise
        let task = Task { try await STFT(frame: 2_048, hop: 512).inversionReport(for: signal + signal + signal + signal, sampleRate: 48_000) }
        task.cancel()
        let result = await task.result
        #expect(throws: DSPError.cancelled) { _ = try result.get() }
        await #expect(throws: DSPError.self) { _ = try await STFT(frame: 2_048, hop: 512).inversionReport(for: signal, sampleRate: 0) }
        await #expect(throws: DSPError.self) { _ = try await STFT(frame: 0, hop: 0).inversionReport() }
        await #expect(throws: DSPError.self) { _ = try await STFT(frame: 1_000, hop: 250).inversionReport(for: signal) }
    }

    @Test func aMeasurementIsWhatItsNameSays() {
        let exact = InversionMeasurement(InversionRoundTrip(original: [1, -2, 3], reconstruction: [1, -2, 3]))
        #expect(exact.signalToNoiseRatio == .infinity && exact.largestError == 0 && exact.relativeError == 0 && exact.count == 3)
        let off = InversionMeasurement(InversionRoundTrip(original: [1, -2, 3, 0], reconstruction: [1, -2, 2.7, 0, 9]))
        expectClose(off.largestError, 0.3, .absolute(1e-6))
        expectClose(off.relativeError, 0.1, .absolute(1e-6))
        expectClose(off.signalToNoiseRatio, 10 * log10(14 / 0.09), .absolute(1e-4))
        #expect(off.count == 4, "the longer array is cut to the shorter")
        // Frames are held against their own maximum (§6.1).
        let frames = InversionMeasurement(InversionRoundTrip(original: [10, 0, 0.1, 0.05], reconstruction: [10, 0.01, 0.1, 0.06], frameLength: 2))
        expectClose(frames.relativeError, 0.1, .absolute(1e-6), "0.01 against 0.1 in the second frame, not against 10")
        let empty = InversionMeasurement(InversionRoundTrip(original: [], reconstruction: []))
        #expect(empty.count == 0 && empty.signalToNoiseRatio == 0 && empty.largestError == 0)
        let silent = InversionMeasurement(InversionRoundTrip(original: [0, 0], reconstruction: [0, 0.5]))
        #expect(silent.relativeError == .infinity && silent.largestError == 0.5)
        // A silent frame's error is held against the whole signal's peak, whatever the other frames give (INV-2, B-3).
        let mixed = InversionMeasurement(InversionRoundTrip(original: [10, 0, 1, 0, 0, 0], reconstruction: [10, 0, 1.1, 0, 0, 5], frameLength: 2))
        #expect(mixed.relativeError == 0.5, "the silent third frame errs by 5 against the peak 10; the second by 0.1 against 1: \(mixed.relativeError)")
        let alone = InversionMeasurement(InversionRoundTrip(original: [1, 0, 0, 0], reconstruction: [1.1, 0, 0, 1], frameLength: 2))
        #expect(alone.relativeError == 1, "the silent second frame errs by 1 against the peak 1: \(alone.relativeError)")
        let report = InversionReport(stage: "A", inverse: "B", conditions: [
            InversionCondition(name: "one", theorem: "", quantity: "", observed: 0, holds: true, margin: 1, predictedError: 0.25),
            InversionCondition(name: "two", theorem: "", quantity: "", observed: 0, holds: false, margin: -1, isNecessary: false, predictedError: 0.5),
            InversionCondition(name: "three", theorem: "", quantity: "", observed: 0, holds: true, margin: 1, predictedError: 0.5),
        ])
        #expect(report.predictedError == 1.25 && report.isExactlyInvertible && report.measuredError == nil, "the sum of what each accounts for")
    }

    // MARK: STFT (WP-538)

    @Test(arguments: [
        STFT(frame: 2_048, hop: 512), STFT(frame: 1_024, hop: 512, window: .hamming), STFT(frame: 1_024, hop: 256, window: .blackman, paddedTo: 2_048),
        STFT(frame: 2_048, hop: 512, window: .kaiser(beta: 8), normalization: .amplitude, alignment: .centered), STFT(frame: 512, hop: 512, window: .rectangular),
        STFT(frame: 1_024, hop: 700), STFT(frame: 1_024, hop: 900, window: .kaiser(beta: 4)),
    ])
    func thePredictedBoundOfAnSTFTIsAtOrAboveTheMeasuredErrorOnTheFixtures(stft: STFT) async throws {
        for name in ["speech", "music"] {
            let (samples, rate) = try fixture(name)
            let report = try await stft.inversionReport(for: samples, sampleRate: rate)
            let measured = try #require(report.measuredError)
            #expect(report.stage == "STFT" && report.inverse == "InverseSTFT" && report.isExactlyInvertible)
            #expect(report.predictedError >= measured.relativeError, "\(name): predicted \(report.predictedError), measured \(measured.relativeError) (SNR \(measured.signalToNoiseRatio) dB)")
            #expect(report.predictedError < 1e-2 && measured.signalToNoiseRatio > 80 && measured.count > 10_000)
            let nonZero = try #require(report.conditions.first { $0.name == "non-zero overlap-add" })
            #expect(nonZero.holds && nonZero.isNecessary && nonZero.margin > 0 && nonZero.observed <= 1 && nonZero.theorem.contains("Griffin & Lim"))
        }
    }

    @Test func theConditionsOfAnSTFTAreItsFrameBounds() async throws {
        let tight = try await STFT(frame: 1_024, hop: 256).inversionReport()
        #expect(tight.conditions.map { $0.name } == ["non-zero overlap-add", "constant overlap-add"] && tight.measuredError == nil)
        #expect(tight.conditions.allSatisfy { $0.holds } && tight.isExactlyInvertible)
        expectClose(tight.conditions[0].observed, 1, .absolute(1e-12), "a Hann window at a quarter-frame hop is a tight frame: A = B")
        expectClose(tight.predictedError, InversionRoundOff.transform(length: 1_024), .relative(1e-9))

        // Not constant, but non-zero: exactly invertible, with round-off amplified by B/A.
        let loose = try await STFT(frame: 1_024, hop: 700).inversionReport()
        let analysis = try await Window.hann.analysis(frame: 1_024, hop: 700)
        #expect(loose.isExactlyInvertible && loose.conditions[0].holds && !loose.conditions[1].holds && !loose.conditions[1].isNecessary)
        expectClose(1 / loose.conditions[0].observed, try #require(analysis.frameBoundRatio), .relative(1e-12), "the same B/A the window analysis reports")
        expectClose(loose.predictedError, InversionRoundOff.transform(length: 1_024) * (try #require(analysis.frameBoundRatio)), .relative(1e-9))
    }

    @Test func aFailingWindowIsReportedNotThrown() async throws {
        // A Hann window at a hop of one frame weighs the samples where frames meet by zero.
        let (samples, rate) = try fixture("music")
        let report = try await STFT(frame: 1_024, hop: 1_024).inversionReport(for: samples, sampleRate: rate)
        let nonZero = try #require(report.conditions.first)
        #expect(!nonZero.holds && nonZero.margin < 0 && !report.isExactlyInvertible && report.predictedError == 1, "the condition fails: reported (INV-3)")
        let measured = try #require(report.measuredError)
        #expect(measured.relativeError <= report.predictedError && measured.relativeError > 1e-3 && measured.signalToNoiseRatio < 60,
                "what the round trip loses is measured: \(measured.relativeError), SNR \(measured.signalToNoiseRatio) dB")
        // The pipeline itself refuses the pair (O-17); the report does not.
        #expect(throws: DSPError.self) { _ = try Pipeline { STFT(frame: 1_024, hop: 1_024); InverseSTFT() }.process(samples, format: SignalFormat(sampleRate: rate)) }
        let gapped = try await STFT(frame: 1_024, hop: 512, window: .custom { $0 < 0.25 ? 1 : 0 }).inversionReport(for: samples, sampleRate: rate)
        #expect(!gapped.isExactlyInvertible && gapped.conditions[0].observed == 0 && (gapped.measuredError?.signalToNoiseRatio ?? 99) < 10)
    }

    @Test func theReportFollowsWhatPrecedesTheStage() async throws {
        let (samples, rate) = try fixture("speech")
        let report = try await STFT(frame: 1_024, hop: 256).inversionReport(for: samples, sampleRate: rate, after: Pipeline { TestGain(0.5) })
        let original = try #require(report.roundTrip?.original)
        #expect(original == Array(samples[1_024 ..< 1_024 + original.count]).map { $0 * 0.5 }, "the round trip is measured on what arrives at the stage")
        #expect((report.measuredError?.signalToNoiseRatio ?? 0) > 100)
    }

    // MARK: Subsampling: the sampling theorem, tested on the signal (WP-539)

    @Test func aBandLimitedFixturePassesTheSamplingTheorem() async throws {
        // Tones below 0.8 of the Nyquist frequency after subsampling by 4: 6 kHz at 48 kHz.
        let signal = TestSignal.sum(TestSignal.sine(frequency: 440, sampleRate: 48_000, count: 48_000, amplitude: 0.4),
                                    TestSignal.sine(frequency: 2_500, sampleRate: 48_000, count: 48_000, amplitude: 0.3, phase: 1),
                                    TestSignal.sine(frequency: 4_700, sampleRate: 48_000, count: 48_000, amplitude: 0.2, phase: 2))
        let report = try await DSP.inversionReport(ofSubsampling: signal, by: 4, sampleRate: 48_000)
        let condition = try #require(report.conditions.first)
        #expect(report.stage == "Subsample" && report.inverse == "Interpolate" && condition.name == "sampling theorem" && condition.theorem.contains("Shannon 1949"))
        #expect(condition.holds && report.isExactlyInvertible && condition.observed <= 1e-10 && condition.margin >= 0, "the share above 6 kHz is \(condition.observed)")
        let measured = try #require(report.measuredError)
        #expect(measured.signalToNoiseRatio > 70 && report.predictedError < 3e-3 && measured.relativeError <= report.predictedError,
                "SNR \(measured.signalToNoiseRatio) dB, predicted \(report.predictedError), measured \(measured.relativeError)")
        // Every phase keeps other samples of the same band-limited signal.
        let shifted = try await DSP.inversionReport(ofSubsampling: signal, by: 4, phase: 3, sampleRate: 48_000)
        #expect(shifted.isExactlyInvertible && (shifted.measuredError?.signalToNoiseRatio ?? 0) > 70 && (shifted.measuredError?.relativeError ?? 1) <= shifted.predictedError)
    }

    @Test(arguments: [(0.3, 0.3), (0.5, 0.05), (0.1, 0.4), (0.4, 0.002)])
    func anAliasingFixtureFailsWithTheAliasedEnergyWithinOneDecibel(inBand: Double, above: Double) async throws {
        // One tone in the band, one above the new Nyquist frequency of 6 kHz: its energy is what aliases.
        let signal = TestSignal.sum(TestSignal.sine(frequency: 1_000, sampleRate: 48_000, count: 48_000, amplitude: inBand),
                                    TestSignal.sine(frequency: 9_000, sampleRate: 48_000, count: 48_000, amplitude: above, phase: 0.7))
        let truth = above * above / (inBand * inBand + above * above)
        let report = try await DSP.inversionReport(ofSubsampling: signal, by: 4, sampleRate: 48_000)
        let condition = try #require(report.conditions.first)
        #expect(!condition.holds && !report.isExactlyInvertible && condition.margin < 0, "the condition fails")
        let deviation = abs(10 * log10(condition.observed / truth))
        #expect(deviation <= 1, "aliased share \(condition.observed), truth \(truth): \(deviation) dB apart")
        // What is lost is the part above and its image: the prediction bounds it, and its RMS is that of both.
        let measured = try #require(report.measuredError)
        #expect(measured.relativeError <= report.predictedError, "measured \(measured.relativeError), predicted \(report.predictedError)")
        expectClose(pow(10, -measured.signalToNoiseRatio / 20), (2 * truth).squareRoot(), .relative(0.15), "measured: \(measured.signalToNoiseRatio) dB")
    }

    @Test func subsamplingByOneLosesNothing() async throws {
        let report = try await DSP.inversionReport(ofSubsampling: noise, by: 1, sampleRate: 48_000)
        #expect(report.isExactlyInvertible && report.conditions[0].observed == 0 && report.measuredError?.largestError == 0)
        await #expect(throws: DSPError.self) { _ = try await DSP.inversionReport(ofSubsampling: noise, by: 0) }
        await #expect(throws: DSPError.self) { _ = try await DSP.inversionReport(ofSubsampling: noise, by: 2, sampleRate: -1) }
        #expect(try SamplingTheorem.shareOfEnergy(of: [], atOrAbove: 0.25, checkpoint: nil) == 0)
        #expect(try SamplingTheorem.shareOfEnergy(of: noise, atOrAbove: 0, checkpoint: nil) == 1)
        expectClose(try SamplingTheorem.shareOfEnergy(of: noise, atOrAbove: 0.25, checkpoint: nil), 0.5, .absolute(0.03), "white noise: half its energy above a quarter of the rate")
    }

    // MARK: Decibels (WP-539)

    @Test func decibelsInvertWhereNoValueIsAtTheFloor() async throws {
        let (samples, rate) = try fixture("music")
        let power = Pipeline { STFT(frame: 1_024, hop: 512); Power() }
        let clean = try await Decibels().inversionReport(for: samples, sampleRate: rate, after: power)
        let condition = try #require(clean.conditions.first)
        #expect(clean.stage == "Decibels" && clean.inverse == "InverseDecibels" && condition.name == "values above the floor")
        #expect(condition.holds && condition.observed == 0 && clean.isExactlyInvertible, "nothing at −160 dB")
        let measured = try #require(clean.measuredError)
        #expect(measured.relativeError <= clean.predictedError && measured.relativeError < 1e-5, "predicted \(clean.predictedError), measured \(measured.relativeError)")
        #expect(clean.roundTrip?.frameLength == 513)

        // A floor inside the signal: the share of bins at it is reported, and they come back as the floor.
        let clamped = try await Decibels(floor: -20).inversionReport(for: samples, sampleRate: rate, after: power)
        let share = try #require(clamped.conditions.first)
        #expect(!share.holds && share.observed > 0.05 && share.observed < 1 && share.margin == -share.observed && !clamped.isExactlyInvertible)
        let lost = try #require(clamped.measuredError)
        #expect(lost.relativeError <= clamped.predictedError && lost.relativeError > 1e-4, "predicted \(clamped.predictedError), measured \(lost.relativeError)")
        // Magnitudes use the other exponent; without a signal there is no condition to evaluate.
        let magnitude = try await Decibels(reference: 2).inversionReport(for: samples, sampleRate: rate, after: Pipeline { STFT(frame: 1_024, hop: 512); Magnitude() })
        #expect(magnitude.isExactlyInvertible && (magnitude.measuredError?.relativeError ?? 1) < 1e-5)
        let bare = try await Decibels().inversionReport(after: power)
        #expect(bare.conditions.isEmpty && bare.measuredError == nil)
        #expect(Decibels(reference: 3).inverse(of: .power) == InverseDecibels(.power, reference: 3))
    }

    /// D1 (A-35, A-NB21; Verifier A's `e19DecibelsReportParametersAndANonFiniteValue`): the
    /// report of a `Decibels` that cannot be attached throws what attaching it throws, with and
    /// without samples; where it can, its prediction is a number.
    @Test func aDecibelReportIsRefusedWhereTheStageIs() async throws {
        let (samples, rate) = try fixture("music")
        let power = Pipeline { STFT(frame: 1_024, hop: 512); Power() }
        let magnitude = Pipeline { STFT(frame: 1_024, hop: 512); Magnitude() }
        func attachError(_ step: Decibels) -> DSPError? {
            do {
                let _: [[Float]] = try Pipeline { STFT(frame: 1_024, hop: 512); Power(); step }.process(Array(samples.prefix(4_096)), format: SignalFormat(sampleRate: rate))
                return nil
            } catch {
                return error
            }
        }
        func reportError(_ step: Decibels, withSamples: Bool) async -> DSPError? {
            do {
                _ = try await step.inversionReport(for: withSamples ? samples : nil, sampleRate: rate, after: power)
                return nil
            } catch {
                return error
            }
        }
        for step in [Decibels(reference: 5e-324), Decibels(floor: 1e39)] {
            guard case .invalidParameter(_, let parameter, let reason)? = attachError(step) else {
                Issue.record("\(step) is refused when attached")
                continue
            }
            for withSamples in [true, false] {
                let error = await reportError(step, withSamples: withSamples)
                guard case .invalidParameter(_, let reported, let why)? = error else {
                    Issue.record("the report of \(step), samples \(withSamples), is refused, not \(error.map { "\($0)" } ?? "made")")
                    continue
                }
                #expect(reported == parameter && why == reason, "\(step), samples \(withSamples): \(reported): \(why), attached \(parameter): \(reason)")
            }
        }
        let loud = try await Decibels(floor: 400).inversionReport(for: samples, sampleRate: rate, after: magnitude)
        #expect(loud.predictedError.isFinite && loud.conditions.count == 3, "\(loud.predictedError)")
    }

    // MARK: Cepstrum (WP-539)

    @Test func theComplexCepstrumInvertsAndTheOthersDoNot() async throws {
        let (samples, rate) = try fixture("music")
        let stft = Pipeline { STFT(frame: 1_024, hop: 512) }
        let complex = try await Cepstrum(.complex).inversionReport(for: samples, sampleRate: rate, after: stft)
        #expect(complex.stage == "Cepstrum" && complex.inverse == "InverseCepstrum")
        #expect(complex.conditions.map { $0.name } == ["the phase is kept", "a finite log spectrum", "a phase unwrapped without ambiguity", "a finite round trip", "values in the normal range"])
        #expect(complex.conditions[0].holds && complex.conditions[1].holds && complex.conditions[1].margin > 0 && complex.isExactlyInvertible)
        #expect(!complex.conditions[2].isNecessary && complex.conditions[2].observed >= 0 && complex.conditions[2].observed <= .pi)
        let measured = try #require(complex.measuredError)
        #expect(measured.relativeError <= complex.predictedError && measured.relativeError <= 1e-5, "predicted \(complex.predictedError), measured \(measured.relativeError)")
        #expect(complex.roundTrip?.frameLength == 2 * 513)

        for kind in [CepstrumKind.real, .power] {
            let report = try await Cepstrum(kind).inversionReport(for: samples, sampleRate: rate, after: stft)
            #expect(!report.conditions[0].holds && !report.isExactlyInvertible && report.predictedError >= 1 && report.measuredError == nil, "the phase is discarded: reported, not thrown")
        }
        let bare = try await Cepstrum(.complex).inversionReport()
        #expect(bare.conditions.count == 1 && bare.isExactlyInvertible && bare.measuredError == nil)
    }

    @Test func binsAtTheFloorOfTheLogarithmAreCounted() async throws {
        // The speech fixture pauses: whole frames of silence, every bin at the floor.
        let (samples, rate) = try fixture("speech")
        let report = try await Cepstrum(.complex).inversionReport(for: samples, sampleRate: rate, after: Pipeline { STFT(frame: 256, hop: 256) })
        let finite = report.conditions[1]
        #expect(!finite.holds && finite.margin <= 0 && finite.quantity.contains("bins are at the floor") && !report.isExactlyInvertible)
        // A floor inside a frame's spectrum loses what lies below it, relative to that frame's maximum.
        let raised = try await Cepstrum(.complex, floor: 0.5).inversionReport(for: samples, sampleRate: rate, after: Pipeline { STFT(frame: 1_024, hop: 512) })
        let measured = try #require(raised.measuredError)
        #expect(!raised.conditions[1].holds && raised.predictedError > 1e-3 && measured.relativeError <= raised.predictedError,
                "predicted \(raised.predictedError), measured \(measured.relativeError)")
        print("measured INV-2: Cepstrum(.complex, floor: 0.5) on the speech fixture, frames of 1 024: predicted \(raised.predictedError), measured \(measured.relativeError)")
    }

    // MARK: Cepstral coefficients (WP-539)

    @Test func cepstralCoefficientsInvertAtFullRank() async throws {
        let (samples, rate) = try fixture("speech")
        let mel = Pipeline { STFT(frame: 2_048, hop: 512); Power(); MelScale(bands: 40); Decibels() }
        let full = try await CepstralCoefficients(count: 40).inversionReport(for: samples, sampleRate: rate, after: mel)
        let rank = try #require(full.conditions.first)
        #expect(full.stage == "CepstralCoefficients" && full.inverse == "InverseCepstralCoefficients" && rank.name == "full rank")
        #expect(rank.holds && rank.margin == 0 && rank.observed == 0 && full.isExactlyInvertible)
        let measured = try #require(full.measuredError)
        #expect(measured.relativeError <= full.predictedError && measured.relativeError < 1e-5, "predicted \(full.predictedError), measured \(measured.relativeError)")

        // Thirteen of forty: the largest error of a frame lies within what the dropped coefficients can make.
        let truncated = try await CepstralCoefficients(count: 13).inversionReport(for: samples, sampleRate: rate, after: mel)
        let dropped = try #require(truncated.conditions.first)
        #expect(!dropped.holds && dropped.margin == -27 && !truncated.isExactlyInvertible && dropped.quantity.contains("13 of 40"))
        let lost = try #require(truncated.measuredError)
        #expect(lost.relativeError <= truncated.predictedError, "measured \(lost.relativeError), predicted \(truncated.predictedError)")
        #expect(lost.relativeError > 0.01)

        // Without a signal the bands are still known from the pipeline; without the pipeline they are not.
        let bare = try await CepstralCoefficients(count: 13).inversionReport(sampleRate: rate, after: mel)
        #expect(bare.conditions.first?.holds == false && bare.measuredError == nil && bare.predictedError == 1)
        await #expect(throws: DSPError.self) { _ = try await CepstralCoefficients(count: 13).inversionReport(for: samples, sampleRate: rate) }
    }

    // MARK: What no stage takes (fix cycle 1 of M5b, D2.4 and D2.5)

    /// The error a report throws, or `nil` when it is made.
    private func reportFailure(_ report: () async throws(DSPError) -> InversionReport) async -> DSPError? {
        do {
            _ = try await report()
            return nil
        } catch {
            return error
        }
    }

    /// D2.4 (A-27, B-23, A-NB12; Verifier A's `t22`, `t23`, `t24`, `t27`, Verifier B's `t539…Largest`):
    /// a factor no rate-changing stage takes is refused by both rate reports before any arithmetic
    /// is done with it.
    @Test(arguments: [Int.max, 1 << 58, 4_097, 0, -1, Int.min], [0, 1])
    func theRateReportsRefuseWhatNoStageTakes(factor: Int, phase: Int) async {
        let signal = Array(noise.prefix(1_024))
        let subsampling = await reportFailure { () async throws(DSPError) -> InversionReport in
            try await DSP.inversionReport(ofSubsampling: signal, by: factor, phase: phase)
        }
        let upsampling = await reportFailure { () async throws(DSPError) -> InversionReport in
            try await DSP.inversionReport(ofUpsampling: signal, by: factor)
        }
        for (name, error) in [("subsampling", subsampling), ("upsampling", upsampling)] {
            guard case .invalidParameter(_, let parameter, let reason)? = error else {
                Issue.record("the \(name) report by \(factor), phase \(phase), is refused with invalidParameter, not \(error.map { "\($0)" } ?? "made")")
                continue
            }
            #expect(parameter == "factor" && reason.contains("between 1 and 4096"), "\(name) by \(factor): \(parameter): \(reason)")
        }
    }

    /// D2.4 (B-24, A-NB13; Verifier A's `t28`, `t30`, Verifier B's `t539UpsamplingSampleRate`): the
    /// upsampling report checks its rate as the subsampling report does, and both refuse a rate
    /// that leaves no Nyquist frequency after the change.
    @Test func theUpsamplingReportChecksItsRate() async throws {
        let short: [Float] = [1, 2, 3]
        for rate in [Double.nan, .infinity, -.infinity, 0, -0.0, -.greatestFiniteMagnitude] {
            let error = await reportFailure { () async throws(DSPError) -> InversionReport in
                try await DSP.inversionReport(ofUpsampling: short, by: 2, sampleRate: rate)
            }
            guard case .invalidParameter(_, let parameter, let reason)? = error else {
                Issue.record("the upsampling report at \(rate) Hz is refused with invalidParameter, not \(error.map { "\($0)" } ?? "made")")
                continue
            }
            #expect(parameter == "sampleRate" && reason.contains("positive and finite"), "\(rate): \(parameter): \(reason)")
        }
        let signal = Array(noise.prefix(1_024))
        let tiny = [
            ("upsampling", await reportFailure { () async throws(DSPError) -> InversionReport in
                try await DSP.inversionReport(ofUpsampling: short, by: 4, sampleRate: 5e-324)
            }),
            ("subsampling", await reportFailure { () async throws(DSPError) -> InversionReport in
                try await DSP.inversionReport(ofSubsampling: signal, by: 4, sampleRate: 5e-324)
            }),
        ]
        for (name, error) in tiny {
            guard case .invalidParameter(_, let parameter, let reason)? = error else {
                Issue.record("the \(name) report at 5e-324 Hz by 4 is refused with invalidParameter, not \(error.map { "\($0)" } ?? "made")")
                continue
            }
            #expect(parameter == "sampleRate" && reason.contains("no Nyquist frequency"), "\(name): \(parameter): \(reason)")
        }
        // The least rate both take at the largest factor: their shared check accepts it, and the reports are made.
        #expect(errorMessage { try RateReport.check(factor: 4_096, sampleRate: 1e-300) } == nil, "1e-300 Hz by 4 096 is a rate both reports take")
        let upsampled = try await DSP.inversionReport(ofUpsampling: short, by: 4_096, sampleRate: 1e-300)
        #expect(upsampled.sampleRate == 1e-300 && upsampled.measuredError?.largestError == 0, "\(upsampled.sampleRate)")
        let subsampled = try await DSP.inversionReport(ofSubsampling: signal, by: 4, sampleRate: 1e-300)
        #expect(subsampled.sampleRate == 1e-300)
    }

    /// D2.4 (A-NB12): a signal that upsampled would pass the 2²⁸ samples a buffer holds is refused
    /// before anything is allocated (CR-024 item 8). The bound itself is checked by arithmetic, not
    /// by a report of 2²⁸ samples, which would need a gigabyte (Rules, Tests).
    @Test func aStretchNoBufferHoldsIsRefused() async throws {
        let refused = Result { () throws(DSPError) -> Int in try RateReport.stretchedCount(of: 65_537, by: 4_096) }
        guard case .failure(.resourceAllocationFailed(let what, _)) = refused else {
            Issue.record("65 537 samples by 4 096 are refused with resourceAllocationFailed, not \(refused)")
            return
        }
        #expect(what.contains("2²⁸"), "\(what)")
        #expect(try RateReport.stretchedCount(of: 65_536, by: 4_096) == 1 << 28, "2²⁸ samples are the most a buffer holds")
        #expect(throws: DSPError.self) { _ = try RateReport.stretchedCount(of: Int.max / 2, by: 3) }
        let error = await reportFailure { () async throws(DSPError) -> InversionReport in
            try await DSP.inversionReport(ofUpsampling: [Float](repeating: 0.5, count: 65_537), by: 4_096)
        }
        guard case .resourceAllocationFailed? = error else {
            Issue.record("the upsampling report of 65 537 samples by 4 096 is refused with resourceAllocationFailed, not \(error.map { "\($0)" } ?? "made")")
            return
        }
        let small = try await DSP.inversionReport(ofUpsampling: Array(noise.prefix(16)), by: 4_096)
        #expect(small.measuredError?.largestError == 0 && small.measuredError?.count == 16, "a stretch a buffer holds is computed")
    }

    /// D2.5 (A-34, A-27; Verifier A's `e17CepstralCoefficientsData`, `t31CepstralCoefficientsCounts`):
    /// the report of `CepstralCoefficients` lowers the stage where it stands first, so a count the
    /// stage refuses, or a position it cannot take, throws what attaching it throws, with and without
    /// a signal.
    @Test func aCoefficientReportIsRefusedWhereTheStageIs() async {
        let samples = Array(noise.prefix(4_096))
        let mel = Pipeline { STFT(frame: 256, hop: 128); Power(); MelScale(bands: 40); Decibels() }
        let power = Pipeline { STFT(frame: 256, hop: 128); Power(); MelScale(bands: 40) }
        func attachError(_ step: CepstralCoefficients) -> DSPError? {
            do {
                let _: [[Float]] = try Pipeline { STFT(frame: 256, hop: 128); Power(); MelScale(bands: 40); Decibels(); step }.process(samples, format: mono48)
                return nil
            } catch {
                return error
            }
        }
        for count in [41, Int.max, 0, -1, Int.min] {
            let step = CepstralCoefficients(count: count)
            guard case .invalidParameter(_, let parameter, let reason)? = attachError(step) else {
                Issue.record("CepstralCoefficients(count: \(count)) is refused when attached")
                continue
            }
            #expect(parameter == "count", "\(count): \(parameter)")
            for withSamples in [true, false] {
                let error = await reportFailure { () async throws(DSPError) -> InversionReport in
                    try await step.inversionReport(for: withSamples ? samples : nil, sampleRate: 48_000, after: mel)
                }
                guard case .invalidParameter(_, let reported, let why)? = error else {
                    Issue.record("the report of CepstralCoefficients(count: \(count)), samples \(withSamples), is refused, not \(error.map { "\($0)" } ?? "made")")
                    continue
                }
                #expect(reported == parameter && why == reason, "\(count), samples \(withSamples): \(reported): \(why), attached \(parameter): \(reason)")
            }
        }
        // After a mel power spectrum without decibels, the order error comes first, whatever the count.
        for withSamples in [true, false] {
            let forty = await reportFailure { () async throws(DSPError) -> InversionReport in
                try await CepstralCoefficients(count: 40).inversionReport(for: withSamples ? samples : nil, sampleRate: 48_000, after: power)
            }
            let largest = await reportFailure { () async throws(DSPError) -> InversionReport in
                try await CepstralCoefficients(count: Int.max).inversionReport(for: withSamples ? samples : nil, sampleRate: 48_000, after: power)
            }
            #expect(forty != nil && "\(largest.map { "\($0)" } ?? "made")" == "\(forty.map { "\($0)" } ?? "made")",
                    "samples \(withSamples): \(largest.map { "\($0)" } ?? "made"), count 40: \(forty.map { "\($0)" } ?? "made")")
        }
    }

    /// D3 (A-NB9; Verifier A's `e13InversionData` and `e19DecibelsReportParametersAndANonFiniteValue`):
    /// a report is made of finite values (NUM-1). A stage's report refuses samples that are not, by
    /// their index, with or without what precedes the stage, and both rate reports a signal that is
    /// not: one +∞ in r05's signal 3, which holds 56 % of its energy at or above 6 kHz, made the
    /// subsampling report read "holds", with a share of 0.
    @Test func aReportOfValuesThatAreNotFiniteIsRefused() async throws {
        let tone = TestSignal.sine(frequency: 1_000, sampleRate: 48_000, count: 8_192, amplitude: 0.5)
        var aliasing = [Float](repeating: 0, count: 48_000)
        for (k, part) in [(3_000.0, 0.2), (12_000.0, 0.2), (20_000.0, 0.1)].enumerated() {
            aliasing = TestSignal.sum(aliasing, TestSignal.sine(frequency: part.0, sampleRate: 48_000, count: 48_000, amplitude: part.1, phase: 0.7 * Double(k)))
        }
        for value in [Float.nan, -Float.nan, .infinity, -.infinity] {
            var spoiledTone = tone, spoiledSignal = aliasing
            spoiledTone[4_096] = value
            spoiledSignal[24_000] = value
            let samples = spoiledTone, signal = spoiledSignal
            let refusals: [(report: String, name: String, index: Int, error: DSPError?)] = [
                ("Decimate(by: 4)", "samples", 4_096, await reportFailure { () async throws(DSPError) -> InversionReport in
                    try await Decimate(by: 4).inversionReport(for: samples, sampleRate: 48_000)
                }),
                ("Decibels() after STFT(256/128) and Power()", "samples", 4_096, await reportFailure { () async throws(DSPError) -> InversionReport in
                    try await Decibels().inversionReport(for: samples, sampleRate: 48_000, after: Pipeline { STFT(frame: 256, hop: 128); Power() })
                }),
                ("subsampling by 4", "signal", 24_000, await reportFailure { () async throws(DSPError) -> InversionReport in
                    try await DSP.inversionReport(ofSubsampling: signal, by: 4, sampleRate: 48_000)
                }),
                ("upsampling by 3", "signal", 24_000, await reportFailure { () async throws(DSPError) -> InversionReport in
                    try await DSP.inversionReport(ofUpsampling: signal, by: 3, sampleRate: 48_000)
                }),
            ]
            for (report, name, index, error) in refusals {
                guard case .invalidParameter(_, let parameter, let reason)? = error else {
                    Issue.record("the report of \(report) with \(value) at \(index) is refused with invalidParameter, not \(error.map { "\($0)" } ?? "made")")
                    continue
                }
                #expect(parameter == name && reason == "\(name)[\(index)] is \(value), not a finite number: a report is made of finite values (NUM-1)",
                        "\(report): \(parameter): \(reason)")
            }
        }
        // The control: the clean signals are reported, and r05's signal 3 fails the theorem.
        let clean = try await DSP.inversionReport(ofSubsampling: aliasing, by: 4, sampleRate: 48_000)
        #expect(clean.conditions.first?.holds == false && (clean.conditions.first?.observed ?? 0) > 0.5, "\(clean.conditions)")
        let decimated = try await Decimate(by: 4).inversionReport(for: tone, sampleRate: 48_000)
        #expect(decimated.measuredError != nil)
    }

    // MARK: Bounds that bound; every rate changer invertible; finite figures (fix cycle 1 of M5b, D9)

    /// The band-limited fixture of `aBandLimitedFixturePassesTheSamplingTheorem`: tones below 0.8 of
    /// the Nyquist frequency after subsampling by 4.
    private static func bandLimited() -> [Float] {
        TestSignal.sum(TestSignal.sine(frequency: 440, sampleRate: 48_000, count: 48_000, amplitude: 0.4),
                       TestSignal.sine(frequency: 2_500, sampleRate: 48_000, count: 48_000, amplitude: 0.3, phase: 1),
                       TestSignal.sine(frequency: 4_700, sampleRate: 48_000, count: 48_000, amplitude: 0.2, phase: 2))
    }

    /// D9.1 (A-28, A-NB7; Verifier A's `r05InversionTruth`): `Subsample` is an invertible stage, undone
    /// by the stock interpolator, and the function form returns its report.
    @Test func subsampleIsUndoneByItsInterpolator() async throws {
        let signal = Self.bandLimited()
        #expect(Subsample(by: 4, phase: 3).inverse == Interpolate(by: 4))
        let report = try await Subsample(by: 4, phase: 3).inversionReport(for: signal, sampleRate: 48_000)
        #expect(report.stage == "Subsample" && report.inverse == "Interpolate")
        let roundTrip = try #require(report.roundTrip)
        // The interpolator's delay; the stage keeps x[4k + 3], which comes back that much later.
        let taps = try DSP.rateChangeTaps(by: 4)
        let reach = (taps.count - 1) / 2
        let range = RateChangeBound.comparedRange(count: signal.count, reach: reach)
        let output: [Float] = try Pipeline { Subsample(by: 4, phase: 3); Interpolate(by: 4) }.process(signal, format: mono48)
        let start = range.lowerBound + reach - 3
        try #require(!range.isEmpty && start + range.count <= output.count, "\(range), \(output.count) values out")
        #expect(roundTrip.original == Array(signal[range]), "the samples compared: \(range)")
        #expect(roundTrip.reconstruction == Array(output[start ..< start + range.count]), "the pipeline's output from \(start), value for value")
        let function = try await DSP.inversionReport(ofSubsampling: signal, by: 4, phase: 3)
        #expect(function == report, "the function form returns the stage's report")
    }

    /// D9.1 (A-NB12): `Upsample` is an invertible stage, undone by `Subsample`, and the function form
    /// returns its report.
    @Test func upsampleIsUndoneBySubsample() async throws {
        #expect(Upsample(by: 3).inverse == Subsample(by: 3))
        let report = try await Upsample(by: 3).inversionReport(for: noise, sampleRate: 48_000)
        let measured = try #require(report.measuredError)
        #expect(report.stage == "Upsample" && report.inverse == "Subsample" && report.isExactlyInvertible && report.predictedError == 0)
        #expect(measured.largestError == 0 && measured.signalToNoiseRatio == .infinity && measured.count == noise.count && report.roundTrip?.reconstruction == noise,
                "bit for bit: \(measured)")
        let function = try await DSP.inversionReport(ofUpsampling: noise, by: 3, sampleRate: 48_000)
        #expect(function == report, "the function form returns the stage's report")
    }

    /// The ten fixtures of D9's table, 48 000 samples at 48 kHz.
    private static func rateFixture(_ name: String) -> [Float] {
        func sine(_ frequency: Double, _ amplitude: Double, _ phase: Double = 0) -> [Float] {
            TestSignal.sine(frequency: frequency, sampleRate: 48_000, count: 48_000, amplitude: amplitude, phase: phase)
        }
        switch name {
        case "band-limited": return bandLimited()
        case "aliasing-0.3-0.3": return TestSignal.sum(sine(1_000, 0.3), sine(9_000, 0.3, 0.7))
        case "aliasing-0.5-0.05": return TestSignal.sum(sine(1_000, 0.5), sine(9_000, 0.05, 0.7))
        case "aliasing-0.1-0.4": return TestSignal.sum(sine(1_000, 0.1), sine(9_000, 0.4, 0.7))
        case "aliasing-0.4-0.002": return TestSignal.sum(sine(1_000, 0.4), sine(9_000, 0.002, 0.7))
        case "transition-band": return TestSignal.sum(sine(1_000, 0.4), sine(5_600, 0.2, 0.9))
        case "dc-0.5": return TestSignal.constant(0.5, count: 48_000)
        case "full-scale-sine": return sine(1_000, 1)
        case "white-noise-0.2": return TestSignal.gaussianNoise(count: 48_000, seed: 0xD9_0002, standardDeviation: 0.2)
        case "sine-and-noise-0.01": return TestSignal.sum(sine(1_000, 1), TestSignal.gaussianNoise(count: 48_000, seed: 0xD9_0003, standardDeviation: 0.01))
        default: return []
        }
    }

    /// D9.2 (A-31 i, and the tone plus noise of `rate_bound_model3.log`; Verifier A's `r05InversionTruth`
    /// and `t25`/`t26`): the prediction of a rate change's report bounds the largest relative error of
    /// its round trip, and is not vacuous where what is lost is a tone.
    @Test(arguments: ["band-limited", "aliasing-0.3-0.3", "aliasing-0.5-0.05", "aliasing-0.1-0.4", "aliasing-0.4-0.002",
                      "transition-band", "dc-0.5", "full-scale-sine", "white-noise-0.2", "sine-and-noise-0.01"])
    func theRateReportsBoundWhatTheyMeasure(fixture: String) async throws {
        let signal = Self.rateFixture(fixture)
        try #require(signal.count == 48_000, "\(fixture)")
        let subsampled = try await Subsample(by: 4).inversionReport(for: signal, sampleRate: 48_000)
        let decimated = try await Decimate(by: 4).inversionReport(for: signal, sampleRate: 48_000)
        let function = try await DSP.inversionReport(ofSubsampling: signal, by: 4, sampleRate: 48_000)
        let tonal = fixture.hasPrefix("aliasing") || fixture == "transition-band"
        for (name, report) in [("subsample-4", subsampled), ("decimate-4", decimated), ("function-4", function)] {
            let measured = try #require(report.measuredError, "\(name)/\(fixture)")
            let predicted = report.predictedError, relative = measured.relativeError
            print("bound \(name)/\(fixture) predicted \(predicted) measured \(relative) ratio \(relative / predicted)")
            #expect(relative <= predicted, "\(name)/\(fixture): measured \(relative), predicted \(predicted)")
            if tonal {
                #expect(predicted <= 5 * relative, "\(name)/\(fixture): the bound is \(predicted / relative) times what is measured")
            }
        }
    }

    /// D9.3 (A-NB8; Verifier A's `t25`): a signal the filters reach through is reported as such.
    @Test(arguments: [1_024, 2_048, 4_096])
    func aSignalTheFiltersDoNotReachThroughIsReported(factor: Int) async throws {
        let signal = Array(noise.prefix(1_024))
        let subsampled = try await Subsample(by: factor).inversionReport(for: signal, sampleRate: 48_000)
        let decimated = try await Decimate(by: factor).inversionReport(for: signal, sampleRate: 48_000)
        for (name, report) in [("Subsample", subsampled), ("Decimate", decimated)] {
            let length = try #require(report.conditions.first { $0.name == "a signal longer than the filters reach" }, "\(name) by \(factor)")
            #expect(!length.holds && length.isNecessary && length.observed == 0 && length.margin == -1 && length.quantity == "the samples compared (0 of 1024)",
                    "\(name) by \(factor): \(length)")
            #expect(report.predictedError >= 1 && report.measuredError?.count == 0 && !report.isExactlyInvertible,
                    "\(name) by \(factor): predicted \(report.predictedError), compared \(report.measuredError?.count ?? -1)")
        }
    }

    /// D9.3 (A-NB10; Verifier A's `r05InversionTruth`): a signal below the state floor of the kernels
    /// comes back as silence, and the report says so; below the normal range no relative bound speaks.
    @Test(arguments: [1e-39, 1e-25, 1e-6])
    func aSignalBelowTheStateFloorIsReported(amplitude: Double) async throws {
        let tone = TestSignal.sine(frequency: 1_000, sampleRate: 48_000, count: 16_384, amplitude: amplitude)
        let decimated = try await Decimate(by: 4).inversionReport(for: tone, sampleRate: 48_000)
        let subsampled = try await Subsample(by: 4).inversionReport(for: tone, sampleRate: 48_000)
        for (name, report) in [("Decimate(by: 4)", decimated), ("Subsample(by: 4)", subsampled)] {
            let label = "\(name), a tone of \(amplitude)"
            let floor = try #require(report.conditions.first { $0.name == "above the state floor" }, "\(label)")
            let normal = try #require(report.conditions.first { $0.name == "values in the normal range" }, "\(label)")
            let measured = try #require(report.measuredError, "\(label)")
            if amplitude < 1e-20 {
                #expect(!floor.holds && floor.isNecessary && floor.margin < 0 && !report.isExactlyInvertible, "\(label): \(floor)")
                #expect(measured.relativeError == 1 && measured.relativeError <= report.predictedError,
                        "\(label): measured \(measured.relativeError), predicted \(report.predictedError)")
                if amplitude < Double(Float.leastNormalMagnitude) {
                    #expect(!normal.holds && !normal.isNecessary && report.predictedError == .infinity, "\(label): \(normal)")
                } else {
                    #expect(normal.holds && report.predictedError.isFinite, "\(label): \(normal), predicted \(report.predictedError)")
                }
            } else {
                #expect(floor.holds && normal.holds && report.isExactlyInvertible, "\(label): \(floor), \(normal)")
            }
        }
    }

    /// D9.4 (A-31 ii; Verifier A's `e17CepstralCoefficientsData`): below full rank, the prediction of
    /// `CepstralCoefficients` bounds the largest error of a frame, not the share of the energy.
    @Test(arguments: [1, 13, 39, 40])
    func aCoefficientReportBoundsTheLargestErrorOfAFrame(count: Int) async throws {
        let (samples, rate) = try fixture("speech")
        let mel = Pipeline { STFT(frame: 2_048, hop: 512); Power(); MelScale(bands: 40); Decibels() }
        let report = try await CepstralCoefficients(count: count).inversionReport(for: samples, sampleRate: rate, after: mel)
        let measured = try #require(report.measuredError)
        print("bound coefficients-\(count)/speech predicted \(report.predictedError) measured \(measured.relativeError) ratio \(measured.relativeError / report.predictedError)")
        #expect(measured.relativeError <= report.predictedError, "\(count) of 40: measured \(measured.relativeError), predicted \(report.predictedError)")
        if count == 40 {
            #expect(report.predictedError == InversionRoundOff.logarithm, "full rank: round-off alone, \(report.predictedError)")
        }
    }

    /// The least magnitude of a bin of the complex frames `upstream` makes of `samples`, as the
    /// report of `Cepstrum` reads them.
    private func complexFrames(_ samples: [Float], rate: Double, after upstream: Pipeline<Samples, Spectrum<LinearFrequency, ComplexValues>>) throws -> [[Float]] {
        try InversionContext(samples: samples, sampleRate: rate, upstream: upstream.stages).complexFrames()
    }

    /// D9.5 step 1 (A-29; Verifier A's `t26`): the head-room of a log spectrum is a number whatever
    /// the floor.
    @Test func theHeadRoomOfALogSpectrumIsANumber() async throws {
        let (samples, rate) = try fixture("music")
        let stft = Pipeline { STFT(frame: 1_024, hop: 512) }
        var least = Double.infinity
        for frame in try complexFrames(samples, rate: rate, after: stft) {
            let bins = frame.count / 2
            for bin in 0 ..< bins {
                let real = Double(frame[bin]), imaginary = Double(frame[bins + bin])
                least = Swift.min(least, (real * real + imaginary * imaginary).squareRoot())
            }
        }
        let floor = Double.leastNonzeroMagnitude
        let tiny = try await Cepstrum(.complex, floor: floor).inversionReport(for: samples, sampleRate: rate, after: stft)
        let headroom = try #require(tiny.conditions.first { $0.name == "a finite log spectrum" })
        #expect(headroom.observed.isFinite && headroom.observed > 6_000 && headroom.margin.isFinite, "\(headroom.observed) dB over \(floor)")
        expectClose(headroom.observed, 20 * (log10(least) - log10(floor)), .absolute(1e-9), "the least magnitude, \(least), over the floor")
        // The verifier's figure is of its own fixture (A-29, its `t30`): 4 096 values of seeded noise in
        // frames of 256. The music fixture above has a least magnitude of 4·10⁻⁴, 932 dB over 10⁻⁵⁰.
        let verifiers = TestSignal.whiteNoise(count: 4_096, seed: 9_001, amplitude: 0.5)
        let fifty = try await Cepstrum(.complex, floor: 1e-50).inversionReport(for: verifiers, sampleRate: 48_000, after: Pipeline { STFT(frame: 256, hop: 128) })
        let observed = try #require(fifty.conditions.first { $0.name == "a finite log spectrum" }).observed
        #expect(abs(observed - 943) <= 1, "a floor of 1e-50: \(observed) dB, the verifier's 943")
    }

    /// D9.5 step 2 (A-NB10's second half): a bin at the floor errs by up to the floor in each part,
    /// and the measurement holds it against the largest real or imaginary part of its frame.
    @Test func theFloorIsHeldAgainstTheLargestPartOfItsFrame() async throws {
        // Eight periods in every frame: bin 8 has equal real and imaginary parts, every other bin lies at the floor.
        let signal = (0 ..< 4_096).map { Float(cos(2 * Double.pi * 8 * Double($0) / 256 + Double.pi / 4)) }
        let stft = Pipeline { STFT(frame: 256, hop: 256, window: .rectangular) }
        var peaks: [Double] = []
        for frame in try complexFrames(signal, rate: 48_000, after: stft) {
            let bins = frame.count / 2
            var peak = 0.0
            for bin in 0 ..< bins {
                let real = Double(frame[bin]), imaginary = Double(frame[bins + bin])
                peak = Swift.max(peak, (real * real + imaginary * imaginary).squareRoot())
            }
            peaks.append(peak)
        }
        let largest = try #require(peaks.max()), least = try #require(peaks.filter { $0 > 0 }.min())
        let floor = largest / 100
        let report = try await Cepstrum(.complex, floor: floor).inversionReport(for: signal, sampleRate: 48_000, after: stft)
        let measured = try #require(report.measuredError)
        // Today's formula held the floor against each frame's largest magnitude.
        let magnitudes = floor / least * (1 + 1e-5) + 1e-5
        print("measured D9.5: a floor of \(floor) in frames whose peak bin is \(largest): measured \(measured.relativeError), predicted \(report.predictedError), against magnitudes \(magnitudes)")
        #expect(measured.relativeError <= report.predictedError, "measured \(measured.relativeError), predicted \(report.predictedError)")
        #expect(measured.relativeError > 1.3 * magnitudes, "measured \(measured.relativeError), the magnitudes' prediction \(magnitudes)")
    }

    /// D9.6 (B-25, BL-13; Verifier B's `t539FullRangeSignal`): a round trip whose values leave the range
    /// of single precision is reported with finite figures, and the report says so.
    @Test func aRoundTripThatLeavesTheRangeIsReportedWithFiniteNumbers() async throws {
        var generator = SeededGenerator(seed: 0xD9_0006)
        let unit = (0 ..< 8_192).map { _ in Float(2 * generator.nextUnit() - 1) }
        for scale in [Float.greatestFiniteMagnitude, 0x1p63, .leastNonzeroMagnitude] {
            let signal = unit.map { $0 * scale }
            let decimated = try await Decimate(by: 2).inversionReport(for: signal, sampleRate: 48_000)
            let subsampled = try await DSP.inversionReport(ofSubsampling: signal, by: 2, sampleRate: 48_000)
            for (name, report) in [("Decimate(by: 2)", decimated), ("subsampling by 2", subsampled)] {
                let label = "\(name), noise times \(scale)"
                let finite = try #require(report.conditions.first { $0.name == "a finite round trip" }, "\(label)")
                let measured = try #require(report.measuredError, "\(label)")
                #expect(measured.signalToNoiseRatio.isFinite && measured.largestError.isFinite && measured.relativeError.isFinite, "\(label): \(measured)")
                if scale == .greatestFiniteMagnitude {
                    #expect(!finite.holds && finite.isNecessary && finite.observed > 0 && !report.isExactlyInvertible && report.predictedError == .infinity,
                            "\(label): \(finite), predicted \(report.predictedError)")
                } else {
                    #expect(finite.holds, "\(label): \(finite)")
                }
            }
        }
    }

    /// D9.6 step 1 (A-NB11, BL-13): a measurement of values that are not numbers is made of finite
    /// figures, and is not exact.
    @Test func aMeasurementOfValuesThatAreNotNumbersIsFinite() {
        let edge = Double(Float.greatestFiniteMagnitude)
        let nan = InversionMeasurement(InversionRoundTrip(original: [1, 2], reconstruction: [.nan, 2]))
        #expect(nan.largestError == edge && nan.signalToNoiseRatio.isFinite && nan.relativeError == edge / 2, "\(nan)")
        let infinite = InversionMeasurement(InversionRoundTrip(original: [.infinity, 1], reconstruction: [.infinity, 1]))
        #expect(infinite.largestError == edge && infinite.signalToNoiseRatio.isFinite && infinite.relativeError.isFinite, "not exact: \(infinite)")
    }

    /// D9 (CR-VA-5, CR-VA-6): on the stress fixtures, every figure of a report is a number, but for
    /// what the types document as +∞.
    @Test func everyQuantityOfAReportIsFinite() async throws {
        let spectrum = Pipeline { STFT(frame: 256, hop: 128) }
        let power = Pipeline { STFT(frame: 256, hop: 128); Power() }
        let mel = Pipeline { STFT(frame: 256, hop: 128); Power(); MelScale(bands: 40); Decibels() }
        for fixture in StressFixture.signals(count: 8_192) {
            let samples = fixture.samples
            let stft = try await STFT(frame: 256, hop: 64).inversionReport(for: samples, sampleRate: 48_000)
            let decimated = try await Decimate(by: 2).inversionReport(for: samples, sampleRate: 48_000)
            let subsampled = try await Subsample(by: 2).inversionReport(for: samples, sampleRate: 48_000)
            let upsampled = try await Upsample(by: 2).inversionReport(for: samples, sampleRate: 48_000)
            let decibels = try await Decibels().inversionReport(for: samples, sampleRate: 48_000, after: power)
            let cepstrum = try await Cepstrum(.complex).inversionReport(for: samples, sampleRate: 48_000, after: spectrum)
            let coefficients = try await CepstralCoefficients(count: 13).inversionReport(for: samples, sampleRate: 48_000, after: mel)
            let reports = [("STFT", stft), ("Decimate(by: 2)", decimated), ("Subsample(by: 2)", subsampled), ("Upsample(by: 2)", upsampled),
                           ("Decibels", decibels), ("Cepstrum(.complex)", cepstrum), ("CepstralCoefficients(count: 13)", coefficients)]
            for (name, report) in reports {
                let label = "\(fixture.name), \(name)"
                for condition in report.conditions {
                    #expect(condition.observed.isFinite && condition.margin.isFinite, "\(label): \(condition.name): observed \(condition.observed), margin \(condition.margin)")
                }
                let values = report.conditions.filter { $0.name == "a finite round trip" || $0.name == "values in the normal range" }
                let measured = try #require(report.measuredError, "\(label)")
                let roundTrip = try #require(report.roundTrip, "\(label)")
                // What the stage is given is silence, at a floor or not: the error is held against nothing.
                let silent = roundTrip.original.allSatisfy { $0 == 0 }
                #expect(values.count == 2, "\(label): \(report.conditions.map { $0.name })")
                #expect(report.predictedError.isFinite || values.contains { !$0.holds } || silent, "\(label): predicted \(report.predictedError)")
                #expect(measured.largestError.isFinite && (measured.relativeError.isFinite || silent), "\(label): \(measured)")
                #expect(measured.signalToNoiseRatio.isFinite || measured.largestError == 0, "\(label): \(measured)")
            }
        }
    }
}

/// A stage written against the public API, with its inverse and its report (INV-1).
struct Negate: SequenceStage, InvertibleStage {
    let probe: Observed?

    static func == (lhs: Negate, rhs: Negate) -> Bool { true }
    func hash(into hasher: inout Hasher) {}

    func lower(_ context: inout LoweringContext) throws(DSPError) {
        context.emit(.gain(factor: -1, ramp: 0))
    }

    var inverse: Negate { self }

    func inversionConditions(in context: InversionContext) throws(DSPError) -> [InversionCondition] {
        if BackgroundWork.isCurrent && !Thread.isMainThread { probe?.note(1) }
        return [InversionCondition(name: "an involution", theorem: "−(−x) = x", quantity: "nothing to measure", observed: 0, holds: true, margin: 0)]
    }

    func inversionRoundTrip(in context: InversionContext) throws(DSPError) -> InversionRoundTrip? {
        guard context.samples != nil else { return nil }
        if BackgroundWork.isCurrent && !Thread.isMainThread { probe?.note(1) }
        try context.check()
        return InversionRoundTrip(original: try context.samples(), reconstruction: try context.samples(after: stageDescriptions + inverse.stageDescriptions))
    }
}
