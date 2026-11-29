import Foundation
import Testing
import ZTronDSPCore
import ZTronDSPTesting

@Suite("Frequency (WP-101)")
struct FrequencyTests {
    private func ulp(_ value: Double) -> Double { value.ulp }

    @Test func linearUnitsRoundTripToOneUlp() throws {
        var generator = SeededGenerator(seed: 101)
        for rate in [8_000.0, 44_100.0, 48_000.0, 96_000.0, 192_000.0] {
            for _ in 0 ..< 200 {
                let hertz = generator.nextUnit() * rate / 2
                let normalized = try Frequency.hertz(hertz).normalized(sampleRate: rate)
                let back = try Frequency.normalized(normalized).hertz(sampleRate: rate)
                #expect(abs(back - hertz) <= ulp(hertz), "hertz → normalized → hertz at \(rate)")

                let fraction = try Frequency.hertz(hertz).fractionOfNyquist(sampleRate: rate)
                #expect(abs(try Frequency.fractionOfNyquist(fraction).hertz(sampleRate: rate) - hertz) <= ulp(hertz))

                let radians = try Frequency.hertz(hertz).radiansPerSample(sampleRate: rate)
                #expect(abs(try Frequency.radiansPerSample(radians).hertz(sampleRate: rate) - hertz) <= ulp(hertz))
            }
        }
    }

    @Test func aUnitResolvedInItselfIsExact() throws {
        #expect(try Frequency.hertz(1_234.5).hertz(sampleRate: 48_000) == 1_234.5)
        #expect(try Frequency.normalized(0.123).normalized(sampleRate: 48_000) == 0.123)
        #expect(try Frequency.fractionOfNyquist(0.321).fractionOfNyquist(sampleRate: 48_000) == 0.321)
        #expect(try Frequency.radiansPerSample(1.5).radiansPerSample(sampleRate: 48_000) == 1.5)
        #expect(try Frequency.midiNote(61.5).midiNote(sampleRate: 48_000) == 61.5)
        #expect(try Frequency.mel(12.5).mel(sampleRate: 48_000) == 12.5)
        #expect(try Frequency.mel(1_200, formula: .htk).mel(sampleRate: 48_000, formula: .htk) == 1_200)
        // Half a cycle per sample is the whole of Nyquist, exactly.
        #expect(try Frequency.normalized(0.25).fractionOfNyquist(sampleRate: 44_100) == 0.5)
        #expect(try Frequency.fractionOfNyquist(0.5).normalized(sampleRate: 44_100) == 0.25)
    }

    @Test func knownValues() throws {
        #expect(try Frequency.midiNote(69).hertz(sampleRate: 48_000) == 440)
        expectClose(try Frequency.midiNote(60).hertz(sampleRate: 48_000), 261.6255653005986, .relative(1e-14))
        expectClose(try Frequency.midiNote(24).hertz(sampleRate: 48_000), 32.70319566257483, .relative(1e-14))
        #expect(try Frequency.normalized(0.5).hertz(sampleRate: 48_000) == 24_000)
        #expect(try Frequency.fractionOfNyquist(1).hertz(sampleRate: 44_100) == 22_050)
        #expect(try Frequency.radiansPerSample(.pi).hertz(sampleRate: 48_000) == 24_000)
        #expect(try Frequency.mel(15).hertz(sampleRate: 48_000) == 1_000, "1 000 Hz is 15 mel (Slaney)")
        #expect(try Frequency.hertz(1_000).mel(sampleRate: 48_000) == 15)
        expectClose(try Frequency.hertz(1_000).mel(sampleRate: 48_000, formula: .htk), 999.9855, .absolute(1e-3))
    }

    @Test func logarithmicUnitsRoundTripWithinTenToTheMinusFourteen() throws {
        var generator = SeededGenerator(seed: 102)
        for _ in 0 ..< 500 {
            let note = generator.nextUnit() * 127
            let hertz = try Frequency.midiNote(note).hertz(sampleRate: 48_000)
            expectClose(try Frequency.hertz(hertz).midiNote(sampleRate: 48_000), note, .absolute(1e-12))
            expectClose(try Frequency.midiNote(try Frequency.hertz(hertz).midiNote(sampleRate: 48_000)).hertz(sampleRate: 48_000), hertz, .relative(1e-14))

            let mel = generator.nextUnit() * 60
            let melHertz = try Frequency.mel(mel).hertz(sampleRate: 48_000)
            expectClose(try Frequency.mel(try Frequency.hertz(melHertz).mel(sampleRate: 48_000)).hertz(sampleRate: 48_000), melHertz, .relative(1e-14))
            let htkHertz = try Frequency.mel(mel * 60, formula: .htk).hertz(sampleRate: 48_000)
            expectClose(try Frequency.mel(try Frequency.hertz(htkHertz).mel(sampleRate: 48_000, formula: .htk), formula: .htk).hertz(sampleRate: 48_000), htkHertz, .relative(1e-14))
        }
    }

