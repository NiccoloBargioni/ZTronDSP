import Foundation
import Testing
@testable import ZTronDSPAnalysis
@testable import ZTronDSPCore
import ZTronDSPTesting

/// The mask of a strategy for a list of (component, competitor) pairs: the function the strategy makes, with the
/// competitor times `margin`.
func shares(_ strategy: any MaskStrategy, _ pairs: [(Float, Float)], margin: Float = 1, floor: Float = 1e-10) throws -> [Float] {
    let function = try strategy.makeMask(binCount: max(pairs.count, 1))
    let component = pairs.map { $0.0 }, competitor = pairs.map { $0.1 }
    var mask = [Float](repeating: -1, count: pairs.count)
    component.withUnsafeBufferPointer { own in
        competitor.withUnsafeBufferPointer { other in
            mask.withUnsafeMutableBufferPointer { function.mask(own.baseAddress!, against: other.baseAddress!, margin: margin, floor: floor, into: $0.baseAddress!, count: pairs.count) }
        }
    }
    return mask
}

/// The magnitude spectrogram of a fixture as the golden vectors of the separation frame it:
/// a Hann window of 1 024 samples, centred frames.
func separationSpectrogram(of fixture: String, hop: Int) throws -> (frames: [[Float]], format: SignalFormat) {
    let golden = try GoldenFile(named: "fixtures", in: .module).require(fixture)
    let format = SignalFormat(sampleRate: try golden.number("sampleRate"))
    let frames: [[Float]] = try Pipeline { STFT(frame: 1_024, hop: hop, alignment: .centered); Magnitude() }
        .process(try golden.floats("samples"), format: format, blockSize: 441)
    return (frames, format)
}

/// A strategy written outside the package that cannot make a mask: its `makeMask` refuses every spectrum (D7).
struct NoMask: MaskStrategy {
    func makeMask(binCount: Int) throws(DSPError) -> any MaskFunction {
        throw .invalidParameter(stage: .none, parameter: "mask", reason: "this strategy makes no mask for \(binCount) bins")
    }
}

/// A strategy written outside the package that allocates when it makes its function: shares of ½ for `binCount`
/// bins, which the function copies into every mask (D7, §5.11.1).
struct HalfShares: MaskStrategy {
    func makeMask(binCount: Int) throws(DSPError) -> any MaskFunction { HalfShareFunction(binCount: binCount) }
}

/// The function of `HalfShares`: its memory is allocated when it is made, on the control context; `mask` copies it.
final class HalfShareFunction: MaskFunction {
    private let binCount: Int
    private let halves: UnsafeMutablePointer<Float>

    init(binCount: Int) {
        self.binCount = binCount
        halves = .allocate(capacity: binCount)
        halves.initialize(repeating: 0.5, count: binCount)
    }

    deinit { halves.deallocate() }

    func mask(_ component: UnsafePointer<Float>, against competitor: UnsafePointer<Float>, margin: Float, floor: Float, into mask: UnsafeMutablePointer<Float>, count: Int) {
        mask.update(from: halves, count: Swift.min(count, binCount))
    }
}

/// The HPSS masks: hard, soft, margins, the zero-denominator rule (WP-530).
@Suite("Separation masks")
struct SeparationMaskTests {
    // MARK: The strategies

    @Test func theSoftMaskIsAShareOfPowers() throws {
        let pairs: [(Float, Float)] = [(1, 1), (3, 4), (4, 3), (1, 0), (0, 1), (2, 0.5), (1e-3, 1e-6), (10, 1e-9)]
        for power in [1.0, 2.0, 3.5, 0.5, 8] {
            let mask = try shares(SoftMask(power: power), pairs)
            let expected = pairs.map { pair -> Double in
                let own = pow(Double(pair.0), power), other = pow(Double(pair.1), power)
                return own / (own + other)
            }
            expectClose(mask, expected, .absolute(2e-6), "power \(power)")
            #expect(mask.allSatisfy { $0 >= 0 && $0 <= 1 })
        }
        try expectClose(shares(.soft(power: 2), [(3, 4)]), [0.36], .absolute(1e-7))
        let quarter = try shares(.soft(power: 1), [(1, 3)]), half = try shares(SoftMask(), [(1, 1)])
        #expect(quarter == [0.25] && half == [0.5])
        #expect(SoftMask().power == 2 && SoftMask.soft(power: 3).power == 3 && SoftMask(power: 2) == .soft(power: 2) && SoftMask(power: 2) != SoftMask(power: 1))
        // The two masks of a bin add up to 1 at unit margins.
        let harmonic = try shares(.soft(power: 2), pairs), percussive = try shares(.soft(power: 2), pairs.map { ($0.1, $0.0) })
        expectClose(zip(harmonic, percussive).map { $0 + $1 }, [Double](repeating: 1, count: pairs.count), .absolute(1e-6))
    }

