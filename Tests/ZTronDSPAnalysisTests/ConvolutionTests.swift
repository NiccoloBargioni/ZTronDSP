import Foundation
import Testing
@testable import ZTronDSPAnalysis
@testable import ZTronDSPCore
import ZTronDSPDesign
import ZTronDSPTesting

/// The full convolution of two signals by its definition, in double precision.
func naiveConvolution(_ x: [Float], _ h: [Float]) -> [Double] {
    var result = [Double](repeating: 0, count: x.count + h.count - 1)
    for (i, a) in x.enumerated() {
        for (j, b) in h.enumerated() { result[i + j] += Double(a) * Double(b) }
    }
    return result
}

/// The largest distance between a result and its reference, value by value; infinite for
/// results of different lengths.
func worstDeviation(_ result: [Float], _ expected: [Double]) -> Double {
    guard result.count == expected.count else { return .infinity }
    var worst = 0.0
    for (value, wanted) in zip(result, expected) { worst = max(worst, abs(Double(value) - wanted)) }
    return worst
}

/// The full correlation of two signals by its definition, in double precision: value `j` is
/// lag `j − (M − 1)`.
func naiveCorrelation(_ x: [Float], _ y: [Float]) -> [Double] {
    var result = [Double](repeating: 0, count: x.count + y.count - 1)
    for (i, a) in x.enumerated() {
        for (k, b) in y.enumerated() { result[i - k + y.count - 1] += Double(a) * Double(b) }
    }
    return result
}

/// One-shot convolution (WP-513): direct, FFT, partitioned and automatic, in three modes.
@Suite("One-shot convolution")
struct ConvolutionTests {
    static let strategies: [ConvolutionStrategy] = [.direct, .fft, .partitioned, .automatic]
    static let modes: [(name: String, mode: ConvolutionMode)] = [("full", .full), ("same", .same), ("valid", .valid)]

    // MARK: Golden (STG-2): numpy.convolve, 10⁻⁵ of the largest output

    @Test(arguments: ["16-5", "1024-255", "48000-4096", "5-16", "255-1024"])
    func theConvolutionEqualsTheReference(sizes: String) throws {
        let golden = try GoldenFile(named: "convolution", in: .module)
        for (name, mode) in Self.modes {
            let reference = try golden.require("convolve-\(sizes)-\(name)")
            let x = try reference.floats("x"), h = try reference.floats("h"), expected = try reference.real("result")
            let n = try reference.integer("n"), k = try reference.integer("k")
            #expect(x.count == n && h.count == k)
            let largest = expected.map { abs($0) }.max() ?? 1
            var figures: [String] = []
            for strategy in Self.strategies {
                let result = try DSP.convolve(x, h, mode: mode, strategy: strategy)
                #expect(result.count == expected.count, "\(sizes), \(name), \(strategy)")
                expectClose(result, expected, .relativeToMaximum(1e-5), "\(sizes), \(name), \(strategy)")
                figures.append("\(strategy) \(worstDeviation(result, expected) / largest)")
            }
            print("measured WP-513: convolve \(sizes), \(name): of the largest output: \(figures.joined(separator: ", ")) (tolerance 1e-5)")
        }
    }

    // MARK: The modes