    @Test func aNegativeOrNonFiniteValueIsATypedError() {
        let bad: [Frequency] = [.hertz(-1), .hertz(.nan), .hertz(.infinity), .normalized(-0.1), .normalized(.nan),
                                .fractionOfNyquist(-0.5), .radiansPerSample(-.pi), .midiNote(.nan), .midiNote(.infinity),
                                .mel(-3), .mel(.nan), .mel(-10, formula: .htk)]
        for frequency in bad {
            #expect(throws: DSPError.self, "\(frequency)") { try frequency.hertz(sampleRate: 48_000) }
            #expect(throws: DSPError.self, "\(frequency)") { try frequency.normalized(sampleRate: 48_000) }
            #expect(throws: DSPError.self, "\(frequency)") { try frequency.fractionOfNyquist(sampleRate: 48_000) }
            #expect(throws: DSPError.self, "\(frequency)") { try frequency.radiansPerSample(sampleRate: 48_000) }
        }
        for rate in [0.0, -48_000, .nan, .infinity] {
            #expect(throws: DSPError.self) { try Frequency.hertz(100).hertz(sampleRate: rate) }
        }
        #expect(throws: DSPError.self) { try Frequency.hertz(0).midiNote(sampleRate: 48_000) }
        do {
            _ = try Frequency.hertz(-5).hertz(sampleRate: 48_000)
        } catch {
            guard case .invalidParameter(_, let parameter, let reason) = error else {
                Issue.record("unexpected error \(error)")
                return
            }
            #expect(parameter == "frequency")
            #expect(reason.contains("-5.0 Hz"))
        }
    }

    @Test func zeroHertzIsAFrequency() throws {
        #expect(try Frequency.hertz(0).hertz(sampleRate: 48_000) == 0)
        #expect(try Frequency.hertz(0).normalized(sampleRate: 48_000) == 0)
        #expect(try Frequency.midiNote(-12).hertz(sampleRate: 48_000) > 0, "a negative note number is a low note")
    }

    @Test func valueSemantics() {
        #expect(Frequency.hertz(440) == Frequency.hertz(440))
        #expect(Frequency.hertz(440) != Frequency.hertz(441))
        #expect(Frequency.hertz(440) != Frequency.midiNote(69), "a frequency keeps the unit it was stated in")
        #expect(Frequency.mel(15) == Frequency.mel(15, formula: .slaney))
        #expect(Frequency.mel(15) != Frequency.mel(15, formula: .htk))
        #expect(Set([Frequency.hertz(1), .hertz(1), .normalized(1)]).count == 2)
        #expect(Frequency.hertz(90).value == 90)
        #expect(!Frequency.hertz(90).dependsOnSampleRate)
        #expect(!Frequency.midiNote(60).dependsOnSampleRate)
        #expect(!Frequency.mel(10).dependsOnSampleRate)
        #expect(Frequency.normalized(0.1).dependsOnSampleRate)
        #expect(Frequency.fractionOfNyquist(0.1).dependsOnSampleRate)
        #expect(Frequency.radiansPerSample(0.1).dependsOnSampleRate)
        let all: [Frequency] = [.hertz(1), .normalized(0.1), .fractionOfNyquist(0.2), .radiansPerSample(0.3), .midiNote(60), .mel(5)]
        #expect(Set(all.map(\.description)).count == 6)
    }

    @Test func animatableValuesGlideInPitch() {
        // One octave is one unit, in every linear unit and for MIDI notes.
        #expect(Frequency.hertz(2_000).animatableValue - Frequency.hertz(1_000).animatableValue == 1)
        #expect(Frequency.normalized(0.25).animatableValue - Frequency.normalized(0.125).animatableValue == 1)
        #expect(Frequency.midiNote(72).animatableValue - Frequency.midiNote(60).animatableValue == 1)
        #expect(Frequency.mel(20).animatableValue == 20)
        #expect(Frequency.hertz(0).animatableValue.isFinite)

        let cutoff = Frequency.hertz(1_000)
        #expect(cutoff.replacing(animatableValue: cutoff.animatableValue) == cutoff, "the round trip is the identity")
        expectClose(cutoff.replacing(animatableValue: cutoff.animatableValue + 1).value, 2_000, .relative(1e-12))
        #expect(Frequency.midiNote(60).replacing(animatableValue: 6) == .midiNote(72))
        #expect(Frequency.mel(10).replacing(animatableValue: 12) == .mel(12))
        #expect(Frequency.mel(10, formula: .htk).replacing(animatableValue: 12) == .mel(12, formula: .htk))
        let odd = Frequency.fractionOfNyquist(0.3)
        #expect(odd.replacing(animatableValue: odd.animatableValue) == odd)
    }