    @Test func theHardMaskIsTheLimitOfTheSoftOne() throws {
        let pairs: [(Float, Float)] = [(1, 1), (3, 4), (4, 3), (1, 0), (0, 1), (2, 2.000_001), (1e-12, 1e-13), (0, 0)]
        #expect(try shares(.hard, pairs) == [0, 0, 1, 1, 0, 0, 0, 0], "1 where the component exceeds the competitor; a tie goes to neither; nothing under the floor")
        // A large power is nearly there, wherever the two differ.
        let steep = try shares(.soft(power: 200), pairs)
        for (index, share) in try shares(.hard, pairs).enumerated() where pairs[index].0 != pairs[index].1 && index < 5 {
            expectClose(steep[index], share, .absolute(1e-6))
        }
        #expect(HardMask() == .hard)
    }

    @Test func whereNeitherMedianReachesTheFloorBothMasksAreZero() throws {
        let silent: [(Float, Float)] = [(0, 0), (1e-12, 1e-11), (1e-11, 0), (.leastNonzeroMagnitude, .leastNonzeroMagnitude)]
        for strategy in [SoftMask(power: 2) as any MaskStrategy, SoftMask(power: 1), SoftMask(power: 3), HardMask()] {
            #expect(try shares(strategy, silent) == [0, 0, 0, 0], "\(strategy): 0/0 is no share (NUM-1)")
            // One side at the floor is known.
            #expect(try shares(strategy, [(1e-10, 0), (0, 1e-10)]) == [1, 0], "\(strategy)")
        }
        // A floor of 0 is no floor: a soft mask then shares a bin without medians equally.
        let softTie = try shares(.soft(power: 2), [(0, 0)], floor: 0), hardTie = try shares(.hard, [(0, 0)], floor: 0)
        #expect(softTie == [0.5] && hardTie == [0])
        // The caller moves the floor.
        let underFloor = try shares(.soft(power: 2), [(0.5, 0.5)], floor: 1), atFloor = try shares(.soft(power: 2), [(0.5, 0.5)], floor: 0.5)
        #expect(underFloor == [0] && atFloor == [0.5])
    }

    @Test func noShareIsEverNotANumber() throws {
        // Levels at which a power overflows or underflows, infinities, and values that are not numbers.
        let wild: [(Float, Float)] = [(1e30, 1e30), (3e38, 1), (1, 3e38), (1e-30, 1e-30), (1e-30, 1e-35), (.infinity, .infinity), (.infinity, 1), (1, .infinity),
                                      (.nan, 1), (1, .nan), (.nan, .nan), (.greatestFiniteMagnitude, .greatestFiniteMagnitude)]
        for power in [1.0, 2.0, 3.0, 40] {
            for floor in [Float(0), 1e-10] {
                let mask = try shares(SoftMask(power: power), wild, floor: floor)
                #expect(mask.allSatisfy { $0.isFinite && $0 >= 0 && $0 <= 1 }, "power \(power), floor \(floor): \(mask)")
                #expect(mask[0] == 0.5 && mask[1] == 1 && mask[2] < 1e-30 && mask[5] == 0.5 && mask[6] == 1 && mask[7] == 0)
            }
        }
        let hard = try shares(.hard, wild)
        #expect(hard.allSatisfy { $0 == 0 || $0 == 1 } && hard[1] == 1 && hard[6] == 1 && hard[8] == 0 && hard[9] == 0 && hard[10] == 0)
        // The ratio is taken before the power: the mask does not depend on the level.
        let pairs: [(Float, Float)] = [(1, 2), (3, 1), (5, 5), (0.01, 7)]
        let reference = try shares(.soft(power: 2), pairs)
        for scale in [Float(1e18), 1e-18, 1e25] {
            try expectClose(shares(.soft(power: 2), pairs.map { ($0.0 * scale, $0.1 * scale) }, floor: 0), reference, .absolute(1e-6), "a spectrum \(scale) times as large")
        }
    }