    @Test func theModesCutTheFullResult() throws {
        for (n, k) in [(1, 1), (1, 9), (9, 1), (2, 3), (3, 2), (7, 7), (8, 8), (16, 4), (4, 16), (33, 6), (6, 33), (100, 17)] {
            let x = TestSignal.whiteNoise(count: n, seed: UInt64(n * 31 + k)), h = TestSignal.whiteNoise(count: k, seed: UInt64(k * 17 + n))
            let full = try DSP.convolve(x, h, mode: .full, strategy: .direct)
            expectClose(full, naiveConvolution(x, h), .absolute(1e-5), "\(n), \(k): the definition")
            #expect(full.count == n + k - 1)
            // The direct method computes only the values a mode keeps, and vDSP sums a value in
            // another order by where it starts: equal within round-off, not bit for bit.
            let same = try DSP.convolve(x, h, mode: .same, strategy: .direct)
            #expect(same.count == n)
            expectClose(same, Array(full[(k - 1) / 2 ..< (k - 1) / 2 + n]), .absolute(1e-5), "\(n), \(k): as long as the first input, from the middle of the full result")
            let valid = try DSP.convolve(x, h, mode: .valid, strategy: .direct)
            #expect(valid.count == max(n, k) - min(n, k) + 1)
            expectClose(valid, Array(full[min(n, k) - 1 ..< max(n, k)]), .absolute(1e-5), "\(n), \(k): the shorter input wholly inside the longer one")
            // The other methods cut the same values out of their own full result.
            for strategy in [ConvolutionStrategy.fft, .partitioned] {
                let whole = try DSP.convolve(x, h, mode: .full, strategy: strategy)
                #expect(try DSP.convolve(x, h, mode: .same, strategy: strategy) == Array(whole[(k - 1) / 2 ..< (k - 1) / 2 + n]))
                #expect(try DSP.convolve(x, h, mode: .valid, strategy: strategy) == Array(whole[min(n, k) - 1 ..< max(n, k)]))
                expectClose(whole, full, .relativeToMaximum(1e-5), "\(n), \(k), \(strategy)")
            }
        }
        #expect(OneShotConvolution.span(.full, 10, 4) == 0 ..< 13 && OneShotConvolution.span(.same, 10, 4) == 1 ..< 11 && OneShotConvolution.span(.valid, 10, 4) == 3 ..< 10)
        #expect(OneShotConvolution.span(.same, 4, 10) == 4 ..< 8 && OneShotConvolution.span(.valid, 4, 10) == 3 ..< 10)
        #expect(ConvolutionMode.allCases == [.full, .same, .valid] && ConvolutionStrategy.allCases == [.direct, .fft, .partitioned, .automatic])
        // CR-040 item 10: `.same` is SciPy's, as many values as the first input, also when the second input is the
        // longer; NumPy's would be the seven values [4, 10, 16, 22, 28, 34, 32].
        #expect(try DSP.convolve([1, 2, 3], [1, 2, 3, 4, 5, 6, 7], mode: .same, strategy: .direct) == [16, 22, 28])
        for strategy in [ConvolutionStrategy.fft, .partitioned] {
            expectClose(try DSP.convolve([1, 2, 3], [1, 2, 3, 4, 5, 6, 7], mode: .same, strategy: strategy), [16, 22, 28] as [Float],
                        .absolute(1e-4), "SciPy's same, not NumPy's seven values")
        }
    }

    @Test func aConvolutionIsWhatItsDefinitionSays() throws {
        let x = TestSignal.whiteNoise(count: 300, seed: 513, amplitude: 0.5)
        for strategy in Self.strategies {
            // A unit impulse returns the signal; a delayed one delays it.
            #expect(try DSP.convolve(x, [1], strategy: strategy).count == 300)
            expectClose(try DSP.convolve(x, [1], strategy: strategy), x, .absolute(1e-6), "\(strategy)")
            let delayed = try DSP.convolve(x, [0, 0, 0, 1], strategy: strategy)
            expectClose(Array(delayed[3...]), x, .absolute(1e-6), "\(strategy)")
            expectClose(Array(delayed[..<3]), [0, 0, 0], .absolute(1e-6), "\(strategy)")
            // It commutes, and it is linear in each input.
            let h = TestSignal.whiteNoise(count: 41, seed: 7)
            expectClose(try DSP.convolve(h, x, strategy: strategy), try DSP.convolve(x, h, strategy: strategy), .relativeToMaximum(1e-5))
            let doubled = try DSP.convolve(x.map { 2 * $0 }, h, strategy: strategy)
            expectClose(doubled, try DSP.convolve(x, h, strategy: strategy).map { 2 * $0 }, .relativeToMaximum(1e-5))
        }
        // A moving average of three: every value the mean of its neighbourhood.
        let ramp = (0 ..< 10).map { Float($0) }
        expectClose(try DSP.convolve(ramp, [1 / 3, 1 / 3, 1 / 3], mode: .valid), (1 ... 8).map { Double($0) }, .absolute(1e-5))
    }

