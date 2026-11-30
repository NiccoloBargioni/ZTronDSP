import Foundation
import Testing
@testable import ZTronDSPAnalysis
@testable import ZTronDSPCore
import ZTronDSPDesign
import ZTronDSPTesting

/// One-shot correlation and its normalisations (WP-514), and the one-shot autocorrelation
/// (WP-515).
@Suite("One-shot correlation")
struct CorrelationTests {
    static let strategies = ConvolutionTests.strategies
    static let normalizations: [(name: String, normalization: CorrelationNormalization)] =
        [("none", .none), ("biased", .biased), ("unbiased", .unbiased), ("coefficient", .coefficient)]

    // MARK: Golden (STG-2): scipy.signal.correlate, 10⁻⁵ of the largest output

    @Test(arguments: ["16-5", "1024-255", "48000-4096", "5-16", "255-1024"])
    func theCorrelationEqualsTheReference(sizes: String) throws {
        let golden = try GoldenFile(named: "convolution", in: .module)
        for (name, mode) in ConvolutionTests.modes {
            let reference = try golden.require("correlate-\(sizes)-\(name)")
            let x = try reference.floats("x"), y = try reference.floats("y"), expected = try reference.real("result")
            let largest = expected.map { abs($0) }.max() ?? 1
            var figures: [String] = []
            for strategy in Self.strategies {
                let result = try DSP.correlate(x, y, mode: mode, strategy: strategy)
                #expect(result.count == expected.count, "\(sizes), \(name), \(strategy)")
                expectClose(result, expected, .relativeToMaximum(1e-5), "\(sizes), \(name), \(strategy)")
                figures.append("\(strategy) \(worstDeviation(result, expected) / largest)")
            }
            print("measured WP-514: correlate \(sizes), \(name): of the largest output: \(figures.joined(separator: ", ")) (tolerance 1e-5)")
        }
    }

    @Test(arguments: ["16-5", "1024-255", "255-1024", "1024-1024"])
    func theNormalisationsEqualTheirDefinitions(sizes: String) throws {
        let reference = try GoldenFile(named: "convolution", in: .module).require("normalized-\(sizes)")
        let x = try reference.floats("x"), y = try reference.floats("y")
        let n = x.count, m = y.count
        // The products summed at each lag, y[k]·x[k + lag] for every k both inputs hold.
        let products = (0 ..< n + m - 1).map { index -> Double in
            let lag = index - (m - 1)
            return Double(min(m - 1, n - 1 - lag) - max(0, -lag) + 1)
        }
        for (name, normalization) in Self.normalizations {
            let expected = try reference.real(name)
            let largest = expected.map { abs($0) }.max() ?? 1
            var figures: [String] = []
            for strategy in Self.strategies {
                let result = try DSP.correlate(x, y, normalization: normalization, strategy: strategy)
                if normalization == .unbiased, strategy != .direct {
                    // A transform is right to a floor under its largest output (§7.5, row 10): a
                    // lag that sums one product is divided by one, and keeps that floor. The
                    // tolerance is that of the sums the method computed.
                    expectClose(zip(result, products).map { Double($0) * $1 }, zip(expected, products).map { $0 * $1 }, .relativeToMaximum(1e-5),
                                "\(sizes), \(name), \(strategy)")
                } else {
                    expectClose(result, expected, .relativeToMaximum(1e-5), "\(sizes), \(name), \(strategy)")
                }
                figures.append("\(strategy) \(worstDeviation(result, expected) / largest)")
            }
            print("measured WP-514: correlate \(sizes), \(name): of the largest value: \(figures.joined(separator: ", ")) (tolerance 1e-5; unbiased by a transform: of the sums before they are divided)")
        }
        #expect(CorrelationNormalization.allCases == [.none, .biased, .unbiased, .coefficient])
    }

    // MARK: The definition