    /// Hertz → radians per sample → hertz, and the reverse, within 1 ulp over 100 000 pairs (A-1;
    /// audit B §3).
    @Test func radiansRoundTripWithinOneUlpOverManyPairs() throws {
        let rates: [Double] = [8_000, 11_025, 16_000, 22_050, 32_000, 44_100, 48_000, 88_200, 96_000, 176_400, 192_000]
        var generator = SeededGenerator(seed: 1_011)
        var hertzBeyond = 0, anglesBeyond = 0
        for index in 0 ..< 100_000 {
            let rate = rates[index % rates.count]
            let hertz = generator.nextUnit() * rate / 2
            let radians = try Frequency.hertz(hertz).radiansPerSample(sampleRate: rate)
            let back = try Frequency.radiansPerSample(radians).hertz(sampleRate: rate)
            if abs(back - hertz) > ulp(hertz) { hertzBeyond += 1 }
            let angle = generator.nextUnit() * .pi
            let hertzOfAngle = try Frequency.radiansPerSample(angle).hertz(sampleRate: rate)
            let angleBack = try Frequency.hertz(hertzOfAngle).radiansPerSample(sampleRate: rate)
            if abs(angleBack - angle) > ulp(angle) { anglesBeyond += 1 }
        }
        #expect(hertzBeyond == 0, "hertz → radians per sample → hertz beyond 1 ulp")
        #expect(anglesBeyond == 0, "radians per sample → hertz → radians per sample beyond 1 ulp")
        #expect(try Frequency.hertz(24_000).radiansPerSample(sampleRate: 48_000) == .pi)
        #expect(try Frequency.normalized(0.5).radiansPerSample(sampleRate: 48_000) == .pi)
        #expect(try Frequency.fractionOfNyquist(1).radiansPerSample(sampleRate: 44_100) == .pi)
        // Where radians · rate passes the largest Double, the plain division stands, as before.
        #expect(try Frequency.radiansPerSample(1e304).hertz(sampleRate: 48_000) == 1e304 / (2 * .pi) * 48_000)
        #expect(throws: DSPError.invalidParameter(stage: .none, parameter: "frequency", reason: "10000000000.0 Hz has no finite value in radians per sample at 1e-300 Hz")) {
            try Frequency.hertz(1e10).radiansPerSample(sampleRate: 1e-300)
        }
    }

    /// HTK mel, Slaney mel and the MIDI note round-trip within 10⁻¹⁴ in every decade from 1 mHz to
    /// 100 kHz (A-2).
    @Test func logarithmicUnitsRoundTripInEveryDecadeFromOneMillihertz() throws {
        var generator = SeededGenerator(seed: 1_012)
        var worstHTK = 0.0, worstSlaney = 0.0, worstMIDI = 0.0
        for decade in -3 ..< 5 {
            for _ in 0 ..< 2_000 {
                let hertz = pow(10, Double(decade) + generator.nextUnit())
                let htk = try Frequency.hertz(hertz).mel(sampleRate: 192_000, formula: .htk)
                let htkBack = try Frequency.mel(htk, formula: .htk).hertz(sampleRate: 192_000)
                worstHTK = max(worstHTK, abs(htkBack - hertz) / hertz)
                let slaney = try Frequency.hertz(hertz).mel(sampleRate: 192_000, formula: .slaney)
                let slaneyBack = try Frequency.mel(slaney, formula: .slaney).hertz(sampleRate: 192_000)
                worstSlaney = max(worstSlaney, abs(slaneyBack - hertz) / hertz)
                let note = try Frequency.hertz(hertz).midiNote(sampleRate: 192_000)
                let noteBack = try Frequency.midiNote(note).hertz(sampleRate: 192_000)
                worstMIDI = max(worstMIDI, abs(noteBack - hertz) / hertz)
            }
        }
        #expect(worstHTK <= 1e-14, "HTK mel: the worst relative error is \(worstHTK)")
        #expect(worstSlaney <= 1e-14, "Slaney mel: the worst relative error is \(worstSlaney)")
        #expect(worstMIDI <= 1e-14, "MIDI note: the worst relative error is \(worstMIDI)")
    }

    /// A value resolved in its own unit is checked as every other path checks it: the sample rate,
    /// and a finite frequency in hertz (A-3).
    @Test func theIdentityPathsValidateTheSampleRate() {
        for rate in [0.0, -48_000, .nan, .infinity] {
            #expect(throws: DSPError.self, "\(rate)") { try Frequency.midiNote(60).midiNote(sampleRate: rate) }
            #expect(throws: DSPError.self, "\(rate)") { try Frequency.mel(10).mel(sampleRate: rate) }
            #expect(throws: DSPError.self, "\(rate)") { try Frequency.mel(1_200, formula: .htk).mel(sampleRate: rate, formula: .htk) }
        }
        #expect(throws: DSPError.invalidParameter(stage: .none, parameter: "sampleRate", reason: "a sample rate must be positive and finite, not 0.0")) {
            try Frequency.midiNote(60).midiNote(sampleRate: 0)
        }
        #expect(throws: DSPError.invalidParameter(stage: .none, parameter: "frequency", reason: "MIDI note 1000000.0 is negative or not finite")) {
            try Frequency.midiNote(1e6).midiNote(sampleRate: 48_000)
        }
    }

    /// A mel formula of the app's own that gives a value that is not finite is a typed error (B-16).
    @Test func aMelValueThatIsNotFiniteIsATypedError() {
        struct NaNMel: MelFormula {
            func mel(fromHertz hertz: Double) -> Double { .nan }
            func hertz(fromMel mel: Double) -> Double { mel }
        }
        struct Octaves: MelFormula {
            func mel(fromHertz hertz: Double) -> Double { log2(hertz / 55) }
            func hertz(fromMel mel: Double) -> Double { 55 * pow(2, mel) }
        }
        #expect(throws: DSPError.invalidParameter(stage: .none, parameter: "frequency", reason: "100.0 Hz has no finite mel value: the formula gives nan")) {
            try Frequency.hertz(100).mel(sampleRate: 48_000, formula: NaNMel())
        }
        #expect(throws: DSPError.invalidParameter(stage: .none, parameter: "frequency", reason: "0.0 Hz has no finite mel value: the formula gives -inf")) {
            try Frequency.hertz(0).mel(sampleRate: 48_000, formula: Octaves())
        }
    }

    /// The documented animatable values of a value that is not finite: NaN stays NaN (B-16).
    @Test func theAnimatableValueOfAValueThatIsNotFinite() {
        #expect(Frequency.hertz(.nan).animatableValue.isNaN)
        #expect(Frequency.hertz(.infinity).animatableValue == .infinity)
        #expect(Frequency.hertz(-.infinity).animatableValue == log2(1e-9))
        #expect(Frequency.hertz(-5).animatableValue == log2(1e-9))
        #expect(Frequency.midiNote(.nan).animatableValue.isNaN)
        #expect(Frequency.mel(.infinity).animatableValue == .infinity)
    }
}