    // MARK: The strategy

    @Test func automaticFollowsTheCostModelOfTheTable() throws {
        let table = CrossoverTable.shipped
        for (n, k) in [(16, 5), (64, 64), (1_024, 255), (48_000, 4_096), (100_000, 3), (3, 100_000), (4_096, 4_096)] {
            let expected: ConvolutionStrategy = table.convolutionUsesFFT(n, k) ? .fft : .direct
            #expect(OneShotConvolution.method(.automatic, n, k, crossovers: table) == expected, "\(n), \(k)")
        }
        #expect(OneShotConvolution.method(.automatic, 16, 5, crossovers: table) == .direct && OneShotConvolution.method(.automatic, 48_000, 4_096, crossovers: table) == .fft)
        // A forced choice is honoured whatever the sizes.
        for strategy in [ConvolutionStrategy.direct, .fft, .partitioned] {
            #expect(OneShotConvolution.method(strategy, 16, 5, crossovers: table) == strategy && OneShotConvolution.method(strategy, 48_000, 4_096, crossovers: table) == strategy)
        }
        // The crossover is data (SEL-5): another table, another choice, the same result.
        let always = CrossoverTable(convolutionFFTFactor: 0), never = CrossoverTable(convolutionFFTFactor: .infinity)
        #expect(OneShotConvolution.method(.automatic, 16, 5, crossovers: always) == .fft && OneShotConvolution.method(.automatic, 48_000, 4_096, crossovers: never) == .direct)
        let x = TestSignal.whiteNoise(count: 500, seed: 1), h = TestSignal.whiteNoise(count: 60, seed: 2)
        #expect(try DSP.convolve(x, h, crossovers: always) == DSP.convolve(x, h, strategy: .fft), "bit for bit: the same method")
        #expect(try DSP.convolve(x, h, crossovers: never) == DSP.convolve(x, h, strategy: .direct))
        expectClose(try DSP.convolve(x, h, crossovers: always), try DSP.convolve(x, h, crossovers: never), .relativeToMaximum(1e-5), "the methods agree (SEL-6)")
        // Past the longest single transform the automatic choice is the partitioned method.
        #expect(OneShotConvolution.method(.automatic, 3_000_000, 2_000_000, crossovers: table) == .partitioned)
        #expect(OneShotConvolution.method(.automatic, 2_000_000, 2_000_000, crossovers: table) == .fft, "2²² points still fit")
    }

    @Test func thePartitionedMethodKeepsItsTransformsShort() throws {
        // A long signal and a short kernel: partitions of the kernel's length, whole and partial.
        let x = TestSignal.whiteNoise(count: 10_007, seed: 3, amplitude: 0.5), h = TestSignal.whiteNoise(count: 70, seed: 4)
        let direct = try DSP.convolve(x, h, strategy: .direct), partitioned = try DSP.convolve(x, h, strategy: .partitioned)
        #expect(partitioned.count == direct.count)
        expectClose(partitioned, direct, .relativeToMaximum(1e-5))
        // A kernel longer than the longest partition, and one longer than the signal.
        let long = TestSignal.whiteNoise(count: 70_000, seed: 5, amplitude: 0.1)
        expectClose(try DSP.convolve(h, long, strategy: .partitioned), try DSP.convolve(h, long, strategy: .direct), .relativeToMaximum(1e-5))
    }

    @Test func nonsenseIsRefused() {
        let x = TestSignal.whiteNoise(count: 8, seed: 1)
        for strategy in Self.strategies {
            #expect(throws: DSPError.self) { _ = try DSP.convolve([], x, strategy: strategy) }
            #expect(throws: DSPError.self) { _ = try DSP.convolve(x, [], strategy: strategy) }
        }
        #expect(errorMessage { _ = try DSP.convolve([], x) }?.contains("x is empty") == true)
        #expect(errorMessage { _ = try DSP.convolve(x, []) }?.contains("h is empty") == true)
        #expect(errorMessage { _ = try DSP.correlate(x, []) }?.contains("y is empty") == true)
    }

