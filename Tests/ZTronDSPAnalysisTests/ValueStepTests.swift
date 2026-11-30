import Accelerate
import Foundation
import SwiftUI
import Testing
@testable import ZTronDSPAnalysis
@testable import ZTronDSPCore
import ZTronDSPDesign
import ZTronDSPTesting

/// `Magnitude`, `Power`, `Decibels`, `InverseDecibels` and the `Spectrogram` recipe (WP-534).
@Suite("Value steps")
struct ValueStepTests {
    typealias Linear<V: SpectralValues> = Spectrum<LinearFrequency, V>
    private let signal = TestSignal.whiteNoise(count: 6_000, seed: 534, amplitude: 0.6)
    private let stft = STFT(frame: 512, hop: 128)

    // MARK: Analytic values

    @Test func magnitudeAndPowerAreWhatTheirNamesSay() throws {
        let complex = try complexFrames(of: Pipeline { stft }, on: signal)
        let magnitudes: [[Float]] = try Pipeline { stft; Magnitude() }.process(signal, format: mono48)
        let powers: [[Float]] = try Pipeline { stft; Power() }.process(signal, format: mono48)
        #expect(magnitudes.count == complex.frameCount && powers.count == complex.frameCount && magnitudes[0].count == 257)
        for frame in [0, 7, complex.frameCount - 1] {
            let expected = zip(complex.reals[frame], complex.imaginaries[frame]).map { Double($0) * Double($0) + Double($1) * Double($1) }
            expectClose(powers[frame], expected, .relative(1e-6))
            expectClose(magnitudes[frame], expected.map { $0.squareRoot() }, .relative(1e-6))
        }
        #expect(magnitudes.allSatisfy { $0.allSatisfy { $0 >= 0 } })
    }