    @Test func aCorrelationIsWhatItsDefinitionSays() throws {
        for (n, m) in [(1, 1), (1, 6), (6, 1), (5, 5), (8, 3), (3, 8), (40, 13), (13, 40)] {
            let x = TestSignal.whiteNoise(count: n, seed: UInt64(n + 100 * m)), y = TestSignal.whiteNoise(count: m, seed: UInt64(m + 77 * n))
            let naive = naiveCorrelation(x, y)
            for strategy in Self.strategies {
                let full = try DSP.correlate(x, y, strategy: strategy)
                expectClose(full, naive, .absolute(2e-5), "\(n), \(m), \(strategy)")
                // Mirrored in the lag when the inputs change places.
                expectClose(try DSP.correlate(y, x, strategy: strategy), Array(naive.reversed()), .absolute(2e-5), "\(n), \(m), \(strategy)")
                // The direct method computes only the values a mode keeps, and vDSP sums a value
                // in another order by where it starts: equal within round-off, not bit for bit.
                expectClose(try DSP.correlate(x, y, mode: .same, strategy: strategy), Array(full[(m - 1) / 2 ..< (m - 1) / 2 + n]), .absolute(1e-5))
                expectClose(try DSP.correlate(x, y, mode: .valid, strategy: strategy), Array(full[min(n, m) - 1 ..< max(n, m)]), .absolute(1e-5))
            }
            // It is the convolution with the second input back to front.
            expectClose(try DSP.correlate(x, y, strategy: .direct), try DSP.convolve(x, Array(y.reversed()), strategy: .direct), .absolute(1e-6))
        }
    }

    @Test func lagZeroSitsWhereTheSecondInputEnds() throws {
        // A copy 37 samples late: the peak of the correlation names the delay.
        let sent = TestSignal.whiteNoise(count: 400, seed: 514, amplitude: 0.5)
        let received = [Float](repeating: 0, count: 37) + sent + [Float](repeating: 0, count: 63)
        for strategy in Self.strategies {
            let r = try DSP.correlate(received, sent, strategy: strategy)
            let peak = try #require(r.indices.max { r[$0] < r[$1] })
            #expect(peak - (sent.count - 1) == 37, "\(strategy): the lag of the peak is \(peak - (sent.count - 1))")
            let coefficient = try DSP.correlate(received, sent, normalization: .coefficient, strategy: strategy)
            expectClose(coefficient[peak], 1, .absolute(1e-5), "the copy is the signal: a coefficient of 1")
            #expect(coefficient.allSatisfy { abs($0) <= 1 + 1e-5 })
        }
    }

    // MARK: The zero-denominator rule (NUM-1)

    @Test func silenceGivesZeros() throws {
        let noise = TestSignal.whiteNoise(count: 64, seed: 9)
        let silence = TestSignal.silence(count: 64)
        let denormal = try #require(StressFixture.signals(count: 64).first { $0.name == "denormal" }).samples
        for strategy in Self.strategies {
            for (x, y) in [(silence, noise), (noise, silence), (silence, silence), (denormal, denormal), (denormal, noise)] {
                let coefficient = try DSP.correlate(x, y, normalization: .coefficient, strategy: strategy)
                #expect(coefficient.count == 127 && coefficient.allSatisfy { $0 == 0 }, "\(strategy): zeros, not 0/0")
                for normalization in [CorrelationNormalization.none, .biased, .unbiased] {
                    #expect(try DSP.correlate(x, y, normalization: normalization, strategy: strategy).allSatisfy { $0.isFinite })
                }
            }
            #expect(try DSP.autocorrelate(silence, normalization: .coefficient, strategy: strategy).allSatisfy { $0 == 0 })
            #expect(try DSP.autocorrelate(denormal, normalization: .coefficient, strategy: strategy).allSatisfy { $0 == 0 })
        }
        // The floor is the caller's to move: a quiet signal is silence above its energy, and a signal below it.
        let quiet = noise.map { $0 * 1e-6 }
        #expect(try DSP.correlate(quiet, quiet, normalization: .coefficient).contains { $0 != 0 })
        #expect(try DSP.correlate(quiet, quiet, normalization: .coefficient, floor: 1e-6).allSatisfy { $0 == 0 })
        #expect(try DSP.autocorrelate(quiet, normalization: .coefficient, floor: 1e-6).allSatisfy { $0 == 0 })
        #expect(try DSP.autocorrelate(quiet, normalization: .coefficient)[0] == 1)
        for floor in [-1.0, .nan, .infinity] {
            #expect(throws: DSPError.self) { _ = try DSP.correlate(noise, noise, floor: floor) }
            #expect(throws: DSPError.self) { _ = try DSP.autocorrelate(noise, floor: floor) }
        }
        #expect(DSP.correlationFloor == 1e-20)
    }