    /// D2.3 (A-NB20): `.fft` forced is refused where its one transform would pass the 2²⁴ points a
    /// transform takes, before any transform is set up; `.automatic` and `.partitioned` compute
    /// that result.
    @Test func theFFTMethodRefusesALongerTransformThanItTakes() {
        let x = [Float](repeating: 0.25, count: (1 << 23) + 1), y = x
        let observed = Observed()
        let refusals = TransformSetup.$observer.withValue({ _, length in observed.note(length) }) { () -> [(String, DSPError?)] in
            func failure(_ body: () throws(DSPError) -> [Float]) -> DSPError? {
                do {
                    _ = try body()
                    return nil
                } catch {
                    return error
                }
            }
            return [("convolve", failure { () throws(DSPError) -> [Float] in try DSP.convolve(x, y, strategy: .fft) }),
                    ("correlate", failure { () throws(DSPError) -> [Float] in try DSP.correlate(x, y, strategy: .fft) })]
        }
        for (name, error) in refusals {
            guard case .invalidParameter(_, let parameter, let reason)? = error else {
                Issue.record("\(name) of 2²³ + 1 and 2²³ + 1 values by .fft is refused with invalidParameter, not \(error.map { "\($0)" } ?? "computed")")
                continue
            }
            #expect(parameter == "strategy" && reason.contains("20971520 points") && reason.contains("16 777 216"), "\(name): \(parameter): \(reason)")
        }
        #expect(observed.lengths.isEmpty, "the refusal is arithmetic: no transform is set up, not \(observed.lengths)")
        #expect(OneShotConvolution.method(.automatic, x.count, y.count, crossovers: .shipped) == .partitioned, "the automatic choice there")
    }

    // MARK: Values that are not finite (fix cycle 1 of M5b, D3)

    /// The error a one-shot call throws, or `nil` when it returns.
    static func refusal(_ body: () throws(DSPError) -> [Float]) -> DSPError? {
        do {
            _ = try body()
            return nil
        } catch {
            return error
        }
    }