    @Test func aFullScaleSineReadsZeroDecibelsWithEitherValue() throws {
        let sine = TestSignal.sine(frequency: 3_000, sampleRate: 48_000, count: 4_096)
        let amplitude = STFT(frame: 1_024, hop: 512, normalization: .amplitude)
        let fromMagnitudes: [[Float]] = try Pipeline { amplitude; Magnitude(); Decibels() }.process(sine, format: mono48)
        let fromPowers: [[Float]] = try Pipeline { amplitude; Power(); Decibels() }.process(sine, format: mono48)
        expectClose(try #require(fromMagnitudes.last)[64], 0, .absolute(1e-3), "20·log₁₀ of a magnitude")
        expectClose(try #require(fromPowers.last)[64], 0, .absolute(1e-3), "10·log₁₀ of a power: the same level")
        expectClose(try #require(fromPowers.last), try #require(fromMagnitudes.last), .absolute(2e-3))
        // Half the amplitude is 6.02 dB less; a reference of 0.5 brings it back to 0.
        let half = sine.map { $0 * 0.5 }
        let quiet: [[Float]] = try Pipeline { amplitude; Magnitude(); Decibels() }.process(half, format: mono48)
        let referenced: [[Float]] = try Pipeline { amplitude; Magnitude(); Decibels(reference: 0.5) }.process(half, format: mono48)
        expectClose(try #require(quiet.last)[64], -6.0206, .absolute(1e-3))
        expectClose(try #require(referenced.last)[64], 0, .absolute(1e-3))
        let power: [[Float]] = try Pipeline { amplitude; Power(); Decibels(reference: 0.25) }.process(half, format: mono48)
        expectClose(try #require(power.last)[64], 0, .absolute(1e-3), "the reference of a power is a power")
    }

    @Test func silenceIsTheFloorAndNeverMinusInfinity() throws {
        let silence = TestSignal.silence(count: 2_048)
        let floored: [[Float]] = try Pipeline { stft; Power(); Decibels() }.process(silence, format: mono48)
        #expect(floored.allSatisfy { $0.allSatisfy { $0 == -160 } }, "the default floor (§6.1)")
        let raised: [[Float]] = try Pipeline { stft; Magnitude(); Decibels(floor: -80) }.process(silence, format: mono48)
        #expect(raised.allSatisfy { $0.allSatisfy { $0 == -80 } })
        let noise: [[Float]] = try Pipeline { stft; Power(); Decibels(floor: -20) }.process(signal, format: mono48)
        #expect(noise.allSatisfy { $0.allSatisfy { $0 >= -20 && $0.isFinite } } && noise.contains { $0.contains { $0 > -20 } })
    }

    @Test func inverseDecibelsUndoesDecibelsAboveTheFloor() throws {
        let magnitudes: [[Float]] = try Pipeline { stft; Magnitude() }.process(signal, format: mono48)
        let powers: [[Float]] = try Pipeline { stft; Power() }.process(signal, format: mono48)
        let backToMagnitudes: [[Float]] = try Pipeline { stft; Magnitude(); Decibels(); InverseDecibels(.magnitude) }.process(signal, format: mono48)
        let backToPowers: [[Float]] = try Pipeline { stft; Power(); Decibels(reference: 3); InverseDecibels(.power, reference: 3) }.process(signal, format: mono48)
        for frame in 0 ..< magnitudes.count {
            expectClose(backToMagnitudes[frame], magnitudes[frame], .relativeToMaximum(1e-5))
            expectClose(backToPowers[frame], powers[frame], .relativeToMaximum(1e-5))
        }
        // What was clamped at the floor comes back as the floor.
        let clamped: [[Float]] = try Pipeline { stft; Magnitude(); Decibels(floor: 10); InverseDecibels(.magnitude) }.process(signal, format: mono48)
        let floor = Float(pow(10, 0.5))
        #expect(clamped.allSatisfy { $0.allSatisfy { $0 >= floor * 0.99999 } } && clamped.contains { $0.contains { abs($0 - floor) < 1e-4 } })
    }

    // MARK: Order (O-3, O-4), both tiers

    @Test func theRulesOfTheDescriptionsAreTheRulesOfTheTypes() {
        let axes: [DomainTag.Axis] = [.linear, .mel, .constantQ]
        let values: [DomainTag.Values] = [.complex, .magnitude, .power, .decibel]
        for axis in axes {
            for value in values {
                let tag = DomainTag.spectrum(axis: axis, values: value)
                #expect(Magnitude.rule(tag) == (value == .complex ? .spectrum(axis: axis, values: .magnitude) : nil), "Magnitude after \(tag) (O-3)")
                #expect(Power.rule(tag) == (value == .complex ? .spectrum(axis: axis, values: .power) : nil), "Power after \(tag) (O-3)")
                #expect(Decibels.rule(tag) == (value == .magnitude || value == .power ? .spectrum(axis: axis, values: .decibel) : nil), "Decibels after \(tag) (O-4)")
                #expect(InverseDecibels<MagnitudeValues>.rule(tag) == (value == .decibel ? .spectrum(axis: axis, values: .magnitude) : nil))
                #expect(InverseDecibels<PowerValues>.rule(tag) == (value == .decibel ? .spectrum(axis: axis, values: .power) : nil))
            }
        }
        for tag in [DomainTag.samples, .scalar, .novelty, .quefrency, .melCepstrum, .chroma, .lags, .tempoSpectrum, .envelope] {
            #expect(Magnitude.rule(tag) == nil && Power.rule(tag) == nil && Decibels.rule(tag) == nil && InverseDecibels<PowerValues>.rule(tag) == nil, "\(tag) (O-2)")
        }
        #expect(Magnitude.rule != Power.rule && InverseDecibels<MagnitudeValues>.rule != InverseDecibels<PowerValues>.rule, "a rule of its own has a name of its own")
    }

    @Test func aWrongOrderIsRefusedOnTheDescriptionsToo() throws {
        let spectrum = try DynamicPipeline().appending(stft)
        #expect(throws: DSPError.self) { _ = try spectrum.appending(Decibels().stageDescription) }
        #expect(throws: DSPError.self) { _ = try spectrum.appending(Power().stageDescription).appending(Power().stageDescription) }
        #expect(throws: DSPError.self) { _ = try spectrum.appending(Magnitude().stageDescription).appending(Decibels().stageDescription).appending(Decibels().stageDescription) }
        #expect(throws: DSPError.self) { _ = try spectrum.appending(Power().stageDescription).appending(InverseDecibels(.power).stageDescription) }
        #expect(throws: DSPError.self) { _ = try DynamicPipeline().appending(Magnitude().stageDescription) }
        let valid = try spectrum.appending(Power().stageDescription).appending(Decibels().stageDescription).appending(InverseDecibels(.magnitude).stageDescription)
        #expect(valid.outputTag == .spectrum(axis: .linear, values: .magnitude))
        // A pipeline whose types lie is caught when it is attached (ORD-6).
        let forged = Pipeline<Samples, Spectrum<LinearFrequency, DecibelValues>>(unchecked: Pipeline { stft }.stages + [Decibels().stageDescription])
        #expect(throws: DSPError.invalidStageOrder(stage: StagePath().appending("Decibels", index: 1), found: .spectrum(axis: .linear, values: .complex))) {
            _ = try forged.process(signal, format: mono48)
        }
    }

    @Test func theFluentSpellingAndTheBuilderGiveEqualDescriptions() {
        let built = Pipeline { stft; Power(); Decibels(reference: 2, floor: -90); InverseDecibels(.power, reference: 2); Decibels() }
        let fluent = Pipeline().appending(stft).power().decibels(reference: 2, floor: -90).inverseDecibels(.power, reference: 2).decibels()
        #expect(built == fluent)
        #expect(Pipeline { stft; Magnitude() } == Pipeline().appending(stft).magnitude())
        #expect(Pipeline { stft; Magnitude() }.stages != Pipeline { stft; Power() }.stages)
        #expect(Pipeline { stft; Magnitude(); Decibels() } != Pipeline { stft; Magnitude(); Decibels(floor: -100) })
        #expect(Magnitude.stageName == "Magnitude" && InverseDecibels<PowerValues>.stageName == "InverseDecibels")
    }

    @Test func equalStepsAfterEqualFramingAreComputedOnce() throws {
        let feed = HeatmapFeed(history: 8), other = HeatmapFeed(history: 8)
        let pipeline = Pipeline {
            Tap { stft; Power(); Decibels(); Emit(to: feed) }
            Tap { stft; Power(); Decibels(); Emit(to: other) }
            Tap { stft; Power(); Decibels(floor: -90); Emit(to: CountingSink<Spectrum<LinearFrequency, DecibelValues>>()) }
        }
        #expect(nodeNames(try lowered(pipeline).steps) == ["STFT", "Power", "Decibels", "Decibels"], "the equal run of steps that follows is shared too (F5)")
    }

    // MARK: Activation, environment, axis (STG-1)

    @Test @MainActor func switchedOffAValueStepSuspendsTheRestOfItsBranch() throws {
        let off = StateBox(false)
        let dark = HeatmapFeed(history: 8), bound = HeatmapFeed(history: 8), live = HeatmapFeed(history: 64)
        try Pipeline {
            Tap { stft; Power(isActive: false); Decibels(); Emit(to: dark) }
            Tap { stft; Power(); Decibels(isActive: off.binding); Emit(to: bound) }
            Tap { stft; Magnitude(isActive: true); Decibels(isActive: .active); Emit(to: live) }
        }.run(on: signal, format: mono48)
        #expect(dark.columnCount == 0 && bound.columnCount == 0 && live.columnCount == (6_000 - 512) / 128 + 1)
        #expect(Decibels(isActive: off.binding).activation.isBound && Magnitude().activation == .active)
    }

    @Test func theAxisAndTheScopeAreUnchangedDownstream() throws {
        let sink = CollectingSink<Spectrum<LinearFrequency, DecibelValues>>()
        try Pipeline { STFT(frame: 512, hop: 128, paddedTo: 1_024); Power(); Decibels(); Emit(to: sink) }.run(on: signal, format: mono48)
        #expect(sink.axis == .linearFrequency(binCount: 513, nyquist: 24_000) && sink.environment?.frameSize == 512 && sink.environment?.hopSize == 128)
        #expect(sink.reals.allSatisfy { $0.count == 513 })
        expectClose(sink.times.first ?? -1, 511.0 / 48_000, .absolute(1e-12), "a frame keeps its time down the branch")
    }

    @Test func outsideASpectralScopeThereIsNothingToConvert() {
        struct Bare: PipelineStage {
            typealias Input = Samples
            typealias Output = Spectrum<LinearFrequency, ComplexValues>
            func lower(_ context: inout LoweringContext) throws(DSPError) {
                context.emit(.analysis(AnalysisStep(name: "Bare", key: 0, output: .complex(count: 9)) { () throws(DSPError) -> any AnalysisNode in
                    SpectralValueNode(.magnitude, bins: 9)
                }))
            }
        }
        #expect(throws: DSPError.self) { let _: [[Float]] = try Pipeline { Bare(); Magnitude() }.process(signal, format: mono48) }
        #expect(throws: DSPError.self) { let _: [[Float]] = try Pipeline { stft; Magnitude(); Decibels(reference: 0) }.process(signal, format: mono48) }
        #expect(throws: DSPError.self) { let _: [[Float]] = try Pipeline { stft; Magnitude(); Decibels(floor: -.infinity) }.process(signal, format: mono48) }
        #expect(throws: DSPError.self) { let _: [[Float]] = try Pipeline { stft; Magnitude(); Decibels(); InverseDecibels(.magnitude, reference: -1) }.process(signal, format: mono48) }
    }

    /// D1 (A-35, A-NB21; Verifier A's `e19DecibelsReportParametersAndANonFiniteValue`): a
    /// reference or a floor single precision does not hold, and a floor that stands for a linear
    /// value beyond it, are refused when the pipeline is attached, naming the parameter.
    @Test func decibelParametersBeyondSinglePrecisionAreRefused() throws {
        func refusal(_ step: Decibels, power: Bool = false) -> String? {
            errorMessage {
                let _: [[Float]] = try power
                    ? Pipeline { stft; Power(); step }.process(signal, format: mono48) : Pipeline { stft; Magnitude(); step }.process(signal, format: mono48)
            }
        }
        for reference in [5e-324, 1e-50, 3.5e38] {
            for power in [false, true] {
                let message = refusal(Decibels(reference: reference), power: power)
                #expect(message?.contains("Invalid parameter reference") == true && message?.contains("single precision") == true && message?.contains("Decibels") == true,
                        "reference \(reference): \(message ?? "attached")")
            }
        }
        for floor in [1e39, Double.greatestFiniteMagnitude] {
            let message = refusal(Decibels(floor: floor))
            #expect(message?.contains("Invalid parameter floor") == true && message?.contains("single precision") == true, "floor \(floor): \(message ?? "attached")")
        }
        // 400 dB after powers stand for 10⁴⁰ times the reference; after magnitudes for 10²⁰.
        let loud = refusal(Decibels(floor: 400), power: true)
        #expect(loud?.contains("Invalid parameter floor") == true && loud?.contains("more than single precision holds") == true, "\(loud ?? "attached")")
        #expect(refusal(Decibels(floor: 400)) == nil)
        // A floor whose linear value underflows clamps nothing a Float holds: accepted.
        #expect(refusal(Decibels(floor: -1e30)) == nil && refusal(Decibels(floor: -1e30), power: true) == nil)
        let inverse = errorMessage { let _: [[Float]] = try Pipeline { stft; Magnitude(); Decibels(); InverseDecibels(.magnitude, reference: 3.5e38) }.process(signal, format: mono48) }
        #expect(inverse?.contains("Invalid parameter reference") == true && inverse?.contains("single precision") == true && inverse?.contains("InverseDecibels") == true,
                "\(inverse ?? "attached")")
    }

    // MARK: Bins past the squares of single precision (D6, CR-040 item 1)

    /// vDSP_zvabs squares the parts of a bin in single precision, which overflows from about 1.3 · 10¹⁹ on: each value
    /// that is not finite it gives there (NaN on the simulator) is formed again in double precision, the nearest Float
    /// or greatestFiniteMagnitude beyond the range; every other bin keeps the value vDSP_zvabs gives it.
    @Test func theMagnitudeOfABinPastTheSquaresIsItsMagnitude() {
        let real: [Float] = [3, 1.8e19, 3e38, .greatestFiniteMagnitude, 0, 1]
        let imaginary: [Float] = [4, 1.8e19, 3e38, 0, -.greatestFiniteMagnitude, 1]
        var magnitudes = [Float](repeating: -1, count: 6)
        real.withUnsafeBufferPointer { re in
            imaginary.withUnsafeBufferPointer { im in
                magnitudes.withUnsafeMutableBufferPointer { FloatScaling.magnitudes(re.baseAddress!, im.baseAddress!, into: $0.baseAddress!, count: 6) }
            }
        }
        // The bins vDSP_zvabs holds keep its values: on the simulator it gives 5.0000005 for (3, 4) (measured, D6).
        var smallReal: [Float] = [3, 1], smallImaginary: [Float] = [4, 1], roots: [Float] = [0, 0]
        smallReal.withUnsafeMutableBufferPointer { re in
            smallImaginary.withUnsafeMutableBufferPointer { im in
                var split = DSPSplitComplex(realp: re.baseAddress!, imagp: im.baseAddress!)
                vDSP_zvabs(&split, 1, &roots, 1, 2)
            }
        }
        #expect(magnitudes[0] == roots[0], "5 as vDSP_zvabs gives it: \(magnitudes[0]) against \(roots[0])")
        expectClose(magnitudes[0], 5, .relative(2e-7))
        expectClose(magnitudes[1], 2.5455844e19, .relative(1e-6))
        #expect(magnitudes[2] == .greatestFiniteMagnitude && magnitudes[3] == .greatestFiniteMagnitude && magnitudes[4] == .greatestFiniteMagnitude,
                "true 4.2 · 10³⁸, 3.4 · 10³⁸ and 3.4 · 10³⁸: \(magnitudes)")
        #expect(magnitudes[5] == roots[1], "√2 as vDSP_zvabs gives it: \(magnitudes[5]) against \(roots[1])")
    }

    /// A-25: STFT(256/64) then Magnitude of noise times 10³⁰ gives the magnitudes of the noise times 10³⁰, within 10⁻⁶
    /// of each frame's largest; then Power: finite, not negative, at most greatestFiniteMagnitude (a power beyond the
    /// range is its largest value, CR-040 item 1).
    @Test func aLargeSpectrumHasFiniteMagnitudesAndPowers() throws {
        let noise = TestSignal.whiteNoise(count: 4_096, seed: 0xD6_0004)
        let large = noise.map { $0 * 1e30 }
        let plain: [[Float]] = try Pipeline { STFT(frame: 256, hop: 64); Magnitude() }.process(noise, format: mono48)
        let magnitudes: [[Float]] = try Pipeline { STFT(frame: 256, hop: 64); Magnitude() }.process(large, format: mono48)
        #expect(plain.count == 61 && magnitudes.count == 61)
        for (index, (got, wanted)) in zip(magnitudes, plain).enumerated() {
            #expect(got.allSatisfy { $0.isFinite }, "frame \(index)")
            expectClose(got, wanted.map { $0 * 1e30 }, .relativeToMaximum(1e-6), "frame \(index)")
        }
        let powers: [[Float]] = try Pipeline { STFT(frame: 256, hop: 64); Power() }.process(large, format: mono48)
        var outside = 0
        for frame in powers { outside += frame.filter { !($0.isFinite && $0 >= 0 && $0 <= .greatestFiniteMagnitude) }.count }
        #expect(powers.count == 61 && outside == 0, "\(outside) powers not finite, negative or beyond the range")
    }

    // MARK: The recipe (§5.2)

    @Test func theSpectrogramRecipeIsItsExpansion() throws {
        let feed = HeatmapFeed(history: 64)
        let recipe = Pipeline { Spectrogram(frame: 1_024, hop: 256, window: .hamming, to: feed) }
        let expansion = Pipeline { Tap { STFT(frame: 1_024, hop: 256, window: .hamming, normalization: .amplitude); Power(); Decibels(); Emit(to: feed) } }
        #expect(recipe == expansion, "description for description")
        #expect(Pipeline().spectrogram(frame: 1_024, hop: 256, window: .hamming, to: feed) == recipe)
        #expect(Pipeline { Spectrogram(to: feed) } == Pipeline { Tap { STFT(frame: 2_048, hop: 512, normalization: .amplitude); Power(); Decibels(); Emit(to: feed) } })
        #expect(Pipeline { Spectrogram(to: feed, isActive: false) } == Pipeline { Tap(isActive: false) { STFT(frame: 2_048, hop: 512, normalization: .amplitude); Power(); Decibels(); Emit(to: feed) } })
        #expect(Pipeline { Spectrogram(to: feed) } != Pipeline { Spectrogram(to: HeatmapFeed()) }, "a feed is part of the description")
        #expect(Spectrogram(to: feed, isActive: false).activation == .constant(false))
        #expect(throws: DSPError.self) { var context = try lowering(); try Spectrogram(to: feed).lower(&context) }
    }

    @Test func aSpectrogramFillsItsFeedAndLeavesTheSamplesAlone() throws {
        let feed = HeatmapFeed(history: 64)
        let sine = TestSignal.sine(frequency: 3_000, sampleRate: 48_000, count: 8_192)
        let output = try Pipeline { Spectrogram(frame: 1_024, hop: 256, to: feed); TestGain(0.5) }.process(sine, format: mono48)
        #expect(output == sine.map { $0 * 0.5 })
        let snapshot = feed.snapshot()
        #expect(snapshot.columnCount == (8_192 - 1_024) / 256 + 1 && snapshot.rowCount == 513)
        #expect(snapshot.axis == .linearFrequency(binCount: 513, nyquist: 24_000) && feed.environment?.featureRate == 187.5)
        let last = Array(snapshot.column(snapshot.columnCount - 1))
        expectClose(last[64], 0, .absolute(1e-3), "a full-scale sine reads 0 dB in a spectrogram")
        #expect(last.allSatisfy { $0 >= -160 && $0 <= 0.01 })
    }

    // MARK: The real-time audit (RT-7)

    @Test func theNodesRunWithoutAllocating() throws {
        let a = CountingSink<Spectrum<LinearFrequency, DecibelValues>>(), b = CountingSink<Spectrum<LinearFrequency, MagnitudeValues>>()
        let c = CountingSink<Spectrum<LinearFrequency, PowerValues>>()
        let feed = HeatmapFeed(history: 128)
        try expectNoAllocationsRunning(Pipeline {
            Tap { STFT(frame: 1_024, hop: 256); Magnitude(); Decibels(reference: 2, floor: -100); Emit(to: a); InverseDecibels(.magnitude, reference: 2); Emit(to: b) }
            Tap { STFT(frame: 1_024, hop: 256); Power(); Emit(to: c); Decibels(); InverseDecibels(.power); Emit(to: CountingSink<Spectrum<LinearFrequency, PowerValues>>()) }
            Spectrogram(frame: 2_048, hop: 512, to: feed)
        })
        #expect(a.frames > 1_990 && b.frames == a.frames && c.frames == a.frames && feed.columnCount == 128)
        // Above the band (D6): the same pipeline on the noise times 2¹⁰⁰, whose magnitudes are formed again in
        // double precision and whose powers lie beyond the range.
        let loudA = CountingSink<Spectrum<LinearFrequency, DecibelValues>>(), loudB = CountingSink<Spectrum<LinearFrequency, MagnitudeValues>>()
        let loudC = CountingSink<Spectrum<LinearFrequency, PowerValues>>()
        let loudFeed = HeatmapFeed(history: 128)
        try expectNoAllocationsRunning(Pipeline {
            Gain(.linear(0x1p100), ramp: 0)
            Tap { STFT(frame: 1_024, hop: 256); Magnitude(); Decibels(reference: 2, floor: -100); Emit(to: loudA); InverseDecibels(.magnitude, reference: 2); Emit(to: loudB) }
            Tap { STFT(frame: 1_024, hop: 256); Power(); Emit(to: loudC); Decibels(); InverseDecibels(.power); Emit(to: CountingSink<Spectrum<LinearFrequency, PowerValues>>()) }
            Spectrogram(frame: 2_048, hop: 512, to: loudFeed)
        })
        #expect(loudA.frames > 1_990 && loudB.frames == loudA.frames && loudC.frames == loudA.frames && loudFeed.columnCount == 128)
    }
}

/// A lowering context at the start of a signal, for a stage that is lowered on its own.
func lowering(sampleRate: Double = 48_000) throws -> LoweringContext {
    let environment = DSPEnvironment(sampleRate: sampleRate)
    let position = IRPosition(domain: .samples, environment: environment, maximumFrames: 512, format: .samples(channelCount: 1, maximumFrames: 512))
    return LoweringContext(position: position, path: StagePath().appending("Stage", index: 0), crossovers: .shipped)
}