@Suite("Mel formulas")
struct MelFormulaTests {
    @Test func slaneyIsLinearBelowOneKilohertzAndLogarithmicAbove() {
        #expect(DSP.mel(fromHertz: 0) == 0)
        #expect(DSP.mel(fromHertz: 200) == 3)
        #expect(DSP.mel(fromHertz: 1_000) == 15)
        expectClose(DSP.mel(fromHertz: 6_400), 42, .relative(1e-14))
        #expect(DSP.hertz(fromMel: 15) == 1_000)
        expectClose(DSP.hertz(fromMel: 42), 6_400, .relative(1e-14))
    }

    @Test func htkMatchesItsDefinition() {
        #expect(DSP.mel(fromHertz: 0, formula: .htk) == 0)
        expectClose(DSP.mel(fromHertz: 700, formula: .htk), 2_595 * log10(2.0), .relative(1e-15))
        expectClose(DSP.hertz(fromMel: 2_595 * log10(2.0), formula: .htk), 700, .relative(1e-14))
    }

    @Test func conversionsRoundTripWithinTenToTheMinusNine() {
        let grid = stride(from: 0.0, through: 24_000, by: 37.5).map { $0 }
        expectClose(DSP.hertz(fromMel: DSP.mel(fromHertz: grid)), grid, .relative(1e-9))
        expectClose(DSP.hertz(fromMel: DSP.mel(fromHertz: grid, formula: .htk), formula: .htk), grid.map { max($0, 0) }, .absolute(1e-8))
        for hertz in grid.dropFirst() {
            expectClose(DSP.hertz(fromMel: DSP.mel(fromHertz: hertz, formula: .htk), formula: .htk), hertz, .relative(1e-9))
        }
    }

    @Test func bothFormulasAreMonotonic() {
        var previousSlaney = -1.0, previousHTK = -1.0
        for hertz in stride(from: 0.0, through: 22_050, by: 10) {
            let slaney = DSP.mel(fromHertz: hertz), htk = DSP.mel(fromHertz: hertz, formula: .htk)
            #expect(slaney > previousSlaney)
            #expect(htk > previousHTK)
            previousSlaney = slaney
            previousHTK = htk
        }
    }

    @Test func aFormulaWrittenOutsideThePackageIsPassedTheSameWay() throws {
        struct Octaves: MelFormula {
            func mel(fromHertz hertz: Double) -> Double { log2(hertz / 55) }
            func hertz(fromMel mel: Double) -> Double { 55 * pow(2, mel) }
        }
        #expect(DSP.hertz(fromMel: 3, formula: Octaves()) == 440)
        #expect(try Frequency.mel(3, formula: Octaves()).hertz(sampleRate: 48_000) == 440)
        #expect(Frequency.mel(3, formula: Octaves()) != Frequency.mel(3))
    }
}

@Suite("Amplification and decibels (WP-102)")
struct AmplificationTests {
    @Test(arguments: [
        (1.0, 0.0), (10.0, 20.0), (0.1, -20.0), (2.0, 6.020599913279624), (0.5, -6.020599913279624),
        (1e-8, -160.0), (0.0, -160.0), (1e-12, -160.0), (-1.0, 0.0), (-0.1, -20.0),
    ])
    func amplitudeDecibelsTable(amplitude: Double, decibels: Double) {
        expectClose(DSP.decibels(fromAmplitude: amplitude), decibels, .absolute(1e-12))
    }

    @Test(arguments: [
        (1.0, 0.0), (10.0, 10.0), (0.1, -10.0), (2.0, 3.010299956639812), (1e-16, -160.0), (0.0, -160.0),
        (1e-30, -160.0), (-1.0, -160.0), (-1e9, -160.0),
    ])
    func powerDecibelsTable(power: Double, decibels: Double) {
        expectClose(DSP.decibels(fromPower: power), decibels, .absolute(1e-12))
    }

    @Test func referenceAndFloorAreHonoured() {
        expectClose(DSP.decibels(fromAmplitude: 2, reference: 2), 0, .absolute(1e-12))
        expectClose(DSP.decibels(fromPower: 4, reference: 2), 3.010299956639812, .absolute(1e-12))
        #expect(DSP.decibels(fromAmplitude: 1e-5, floor: -80) == -80)
        #expect(DSP.decibels(fromAmplitude: 0, floor: -80) == -80)
        #expect(DSP.decibels(fromPower: 0, floor: -90) == -90)
        #expect(DSP.decibels(fromAmplitude: 1, reference: 0) == -160, "a reference that is not positive gives the floor")
        #expect(DSP.decibels(fromPower: 1, reference: -1) == -160)
        #expect(DSP.decibels(fromAmplitude: .nan) == -160, "no NaN comes back (NUM-1)")
        #expect(DSP.decibels(fromPower: .nan) == -160)
        #expect(DSP.decibels(fromAmplitude: .infinity).isFinite)
        #expect(DSP.decibels(fromPower: .infinity).isFinite)
    }