    /// D3 (A-NB1; Verifier A's `e01Convolve`): a value of either input that is not finite is refused
    /// by every strategy, naming the input and the index, before any kernel or transform is made
    /// (NUM-1), where NaN used to spread by each strategy its own way and −∞ in the kernel made the
    /// partitioned method fail to allocate.
    @Test(arguments: ConvolutionTests.strategies)
    func aNonFiniteValueIsRefusedBeforeAnyWork(strategy: ConvolutionStrategy) {
        let x = TestSignal.whiteNoise(count: 33, seed: 1_513, amplitude: 0.5), h = TestSignal.whiteNoise(count: 9, seed: 2_513, amplitude: 0.5)
        let observed = Observed()
        let refusals = TransformSetup.$observer.withValue({ _, length in observed.note(length) }) { () -> [(name: String, index: Int, value: Float, error: DSPError?)] in
            var refusals: [(name: String, index: Int, value: Float, error: DSPError?)] = []
            for value in [Float.nan, -Float.nan, .infinity, -.infinity] {
                for index in [0, x.count / 2, x.count - 1] {
                    var spoiled = x
                    spoiled[index] = value
                    refusals.append(("x", index, value, Self.refusal { () throws(DSPError) -> [Float] in try DSP.convolve(spoiled, h, strategy: strategy) }))
                }
                for index in [0, h.count / 2, h.count - 1] {
                    var spoiled = h
                    spoiled[index] = value
                    refusals.append(("h", index, value, Self.refusal { () throws(DSPError) -> [Float] in try DSP.convolve(x, spoiled, strategy: strategy) }))
                }
            }
            return refusals
        }
        #expect(refusals.count == 24)
        for (name, index, value, error) in refusals {
            guard case .invalidParameter(_, let parameter, let reason)? = error else {
                Issue.record("\(strategy): \(value) at \(name)[\(index)] is refused with invalidParameter, not \(error.map { "\($0)" } ?? "computed")")
                continue
            }
            #expect(parameter == name && reason.contains("\(name)[\(index)] is \(value), not a finite number"), "\(strategy): \(parameter): \(reason)")
        }
        #expect(observed.lengths.isEmpty, "\(strategy): nothing is set up for a refused input, not \(observed.lengths)")
        // The control: the same inputs, finite, are computed, and the observer hears what .fft sets up.
        let heard = Observed()
        let computed = TransformSetup.$observer.withValue({ _, length in heard.note(length) }) {
            Self.refusal { () throws(DSPError) -> [Float] in try DSP.convolve(x, h, strategy: strategy) }
        }
        #expect(computed == nil, "\(strategy): \(computed.map { "\($0)" } ?? "computed")")
        if strategy == .fft { #expect(!heard.lengths.isEmpty, "the observer hears the transforms of .fft") }
    }

    // MARK: Operands at the ends of the range (fix cycle 1 of M5b, D4)

    /// Operands whose convolution single precision holds, though the spectra or the sums of the
    /// methods used to leave its range: B-8's and B-2's (a full-scale sine of 4 096 samples
    /// against 512 taps), A-1's, and noise at 10²⁰ and 2⁷⁰.
    static func fullScaleOperands() -> [(name: String, x: [Float], h: [Float])] {
        let largest = Float.greatestFiniteMagnitude
        let sine = TestSignal.sine(frequency: 1_000, sampleRate: 48_000, count: 4_096)
        let noise = TestSignal.whiteNoise(count: 1_000, seed: 5_131), taps = TestSignal.whiteNoise(count: 100, seed: 5_132)
        return [
            ("a full-scale sine × gFM/2 against 512 taps of 1/1 024 (B-8)", sine.map { $0 * (largest / 2) }, [Float](repeating: 1.0 / 1_024, count: 512)),
            ("a full-scale sine against 512 taps of gFM/1 024 (B-2)", sine, [Float](repeating: largest / 1_024, count: 512)),
            ("[gFM] and 4 095 zeros against 64 taps of 1/64 (A-1)", [largest] + [Float](repeating: 0, count: 4_095), [Float](repeating: 1.0 / 64, count: 64)),
            ("[gFM] and 63 zeros against [0.25] (A-1)", [largest] + [Float](repeating: 0, count: 63), [0.25]),
            ("[0, gFM] and 62 zeros against [0.5, 0.25] (A-1)", [0, largest] + [Float](repeating: 0, count: 62), [0.5, 0.25]),
            ("noise × 10²⁰ against noise × 10⁻²⁰ (A-1)", noise.map { $0 * 1e20 }, taps.map { $0 * 1e-20 }),
            ("noise × 2⁷⁰ against noise", noise.map { $0 * 0x1p70 }, taps),
        ]
    }

    /// D4 (A-1, B-2, B-8; Verifier A's `e01Convolve`, `e14AutomaticAtLargeValues`, Verifier B's
    /// `t513ConvolveLargeKernel`): operands at the top of the range whose result single precision
    /// holds give that result by every method and in every mode, finite and within 10⁻⁵ of the
    /// largest value of the convolution in double precision, where the transforms of `.fft` and
    /// `.partitioned` gave NaN and ±∞.
    @Test(arguments: ConvolutionTests.strategies)
    func fullScaleOperandsGiveTheSameFiniteResultByEveryMethod(strategy: ConvolutionStrategy) throws {
        var worst = (distance: 0.0, name: ""), notFinite = 0, count = 0
        for (name, x, h) in Self.fullScaleOperands() {
            let full = naiveConvolution(x, h)
            for (modeName, mode) in Self.modes {
                let result = try DSP.convolve(x, h, mode: mode, strategy: strategy)
                let expected = Array(full[OneShotConvolution.span(mode, x.count, h.count)])
                let wild = result.filter { !$0.isFinite }.count
                #expect(result.count == expected.count && wild == 0, "\(name), \(modeName), \(strategy): \(wild) values not finite")
                expectClose(result, expected, .relativeToMaximum(1e-5), "\(name), \(modeName), \(strategy)")
                let peak = expected.reduce(0.0) { Swift.max($0, abs($1)) }
                let distance = zip(result, expected).reduce(0.0) { Swift.max($0, abs(Double($1.0) - $1.1)) } / Swift.max(peak, .leastNormalMagnitude)
                if distance >= worst.distance { worst = (distance, "\(name), \(modeName)") }
                notFinite += wild
                count += result.count
            }
        }
        print("measured D4 (A-1, B-2, B-8): DSP.convolve, \(strategy), 7 pairs of operands at the top of the range in 3 modes: \(notFinite) of \(count) values not finite; the largest distance from the convolution in double precision \(worst.distance) of its largest value (\(worst.name); tolerance 1e-5)")
    }

    /// D4 (A-1, CR-040 item 1): a result beyond single precision is ±`Float.greatestFiniteMagnitude`
    /// by every method, the value nearest to it; a value next to it that single precision holds is
    /// kept. 10²⁰ × 10²⁰ is 10⁴⁰.
    @Test func aResultBeyondSinglePrecisionIsTheLargestFloat() throws {
        let largest = Float.greatestFiniteMagnitude
        for strategy in Self.strategies {
            let positive = try DSP.convolve([1e20, 1e20, 1e20], [1e20], strategy: strategy)
            #expect(positive == [largest, largest, largest], "\(strategy): \(positive)")
            let negative = try DSP.convolve([1e20, -1e20, 1e20], [-1e20], strategy: strategy)
            #expect(negative == [-largest, largest, -largest], "\(strategy): \(negative)")
            // [gFM, gFM] ∗ [1, 1] is [gFM, 2·gFM, gFM]: the ends as they are, the middle saturated.
            let ends = try DSP.convolve([largest, largest], [1, 1], strategy: strategy)
            let kept = ends.count == 3 && ends[0] <= largest && ends[2] <= largest
                && abs(Double(ends[0]) - Double(largest)) <= 1e-6 * Double(largest) && abs(Double(ends[2]) - Double(largest)) <= 1e-6 * Double(largest)
            #expect(kept && ends[1] == largest, "\(strategy): \(ends)")
            if strategy == .direct { #expect(ends == [largest, largest, largest], "the direct sums are exact") }
        }
    }

    /// D4 (step 3): an operand that is 0 everywhere has no largest magnitude to be scaled by; the
    /// result is 0 everywhere, as long as the mode keeps, and nothing is computed: no transform is
    /// set up, whatever the method. The control: an operand that is not 0 sets one up for `.fft`.
    @Test(arguments: ConvolutionTests.strategies)
    func anOperandThatIsZeroEverywhereGivesZerosAndNoTransform(strategy: ConvolutionStrategy) throws {
        let x = TestSignal.whiteNoise(count: 3_000, seed: 5_135), silence = [Float](repeating: 0, count: 700)
        let observed = Observed()
        let results = try TransformSetup.$observer.withValue({ _, length in observed.note(length) }) { () throws -> [(name: String, values: [Float], count: Int)] in
            var results: [(name: String, values: [Float], count: Int)] = []
            for (modeName, mode) in Self.modes {
                let first = OneShotConvolution.span(mode, 3_000, 700).count, second = OneShotConvolution.span(mode, 700, 3_000).count
                results.append(("convolve x with zeros, \(modeName)", try DSP.convolve(x, silence, mode: mode, strategy: strategy), first))
                results.append(("convolve zeros with x, \(modeName)", try DSP.convolve(silence, x, mode: mode, strategy: strategy), second))
                results.append(("correlate x with zeros, .coefficient, \(modeName)", try DSP.correlate(x, silence, mode: mode, normalization: .coefficient, strategy: strategy), first))
            }
            return results
        }
        #expect(results.count == 9)
        for (name, values, count) in results {
            #expect(values.count == count && values.allSatisfy { $0 == 0 && $0.sign == .plus }, "\(name), \(strategy): \(values.count) values")
        }
        #expect(observed.lengths.isEmpty, "\(strategy): nothing is set up for an operand of zeros, not \(observed.lengths)")
        let heard = Observed()
        _ = try TransformSetup.$observer.withValue({ _, length in heard.note(length) }) { () throws -> [Float] in
            try DSP.convolve(x, TestSignal.whiteNoise(count: 700, seed: 5_136), strategy: strategy)
        }
        if strategy == .fft { #expect(!heard.lengths.isEmpty, "the observer hears the transforms of .fft") }
    }

    /// D4 (CR-040 item 1): the operands are scaled by powers of two, exactly, so a power of two
    /// of an input comes out of every method as the same power of two of the result, bit for bit,
    /// and opposite powers of the two inputs leave it as it is.
    @Test(arguments: [10, -10, 60, -60])
    func theResultFollowsAPowerOfTwoOfTheInputExactly(j: Int) throws {
        let x = TestSignal.whiteNoise(count: 700, seed: 5_133), h = TestSignal.whiteNoise(count: 90, seed: 5_134)
        try #require(h.allSatisfy { abs($0) > 1e-6 }, "no tap that 2⁻¹⁰⁰ makes subnormal")
        let power = Float(sign: .plus, exponent: j, significand: 1)
        for strategy in Self.strategies {
            let reference = try DSP.convolve(x, h, strategy: strategy)
            let moved = try DSP.convolve(x.map { $0 * power }, h, strategy: strategy)
            #expect(moved.map { $0.bitPattern } == reference.map { ($0 * power).bitPattern }, "\(strategy), 2^\(j)")
            let balanced = try DSP.convolve(x.map { $0 * 0x1p100 }, h.map { $0 * 0x1p-100 }, strategy: strategy)
            #expect(balanced.map { $0.bitPattern } == reference.map { $0.bitPattern }, "\(strategy): x · 2¹⁰⁰ against h · 2⁻¹⁰⁰")
        }
    }

    // MARK: Two refusals no test reached (fix cycle 1 of M5b, D13: BL-7)

    /// A result longer than the 2²⁸ values computed in one piece is refused, naming the first input. The bound is a
    /// parameter of the internal function, so that the refusal is seen on a result of 8 values instead of a gibibyte.
    @Test func aResultLongerThanCanBeComputedInOnePieceIsRefused() throws {
        let x = [Float](repeating: 1, count: 5), h: [Float] = [1, 1, 1, 1]
        var failure: DSPError?
        do throws(DSPError) {
            _ = try OneShotConvolution.run(x, h, isCorrelation: false, mode: .full, strategy: .automatic, crossovers: .shipped, names: ("x", "h"), longest: 7)
        } catch {
            failure = error
        }
        #expect(failure == .invalidParameter(stage: .none, parameter: "x", reason: "a result of 5 + 4 − 1 values is longer than the 7 that are computed in one piece"),
                "\(failure.map { "\($0)" } ?? "computed")")
        let kept = try OneShotConvolution.run(x, h, isCorrelation: false, mode: .full, strategy: .automatic, crossovers: .shipped, names: ("x", "h"), longest: 8)
        let convolved = try DSP.convolve(x, h)
        #expect(kept.values.count == 8 && kept.exponent == 0, "\(kept.values.count) values · 2^\(kept.exponent)")
        #expect(kept.values.map { $0.bitPattern } == convolved.map { $0.bitPattern }, "the 8 values of DSP.convolve, bit for bit: \(kept.values) against \(convolved)")
    }

    /// A partitioned kernel the C layer cannot have is reported as such, by the convolution and by the correlation:
    /// the first request of the thread for memory is refused.
    @Test func aPartitionedKernelThatCannotBeHadIsReported() throws {
        let x = TestSignal.whiteNoise(count: 1_000, seed: 0xB1_7001), y = TestSignal.whiteNoise(count: 70, seed: 0xB1_7002)
        for correlation in [false, true] {
            var failure: DSPError?
            let asked = try AllocationSeam.refusing(0) {
                do throws(DSPError) {
                    if correlation {
                        _ = try DSP.correlate(x, y, strategy: .partitioned)
                    } else {
                        _ = try DSP.convolve(x, y, strategy: .partitioned)
                    }
                } catch {
                    failure = error
                }
            }
            let name = correlation ? "DSP.correlate" : "DSP.convolve"
            #expect(asked, "\(name): the kernel asked for memory")
            #expect(failure == .resourceAllocationFailed(what: "a partitioned kernel of 70 taps"), "\(name): \(failure.map { "\($0)" } ?? "computed")")
        }
    }
}