    @Test func aMaskThatIsNoneIsRefused() {
        for power in [0.0, -1, .nan, .infinity] {
            #expect(throws: DSPError.self, "\(power)") { try SoftMask(power: power).validate() }
        }
        #expect(throws: Never.self) { try SoftMask(power: 0.1).validate() }
        #expect(throws: Never.self) { try HardMask().validate() }
        #expect(errorMessage { try SoftMask(power: 0).validate() }?.contains("the power of a soft mask is positive and finite") == true)
    }

    /// D1 (A-18, its first half; Verifier B's `t530SoftMaskPower`): a power single precision
    /// holds as 0 or as +∞ is refused by `validate()`, naming `mask`, before the mask computes in
    /// `Float`; the powers next to the ends of the range pass.
    @Test func aPowerBeyondSinglePrecisionIsRefused() {
        for power in [5e-324, 1e-50, 1e-40, 1e39, .greatestFiniteMagnitude] {
            let message = errorMessage { try SoftMask(power: power).validate() }
            #expect(message?.contains("Invalid parameter mask") == true && message?.contains("single precision") == true, "\(power): \(message ?? "accepted")")
        }
        for power in [3.4e38, 1.2e-38] {
            #expect(throws: Never.self, "\(power)") { try SoftMask(power: power).validate() }
        }
    }

    // MARK: The function a strategy makes (D7, B-16, CR-040 item 4)