    @Test func inversesUndoTheConversions() {
        for decibels in stride(from: -150.0, through: 60, by: 7.5) {
            expectClose(DSP.decibels(fromAmplitude: DSP.amplitude(fromDecibels: decibels)), decibels, .absolute(1e-10))
            expectClose(DSP.decibels(fromPower: DSP.power(fromDecibels: decibels)), decibels, .absolute(1e-10))
        }
        #expect(DSP.amplitude(fromDecibels: 0) == 1)
        #expect(DSP.power(fromDecibels: 0) == 1)
        expectClose(DSP.amplitude(fromDecibels: 20, reference: 3), 30, .relative(1e-14))
        expectClose(DSP.power(fromDecibels: 20, reference: 3), 300, .relative(1e-14))
    }

    @Test func vectorFormsAgreeWithTheScalarOnes() {
        let amplitudes: [Float] = [1, 10, 0.1, 2, 0.5, 0, -1, -0.1, 1e-9, 3.3e-4, .nan, 123.456]
        let expectedAmplitude = amplitudes.map { Float(DSP.decibels(fromAmplitude: Double($0))) }
        expectClose(DSP.decibels(fromAmplitude: amplitudes), expectedAmplitude, .absolute(2e-5))

        let powers: [Float] = [1, 10, 0.1, 2, 0, -1, 1e-20, 7.7e-6, .nan, 5_000]
        let expectedPower = powers.map { Float(DSP.decibels(fromPower: Double($0))) }
        expectClose(DSP.decibels(fromPower: powers), expectedPower, .absolute(2e-5))

        expectClose(DSP.decibels(fromAmplitude: [1, 1e-6, 0], reference: 2, floor: -90), [-6.0206, -90, -90], .absolute(1e-4))
        expectClose(DSP.decibels(fromPower: [4, 0], reference: 2, floor: -30), [3.0103, -30], .absolute(1e-4))
        #expect(DSP.decibels(fromAmplitude: [1, 2], reference: 0) == [-160, -160])
        #expect(DSP.decibels(fromAmplitude: [Float]()).isEmpty)
        #expect(DSP.decibels(fromPower: [Float]()).isEmpty)
    }

    @Test func vectorInversesUndoTheConversions() {
        let decibels: [Float] = [-120, -60, -20, -6.0206, 0, 6.0206, 20]
        expectClose(DSP.amplitude(fromDecibels: decibels), [1e-6, 1e-3, 0.1, 0.5, 1, 2, 10], .relative(1e-5))
        expectClose(DSP.power(fromDecibels: decibels), [1e-12, 1e-6, 0.01, 0.25, 1, 4, 100], .relative(1e-5))
        expectClose(DSP.amplitude(fromDecibels: [0, 20], reference: 3), [3, 30], .relative(1e-5))
        expectClose(DSP.power(fromDecibels: [0, 10], reference: 3), [3, 30], .relative(1e-5))
        expectClose(DSP.decibels(fromAmplitude: DSP.amplitude(fromDecibels: decibels)), decibels, .absolute(1e-3))
        #expect(DSP.amplitude(fromDecibels: [Float]()).isEmpty)
        #expect(DSP.power(fromDecibels: [Float]()).isEmpty)
    }

    @Test func vectorConversionsWorkInPlaceAndAllocateNothing() {
        let buffer = UnsafeMutablePointer<Float>.allocate(capacity: 1_024)
        defer { buffer.deallocate() }
        var index = 0
        while index < 1_024 { buffer[index] = Float(index + 1) / 1_024; index += 1 }
        expectNoAllocations {
            DSP.decibels(fromAmplitude: buffer, into: buffer, count: 1_024)
            DSP.amplitude(fromDecibels: buffer, into: buffer, count: 1_024)
            DSP.decibels(fromPower: buffer, into: buffer, count: 1_024)
            DSP.power(fromDecibels: buffer, into: buffer, count: 1_024)
            DSP.decibels(fromAmplitude: buffer, into: buffer, count: 0)
        }
        expectClose(buffer[1_023], 1, .relative(1e-4))
        expectClose(buffer[511], 0.5, .relative(1e-4))
    }

    @Test func amplificationCarriesItsUnit() {
        #expect(Amplification.linear(2).linear == 2)
        expectClose(Amplification.linear(2).decibels, 6.020599913279624, .absolute(1e-12))
        #expect(Amplification.decibels(-3).decibels == -3)
        expectClose(Amplification.decibels(-3).linear, 0.7079457843841379, .relative(1e-14))
        expectClose(Amplification.decibels(-3).powerRatio, 0.5011872336272722, .relative(1e-14))
        #expect(Amplification.linear(0).decibels == -160, "clamped at the floor, not −∞")
        #expect(Amplification.linear(0).decibels(floor: -100) == -100)
        #expect(Amplification.decibels(-200).decibels == -160)
        #expect(Amplification.decibels(-200).decibels(floor: -300) == -200)
        #expect(Amplification.unity.isUnity)
        #expect(Amplification.decibels(0).isUnity)
        #expect(!Amplification.decibels(0.1).isUnity)
        #expect(Amplification.linear(-1).linear == -1, "a negative factor inverts")
        #expect(Amplification.linear(1) != Amplification.decibels(0), "an amplification keeps the unit it was stated in")
        #expect(Amplification.linear(2).value == 2)
        #expect(Amplification.linear(2).description == "×2.0")
        #expect(Amplification.decibels(-3).description == "-3.0 dB")
    }