    // MARK: Autocorrelation (WP-515)

    @Test func theAutocorrelationByTransformEqualsTheDirectSum() throws {
        for (count, maxLag) in [(1, 0), (5, 4), (16, 15), (100, 30), (1_000, 999), (4_096, 2_048), (3_000, 700)] {
            let x = TestSignal.whiteNoise(count: count, seed: UInt64(count), amplitude: 0.5)
            let naive = Array(naiveCorrelation(x, x)[(count - 1) ... (count - 1 + maxLag)])
            let direct = try DSP.autocorrelate(x, maxLag: maxLag, strategy: .direct)
            #expect(direct.count == maxLag + 1)
            expectClose(direct, naive, .relativeToMaximum(1e-6), "\(count), \(maxLag): the sum of products")
            for strategy in [ConvolutionStrategy.fft, .partitioned] {
                let transformed = try DSP.autocorrelate(x, maxLag: maxLag, strategy: strategy)
                expectClose(transformed, naive, .relativeToMaximum(2e-6), "\(count), \(maxLag), \(strategy): the Wiener–Khinchin relation, zero-padded")
                if strategy == .fft {
                    print("measured WP-515: autocorrelation of \(count) samples, lags to \(maxLag): by the transform within \(worstDeviation(transformed, naive) / naive[0]) of lag 0 of the direct sum, the direct method within \(worstDeviation(direct, naive) / naive[0]) (tolerances 2e-6 and 1e-6)")
                }
            }
            expectClose(try DSP.autocorrelate(x, maxLag: maxLag), naive, .relativeToMaximum(2e-6))
            // The non-negative lags of the correlation of the signal with itself.
            expectClose(direct, Array(try DSP.correlate(x, x, strategy: .direct)[(count - 1) ... (count - 1 + maxLag)]), .relativeToMaximum(1e-6))
        }
    }

    @Test func aPeriodicFixturePeaksAtItsPeriod() throws {
        // 441 Hz at 44.1 kHz: a period of exactly 100 samples.
        let tone = TestSignal.harmonic(fundamental: 441, amplitudes: [0.5, 0.3, 0.2, 0.1], sampleRate: 44_100, count: 4_096)
        for strategy in Self.strategies {
            let r = try DSP.autocorrelate(tone, maxLag: 1_000, normalization: .coefficient, strategy: strategy)
            #expect(r[0] == 1, "\(strategy): a coefficient reads 1 at lag 0")
            // Past the lobe around lag 0 the largest value is at the period.
            let peak = try #require((50 ... 1_000).max { r[$0] < r[$1] })
            #expect(peak == 100, "\(strategy): the largest value past lag 0 is at lag \(peak)")
            #expect(r[100] > 0.95 && r[50] < -0.2 && r[200] > r[300] && r[200] < r[100], "the peaks fall off as fewer products are summed")
            // Unbiased, every multiple of the period reads the energy of one sample again.
            let unbiased = try DSP.autocorrelate(tone, maxLag: 1_000, normalization: .unbiased, strategy: strategy)
            expectClose(unbiased[100], unbiased[0], .relative(1e-3))
            expectClose(unbiased[1_000], unbiased[0], .relative(1e-3))
        }
    }