    /// B-16: a strategy that cannot make its function is refused when the pipeline is attached, with the stage's
    /// path in the error. `HarmonicPercussive.lower` makes the function once, on the control context (§5.11.1), so
    /// the refusal comes when the pipeline is lowered, before any node is made: a processed source, which lowers its
    /// pipeline when it is prepared and makes no node, refuses the strategy there already.
    @Test func aStrategyThatCannotMakeAMaskIsRefusedWhenAttached() async {
        let signal = TestSignal.whiteNoise(count: 2_048, seed: 0xD7_0001, amplitude: 0.5)
        var attached: DSPError?
        do throws(DSPError) {
            try Pipeline { STFT(frame: 256, hop: 64); HarmonicPercussive(select: .harmonic, mask: NoMask()) }.run(on: signal, format: mono48)
        } catch {
            attached = error
        }
        var prepared: DSPError?
        do throws(DSPError) {
            try await BufferSource(signal, sampleRate: 48_000).processed(by: Pipeline { HPSS(select: .harmonic, mask: NoMask()) }).prepare()
        } catch {
            prepared = error
        }
        for (refusal, bins, label) in [(attached, 129, "attached after STFT(frame: 256, hop: 64)"), (prepared, 1_025, "HPSS in a processed source, prepared")] {
            guard case .invalidParameter(let stage, let parameter, let reason)? = refusal else {
                Issue.record("\(label): refused with invalidParameter, not \(refusal.map { "\($0)" } ?? "accepted")")
                continue
            }
            #expect(parameter == "mask" && reason == "this strategy makes no mask for \(bins) bins" && stage.stageName == "HarmonicPercussive",
                    "\(label): \(parameter): \(reason) (at \(stage))")
        }
    }

    /// §5.11.1: a strategy may allocate when it makes its function, on the control context; the function runs on
    /// the analysis thread without allocating. HPSS with shares of ½ gives half its input, delayed by its latency.
    @Test func aStrategyMayAllocateWhenItMakesItsMask() throws {
        let recipe = Pipeline { HPSS(select: .harmonic, mask: HalfShares()) }
        try expectNoAllocationsRunning(recipe)
        let signal = TestSignal.whiteNoise(count: 16_384, seed: 0xD7_0002, amplitude: 0.5)
        let output = try recipe.process(signal, format: mono48)
        let environment = try environmentAtTheEnd(of: recipe)
        let latency = Int((environment.latency * 48_000).rounded())
        #expect(latency == 2_048 - 512 && output.count == signal.count, "latency \(latency), \(output.count) samples")
        // From one frame in (A-13): the first frame of the resynthesis lies at the edge of the window.
        let range = (latency + 2_048) ..< output.count
        let wanted = range.map { 0.5 * Double(signal[$0 - latency]) }
        let peak = wanted.map { abs($0) }.max() ?? 0
        expectClose(Array(output[range]), wanted, .absolute(1e-6 * peak), "half the input, \(latency) samples late")
        let worst = zip(output[range], wanted).map { abs(Double($0) - $1) }.max() ?? 0
        print("measured D7 (§5.11.1): HPSS with shares of ½ against half its input delayed by \(latency) samples: off by at most \(worst / peak) of the peak")
    }

    /// D7: a function is made for spectra of 1 … 2²⁴ bins, the bound of the CPU lanes of the offline separation; the
    /// stock strategies refuse any other number, naming `binCount`.
    @Test func makingAMaskRefusesASpectrumItCannotHold() {
        for strategy in [SoftMask() as any MaskStrategy, HardMask()] {
            func failure(_ binCount: Int) -> DSPError? {
                do {
                    _ = try strategy.makeMask(binCount: binCount)
                    return nil
                } catch {
                    return error
                }
            }
            for binCount in [0, (1 << 24) + 1, Int.max] {
                let refusal = failure(binCount)
                guard case .invalidParameter(_, let parameter, let reason)? = refusal else {
                    Issue.record("\(strategy), \(binCount) bins: refused with invalidParameter, not \(refusal.map { "\($0)" } ?? "made")")
                    continue
                }
                #expect(parameter == "binCount" && reason == "a mask is made for spectra of 1 to 16 777 216 bins (2²⁴), not \(binCount)",
                        "\(strategy), \(binCount) bins: \(parameter): \(reason)")
            }
            // The ends of the range are made.
            #expect(failure(1) == nil && failure(1 << 24) == nil, "\(strategy)")
        }
    }

    // MARK: Margins and the residual

    @Test func marginsLeaveAResidual() throws {
        let time: [Float] = [4, 1, 3, 3, 0, 2, 1e-12], frequency: [Float] = [1, 4, 3, 2, 0, 0, 1e-12]
        func masks(_ strategy: any MaskStrategy, _ harmonicMargin: Float, _ percussiveMargin: Float) throws -> [HarmonicPercussiveComponent: [Float]] {
            let separation = try SeparationMasks(binCount: 7, strategy: strategy, harmonicMargin: harmonicMargin, percussiveMargin: percussiveMargin, floor: 1e-10)
            var result: [HarmonicPercussiveComponent: [Float]] = [:]
            for component in HarmonicPercussiveComponent.allCases {
                var mask = [Float](repeating: -1, count: 7)
                time.withUnsafeBufferPointer { h in frequency.withUnsafeBufferPointer { p in
                    mask.withUnsafeMutableBufferPointer { separation.mask(component, timeMedian: h.baseAddress!, frequencyMedian: p.baseAddress!, into: $0.baseAddress!) }
                } }
                result[component] = mask
            }
            return result
        }
        // Unit margins, soft: the two masks share every bin that has a median; nothing is left but the bins that have none.
        let plain = try masks(SoftMask(power: 2), 1, 1)
        let seventeenth = 1.0 / 17, thirteenth = 1.0 / 13
        let plainHarmonic: [Double] = [16 * seventeenth, seventeenth, 0.5, 9 * thirteenth, 0, 1, 0]
        let plainPercussive: [Double] = [seventeenth, 16 * seventeenth, 0.5, 4 * thirteenth, 0, 0, 0]
        let plainResidual: [Double] = [0, 0, 0, 0, 1, 0, 1]
        expectClose(try #require(plain[.harmonic]), plainHarmonic, .absolute(1e-6))
        expectClose(try #require(plain[.percussive]), plainPercussive, .absolute(1e-6))
        expectClose(try #require(plain[.residual]), plainResidual, .absolute(1e-6), "what has no median is nobody's")
        // Margins: M_H = H² / (H² + (m_H·P)²), M_P = P² / (P² + (m_P·H)²).
        let wide = try masks(SoftMask(power: 2), 2, 3)
        let wideHarmonic: [Double] = [0.8, 0.015_384_615_384_615_385, 0.2, 0.36, 0, 1, 0]
        let widePercussive: [Double] = [0.006_896_551_724_137_931, 0.64, 0.1, 0.047_058_823_529_411_764, 0, 0, 0]
        expectClose(try #require(wide[.harmonic]), wideHarmonic, .absolute(1e-6), "16/20, 1/65, 9/45, 9/25")
        expectClose(try #require(wide[.percussive]), widePercussive, .absolute(1e-6), "1/145, 16/25, 9/90, 4/85")
        for component in [wide, plain, try masks(HardMask(), 1, 1), try masks(HardMask(), 2, 2), try masks(SoftMask(power: 1), 1.5, 1)] {
            let harmonic = try #require(component[.harmonic]), percussive = try #require(component[.percussive]), residual = try #require(component[.residual])
            for bin in 0 ..< 7 {
                expectClose(harmonic[bin] + percussive[bin] + residual[bin], 1, .absolute(1e-6), "the three shares of a bin add up to 1")
                #expect(residual[bin] >= 0 && harmonic[bin] >= 0 && percussive[bin] >= 0)
            }
        }
        // Hard, with a margin of 2: a bin goes to a side only where that side leads by the margin.
        let hard = try masks(HardMask(), 2, 2)
        #expect(hard[.harmonic] == [1, 0, 0, 0, 0, 1, 0] && hard[.percussive] == [0, 1, 0, 0, 0, 0, 0] && hard[.residual] == [0, 0, 1, 1, 1, 0, 1])
        #expect(HarmonicPercussiveComponent.allCases == [.harmonic, .percussive, .residual])
    }

    // MARK: The arithmetic of the masks (D8: A-18, B-17, B-18)

    /// B-17: the margin multiplies the ratio of the medians, never a median. Medians at the top of the range of
    /// single precision, with margins whose products with them overflow it, get the shares of the definition within
    /// 10⁻⁶, soft with power 2: through the function the strategy makes, and through the masks of the separation,
    /// the residual with them.
    @Test func theMarginMultipliesTheRatio() throws {
        let top = Float.greatestFiniteMagnitude
        // The median of both sides, the harmonic and the percussive margin; the harmonic, percussive and residual share.
        let cases: [(median: Float, harmonicMargin: Float, percussiveMargin: Float, shares: [Double])] = [
            (top, 2, 2, [0.2, 0.2, 0.6]), (top / 2, 3, 1, [0.1, 0.5, 0.4]), (1e38, 4, 4, [1.0 / 17, 1.0 / 17, 15.0 / 17]),
        ]
        for (median, harmonicMargin, percussiveMargin, expected) in cases {
            let label = "medians \(median), margins \(harmonicMargin) and \(percussiveMargin)"
            let harmonic = try shares(.soft(power: 2), [(median, median)], margin: harmonicMargin)
            let percussive = try shares(.soft(power: 2), [(median, median)], margin: percussiveMargin)
            expectClose(harmonic + percussive, expected.prefix(2), .absolute(1e-6), "\(label): the function")
            let separation = try SeparationMasks(binCount: 3, strategy: SoftMask(), harmonicMargin: harmonicMargin, percussiveMargin: percussiveMargin, floor: 1e-10)
            let medians = [Float](repeating: median, count: 3)
            for (component, share) in zip(HarmonicPercussiveComponent.allCases, expected) {
                var mask = [Float](repeating: -1, count: 3)
                medians.withUnsafeBufferPointer { both in
                    mask.withUnsafeMutableBufferPointer { separation.mask(component, timeMedian: both.baseAddress!, frequencyMedian: both.baseAddress!, into: $0.baseAddress!) }
                }
                expectClose(mask, [Double](repeating: share, count: 3), .absolute(1e-6), "\(label): \(component)")
            }
        }
    }

    /// A-18, B-18: medians that are 0 or subnormal get the share of the definition, in double precision, where
    /// `vDSP_vdiv` gives −∞ for 10⁻⁴⁰ / 10⁻⁴⁰ on the simulator. Under a floor of 0 a tie is ½, a ratio of 2 gives
    /// 1/(1 + 2ᵖ), a median against 0 takes the whole bin, and two medians of 0 share it equally.
    @Test(arguments: [1.0, 2.0, 3.0])
    func subnormalMediansGetTheShareOfTheDefinition(power: Double) throws {
        // Subnormal values, converted from double precision at run time.
        let tiny = Float(1e-40 as Double), small = Float(1e-39 as Double)
        let mask = try shares(SoftMask(power: power), [(tiny, tiny), (small, 2 * small), (tiny, 0), (0, tiny), (0, 0)], floor: 0)
        let ofTwo = Float(1 / (1 + pow(2, power)))
        #expect(mask == [0.5, ofTwo, 1, 0, 0.5], "power \(power): \(mask)")
    }

    /// D8, a property of the soft mask: seeded pairs of medians spread over every binade of single precision,
    /// 2⁻¹⁴⁹ … 2¹²⁷, with ties and zeros, margins of 1, 1.5 and 4, floors of 0 and 10⁻¹⁰: every share lies within
    /// 10⁻⁶ of `1 / (1 + (m·k/c)ᵖ)` in double precision (½ where both sides are 0), and is exactly 0 where neither
    /// the component's median nor the competitor's times the margin reaches the floor.
    @Test(arguments: [0.5, 1.0, 2.0, 3.0, 7.5])
    func everyShareIsTheDefinitionInDoublePrecision(power: Double) throws {
        var generator = SeededGenerator(seed: 0xD8_0003)
        func median() -> Float {
            // An exponent field of 0 … 254 and any significand: every finite positive value, subnormal below 2⁻¹²⁶.
            let bits = generator.next()
            let value = Float(bitPattern: UInt32(bits % 255) << 23 | UInt32((bits >> 8) & 0x7F_FFFF))
            return value == 0 ? .leastNonzeroMagnitude : value
        }
        var pairs: [(Float, Float)] = []
        for index in 0 ..< 4_096 {
            let c = median(), k = median()
            switch index % 8 {
            case 0: pairs.append((c, c))
            case 1: pairs.append((0, k))
            case 2: pairs.append((c, 0))
            case 3: pairs.append((0, 0))
            default: pairs.append((c, k))
            }
        }
        var worst = 0.0
        for margin in [Float(1), 1.5, 4] {
            for floor in [Float(0), 1e-10] {
                let mask = try shares(SoftMask(power: power), pairs, margin: margin, floor: floor)
                var unfloored = 0, off = 0, first = ""
                for (index, (c, k)) in pairs.enumerated() {
                    let own = Double(c), other = Double(margin) * Double(k), least = Double(floor)
                    if !(own >= least || other >= least) {
                        if mask[index] != 0 {
                            unfloored += 1
                            if first.isEmpty { first = "(\(c), \(k)) gives \(mask[index]) under the floor" }
                        }
                        continue
                    }
                    let definition = own == 0 && other == 0 ? 0.5 : 1 / (1 + pow(other / own, power))
                    let deviation = abs(Double(mask[index]) - definition)
                    worst = max(worst, deviation)
                    if !(deviation <= 1e-6) {
                        off += 1
                        if first.isEmpty { first = "(\(c), \(k)) gives \(mask[index]) where the definition is \(definition)" }
                    }
                }
                #expect(unfloored == 0 && off == 0, "power \(power), margin \(margin), floor \(floor): \(off) shares off by more than 1e-6, \(unfloored) not 0 under the floor; first \(first)")
            }
        }
        print("measured D8: soft mask, power \(power): \(pairs.count) pairs × 3 margins × 2 floors: every share within \(worst) of the definition in double precision")
    }

    /// D8 step 2: the hard mask compares the component's median with the exact product of the competitor's and the
    /// margin. 1.5 · 2⁻¹⁴⁹ rounds to 2 · 2⁻¹⁴⁹ in single precision, which a component of 2 · 2⁻¹⁴⁹ exceeds exactly;
    /// B-17's medians at the top of the range with margins of 2 go to neither side, as before.
    @Test func theHardMaskComparesTheExactProduct() throws {
        let least = Float.leastNonzeroMagnitude
        let exact = try shares(.hard, [(2 * least, least)], margin: 1.5, floor: 0)
        #expect(exact == [1], "2 · 2⁻¹⁴⁹ against 1.5 · 2⁻¹⁴⁹: \(exact)")
        let top = Float.greatestFiniteMagnitude
        let separation = try SeparationMasks(binCount: 1, strategy: HardMask(), harmonicMargin: 2, percussiveMargin: 2, floor: 1e-10)
        var masks: [Float] = []
        for component in HarmonicPercussiveComponent.allCases {
            var mask: Float = -1
            withUnsafePointer(to: top) { both in separation.mask(component, timeMedian: both, frequencyMedian: both, into: &mask) }
            masks.append(mask)
        }
        #expect(masks == [0, 0, 1], "medians \(top), margins 2 and 2: harmonic, percussive, residual \(masks)")
    }

    // MARK: Golden (§6.10): soft within 10⁻³, hard on 99.9 % of the bins above −60 dB of the frame maximum

    @Test(arguments: ["music-soft2-31-31", "music-hard-31-31", "music-soft1-17-17-margins", "speech-soft2-17-31"])
    func theMasksOfTheFixturesEqualTheReference(name: String) async throws {
        let golden = try GoldenFile(named: "hpss", in: .module).require(name)
        let hop = try golden.integer("hop"), bins = try golden.integer("bins"), count = try golden.integer("frames")
        let spectrogram = try separationSpectrogram(of: try golden.string("fixture"), hop: hop).frames
        #expect(spectrogram.count == count && spectrogram.allSatisfy { $0.count == bins })
        let isHard = try golden.integer("hard") == 1, power = try golden.number("power")
        let magnitudes = spectrogram.flatMap { $0 }
        let timeKernel = try golden.integer("timeKernel"), frequencyKernel = try golden.integer("frequencyKernel")
        let harmonicMargin = try golden.number("harmonicMargin"), percussiveMargin = try golden.number("percussiveMargin"), floor = try golden.number("floor")
        let masks: (harmonic: [Float], percussive: [Float])
        if isHard {
            masks = try await DSP.harmonicPercussiveMasks(
                of: magnitudes, binCount: bins, timeKernel: timeKernel, frequencyKernel: frequencyKernel, mask: .hard, harmonicMargin: harmonicMargin,
                percussiveMargin: percussiveMargin, floor: floor, median: .selectionNetwork)
        } else {
            masks = try await DSP.harmonicPercussiveMasks(
                of: magnitudes, binCount: bins, timeKernel: timeKernel, frequencyKernel: frequencyKernel, mask: .soft(power: power),
                harmonicMargin: harmonicMargin, percussiveMargin: percussiveMargin, floor: floor, median: .selectionNetwork)
        }
        let references = [try golden.floats("harmonic"), try golden.floats("percussive")]
        var compared = 0, differing = 0, worst = 0.0
        for (mask, reference) in zip([masks.harmonic, masks.percussive], references) {
            #expect(mask.count == reference.count && mask.allSatisfy { $0 >= 0 && $0 <= 1 })
            for frame in 0 ..< count {
                let maximum = spectrogram[frame].max() ?? 0
                for bin in 0 ..< bins where spectrogram[frame][bin] > 1e-3 * maximum {
                    let deviation = abs(Double(mask[frame * bins + bin]) - Double(reference[frame * bins + bin]))
                    compared += 1
                    worst = max(worst, deviation)
                    if deviation > (isHard ? 0.5 : 1e-3) { differing += 1 }
                }
            }
        }
        #expect(compared > 10_000, "\(compared) bins above −60 dB of their frame's maximum")
        if isHard {
            let agreement = 1 - Double(differing) / Double(compared)
            print("measured WP-530: \(name): hard masks agree on \(agreement * 100) % of \(compared) bins (tolerance 99.9 %)")
            #expect(agreement >= 0.999, "\(name): \(differing) of \(compared) bins differ")
        } else {
            print("measured WP-530: \(name): soft masks within \(worst) of the reference on \(compared) bins (tolerance 1e-3)")
            #expect(differing == 0, "\(name): \(differing) of \(compared) bins are off by more than 1e-3; the worst by \(worst)")
        }
    }
}