    @Test func animatableValuesAreDecibels() {
        #expect(Amplification.decibels(-12).animatableValue == -12)
        expectClose(Amplification.linear(0.5).animatableValue, -6.0206, .absolute(1e-4))
        let gain = Amplification.linear(0.5)
        #expect(gain.replacing(animatableValue: gain.animatableValue) == gain, "the round trip is the identity")
        expectClose(gain.replacing(animatableValue: 0).linear, 1, .relative(1e-12))
        #expect(Amplification.linear(-0.5).replacing(animatableValue: 0).linear == -1, "the sign of a linear factor is kept")
        #expect(Amplification.decibels(-12).replacing(animatableValue: -6) == .decibels(-6))
    }

    /// Two finite arguments give a finite level: where their ratio is not a normal number, the
    /// level comes from the two logarithms (A-4).
    @Test func aRatioBeyondDoubleIsComputedFromTheLogarithms() {
        expectClose(DSP.decibels(fromAmplitude: 1e200, reference: 1e-200), 8_000, .relative(1e-15))
        expectClose(DSP.decibels(fromPower: 1e200, reference: 1e-200), 4_000, .relative(1e-15))
        expectClose(DSP.decibels(fromAmplitude: 1, reference: .leastNonzeroMagnitude), 6_466.124_306_862_316, .relative(1e-12))
        expectClose(DSP.decibels(fromAmplitude: .greatestFiniteMagnitude, reference: 0.5), 6_171.114_911_111_615, .relative(1e-12))
        expectClose(DSP.decibels(fromAmplitude: 1e-200, reference: 1e200, floor: -10_000), -8_000, .relative(1e-15))
        #expect(DSP.decibels(fromAmplitude: 0.5) == 20 * log10(0.5), "a normal ratio keeps the one logarithm")
    }

    /// A floor that is not finite counts as the default floor in every form, and a stated value that
    /// is not finite gives the floor or the largest Double (A-5, B-17).
    @Test func aFloorThatIsNotFiniteIsTheDefaultFloor() {
        for floor in [Double.nan, .infinity, -.infinity] {
            #expect(DSP.decibels(fromAmplitude: 0, floor: floor) == -160, "\(floor)")
            #expect(DSP.decibels(fromPower: 0, floor: floor) == -160, "\(floor)")
            #expect(DSP.decibels(fromAmplitude: 0.5, floor: floor) == DSP.decibels(fromAmplitude: 0.5), "\(floor)")
            #expect(Amplification.linear(0).decibels(floor: floor) == -160, "\(floor)")
            #expect(Amplification.decibels(-200).decibels(floor: floor) == -160, "\(floor)")
        }
        #expect(Amplification.decibels(.nan).decibels == -160)
        #expect(Amplification.decibels(.infinity).decibels == .greatestFiniteMagnitude)
        #expect(Amplification.decibels(-.infinity).decibels == -160)

        let amplitudes = DSP.decibels(fromAmplitude: [0, 1, .nan, .infinity, -2] as [Float], floor: .nan)
        #expect(amplitudes.allSatisfy { $0.isFinite }, "\(amplitudes)")
        expectClose(amplitudes[0], -160, .absolute(1e-3))
        expectClose(amplitudes[2], -160, .absolute(1e-3))
        expectClose(amplitudes[1], 0, .absolute(1e-6))
        #expect(amplitudes[3] > 770 && amplitudes[3] < 771, "\(amplitudes[3])")
        expectClose(amplitudes[4], 6.0206, .absolute(1e-4))

        var powers: [Float] = [0, 1, .infinity]
        powers.withUnsafeMutableBufferPointer { buffer in
            guard let base = buffer.baseAddress else { return }
            DSP.decibels(fromPower: base, into: base, count: buffer.count, floor: .infinity)
        }
        expectClose(powers[0], -160, .absolute(1e-3))
        expectClose(powers[1], 0, .absolute(1e-6))
        #expect(powers[2] > 385 && powers[2] < 386, "\(powers[2])")
    }
}

@Suite("Roll-off (WP-103)")
struct RollOffTests {
    @Test(arguments: [(12.0, 2), (24.0, 4), (48.0, 8), (96.0, 16), (6.0, 1), (6.0206, 1), (18.0, 3), (36.0, 6)])
    func decibelsPerOctaveMapToOrders(slope: Double, order: Int) throws {
        #expect(try RollOff.decibelsPerOctave(slope).order() == order)
        #expect(try RollOff.decibelsPerOctave(slope).order(rounding: .nearest) == order)
        #expect(try RollOff.decibelsPerOctave(slope).order(rounding: .up) == order)
    }