    @Test func theNormalisationsOfAnAutocorrelation() throws {
        let x = TestSignal.whiteNoise(count: 200, seed: 515, amplitude: 0.5)
        let naive = Array(naiveCorrelation(x, x)[199...])
        for strategy in Self.strategies {
            expectClose(try DSP.autocorrelate(x, strategy: strategy), naive, .relativeToMaximum(2e-6), "\(strategy): every lag that has a product, by default")
            expectClose(try DSP.autocorrelate(x, normalization: .biased, strategy: strategy), naive.map { $0 / 200 }, .relativeToMaximum(2e-6))
            expectClose(try DSP.autocorrelate(x, normalization: .unbiased, strategy: strategy), naive.enumerated().map { $1 / Double(200 - $0) }, .absolute(2e-5))
            expectClose(try DSP.autocorrelate(x, normalization: .coefficient, strategy: strategy), naive.map { $0 / naive[0] }, .absolute(2e-6))
            // A lag past the signal has no product: 0, whatever the normalisation.
            for normalization in [CorrelationNormalization.none, .biased, .unbiased, .coefficient] {
                let long = try DSP.autocorrelate(x, maxLag: 260, normalization: normalization, strategy: strategy)
                #expect(long.count == 261 && long[200...].allSatisfy { $0 == 0 } && long[199] != 0, "\(strategy), \(normalization)")
            }
        }
        #expect(throws: DSPError.self) { _ = try DSP.autocorrelate([]) }
        #expect(throws: DSPError.self) { _ = try DSP.autocorrelate(x, maxLag: -1) }
        #expect(throws: DSPError.self) { _ = try DSP.autocorrelate(x, maxLag: 1 << 29) }
        #expect(try DSP.autocorrelate([3], normalization: .unbiased) == [9])
    }

    @Test func theTransformOfAnAutocorrelationPadsByRule() throws {
        // At least frame + lags − 1 points, so that nothing wraps round (§6.7).
        #expect(WienerKhinchin.transformLength(frame: 384, lagCount: 384) == 768 && WienerKhinchin.transformLength(frame: 2_048, lagCount: 1_025) == 3_072)
        #expect(WienerKhinchin.transformLength(frame: 1, lagCount: 1) == 2)
        let transform = try WienerKhinchin(frame: 100, lagCount: 130)
        #expect(transform.length == 240 && transform.frame == 100 && transform.lagCount == 130, "229 points, padded to the next fast length")
        // A frame of ones: r[l] = frame − l, and exactly 0 past the frame.
        var lags = [Float](repeating: -1, count: 130)
        let ones = [Float](repeating: 1, count: 100)
        let shift = ones.withUnsafeBufferPointer { source in lags.withUnsafeMutableBufferPointer { transform.autocorrelate(source.baseAddress!, into: $0.baseAddress!) } }
        #expect(shift == 0, "a frame of ones lies below the ceiling of 240 points: transformed as it is")
        expectClose(Array(lags[..<100]), (0 ..< 100).map { Double(100 - $0) }, .absolute(1e-4))
        #expect(lags[100...].allSatisfy { $0 == 0 })
        #expect(throws: DSPError.self) { _ = try WienerKhinchin(frame: 0, lagCount: 4) }
        #expect(throws: DSPError.self) { _ = try WienerKhinchin(frame: 4, lagCount: 0) }
        #expect(throws: DSPError.self) { _ = try WienerKhinchin(frame: 64, lagCount: 8, backend: UnwillingBackend()) }
    }

