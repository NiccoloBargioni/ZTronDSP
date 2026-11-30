import Accelerate
import Foundation
import Testing
@testable import ZTronDSPCore
import ZTronDSPTesting

/// `Window` (WP-501a, WP-501b, WP-501c): the vDSP set bit for bit, the package set against
/// its oracle, custom windows and the checks of WIN-3.
@Suite("Windows")
struct WindowTests {
    // MARK: The vDSP set (WIN-1)

    @Test func theVDSPWindowsAreTheVDSPCallsBitForBit() throws {
        for count in [1, 2, 7, 64, 1_000, 2_048] {
            func direct(_ generate: (UnsafeMutablePointer<Float>, vDSP_Length, Int32) -> Void, _ flags: Int32, length: Int? = nil) -> [Float] {
                var values = [Float](repeating: 0, count: count)
                generate(&values, vDSP_Length(length ?? count), flags)
                return values
            }
            func directD(_ generate: (UnsafeMutablePointer<Double>, vDSP_Length, Int32) -> Void, _ flags: Int32) -> [Double] {
                var values = [Double](repeating: 0, count: count)
                generate(&values, vDSP_Length(count), flags)
                return values
            }
            let cases: [(Window, [Float], [Double])] = [
                (.hann, direct(vDSP_hann_window, Int32(vDSP_HANN_DENORM)), directD(vDSP_hann_windowD, Int32(vDSP_HANN_DENORM))),
                (.hann(.normalized), direct(vDSP_hann_window, Int32(vDSP_HANN_NORM)), directD(vDSP_hann_windowD, Int32(vDSP_HANN_NORM))),
                (.hamming, direct(vDSP_hamm_window, 0), directD(vDSP_hamm_windowD, 0)),
                (.blackman, direct(vDSP_blkman_window, 0), directD(vDSP_blkman_windowD, 0)),
            ]
            for (window, single, double) in cases where single.contains(where: { $0 != 0 }) {
                #expect(try window.samples(count: count) == single, "\(window), \(count) samples")
                #expect(try window.doubleSamples(count: count) == double, "\(window) in double precision")
                #expect(window.isGeneratedByVDSP && !window.isSymmetric)
            }
            // Half: the same call with vDSP_HALF_WINDOW gives the first (count + 1) / 2 samples.
            if count > 2 {
                let half = Array(direct(vDSP_hann_window, Int32(vDSP_HANN_DENORM | vDSP_HALF_WINDOW)).prefix((count + 1) / 2))
                #expect(try Window.hann.half.samples(count: count) == half)
                #expect(try Window.hamming.half.samples(count: count) == Array(direct(vDSP_hamm_window, Int32(vDSP_HALF_WINDOW)).prefix((count + 1) / 2)))
                #expect(try Window.blackman.half.samples(count: count) == Array(direct(vDSP_blkman_window, Int32(vDSP_HALF_WINDOW)).prefix((count + 1) / 2)))
            }
            // Symmetric: still vDSP, one sample shorter, closed with its first value.
            if count > 2 {
                var expected = direct(vDSP_hann_window, Int32(vDSP_HANN_DENORM), length: count - 1)
                expected[count - 1] = expected[0]
                let symmetric = try Window.hann.symmetric.samples(count: count)
                #expect(symmetric == expected)
                #expect(symmetric == symmetric.reversed() || count < 4 || zip(symmetric, symmetric.reversed()).allSatisfy { abs($0 - $1) < 1e-6 },
                        "the first and the last sample are equal, and so on inwards")
            }
            // Symmetric, for each of the four and in both precisions: the vDSP call of count − 1
            // samples closed with its first value, and its half the first (count + 1) / 2 of those,
            // so the half never holds the closing sample. Count 1 is [1].
            let symmetricCases: [(Window, (UnsafeMutablePointer<Float>, vDSP_Length, Int32) -> Void, (UnsafeMutablePointer<Double>, vDSP_Length, Int32) -> Void, Int32)] = [
                (.hann, vDSP_hann_window, vDSP_hann_windowD, Int32(vDSP_HANN_DENORM)),
                (.hann(.normalized), vDSP_hann_window, vDSP_hann_windowD, Int32(vDSP_HANN_NORM)),
                (.hamming, vDSP_hamm_window, vDSP_hamm_windowD, 0),
                (.blackman, vDSP_blkman_window, vDSP_blkman_windowD, 0),
            ]
            for (window, generate, generateD, flags) in symmetricCases {
                var single = [Float](repeating: 1, count: count)
                var double = [Double](repeating: 1, count: count)
                if count > 1 {
                    generate(&single, vDSP_Length(count - 1), flags)
                    generateD(&double, vDSP_Length(count - 1), flags)
                    single[count - 1] = single[0]
                    double[count - 1] = double[0]
                }
                if single.allSatisfy({ $0 == 0 }) {
                    // vDSP's window of one sample, closed: 0 for Hann, and 0 for Blackman in single
                    // precision (2⁻⁵⁴ in double), so both entries refuse it (WIN-3).
                    #expect(count == 2 && window != .hamming, "\(window).symmetric of \(count) samples is zero in single precision")
                    #expect(throws: DSPError.self, "\(window).symmetric of \(count) samples") { try window.symmetric.samples(count: count) }
                    #expect(throws: DSPError.self, "\(window).symmetric of \(count) samples in double precision") { try window.symmetric.doubleSamples(count: count) }
                    continue
                }
                let kept = (count + 1) / 2
                let expected = single.map { $0.bitPattern }, expectedD = double.map { $0.bitPattern }
                let symmetric = try window.symmetric.samples(count: count).map { $0.bitPattern }
                let symmetricD = try window.symmetric.doubleSamples(count: count).map { $0.bitPattern }
                let half = try window.symmetric.half.samples(count: count).map { $0.bitPattern }
                let halfD = try window.symmetric.half.doubleSamples(count: count).map { $0.bitPattern }
                #expect(symmetric == expected, "\(window).symmetric, \(count) samples")
                #expect(symmetricD == expectedD, "\(window).symmetric, \(count) samples in double precision")
                #expect(half == Array(expected.prefix(kept)) && half.count == kept, "\(window).symmetric.half, \(count) samples")
                #expect(halfD == Array(expectedD.prefix(kept)) && halfD.count == kept, "\(window).symmetric.half, \(count) samples in double precision")
            }
            if count == 2 {
                // The symmetric Hamming of two samples is [h₀, h₀], h₀ being vDSP's Hamming of one sample.
                var single: Float = 0, double: Double = 0
                vDSP_hamm_window(&single, 1, 0)
                vDSP_hamm_windowD(&double, 1, 0)
                let hamming = try Window.hamming.symmetric.samples(count: 2), hammingD = try Window.hamming.symmetric.doubleSamples(count: 2)
                #expect(hamming.map { $0.bitPattern } == [single.bitPattern, single.bitPattern] && hammingD.map { $0.bitPattern } == [double.bitPattern, double.bitPattern])
            }
        }
        #expect(try Window.hann.symmetric.samples(count: 1) == [1])
    }

    // MARK: The package set (WP-501b)

    @Test func thePackageWindowsMatchTheirOracle() throws {
        let golden = try GoldenFile(named: "windows", in: .module)
        #expect(golden.cases.count == 7 * 2 * (3 + 4 + 3))
        for testCase in golden.cases {
            let count = try testCase.integer("count")
            var window: Window
            switch try testCase.string("window") {
            case "rectangular": window = .rectangular
            case "blackmanHarris": window = .blackmanHarris
            case "flatTop": window = .flatTop
            case "kaiser": window = .kaiser(beta: try testCase.number("beta"))
            default: window = .gaussian(sigma: try testCase.number("sigma"))
            }
            if try testCase.integer("symmetric") == 1 { window = window.symmetric }
            let expected = try testCase.real("samples")
            let samples = try window.doubleSamples(count: count)
            expectClose(samples, expected, .absolute(1e-12), "\(testCase.name)")
            #expect(try window.samples(count: count) == samples.map { Float($0) }, "single precision is the double window rounded")
            #expect(try window.half.doubleSamples(count: count) == Array(samples.prefix((count + 1) / 2)))
        }
    }

    @Test func packageWindowsHaveTheirShape() throws {
        #expect(try Window.rectangular.samples(count: 5) == [1, 1, 1, 1, 1])
        let kaiser = try Window.kaiser(beta: 8.6).symmetric.doubleSamples(count: 101)
        #expect(kaiser[50] == 1 && kaiser[0] == kaiser[100] && kaiser[0] < 2e-3 && zip(kaiser.prefix(50), kaiser.dropFirst().prefix(50)).allSatisfy { $0 < $1 })
        #expect(try Window.kaiser(beta: 0).doubleSamples(count: 8).allSatisfy { $0 == 1 }, "beta 0 is rectangular")
        let flat = try Window.flatTop.symmetric.doubleSamples(count: 65)
        #expect(abs(flat[32] - 1.000000003) < 1e-8 && flat.min()! < 0, "a flat-top window dips below zero")
        let gauss = try Window.gaussian(sigma: 0.2).doubleSamples(count: 64)
        #expect(gauss[32] == 1 && abs(gauss[32 - 13] - exp(-0.5 * pow(13.0 / 64 / 0.2, 2))) < 1e-15, "sigma is a fraction of the frame")
        // The periodic form is the symmetric form of one more sample, without its last.
        for window in [Window.blackmanHarris, .kaiser(beta: 5), .flatTop, .gaussian(sigma: 0.3)] {
            expectClose(try window.doubleSamples(count: 32), Array(try window.symmetric.doubleSamples(count: 33).prefix(32)), .absolute(1e-15))
        }
        #expect(Window.besselI0(0) == 1 && abs(Window.besselI0(1) - 1.2660658777520084) < 1e-15 && abs(Window.besselI0(20) / 43_558_282.559553534 - 1) < 1e-14)
    }

    // MARK: Custom windows (WP-501c, WIN-2, WIN-3)

    @Test func aCustomWindowIsSampledOnceAcrossTheFrame() throws {
        let ramp = Window.custom { t in t + 0.5 }
        #expect(try ramp.doubleSamples(count: 4) == [0.5, 0.75, 1.0, 1.25], "t = n / N for the periodic form")
        #expect(try ramp.symmetric.doubleSamples(count: 5) == [0.5, 0.75, 1.0, 1.25, 1.5], "t = n / (N − 1) for the symmetric form")
        let hann = Window.custom { t in 0.5 - 0.5 * cos(2 * .pi * t) }
        expectClose(try hann.samples(count: 256), try Window.hann.samples(count: 256), .absolute(1e-6))
    }

    @Test func customWindowsCompareByTheirProbeValues() {
        // Two closures written apart, each its own literal: equal closures give equal descriptions (WIN-2).
        let a = Window.custom { t in 0.5 - 0.5 * cos(2 * .pi * t) }
        let b = Window.custom { t in 0.5 - 0.5 * cos(2 * .pi * t) }
        #expect(a == b && a.hashValue == b.hashValue && Set([a, b]).count == 1, "two closures written apart that agree at the 65 probe points are one window")
        #expect(a.symmetric == b.symmetric && a.symmetric.hashValue == b.symmetric.hashValue && Set([a.symmetric, b.symmetric]).count == 1, "the symmetric forms of two equal closures are one window")
        #expect(a.logged() == b.logged() && a.logged().hashValue == b.logged().hashValue && Set([a.logged(), b.logged()]).count == 1, "the logged forms of two equal closures are one window")
        // Hann is 1 at t = 1/2 (probe 32); this closure is 0.25 there and Hann everywhere else.
        let c = Window.custom { t in t == 0.5 ? 0.25 : 0.5 - 0.5 * cos(2 * .pi * t) }
        #expect(a != c, "closures that differ at one probe point differ")
        let hamming = Window.custom { t in 0.54 - 0.46 * cos(2 * .pi * t) }
        #expect(a != hamming, "different closures differ at a probe point")
        #expect(a != a.symmetric && a.symmetric == a.symmetric && a != a.logged() && a.logged().isLogged, "the form and the logging are part of the description")
        // B-9: at t = 1/2 the first is +0 and the second −0; everywhere else they are equal. They agree, so
        // they are one window.
        let rising = Window.custom { t in t - 0.5 }
        let negated = Window.custom { t in -(0.5 - t) }
        #expect(rising == negated && rising.hashValue == negated.hashValue && Set([rising, negated]).count == 1, "+0 and −0 at a probe point are one value")
        let undefined = Window.custom { _ in .nan }
        #expect(undefined == undefined && Set([undefined, undefined]).count == 1 && undefined.hashValue == undefined.hashValue, "a window equals itself whatever its closure returns")
        // A NaN of the other sign has other bits; every NaN is one value, in `==` and in the hash.
        let alsoUndefined = Window.custom { _ in -.nan }
        #expect(undefined == alsoUndefined && undefined.hashValue == alsoUndefined.hashValue, "every NaN at a probe point is one value")
        #expect(Window.hann == .hann(.denormalized) && Window.hann != .hann(.normalized) && Window.kaiser(beta: 1) != .kaiser(beta: 2))
        #expect(Window.hann.symmetric.periodic == .hann && "\(Window.kaiser(beta: 2).symmetric.half)" == "kaiser(beta: 2.0).symmetric.half")
    }

    @Test func aWindowThatCannotBeUsedIsATypedError() {
        func refused(_ window: Window, count: Int = 16) -> Bool {
            do { _ = try window.samples(count: count); return false } catch {
                if case .invalidParameter(_, "window", _) = error { return true }
                return false
            }
        }
        #expect(refused(.custom { _ in 0 }), "zero everywhere")
        #expect(refused(.custom { t in t > 0.5 ? .nan : 1 }), "a sample that is not finite")
        #expect(refused(.custom { t in 1 / (t - 0.25) }), "an infinity")
        #expect(refused(.hann, count: 0) && refused(.rectangular, count: -3) && refused(.hann, count: 1), "no samples, or a single zero")
        #expect(refused(.kaiser(beta: -1)) && refused(.kaiser(beta: .infinity)) && refused(.gaussian(sigma: 0)) && refused(.gaussian(sigma: .nan)))
        #expect(!refused(.custom { t in t }), "a window may be zero somewhere")

        // Usable in double precision and not in single (A-2, B-1): the samples overflow to ∞, or
        // underflow to 0, when they are rounded to the precision the steps apply. Both entries
        // refuse them and name the precision. A symmetric form is sampled at 65 points, so that
        // t = 1/2 is one of them, as it is for the periodic form at 64.
        func refusal(_ window: Window, count: Int, double: Bool) -> String? {
            do {
                if double { _ = try window.doubleSamples(count: count) } else { _ = try window.samples(count: count) }
                return nil
            } catch {
                if case .invalidParameter(_, "window", let reason) = error { return reason }
                return "\(error)"
            }
        }
        let unusable: [(name: String, window: Window)] = [
            ("1e39", .custom { _ in 1e39 }), ("3.5e38", .custom { _ in 3.5e38 }), ("4e38 at t = 1/2", .custom { t in t == 0.5 ? 4e38 : 1 }),
            ("1e-50", .custom { _ in 1e-50 }), ("1e-46", .custom { _ in 1e-46 }),
        ]
        for (name, window) in unusable {
            for form in [window, window.symmetric] {
                let count = form.isSymmetric ? 65 : 64
                for double in [false, true] {
                    let reason = refusal(form, count: count, double: double)
                    #expect(reason?.contains("in single precision") == true,
                            "\(name), \(form), \(double ? "doubleSamples" : "samples")(count: \(count)): \(reason ?? "the samples were returned")")
                }
            }
        }
    }

    /// B-7: a vDSP window of one sample gets one verdict from both entries. vDSP's Blackman of
    /// one sample is 0 in single precision and 2⁻⁵⁴ in double: refused by both, since a window is
    /// usable only when it is in both precisions (WIN-3). So are its half, and the symmetric
    /// Blackman of two, which is that sample closed with itself; Hann of one sample is 0 in both.
    /// Hamming of one sample is 0.08, bit for bit vDSP's in each precision.
    @Test func theVDSPWindowsOfOneSampleHaveOneVerdict() throws {
        func refusedByBoth(_ window: Window, count: Int) -> Bool {
            (try? window.samples(count: count)) == nil && (try? window.doubleSamples(count: count)) == nil
        }
        #expect(refusedByBoth(.blackman, count: 1), "Blackman of one sample")
        #expect(refusedByBoth(.blackman.half, count: 1), "the half of Blackman of one sample")
        #expect(refusedByBoth(.blackman.symmetric, count: 2), "the symmetric Blackman of two samples")
        #expect(refusedByBoth(.hann, count: 1) && refusedByBoth(.hann(.normalized), count: 1), "Hann of one sample")
        var single: Float = 0, double = 0.0
        vDSP_hamm_window(&single, 1, 0)
        vDSP_hamm_windowD(&double, 1, 0)
        let hamming = try Window.hamming.samples(count: 1), hammingD = try Window.hamming.doubleSamples(count: 1)
        #expect(hamming.map { $0.bitPattern } == [single.bitPattern] && single == 0.08000001, "\(hamming), vDSP \(single)")
        #expect(hammingD.map { $0.bitPattern } == [double.bitPattern] && double == 0.08000000000000002, "\(hammingD), vDSP \(double)")
    }

    /// B-8: a window of one sample is the window's value at t = 0, in the periodic form and in
    /// every form of the package's own shapes; the symmetric form of a vDSP window is [1]. SciPy
    /// returns [1] for every window of one sample: the values are kept (CR-039 item 5). It pins
    /// a property.
    @Test func aWindowOfOneSampleIsItsValueAtZero() throws {
        let kaiser = try Window.kaiser(beta: 5).doubleSamples(count: 1)
        expectClose(kaiser, [0.03671], .absolute(1e-4), "1 / I₀(5)")
        expectClose(try Window.gaussian(sigma: 0.1).doubleSamples(count: 1), [exp(-12.5)], .relative(1e-12), "exp(−1 / (8σ²)) = 3.7267·10⁻⁶")
        expectClose(try Window.blackmanHarris.doubleSamples(count: 1), [6.0e-5], .relative(1e-9))
        expectClose(try Window.flatTop.doubleSamples(count: 1), [-4.21051e-4], .relative(1e-6))
        #expect(try Window.rectangular.samples(count: 1) == [1])
        #expect(try Window.kaiser(beta: 5).symmetric.doubleSamples(count: 1) == kaiser, "every form of the package's shapes")
        #expect(try Window.hann.symmetric.samples(count: 1) == [1])
        #expect(try Window.hann.symmetric.doubleSamples(count: 1) == [1])
    }
}