    @Test func aSlopeBetweenOrdersThrowsUnderExactAndRoundsOtherwise() throws {
        #expect(throws: DSPError.self) { try RollOff.decibelsPerOctave(25).order() }
        #expect(try RollOff.decibelsPerOctave(25).order(rounding: .up) == 5)
        #expect(try RollOff.decibelsPerOctave(25).order(rounding: .nearest) == 4)
        #expect(try RollOff.decibelsPerOctave(27.5).order(rounding: .nearest) == 5)
        #expect(try RollOff.decibelsPerOctave(24.1).order(rounding: .up) == 5, "four orders are 24.08 dB, short of 24.1")
        #expect(try RollOff.decibelsPerOctave(25).order(rounding: .exact(relativeTolerance: 0.05)) == 4)
        #expect(throws: DSPError.self) { try RollOff.decibelsPerOctave(24).order(rounding: .exact(relativeTolerance: 0.001)) }
        do {
            _ = try RollOff.decibelsPerOctave(25).order()
        } catch {
            guard case .invalidParameter(_, let parameter, let reason) = error else { Issue.record("unexpected \(error)"); return }
            #expect(parameter == "rollOff")
            #expect(reason.contains("24.08") && reason.contains("30.10"), "the reason names the nearest slopes: \(reason)")
        }
    }

    @Test func decadesAndOrdersAreTheSameScale() throws {
        #expect(try RollOff.decibelsPerDecade(80).order() == 4)
        #expect(try RollOff.decibelsPerDecade(20).order() == 1)
        #expect(try RollOff.order(7).order() == 7)
        #expect(RollOff.order(4).decibelsPerDecade == 80)
        expectClose(RollOff.order(4).decibelsPerOctave, 24.08239965311849, .relative(1e-15))
        expectClose(RollOff.decibelsPerDecade(80).decibelsPerOctave, 24.08239965311849, .relative(1e-15))
        expectClose(RollOff.decibelsPerOctave(24.08239965311849).decibelsPerDecade, 80, .relative(1e-15))
        #expect(RollOff.decibelsPerOctave(24).decibelsPerOctave == 24)
        #expect(RollOff.decibelsPerDecade(80).decibelsPerDecade == 80)
        expectClose(RollOff.decibelsPerOctavePerOrder, 6.020599913279624, .relative(1e-15))
        expectClose(RollOff.decibelsPerOctave(24).fractionalOrder, 3.986, .absolute(1e-3))
        #expect(RollOff.decibelsPerDecade(50).fractionalOrder == 2.5)
        #expect(RollOff.order(3).fractionalOrder == 3)
    }

    @Test func slopesThatAreNoFilterAreTypedErrors() throws {
        for slope in [0.0, -24, .nan, .infinity] {
            for rounding in [ExactRollOffRounding(), NearestRollOffRounding(), UpwardRollOffRounding()] as [any RollOffRounding] {
                #expect(throws: DSPError.self, "\(slope) under \(rounding)") { try RollOff.decibelsPerOctave(slope).order(rounding: rounding) }
            }
        }
        #expect(throws: DSPError.self) { try RollOff.order(0).order() }
        #expect(throws: DSPError.self) { try RollOff.order(-2).order(rounding: .up) }
        #expect(throws: DSPError.self) { try RollOff.decibelsPerOctave(2).order(rounding: .nearest) }
        #expect(try RollOff.decibelsPerOctave(2).order(rounding: .up) == 1)
        #expect(throws: DSPError.self) { try RollOff.decibelsPerOctave(1e9).order(rounding: .nearest) }
    }

    @Test func valueSemantics() {
        #expect(RollOff.decibelsPerOctave(24) == .decibelsPerOctave(24))
        #expect(RollOff.decibelsPerOctave(24) != .order(4))
        #expect(RollOff.order(4).value == 4)
        #expect(ExactRollOffRounding() == .exact(relativeTolerance: 0.02))
        #expect(AnyHashable(ExactRollOffRounding()) != AnyHashable(NearestRollOffRounding()))
        #expect(Set([RollOff.order(4).description, RollOff.decibelsPerOctave(24).description, RollOff.decibelsPerDecade(80).description]).count == 3)
    }