    /// D2.3 (A-NB20): past the longest transform the lags of an autocorrelation come from the
    /// partitioned correlation of the signal with itself, and `.fft` forced is refused. A bound of
    /// 4 096 points stands in for 2²⁴, so that no transform of 2²⁴ points is made.
    @Test func pastTheLongestTransformTheLagsComeFromThePartitionedCorrelation() throws {
        let x = TestSignal.whiteNoise(count: 5_000, seed: 515, amplitude: 0.5)
        #expect(WienerKhinchin.transformLength(frame: 5_000, lagCount: 64) == 5_120, "above the small bound, below 2²⁴")
        let observed = Observed()
        let (partitioned, transformed) = try TransformSetup.$observer.withValue({ _, length in observed.note(length) }) { () throws -> ([Float], [Float]) in
            let partitioned = try OneShotCorrelation.transformLags(of: x, count: 64, method: .partitioned, crossovers: .shipped, longestTransform: 4_096)
            #expect(observed.lengths.isEmpty, "the partitioned correlation makes no transform of 5 120 points: \(observed.lengths)")
            let transformed = try OneShotCorrelation.transformLags(of: x, count: 64, method: .partitioned, crossovers: .shipped, longestTransform: 1 << 24)
            #expect(observed.lengths.contains(5_120), "the Wiener–Khinchin relation under the bound: \(observed.lengths)")
            return (partitioned, transformed)
        }
        #expect(partitioned.count == 64 && transformed.count == 64)
        expectClose(partitioned, transformed, .relativeToMaximum(1e-6), "the two branches agree (SEL-6)")
        expectClose(partitioned, try DSP.autocorrelate(x, maxLag: 63, strategy: .direct), .relativeToMaximum(1e-6), "and both are the autocorrelation")
        let forced = errorMessage { _ = try OneShotCorrelation.transformLags(of: x, count: 64, method: .fft, crossovers: .shipped, longestTransform: 4_096) }
        #expect(forced?.contains("Invalid parameter strategy") == true, "\(forced ?? "no error")")
    }

    // MARK: Values that are not finite (fix cycle 1 of M5b, D3)

    /// D3 (A-NB4; Verifier A's `e02Correlate`, `e03Autocorrelate`): a value of either input that is
    /// not finite is refused by every normalisation and every strategy, naming the input and the
    /// index, before any work (NUM-1). A-NB4: a NaN in `y` gave zeros under `.coefficient`, and
    /// the partitioned method a failed allocation.
    @Test(arguments: CorrelationNormalization.allCases)
    func aNonFiniteValueIsRefusedByEveryNormalisation(normalization: CorrelationNormalization) {
        let x = TestSignal.whiteNoise(count: 64, seed: 1_514, amplitude: 0.5), y = TestSignal.whiteNoise(count: 8, seed: 2_514, amplitude: 0.5)
        typealias Refusal = (call: String, name: String, index: Int, value: Float, error: DSPError?)
        let observed = Observed()
        let refusals = TransformSetup.$observer.withValue({ _, length in observed.note(length) }) { () -> [Refusal] in
            var refusals: [Refusal] = []
            for strategy in Self.strategies {
                for value in [Float.nan, -Float.nan, .infinity, -.infinity] {
                    for index in [0, x.count / 2, x.count - 1] {
                        var spoiled = x
                        spoiled[index] = value
                        refusals.append(("correlate, \(strategy)", "x", index, value, ConvolutionTests.refusal { () throws(DSPError) -> [Float] in
                            try DSP.correlate(spoiled, y, normalization: normalization, strategy: strategy)
                        }))
                        refusals.append(("autocorrelate, \(strategy)", "x", index, value, ConvolutionTests.refusal { () throws(DSPError) -> [Float] in
                            try DSP.autocorrelate(spoiled, normalization: normalization, strategy: strategy)
                        }))
                    }
                    for index in [0, y.count / 2, y.count - 1] {
                        var spoiled = y
                        spoiled[index] = value
                        refusals.append(("correlate, \(strategy)", "y", index, value, ConvolutionTests.refusal { () throws(DSPError) -> [Float] in
                            try DSP.correlate(x, spoiled, normalization: normalization, strategy: strategy)
                        }))
                    }
                }
                // A-NB4's inputs: 64 values of noise, and [1, NaN, 1].
                refusals.append(("correlate, \(strategy), A-NB4", "y", 1, .nan, ConvolutionTests.refusal { () throws(DSPError) -> [Float] in
                    try DSP.correlate(x, [1, .nan, 1], normalization: normalization, strategy: strategy)
                }))
            }
            return refusals
        }
        #expect(refusals.count == 4 * (4 * 9 + 1))
        for (call, name, index, value, error) in refusals {
            guard case .invalidParameter(_, let parameter, let reason)? = error else {
                Issue.record("\(call), \(normalization): \(value) at \(name)[\(index)] is refused with invalidParameter, not \(error.map { "\($0)" } ?? "computed")")
                continue
            }
            #expect(parameter == name && reason.contains("\(name)[\(index)] is \(value), not a finite number"), "\(call), \(normalization): \(parameter): \(reason)")
        }
        #expect(observed.lengths.isEmpty, "\(normalization): nothing is set up for a refused input, not \(observed.lengths)")
        // The control: the same inputs, finite, are computed, and the observer hears what .fft sets up.
        let heard = Observed()
        let computed = TransformSetup.$observer.withValue({ _, length in heard.note(length) }) { () -> [DSPError?] in
            [ConvolutionTests.refusal { () throws(DSPError) -> [Float] in try DSP.correlate(x, y, normalization: normalization, strategy: .fft) },
             ConvolutionTests.refusal { () throws(DSPError) -> [Float] in try DSP.autocorrelate(x, normalization: normalization, strategy: .fft) }]
        }
        #expect(computed.allSatisfy { $0 == nil } && !heard.lengths.isEmpty, "\(normalization): \(computed), \(heard.lengths)")
    }

    // MARK: Operands at the ends of the range (fix cycle 1 of M5b, D4)

    /// A value computed in double precision held to the range of single precision, as the
    /// functions return it.
    private static func clamped(_ value: Double) -> Double {
        Swift.min(Swift.max(value, -Double(Float.greatestFiniteMagnitude)), Double(Float.greatestFiniteMagnitude))
    }

    /// The correlation of `x` and `y` by its definition in double precision, normalised; with the
    /// products summed at each lag.
    private static func reference(_ x: [Float], _ y: [Float], normalization: CorrelationNormalization) -> (values: [Double], products: [Double]) {
        let n = x.count, m = y.count
        let sums = naiveCorrelation(x, y)
        let products = sums.indices.map { index -> Double in
            let lag = index - (m - 1)
            return Double(Swift.min(m - 1, n - 1 - lag) - Swift.max(0, -lag) + 1)
        }
        let energy = { (values: [Float]) in values.reduce(0.0) { $0 + Double($1) * Double($1) } }
        let denominator = (energy(x) * energy(y)).squareRoot()
        let values = sums.indices.map { index -> Double in
            switch normalization {
            case .none: return sums[index]
            case .biased: return sums[index] / Double(Swift.max(n, m))
            case .unbiased: return sums[index] / products[index]
            case .coefficient: return sums[index] / denominator
            }
        }
        return (values, products)
    }

    /// Holds a normalised correlation against its definition in double precision, `exact`: each
    /// value is the definition's held to the range of single precision, as the functions return
    /// it, within 10⁻⁵ of the largest magnitude of the definition, to whose floor every method
    /// computes every value, the largest beyond the range or not; `.unbiased` by its sums, which
    /// a transform has to its own floor (§7.5, row 10). Returns the largest distance, of that magnitude.
    @discardableResult
    private static func expectNear(
        _ result: [Float], _ exact: [Double], products: [Double], _ normalization: CorrelationNormalization, _ message: String
    ) -> Double {
        let weights = normalization == .unbiased ? products : [Double](repeating: 1, count: exact.count)
        let expected = zip(exact, weights).map { clamped($0) * $1 }
        let largest = zip(exact, weights).reduce(0.0) { Swift.max($0, abs($1.0 * $1.1)) }
        let weighted = zip(result, weights).map { Double($0) * $1 }
        expectClose(weighted, expected, .absolute(1e-5 * largest), message)
        return zip(weighted, expected).reduce(0.0) { Swift.max($0, abs($1.0 - $1.1)) } / Swift.max(largest, .leastNormalMagnitude)
    }