    /// An order whose `Double` is 2⁶³ describes itself, and `order()` throws for it (A-6, B-1).
    @Test func aHugeOrderIsATypedErrorWithoutATrap() {
        #expect(RollOff.order(.max).description == "order 9223372036854775808")
        #expect(RollOff.order(.min).description == "order -9223372036854775808")
        #expect(throws: DSPError.invalidParameter(stage: .none, parameter: "rollOff", reason: "order 9223372036854775808 asks for an order above 4 096")) {
            try RollOff.order(.max).order()
        }
        #expect(RollOff.order(Int(Double(Int.max).nextDown)).description == "order 9223372036854774784")
    }

    /// `.up` takes a slope within 10⁻⁶ relative of a whole order as that order, and rounds any
    /// other slope up (§6.3.4 as CR-029 item 1 words it; A-7).
    @Test func upAllowsOnePartInAMillionAndNoMore() throws {
        func slope(_ order: Int, _ x: Double) -> RollOff {
            RollOff.decibelsPerOctave(Double(order) * RollOff.decibelsPerOctavePerOrder * (1 + x))
        }
        for k in Array(1 ... 16) + [4_095] {
            for x in [5e-7, 9e-7, -5e-7, -2e-6] {
                #expect(try slope(k, x).order(rounding: .up) == k, "order \(k), relative \(x)")
            }
            for x in [1.1e-6, 2e-6] {
                #expect(try slope(k, x).order(rounding: .up) == k + 1, "order \(k), relative \(x)")
            }
        }
        #expect(try RollOff.decibelsPerOctave(6.0206).order(rounding: .up) == 1)
        #expect(try RollOff.decibelsPerOctave(1e-7 * RollOff.decibelsPerOctavePerOrder).order(rounding: .up) == 1, "a slope far below one order is at least order 1")
    }

    // MARK: The rule as a protocol (fix cycle 1 of M4a, G-1)

    /// Each stock rule answers when it is called directly, not through `order(rounding:)`: a
    /// slope that is no filter is refused with `rollOff`, never a trap, and 25 dB per octave
    /// gets what `order(rounding:)` gives.
    @Test func theStockRulesAnswerWhenCalledDirectly() throws {
        let rules: [any RollOffRounding] = [ExactRollOffRounding(), NearestRollOffRounding(), UpwardRollOffRounding()]
        for rule in rules {
            for slope in [0.0, -24, .nan, .infinity, -.infinity, 1e9] {
                let error = #expect(throws: DSPError.self, "\(slope) dB per octave under \(rule)") {
                    try rule.order(for: .decibelsPerOctave(slope))
                }
                guard case .invalidParameter(_, let parameter, _)? = error else {
                    Issue.record("\(slope) dB per octave under \(rule): \(String(describing: error))")
                    continue
                }
                #expect(parameter == "rollOff", "\(slope) dB per octave under \(rule)")
            }
            let direct = Result { () throws(DSPError) -> Int in try rule.order(for: .decibelsPerOctave(25)) }
            let through = Result { () throws(DSPError) -> Int in try RollOff.decibelsPerOctave(25).order(rounding: rule) }
            #expect(direct == through, "\(rule)")
        }
    }

    /// The tolerance of `.exact` is refused by its own name when it is not finite or is
    /// negative; −0.0 is a tolerance of zero.
    @Test func aToleranceThatIsNotFiniteOrIsNegativeIsRefused() throws {
        for tolerance in [Double.nan, .infinity, -0.5] {
            let refusal = DSPError.invalidParameter(stage: .none, parameter: "relativeTolerance",
                                                    reason: "a relative tolerance must be finite and not negative, not \(tolerance)")
            #expect(throws: refusal) { try RollOff.decibelsPerOctave(24).order(rounding: .exact(relativeTolerance: tolerance)) }
            #expect(throws: refusal) { try ExactRollOffRounding(relativeTolerance: tolerance).order(for: .order(4)) }
        }
        // −0.0: a whole order is accepted, and a slope between orders is the slope's error.
        #expect(try RollOff.order(4).order(rounding: .exact(relativeTolerance: -0.0)) == 4)
        let error = #expect(throws: DSPError.self) { try RollOff.decibelsPerOctave(24).order(rounding: .exact(relativeTolerance: -0.0)) }
        guard case .invalidParameter(_, let parameter, _)? = error else {
            Issue.record("24 dB per octave with a tolerance of −0.0: \(String(describing: error))")
            return
        }
        #expect(parameter == "rollOff")
    }

    /// A positive slope is a positive number of orders, even when its quotient underflows:
    /// 5·10⁻³²⁴ dB per octave is order 1 under `.up` and less than half an order under `.nearest`.
    @Test func aSubnormalSlopeIsPositive() throws {
        let slope = RollOff.decibelsPerOctave(5e-324)
        #expect(try slope.order(rounding: .up) == 1)
        let error = #expect(throws: DSPError.self) { try slope.order(rounding: .nearest) }
        guard case .invalidParameter(_, let parameter, let reason)? = error else {
            Issue.record("\(slope) under .nearest: \(String(describing: error))")
            return
        }
        #expect(parameter == "rollOff")
        #expect(reason.contains("less than half an order"), "\(reason)")
    }

    /// A rule of the caller's own is asked with the slope as it was stated, in every unit, and
    /// its answer is held to 1 … 4 096.
    @Test func aRuleOfTheCallersIsCalledWithTheSlope() throws {
        for slope in [RollOff.decibelsPerOctave(25), .decibelsPerDecade(50), .order(3)] {
            #expect(try slope.order(rounding: SlopeAnsweringRounding(slope: slope)) == 3, "\(slope)")
        }
        for answer in [0, 5_000] {
            let rule = FixedOrderRounding(answer: answer)
            let refusal = DSPError.invalidParameter(stage: .none, parameter: "rounding",
                                                    reason: "the rounding \(rule) gave order \(answer) for 24.0 dB per octave: an order lies in 1 … 4 096")
            #expect(throws: refusal) { try RollOff.decibelsPerOctave(24).order(rounding: rule) }
        }
    }
}

/// A rule of the caller's own that answers 3 for the slope it holds and 1 for any other, so
/// that its answer shows which slope it was asked with.
private struct SlopeAnsweringRounding: RollOffRounding {
    let slope: RollOff

    func order(for rollOff: RollOff) throws(DSPError) -> Int { rollOff == slope ? 3 : 1 }
}

/// A rule of the caller's own that answers one order, whatever the slope.
private struct FixedOrderRounding: RollOffRounding {
    let answer: Int

    func order(for rollOff: RollOff) throws(DSPError) -> Int { answer }
}