    /// D4 (A-3, B-4; Verifier A's `e02Correlate`, `e14AutomaticAtLargeValues`): operands at the top
    /// of the range give finite correlations by every method and every normalisation: the values
    /// the definition gives in double precision, or ±`Float.greatestFiniteMagnitude` where it
    /// lies beyond single precision, within 10⁻⁵ of its largest; `.coefficient` is the
    /// reference's, where it gave NaN, ±∞ or zeros.
    @Test(arguments: CorrelationNormalization.allCases, ConvolutionTests.strategies)
    func fullScaleOperandsGiveFiniteCorrelations(normalization: CorrelationNormalization, strategy: ConvolutionStrategy) throws {
        let largest = Float.greatestFiniteMagnitude
        let noise = TestSignal.whiteNoise(count: 64, seed: 5_141), short = TestSignal.whiteNoise(count: 8, seed: 5_142)
        let sine = TestSignal.sine(frequency: 1_000, sampleRate: 48_000, count: 4_096)
        let cases: [(name: String, x: [Float], y: [Float])] = [
            ("noise × 10²⁰, 64 and 8 values (A-3)", noise.map { $0 * 1e20 }, short.map { $0 * 1e20 }),
            ("[gFM] and [gFM] (A-3)", [largest], [largest]),
            ("noise × 10²⁰ and noise × 10⁻²⁰", noise.map { $0 * 1e20 }, short.map { $0 * 1e-20 }),
            ("a full-scale sine × gFM/2 and 512 values of 1/1 024", sine.map { $0 * (largest / 2) }, [Float](repeating: 1.0 / 1_024, count: 512)),
        ]
        var worst = (distance: 0.0, name: ""), notFinite = 0, count = 0
        for (name, x, y) in cases {
            let result = try DSP.correlate(x, y, normalization: normalization, strategy: strategy)
            let wild = result.filter { !$0.isFinite }.count
            #expect(result.count == x.count + y.count - 1 && wild == 0, "\(name), \(normalization), \(strategy): \(wild) values not finite")
            let exact = Self.reference(x, y, normalization: normalization)
            let distance = Self.expectNear(result, exact.values, products: exact.products, normalization, "\(name), \(normalization), \(strategy)")
            if distance >= worst.distance { worst = (distance, name) }
            notFinite += wild
            count += result.count
            if normalization == .coefficient {
                #expect(result.contains { $0 != 0 } && result.allSatisfy { abs($0) <= 1 + 1e-5 }, "\(name), \(strategy): a coefficient, not zeros")
            }
        }
        print("measured D4 (A-3, B-4): DSP.correlate, \(normalization), \(strategy), 4 pairs of operands at the top of the range: \(notFinite) of \(count) values not finite; the largest distance from the definition in double precision, held to the range, \(worst.distance) of its largest magnitude (\(worst.name); tolerance 1e-5)")
    }

    /// The lags `0 … maxLag` of the autocorrelation of `x` by their definition in double precision.
    private static func naiveLags(_ x: [Float], maxLag: Int) -> [Double] {
        (0 ... maxLag).map { lag in
            var sum = 0.0
            var index = 0
            while index + lag < x.count {
                sum += Double(x[index]) * Double(x[index + lag])
                index += 1
            }
            return sum
        }
    }

    /// D4 (A-5, B-6; Verifier A's `e03Autocorrelate`, `e14…`, Verifier B's `t515AutocorrelateFullRange`):
    /// signals at the top of the range give finite autocorrelations by every method and every
    /// normalisation, `.coefficient` 1 at lag 0, and the values of the definition, held to the
    /// range of single precision, within 10⁻⁵ of its largest; 2⁶³ × a full-scale sine is B-6's
    /// case, whose direct sums overflowed before `.biased` divided them.
    @Test(arguments: CorrelationNormalization.allCases, ConvolutionTests.strategies)
    func fullScaleSignalsGiveFiniteAutocorrelations(normalization: CorrelationNormalization, strategy: ConvolutionStrategy) throws {
        let largest = Float.greatestFiniteMagnitude
        let noise = TestSignal.whiteNoise(count: 64, seed: 5_151), long = TestSignal.whiteNoise(count: 4_096, seed: 5_152)
        let sine = TestSignal.sine(frequency: 1_000, sampleRate: 48_000, count: 4_096)
        let cases: [(name: String, x: [Float], maxLag: Int)] = [
            ("noise × 10²⁰ (A-5)", noise.map { $0 * 1e20 }, 63),
            ("4 096 values of noise × 10²⁰, 64 lags (A-5)", long.map { $0 * 1e20 }, 64),
            ("noise × gFM/2⁸ (B-6)", noise.map { $0 * (largest / 256) }, 63),
            ("2⁶³ × a full-scale sine, 64 lags (B-6)", sine.map { $0 * 0x1p63 }, 64),
            ("[1e20, 1e20] (A-5)", [1e20, 1e20], 1),
            ("[gFM] (A-5)", [largest], 0),
        ]
        var worst = (distance: 0.0, name: ""), notFinite = 0, count = 0
        for (name, x, maxLag) in cases {
            let result = try DSP.autocorrelate(x, maxLag: maxLag, normalization: normalization, strategy: strategy)
            let wild = result.filter { !$0.isFinite }.count
            notFinite += wild
            count += result.count
            #expect(result.count == maxLag + 1 && wild == 0, "\(name), \(normalization), \(strategy): \(wild) values not finite")
            let sums = Self.naiveLags(x, maxLag: maxLag)
            let products = (0 ... maxLag).map { Double(x.count - $0) }
            let exact: [Double] = sums.indices.map { lag in
                switch normalization {
                case .none: return sums[lag]
                case .biased: return sums[lag] / Double(x.count)
                case .unbiased: return sums[lag] / products[lag]
                case .coefficient: return sums[lag] / sums[0]
                }
            }
            let distance = Self.expectNear(result, exact, products: products, normalization, "\(name), \(normalization), \(strategy)")
            if distance >= worst.distance { worst = (distance, name) }
            if normalization == .coefficient { #expect(result.first == 1, "\(name), \(strategy): \(result.first ?? 0) at lag 0") }
        }
        print("measured D4 (A-5, B-6): DSP.autocorrelate, \(normalization), \(strategy), 6 signals at the top of the range: \(notFinite) of \(count) values not finite; the largest distance from the definition in double precision, held to the range, \(worst.distance) of its largest magnitude (\(worst.name); tolerance 1e-5)")
        // One sample of 2⁶³: its square, 2¹²⁶, which single precision holds, and no product elsewhere.
        let impulse = try DSP.autocorrelate([0x1p63, 0, 0, 0], normalization: normalization, strategy: strategy)
        let expected: [Float] = switch normalization {
        case .none: [0x1p126, 0, 0, 0]
        case .biased: [0x1p124, 0, 0, 0]
        case .unbiased: [0x1p124, 0, 0, 0]
        case .coefficient: [1, 0, 0, 0]
        }
        #expect(impulse == expected, "\(normalization), \(strategy): \(impulse)")
    }

    /// D4 (CR-040 item 1): the coefficient does not depend on the level of the signal, bit for bit:
    /// the operands are scaled by powers of two, exactly, and the denominator of `correlate` is
    /// scaled with them. `autocorrelate` is asked with a floor of 0: a signal 2⁶⁰ times smaller
    /// holds an energy below the default floor of 10⁻²⁰, which is silence by design.
    @Test(arguments: [10, -10, 60, -60, 100])
    func theCoefficientIsTheSameForEveryPowerOfTwo(j: Int) throws {
        let x = TestSignal.whiteNoise(count: 300, seed: 5_153), y = TestSignal.whiteNoise(count: 40, seed: 5_154)
        let power = Float(sign: .plus, exponent: j, significand: 1)
        let moved = x.map { $0 * power }
        for strategy in Self.strategies {
            let reference = try DSP.correlate(x, y, normalization: .coefficient, strategy: strategy)
            let scaled = try DSP.correlate(moved, y, normalization: .coefficient, strategy: strategy)
            #expect(scaled.map { $0.bitPattern } == reference.map { $0.bitPattern }, "correlate, \(strategy), 2^\(j)")
            let own = try DSP.autocorrelate(x, normalization: .coefficient, strategy: strategy, floor: 0)
            let ownScaled = try DSP.autocorrelate(moved, normalization: .coefficient, strategy: strategy, floor: 0)
            #expect(ownScaled.map { $0.bitPattern } == own.map { $0.bitPattern } && own[0] == 1, "autocorrelate, \(strategy), 2^\(j)")
        }
    }
}
