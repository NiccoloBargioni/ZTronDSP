import Accelerate
import Foundation
import Testing
import ZTronDSPCore
import ZTronDSPTesting

/// Lengths around every boundary the implementations have: empty, one, the 8-lane block, the
/// crossovers.
private let lengths = [0, 1, 7, 8, 9, 15, 16, 17, 63, 64, 65, 511, 512, 513, 1_025]

private func withBuffers<T>(_ a: [Float], _ b: [Float], _ body: (UnsafePointer<Float>, UnsafePointer<Float>, UnsafeMutablePointer<Float>) -> T) -> (T, [Float]) {
    var out = [Float](repeating: -777, count: max(a.count, 1))
    let result = a.withUnsafeBufferPointer { pa in
        b.withUnsafeBufferPointer { pb in
            out.withUnsafeMutableBufferPointer { po in
                // An empty array may have no base address: lend a valid one, it is never read.
                body(pa.baseAddress ?? UnsafePointer(po.baseAddress!), pb.baseAddress ?? UnsafePointer(po.baseAddress!), po.baseAddress!)
            }
        }
    }
    return (result, Array(out.prefix(a.count)))
}

@Suite("Vector, element-wise (WP-113)")
struct VectorElementwiseTests {
    private func signals(_ count: Int) -> ([Float], [Float]) {
        (TestSignal.whiteNoise(count: count, seed: 113, amplitude: 4), TestSignal.whiteNoise(count: count, seed: 1_130, amplitude: 4))
    }

    @Test(arguments: lengths)
    func implementationsAgreeBitForBit(count: Int) {
        let (a, b) = signals(count)
        let scalar: [(String, [Float])] = [
            ("scale", a.map { $0 * 0.37 }),
            ("add", zip(a, b).map { $0 + $1 }),
            ("subtract", zip(a, b).map { $0 - $1 }),
            ("multiply", zip(a, b).map { $0 * $1 }),
            ("clip", a.map { min(max($0, -1.5), 2.25) }),
        ]
        typealias Operation = (UnsafePointer<Float>, UnsafePointer<Float>, UnsafeMutablePointer<Float>) -> Void
        let native: [Operation] = [
            { Vector.Native.scale($0, by: 0.37, into: $2, count: count) },
            { Vector.Native.add($0, $1, into: $2, count: count) },
            { Vector.Native.subtract($0, $1, into: $2, count: count) },
            { Vector.Native.multiply($0, $1, into: $2, count: count) },
            { Vector.Native.clip($0, low: -1.5, high: 2.25, into: $2, count: count) },
        ]
        let accelerated: [Operation] = [
            { Vector.Accelerated.scale($0, by: 0.37, into: $2, count: count) },
            { Vector.Accelerated.add($0, $1, into: $2, count: count) },
            { Vector.Accelerated.subtract($0, $1, into: $2, count: count) },
            { Vector.Accelerated.multiply($0, $1, into: $2, count: count) },
            { Vector.Accelerated.clip($0, low: -1.5, high: 2.25, into: $2, count: count) },
        ]
        let automatic: [Operation] = [
            { Vector.scale($0, by: 0.37, into: $2, count: count) },
            { Vector.add($0, $1, into: $2, count: count) },
            { Vector.subtract($0, $1, into: $2, count: count) },
            { Vector.multiply($0, $1, into: $2, count: count) },
            { Vector.clip($0, low: -1.5, high: 2.25, into: $2, count: count) },
        ]
        for (index, (name, expected)) in scalar.enumerated() {
            #expect(withBuffers(a, b, native[index]).1 == expected, "native \(name), \(count)")
            #expect(withBuffers(a, b, accelerated[index]).1 == expected, "accelerate \(name), \(count)")
            #expect(withBuffers(a, b, automatic[index]).1 == expected, "automatic \(name), \(count)")
        }
    }

    @Test func aNaNStaysANaNInEveryImplementationOfClip() {
        let source: [Float] = [.nan, 5, -5, 0.5] + [Float](repeating: 1, count: 600)
        let native = withBuffers(source, source) { a, _, out in Vector.Native.clip(a, low: 0, high: 1, into: out, count: source.count) }.1
        let accelerated = withBuffers(source, source) { a, _, out in Vector.Accelerated.clip(a, low: 0, high: 1, into: out, count: source.count) }.1
        #expect(native[0].isNaN && accelerated[0].isNaN)
        #expect(Array(native[1...]) == Array(accelerated[1...]))
        #expect(Array(native[1 ... 3]) == [1, 0, 0.5])
    }

    /// The thirteen values a comparison can tell apart: signs, zeros, subnormals, infinities and
    /// NaN (CR-037).
    private static let specialValues: [Float] = [-.infinity, -2, -1, -0.5, -0.0, 0, 0.5, 1, 2, .infinity, .nan,
                                                 .leastNonzeroMagnitude, -.leastNonzeroMagnitude]

    /// The rule of SEL-6 as CR-037 states it: where either result is NaN, both are, of any sign
    /// and payload; otherwise the bits are the same.
    private static func agree(_ x: Float, _ y: Float) -> Bool {
        x.isNaN || y.isNaN ? x.isNaN && y.isNaN : x.bitPattern == y.bitPattern
    }

    /// `source` clipped by each implementation: native, vDSP, automatic.
    private func clipped(_ source: [Float], low: Float, high: Float) -> [(String, [Float])] {
        let count = source.count
        return [
            ("native", withBuffers(source, source) { a, _, out in Vector.Native.clip(a, low: low, high: high, into: out, count: count) }.1),
            ("vDSP", withBuffers(source, source) { a, _, out in Vector.Accelerated.clip(a, low: low, high: high, into: out, count: count) }.1),
            ("automatic", withBuffers(source, source) { a, _, out in Vector.clip(a, low: low, high: high, into: out, count: count) }.1),
        ]
    }

    @Test func clipAgreesBitForBitInEveryClassOfInput() {
        let values = Self.specialValues
        var disagreements = 0
        var first: [String] = []
        // 1 000 lies above the crossover of 512, so the automatic form takes vDSP there.
        for count in [0, 1, 7, 8, 9, 1_000] {
            let source = (0 ..< count).map { values[$0 % values.count] }
            for low in values {
                for high in values {
                    let results = clipped(source, low: low, high: high)
                    let native = results[0].1, accelerated = results[1].1, automatic = results[2].1
                    var index = 0
                    while index < count {
                        if !Self.agree(native[index], accelerated[index]) || !Self.agree(automatic[index], accelerated[index]) {
                            disagreements += 1
                            if first.count < 8 {
                                first.append("clip(\(source[index]), low: \(low), high: \(high)), length \(count): native \(native[index]), vDSP \(accelerated[index]), automatic \(automatic[index])")
                            }
                        }
                        index += 1
                    }
                }
            }
        }
        #expect(disagreements == 0, "the first of them: \(first)")

        for (name, result) in clipped([-0.0], low: 0, high: 1) {
            let bits = result.map { $0.bitPattern }
            #expect(bits == [0x0000_0000], "\(name): −0 raised to a low bound of +0 is +0")
        }
        for (name, result) in clipped([0.0], low: -1, high: -0.0) {
            let bits = result.map { $0.bitPattern }
            #expect(bits == [0x8000_0000], "\(name): +0 lowered to a high bound of −0 is −0")
        }
        for (name, result) in clipped(values, low: 1, high: -1) {
            let wrong = zip(values, result).filter { pair in pair.0.isNaN ? !pair.1.isNaN : pair.1 != -1 }
            #expect(wrong.isEmpty, "\(name): crossed bounds give the high bound, −1, for every value but NaN")
        }
        let nanBounds: [(Float, Float)] = [(.nan, 1), (-1, .nan), (.nan, .nan)]
        for (low, high) in nanBounds {
            for (name, result) in clipped(values, low: low, high: high) {
                let numbers = result.filter { value in !value.isNaN }
                #expect(numbers.isEmpty, "\(name): low \(low) and high \(high) give NaN for every element")
            }
        }
    }

    @Test func theArithmeticPrimitivesAgreeBitForBitOnSpecialValues() {
        let values = Self.specialValues
        // Every value against every value: a holds each value 13 times, b the 13 values in turn.
        let a = values.flatMap { value in [Float](repeating: value, count: values.count) }
        let b = (0 ..< a.count).map { values[$0 % values.count] }
        let count = a.count
        var disagreements: [String] = []
        func compare(_ name: String, _ x: [Float], _ y: [Float], native: [Float], accelerated: [Float]) {
            var index = 0
            while index < count {
                if !Self.agree(native[index], accelerated[index]) {
                    disagreements.append("\(name)(\(x[index]), \(y[index])): native \(native[index]), vDSP \(accelerated[index])")
                }
                index += 1
            }
        }
        for factor in values {
            compare("scale", b, [Float](repeating: factor, count: count),
                    native: withBuffers(b, b) { source, _, out in Vector.Native.scale(source, by: factor, into: out, count: count) }.1,
                    accelerated: withBuffers(b, b) { source, _, out in Vector.Accelerated.scale(source, by: factor, into: out, count: count) }.1)
        }
        compare("add", a, b, native: withBuffers(a, b) { Vector.Native.add($0, $1, into: $2, count: count) }.1,
                accelerated: withBuffers(a, b) { Vector.Accelerated.add($0, $1, into: $2, count: count) }.1)
        compare("subtract", a, b, native: withBuffers(a, b) { Vector.Native.subtract($0, $1, into: $2, count: count) }.1,
                accelerated: withBuffers(a, b) { Vector.Accelerated.subtract($0, $1, into: $2, count: count) }.1)
        compare("multiply", a, b, native: withBuffers(a, b) { Vector.Native.multiply($0, $1, into: $2, count: count) }.1,
                accelerated: withBuffers(a, b) { Vector.Accelerated.multiply($0, $1, into: $2, count: count) }.1)
        #expect(disagreements.isEmpty, "\(disagreements.count) disagree; the first: \(disagreements.prefix(8))")
    }

    @Test func operationsWorkInPlace() {
        let (a, b) = signals(700)
        for count in [40, 700] {
            var inPlace = Array(a.prefix(count))
            inPlace.withUnsafeMutableBufferPointer { buffer in
                Vector.scale(UnsafePointer(buffer.baseAddress!), by: 2, into: buffer.baseAddress!, count: count)
            }
            #expect(inPlace == a.prefix(count).map { $0 * 2 })
            var sum = Array(a.prefix(count))
            sum.withUnsafeMutableBufferPointer { buffer in
                b.withUnsafeBufferPointer { other in
                    Vector.add(UnsafePointer(buffer.baseAddress!), other.baseAddress!, into: buffer.baseAddress!, count: count)
                }
            }
            #expect(sum == zip(a.prefix(count), b.prefix(count)).map { $0 + $1 })
        }
    }

    @Test func aCountOfZeroOrLessDoesNothing() {
        var out: [Float] = [9, 9]
        let source: [Float] = [1, 2]
        out.withUnsafeMutableBufferPointer { buffer in
            source.withUnsafeBufferPointer { input in
                for count in [0, -4] {
                    Vector.Native.scale(input.baseAddress!, by: 3, into: buffer.baseAddress!, count: count)
                    Vector.Accelerated.scale(input.baseAddress!, by: 3, into: buffer.baseAddress!, count: count)
                    Vector.Accelerated.add(input.baseAddress!, input.baseAddress!, into: buffer.baseAddress!, count: count)
                    Vector.Accelerated.subtract(input.baseAddress!, input.baseAddress!, into: buffer.baseAddress!, count: count)
                    Vector.Accelerated.multiply(input.baseAddress!, input.baseAddress!, into: buffer.baseAddress!, count: count)
                    Vector.Accelerated.clip(input.baseAddress!, low: 0, high: 1, into: buffer.baseAddress!, count: count)
                }
            }
        }
        #expect(out == [9, 9])
    }

    @Test func everyImplementationIsAllocationFree() throws {
        let a = try AlignedBuffer<Float>(copying: TestSignal.whiteNoise(count: 2_048, seed: 1))
        let b = try AlignedBuffer<Float>(copying: TestSignal.whiteNoise(count: 2_048, seed: 2))
        let out = try AlignedBuffer<Float>(count: 2_048)
        let pa = UnsafePointer(a.baseAddress), pb = UnsafePointer(b.baseAddress), po = out.baseAddress
        expectNoAllocations {
            var round = 0
            while round < 1_000 {
                let count = round % 2 == 0 ? 64 : 2_048
                Vector.scale(pa, by: 0.5, into: po, count: count)
                Vector.add(pa, pb, into: po, count: count)
                Vector.subtract(pa, pb, into: po, count: count)
                Vector.multiply(pa, pb, into: po, count: count)
                Vector.clip(pa, low: -0.5, high: 0.5, into: po, count: count)
                Vector.Native.scale(pa, by: 0.5, into: po, count: count)
                Vector.Accelerated.scale(pa, by: 0.5, into: po, count: count)
                round += 1
            }
        }
    }
}

@Suite("Vector, reductions (WP-114)")
struct VectorReductionTests {
    @Test(arguments: lengths)
    func implementationsAgreeWithinTenToTheMinusSix(count: Int) {
        let a = TestSignal.whiteNoise(count: count, seed: 114, amplitude: 2).map { $0 + 0.75 }
        let b = TestSignal.whiteNoise(count: count, seed: 1_140, amplitude: 2).map { $0 + 0.5 }
        // References in double precision, at lengths up to 1 025 (the lengths of WP-114's row;
        // CR-028 bounds the longer ones).
        let sum = a.reduce(0.0) { $0 + Double($1) }
        let dot = zip(a, b).reduce(0.0) { $0 + Double($1.0) * Double($1.1) }
        let meanSquare = count == 0 ? 0 : a.reduce(0.0) { $0 + Double($1) * Double($1) } / Double(count)
        let minimum = Double(a.min() ?? 0), maximum = Double(a.max() ?? 0)
        let magnitude = a.reduce(0.0) { $0 + abs(Double($1)) } + 1e-30
        let dotMagnitude = zip(a, b).reduce(0.0) { $0 + abs(Double($1.0) * Double($1.1)) } + 1e-30

        func check(_ name: String, _ value: Float, _ reference: Double, scale: Double) {
            #expect(abs(Double(value) - reference) <= 1e-6 * scale, "\(name) of \(count): \(value) against \(reference)")
        }
        _ = withBuffers(a, b) { pa, pb, _ in
            check("native sum", Vector.Native.sum(pa, count: count), sum, scale: magnitude)
            check("SIMD sum", Vector.Native.sumSIMD(pa, count: count), sum, scale: magnitude)
            check("vDSP sum", Vector.Accelerated.sum(pa, count: count), sum, scale: magnitude)
            check("automatic sum", Vector.sum(pa, count: count), sum, scale: magnitude)

            check("native dot", Vector.Native.dot(pa, pb, count: count), dot, scale: dotMagnitude)
            check("SIMD dot", Vector.Native.dotSIMD(pa, pb, count: count), dot, scale: dotMagnitude)
            check("vDSP dot", Vector.Accelerated.dot(pa, pb, count: count), dot, scale: dotMagnitude)
            check("automatic dot", Vector.dot(pa, pb, count: count), dot, scale: dotMagnitude)

            check("native mean square", Vector.Native.meanSquare(pa, count: count), meanSquare, scale: max(meanSquare, 1e-30))
            check("SIMD mean square", Vector.Native.meanSquareSIMD(pa, count: count), meanSquare, scale: max(meanSquare, 1e-30))
            check("vDSP mean square", Vector.Accelerated.meanSquare(pa, count: count), meanSquare, scale: max(meanSquare, 1e-30))
            check("automatic mean square", Vector.meanSquare(pa, count: count), meanSquare, scale: max(meanSquare, 1e-30))

            // Extremes are selections, not sums: they are exact.
            for (name, value) in [("native", Vector.Native.minimum(pa, count: count)), ("SIMD", Vector.Native.minimumSIMD(pa, count: count)),
                                  ("vDSP", Vector.Accelerated.minimum(pa, count: count)), ("automatic", Vector.minimum(pa, count: count))] {
                #expect(Double(value) == minimum, "\(name) minimum of \(count)")
            }
            for (name, value) in [("native", Vector.Native.maximum(pa, count: count)), ("SIMD", Vector.Native.maximumSIMD(pa, count: count)),
                                  ("vDSP", Vector.Accelerated.maximum(pa, count: count)), ("automatic", Vector.maximum(pa, count: count))] {
                #expect(Double(value) == maximum, "\(name) maximum of \(count)")
            }
        }
    }

    /// Two implementations of a reduction agree within max(10⁻⁶, n·2⁻²³) of the sum of the
    /// magnitudes of its terms, at the lengths of CR-028's evidence (SEL-6 as CR-028 words it).
    @Test(arguments: [4_096, 16_384, 65_536])
    func implementationsAgreeWithinTheBoundOfCR028(count: Int) {
        let constant = ([Float](repeating: 0.1, count: count), [Float](repeating: 0.2, count: count))
        let sine = ((0 ..< count).map { Float(0.5 + 0.25 * sin(2 * Double.pi * 440 * Double($0) / 48_000)) },
                    (0 ..< count).map { Float(0.5 + 0.25 * cos(2 * Double.pi * 440 * Double($0) / 48_000)) })
        let noise = (TestSignal.whiteNoise(count: count, seed: 114, amplitude: 1), TestSignal.whiteNoise(count: count, seed: 115, amplitude: 1))
        let bound = max(1e-6, Double(count) * 0x1p-23)
        let signals: [(String, ([Float], [Float]))] = [("a constant 0.1", constant), ("a sine", sine), ("noise", noise)]
        for (signal, (a, b)) in signals {
            // M, the sum of the magnitudes of the terms, in double precision: a[i] for the sum,
            // a[i]·b[i] for the dot product, a[i]²/n for the mean square.
            let sumTerms = a.reduce(0.0) { $0 + abs(Double($1)) }
            let dotTerms = zip(a, b).reduce(0.0) { $0 + abs(Double($1.0) * Double($1.1)) }
            let meanSquareTerms = a.reduce(0.0) { $0 + Double($1) * Double($1) / Double(count) }
            _ = withBuffers(a, b) { pa, pb, _ in
                let reductions: [(String, Double, [(String, Float)])] = [
                    ("sum", sumTerms, [("native", Vector.Native.sum(pa, count: count)), ("8-lane", Vector.Native.sumSIMD(pa, count: count)),
                                       ("vDSP", Vector.Accelerated.sum(pa, count: count)), ("automatic", Vector.sum(pa, count: count))]),
                    ("dot product", dotTerms, [("native", Vector.Native.dot(pa, pb, count: count)), ("8-lane", Vector.Native.dotSIMD(pa, pb, count: count)),
                                               ("vDSP", Vector.Accelerated.dot(pa, pb, count: count)), ("automatic", Vector.dot(pa, pb, count: count))]),
                    ("mean square", meanSquareTerms, [("native", Vector.Native.meanSquare(pa, count: count)), ("8-lane", Vector.Native.meanSquareSIMD(pa, count: count)),
                                                      ("vDSP", Vector.Accelerated.meanSquare(pa, count: count)), ("automatic", Vector.meanSquare(pa, count: count))]),
                ]
                for (reduction, terms, forms) in reductions {
                    let limit = bound * terms
                    var first = 0
                    while first < forms.count {
                        var second = first + 1
                        while second < forms.count {
                            let difference = abs(Double(forms[first].1) - Double(forms[second].1))
                            #expect(difference <= limit, "\(reduction), \(forms[first].0) against \(forms[second].0), \(signal), n = \(count): they differ by \(difference), the bound is \(limit)")
                            second += 1
                        }
                        first += 1
                    }
                }
            }
        }
    }

    /// An extreme planted at each of the eight lanes, in the middle and at the end is found by
    /// every form of the minimum and of the maximum (B-24).
    @Test func everyLaneOfTheExtremesIsCompared() {
        for count in [8, 9, 15, 16, 17, 64, 65, 513, 1_025] {
            let base = TestSignal.whiteNoise(count: count, seed: 24, amplitude: 1)
            let positions = Set([0, 1, 2, 3, 4, 5, 6, 7, count / 2, count - 2, count - 1].filter { $0 >= 0 && $0 < count }).sorted()
            for position in positions {
                for planted: Float in [-100, 100] {
                    var source = base
                    source[position] = planted
                    _ = withBuffers(source, source) { pa, _, _ in
                        let forms: [(String, Float)] = planted < 0
                            ? [("native minimum", Vector.Native.minimum(pa, count: count)), ("8-lane minimum", Vector.Native.minimumSIMD(pa, count: count)),
                               ("vDSP minimum", Vector.Accelerated.minimum(pa, count: count)), ("automatic minimum", Vector.minimum(pa, count: count))]
                            : [("native maximum", Vector.Native.maximum(pa, count: count)), ("8-lane maximum", Vector.Native.maximumSIMD(pa, count: count)),
                               ("vDSP maximum", Vector.Accelerated.maximum(pa, count: count)), ("automatic maximum", Vector.maximum(pa, count: count))]
                        for (name, value) in forms {
                            #expect(value == planted, "\(name) of \(count) elements, \(planted) at \(position)")
                        }
                    }
                }
            }
        }
    }

    /// Of zeros of both signs, either may come back: the contract states only that the extreme is
    /// a zero, and every form keeps it (A-32).
    @Test func ofZerosOfBothSignsEitherMayComeBack() {
        let zeros: [Float] = (0 ..< 1_000).map { $0 % 2 == 0 ? 0 : -0.0 }
        let count = zeros.count
        _ = withBuffers(zeros, zeros) { pa, _, _ in
            let extremes: [(String, Float)] = [
                ("native minimum", Vector.Native.minimum(pa, count: count)), ("8-lane minimum", Vector.Native.minimumSIMD(pa, count: count)),
                ("vDSP minimum", Vector.Accelerated.minimum(pa, count: count)), ("automatic minimum", Vector.minimum(pa, count: count)),
                ("native maximum", Vector.Native.maximum(pa, count: count)), ("8-lane maximum", Vector.Native.maximumSIMD(pa, count: count)),
                ("vDSP maximum", Vector.Accelerated.maximum(pa, count: count)), ("automatic maximum", Vector.maximum(pa, count: count)),
            ]
            for (name, value) in extremes {
                #expect(value == 0, "\(name) of zeros of both signs")
            }
        }
    }

    @Test func emptyVectorsReduceToZeroNotNaN() {
        let value: [Float] = [3]
        value.withUnsafeBufferPointer { buffer in
            let pointer = buffer.baseAddress!
            for count in [0, -1] {
                #expect(Vector.sum(pointer, count: count) == 0 && Vector.dot(pointer, pointer, count: count) == 0)
                #expect(Vector.meanSquare(pointer, count: count) == 0)
                #expect(Vector.minimum(pointer, count: count) == 0 && Vector.maximum(pointer, count: count) == 0)
                #expect(Vector.Accelerated.meanSquare(pointer, count: count) == 0 && Vector.Native.meanSquareSIMD(pointer, count: count) == 0)
                #expect(Vector.Accelerated.minimum(pointer, count: count) == 0 && Vector.Accelerated.maximum(pointer, count: count) == 0)
                #expect(Vector.Accelerated.sum(pointer, count: count) == 0 && Vector.Accelerated.dot(pointer, pointer, count: count) == 0)
                #expect(Vector.Native.minimumSIMD(pointer, count: count) == 0 && Vector.Native.maximumSIMD(pointer, count: count) == 0)
            }
            #expect(Vector.sum(pointer, count: 1) == 3 && Vector.meanSquare(pointer, count: 1) == 9)
        }
    }

    @Test func everyReductionIsAllocationFree() throws {
        let a = try AlignedBuffer<Float>(copying: TestSignal.whiteNoise(count: 2_048, seed: 3))
        let pa = UnsafePointer(a.baseAddress)
        expectNoAllocations {
            var round = 0
            var total: Float = 0
            while round < 1_000 {
                // No array literal here: it would allocate, and the audit covers this loop too.
                let count = round % 3 == 0 ? 9 : (round % 3 == 1 ? 40 : 2_048)
                total += Vector.sum(pa, count: count) + Vector.dot(pa, pa, count: count) + Vector.meanSquare(pa, count: count)
                total += Vector.minimum(pa, count: count) + Vector.maximum(pa, count: count)
                round += 1
            }
            Benchmark.blackHole(total)
        }
    }
}

@Suite("Implementation and CrossoverTable (WP-115)")
struct CrossoverTableTests {
    @Test func theShippedTableHoldsTheInitialValuesOfTheSpecification() {
        let table = CrossoverTable.shipped
        #expect(table.elementwise == 512 && table.reductionSIMD == 16 && table.reductionAccelerate == 64)
        #expect(table.laneExchange == 1_024 && table.gainKernel == 512 && table.biquadKernel == 4 && table.firPartitioned == 256)
        #expect(table.polynomialClosedForm == 2)
        #expect(table.elementwise == Vector.Crossover.elementwise && table.reductionSIMD == Vector.Crossover.reductionSIMD)
        #expect(table.reductionAccelerate == Vector.Crossover.reductionAccelerate, "one source for the inlined constants and the table")
    }

    @Test func automaticFollowsTheTable() {
        let table = CrossoverTable.shipped
        #expect(table.implementation(for: .elementwise, size: 511) == .native)
        #expect(table.implementation(for: .elementwise, size: 512) == .accelerate)
        #expect(table.implementation(for: .reduction, size: 63) == .native)
        #expect(table.implementation(for: .reduction, size: 64) == .accelerate)
        #expect(!table.reductionUsesSIMD(count: 15) && table.reductionUsesSIMD(count: 16))
        #expect(table.implementation(for: .laneExchange, size: 1_023) == .native && table.implementation(for: .laneExchange, size: 1_024) == .accelerate)
        #expect(table.implementation(for: .gainKernel, size: 256) == .native && table.implementation(for: .gainKernel, size: 512) == .accelerate)
        #expect(table.implementation(for: .biquadKernel, size: 3) == .native && table.implementation(for: .biquadKernel, size: 4) == .accelerate)
        #expect(table.implementation(for: .fir, size: 255) == .native && table.implementation(for: .fir, size: 256) == .accelerate)
        #expect(table.implementation(for: .polynomialRoots, size: 2) == .native && table.implementation(for: .polynomialRoots, size: 3) == .accelerate)
        #expect(table.implementation(for: .melProjection, size: 128 * 1_025) == .native)
        #expect(table.implementation(for: .median, size: 31 * 1_025 * 100) == .native)

        let measured = CrossoverTable(elementwise: 100, reductionSIMD: 4, reductionAccelerate: 20, melDense: 1_000, medianGPU: 5_000)
        #expect(measured.implementation(for: .elementwise, size: 100) == .accelerate, "a measured table is followed")
        #expect(measured.implementation(for: .reduction, size: 19) == .native && measured.reductionUsesSIMD(count: 4))
        #expect(measured.implementation(for: .melProjection, size: 1_000) == .accelerate)
        #expect(measured.implementation(for: .median, size: 5_000) == .metal)
        #expect(measured.gainKernel == 512, "values that were not passed keep their shipped figures")
    }

    @Test func aForcedChoiceIsHonouredWhereThePrimitiveHasIt() {
        let table = CrossoverTable.shipped
        for primitive in Primitive.allCases {
            #expect(table.implementation(for: primitive, size: 1 << 30, requested: .native) == .native, "\(primitive)")
            #expect(table.implementation(for: primitive, size: 1, requested: .automatic) != .automatic, "the answer is never .automatic")
        }
        #expect(table.implementation(for: .elementwise, size: 4, requested: .accelerate) == .accelerate)
        #expect(table.implementation(for: .gainKernel, size: 4, requested: .accelerate) == .accelerate)
        // Only the median has a GPU implementation: elsewhere a forced .metal stays automatic (SEL-2).
        #expect(table.implementation(for: .elementwise, size: 4, requested: .metal) == .native)
        #expect(table.implementation(for: .elementwise, size: 4_096, requested: .metal) == .accelerate)
        #expect(table.implementation(for: .median, size: 4, requested: .metal) == .metal)
        // The median has no Accelerate implementation: a forced .accelerate leaves it automatic (SEL-2).
        #expect(table.implementation(for: .median, size: 1 << 30, requested: .accelerate) == .metal)
        #expect(table.implementation(for: .median, size: 4, requested: .accelerate) == .native)
    }

    @Test func everyForcedChoiceFollowsSection74() {
        // The implementations of §7.4, by hand: the median runs on CPU lanes or on the GPU, every
        // other primitive natively or on Accelerate. A forced choice the primitive lacks stays
        // automatic (SEL-2).
        func implementations(of primitive: Primitive) -> Set<Implementation> {
            primitive == .median ? [.native, .metal] : [.native, .accelerate]
        }
        let table = CrossoverTable.shipped
        for primitive in Primitive.allCases {
            for size in [1, 4, 512, 1 << 20, 1 << 26, 1 << 30] {
                let automatic = table.implementation(for: primitive, size: size, requested: .automatic)
                for requested in Implementation.allCases {
                    let expected = requested == .automatic || !implementations(of: primitive).contains(requested) ? automatic : requested
                    #expect(table.implementation(for: primitive, size: size, requested: requested) == expected, "\(primitive) at \(size), requested \(requested)")
                }
            }
        }
    }

    @Test func aTableMissingAFigureDecodesWithItsShippedValue() throws {
        let decoder = JSONDecoder()
        #expect(try decoder.decode(CrossoverTable.self, from: Data("{}".utf8)) == .shipped)
        #expect(try decoder.decode(CrossoverTable.self, from: Data(#"{"elementwise": 7}"#.utf8)) == CrossoverTable(elementwise: 7))
        let table = CrossoverTable(elementwise: 300, reductionSIMD: 8, convolutionFFTFactor: 2.5, medianGPU: 1 << 20)
        #expect(try decoder.decode(CrossoverTable.self, from: JSONEncoder().encode(table)) == table)
        #expect(throws: DecodingError.self) { try decoder.decode(CrossoverTable.self, from: Data(#"{"elementwise": "many"}"#.utf8)) }
    }

    @Test func aNegativeFigureCountsAsZero() throws {
        #expect(CrossoverTable(elementwise: -5).elementwise == 0)
        #expect(CrossoverTable(elementwise: -5) == CrossoverTable(elementwise: 0))
        #expect(CrossoverTable(convolutionFFTFactor: -2).convolutionFFTFactor == 0)
        #expect(try JSONDecoder().decode(CrossoverTable.self, from: Data(#"{"medianGPU": -1}"#.utf8)).medianGPU == 0)
    }

    @Test func theConvolutionCostModelPrefersTheFFTForLongInputs() {
        let table = CrossoverTable.shipped
        #expect(!table.convolutionUsesFFT(16, 5))
        #expect(!table.convolutionUsesFFT(48_000, 3), "a short kernel is cheaper directly, whatever the signal")
        #expect(table.convolutionUsesFFT(1_024, 255))
        #expect(table.convolutionUsesFFT(48_000, 4_096))
        #expect(!table.convolutionUsesFFT(0, 10) && !table.convolutionUsesFFT(10, 0))
    }

    @Test func aTableIsCodableAndEquatable() throws {
        let table = CrossoverTable(elementwise: 300, convolutionFFTFactor: 2.5)
        let data = try JSONEncoder().encode(table)
        let decoded = try JSONDecoder().decode(CrossoverTable.self, from: data)
        #expect(decoded == table)
        #expect(decoded != .shipped)
        #expect(CrossoverTable() == .shipped)
        #expect(Set([table, decoded, .shipped]).count == 2)
        #expect(try JSONDecoder().decode(Implementation.self, from: Data("\"accelerate\"".utf8)) == .accelerate)
        #expect(Implementation.allCases.count == 4 && BiquadPrecision.allCases.count == 3 && Primitive.allCases.count == 9)
    }

    @Test func boundPrimitivesFollowTheChoiceMadeForTheirLength() throws {
        let small = Vector.Bound(count: 32)
        #expect(small.elementwise == .native && small.reduction == .native && small.reductionUsesSIMD && small.count == 32)
        let tiny = Vector.Bound(count: 8)
        #expect(!tiny.reductionUsesSIMD)
        let large = Vector.Bound(count: 4_096)
        #expect(large.elementwise == .accelerate && large.reduction == .accelerate)
        #expect(Vector.Bound(count: 4_096, implementation: .native).elementwise == .native)
        #expect(Vector.Bound(count: 8, implementation: .accelerate).reduction == .accelerate)
        #expect(Vector.Bound(count: 8, implementation: .metal).elementwise == .native, "no GPU implementation: automatic")
        #expect(Vector.Bound(count: 100, crossovers: CrossoverTable(elementwise: 50)).elementwise == .accelerate)

        // Whatever they are bound to, they compute the same thing.
        let a = try AlignedBuffer<Float>(copying: TestSignal.whiteNoise(count: 4_096, seed: 5).map { $0 + 1.5 })
        let b = try AlignedBuffer<Float>(copying: TestSignal.whiteNoise(count: 4_096, seed: 6))
        let out = try AlignedBuffer<Float>(count: 4_096)
        let reference = try AlignedBuffer<Float>(count: 4_096)
        let pa = UnsafePointer(a.baseAddress), pb = UnsafePointer(b.baseAddress)
        for bound in [tiny, small, large, Vector.Bound(count: 4_096, implementation: .native), Vector.Bound(count: 8, implementation: .accelerate)] {
            let n = bound.count
            bound.scale(pa, 0.25, out.baseAddress, n); Vector.Native.scale(pa, by: 0.25, into: reference.baseAddress, count: n)
            #expect(Array(out.buffer.prefix(n)) == Array(reference.buffer.prefix(n)))
            bound.add(pa, pb, out.baseAddress, n); Vector.Native.add(pa, pb, into: reference.baseAddress, count: n)
            #expect(Array(out.buffer.prefix(n)) == Array(reference.buffer.prefix(n)))
            bound.subtract(pa, pb, out.baseAddress, n); Vector.Native.subtract(pa, pb, into: reference.baseAddress, count: n)
            #expect(Array(out.buffer.prefix(n)) == Array(reference.buffer.prefix(n)))
            bound.multiply(pa, pb, out.baseAddress, n); Vector.Native.multiply(pa, pb, into: reference.baseAddress, count: n)
            #expect(Array(out.buffer.prefix(n)) == Array(reference.buffer.prefix(n)))
            bound.clip(pa, 1, 2, out.baseAddress, n); Vector.Native.clip(pa, low: 1, high: 2, into: reference.baseAddress, count: n)
            #expect(Array(out.buffer.prefix(n)) == Array(reference.buffer.prefix(n)))
            expectClose(bound.sum(pa, n), Vector.Native.sum(pa, count: n), .relative(1e-5))
            expectClose(bound.dot(pa, pb, n), Vector.Native.dot(pa, pb, count: n), .absolute(1e-3))
            expectClose(bound.meanSquare(pa, n), Vector.Native.meanSquare(pa, count: n), .relative(1e-5))
            #expect(bound.minimum(pa, n) == Vector.Native.minimum(pa, count: n))
            #expect(bound.maximum(pa, n) == Vector.Native.maximum(pa, count: n))
        }
    }

    @Test func boundPrimitivesAreAllocationFreeOnTheHotPath() throws {
        let a = try AlignedBuffer<Float>(copying: TestSignal.whiteNoise(count: 512, seed: 5))
        let out = try AlignedBuffer<Float>(count: 512)
        let pa = UnsafePointer(a.baseAddress), po = out.baseAddress
        let bounds = [Vector.Bound(count: 8), Vector.Bound(count: 32), Vector.Bound(count: 512)]
        // The first call of each function value may instantiate metadata: warm up, then audit the steady state.
        for bound in bounds { bound.scale(pa, 0.5, po, bound.count); _ = bound.sum(pa, bound.count) }
        expectNoAllocations {
            var round = 0
            var total: Float = 0
            while round < 1_000 {
                let bound = bounds[round % 3]
                bound.scale(pa, 0.5, po, bound.count)
                bound.add(pa, pa, po, bound.count)
                bound.clip(pa, -0.1, 0.1, po, bound.count)
                total += bound.sum(pa, bound.count) + bound.dot(pa, pa, bound.count) + bound.maximum(pa, bound.count)
                round += 1
            }
            Benchmark.blackHole(total)
        }
    }
}

@Suite("Padding and transform lengths (WP-116)")
struct PaddingTests {
    /// The DCT's lengths, written out independently of the rule under test (E-09): f·2ⁿ with f of
    /// 1, 3, 5 or 15 and n ≥ 4, as `vDSP.h` lists the DCT's lengths.
    private var cosineLengths: Set<Int> {
        var result = Set<Int>()
        for factor in [1, 3, 5, 15] {
            var power = 16
            while factor * power <= 4_096 {
                result.insert(factor * power)
                power *= 2
            }
        }
        return result
    }

    /// The transform's lengths: every power of two from 2 as well (§6.4.1).
    private var transformLengths: Set<Int> { cosineLengths.union([2, 4, 8]) }

    @Test func theRuleMatchesTheDocumentedLengthsUpTo4096() {
        let expected = transformLengths
        for length in -4 ... 4_096 {
            #expect(DSP.isFastLength(length) == expected.contains(length), "\(length)")
        }
        #expect(expected.count == 30 && cosineLengths.count == 27, "12 powers of two, 7 of 3·2ⁿ, 6 of 5·2ⁿ, 5 of 15·2ⁿ; the DCT's are the same less 2, 4 and 8")
        for length in [2, 4, 8, 16, 48, 80, 240, 1_024, 4_096, 64, 128] { #expect(DSP.isFastLength(length), "\(length)") }
        for length in [0, 1, 3, 6, 10, 12, 18, 20, 24, 26, 30, 40, 1_000, 3_072 + 1] { #expect(!DSP.isFastLength(length), "\(length)") }
        #expect(DSP.isFastLength(3_072), "complex 3 072 of E-07 is 3 · 2¹⁰")
        #expect(DSP.isFastLength(65_536) && DSP.isFastLength(15 << 20) && !DSP.isFastLength(7 << 10))
        #expect(DSP.isFastLength(1 << 62) && DSP.isFastLength(15 << 59) && !DSP.isFastLength(.max) && !DSP.isFastLength(.min))
    }

    @Test func theRuleIsArithmeticAndCreatesNothing() {
        // A transform setup allocates; the rule must not (E-09: a setup is never created to find
        // out), and neither must the next and the previous fast length (B-25).
        expectNoAllocations {
            var length = 1
            var admitted = 0
            while length <= 4_096 {
                if DSP.isFastLength(length) { admitted += 1 }
                admitted &+= DSP.nextFastLength(length) &+ (DSP.previousFastLength(length) ?? 0)
                length += 1
            }
            Benchmark.blackHole(admitted)
        }
    }

    /// The other direction: every length the rule admits is one vDSP really accepts, the real DFT
    /// for the transform's lengths and the DCT for its own. Setups are created for admitted
    /// lengths only, which is what the rule exists to guarantee.
    @Test func everyAdmittedLengthHasATransformSetup() {
        for length in transformLengths.sorted() {
            let real = vDSP_DFT_zrop_CreateSetup(nil, vDSP_Length(length), .FORWARD)
            #expect(real != nil, "real DFT of \(length)")
            if let real { vDSP_DFT_DestroySetup(real) }
        }
        for length in cosineLengths.sorted() {
            let cosine = vDSP_DCT_CreateSetup(nil, vDSP_Length(length), .II)
            #expect(cosine != nil, "DCT-II of \(length)")
            if let cosine { vDSP_DFT_DestroySetup(cosine) }
        }
    }

    @Test func nextAndPreviousFastLengths() {
        #expect(DSP.nextFastLength(-5) == 2 && DSP.nextFastLength(0) == 2 && DSP.nextFastLength(1) == 2 && DSP.nextFastLength(2) == 2)
        #expect(DSP.nextFastLength(3) == 4 && DSP.nextFastLength(5) == 8 && DSP.nextFastLength(9) == 16 && DSP.nextFastLength(16) == 16)
        #expect(DSP.nextFastLength(17) == 32 && DSP.nextFastLength(33) == 48 && DSP.nextFastLength(49) == 64)
        #expect(DSP.nextFastLength(1_000) == 1_024 && DSP.nextFastLength(1_025) == 1_280 && DSP.nextFastLength(2_047) == 2_048)
        #expect(DSP.nextFastLength(4_097) == 5_120)
        #expect(DSP.previousFastLength(1) == nil && DSP.previousFastLength(-5) == nil)
        #expect(DSP.previousFastLength(2) == 2 && DSP.previousFastLength(3) == 2 && DSP.previousFastLength(15) == 8 && DSP.previousFastLength(16) == 16)
        #expect(DSP.previousFastLength(1_000) == 960 && DSP.previousFastLength(4_095) == 3_840 && DSP.previousFastLength(47) == 32)
        let expected = transformLengths.sorted()
        var length = 1
        while length <= 4_096 {
            let next = DSP.nextFastLength(length)
            #expect(next == expected.first { $0 >= length }, "next of \(length)")
            #expect(DSP.isFastLength(next), "next of \(length) is \(next)")
            #expect(DSP.previousFastLength(length) == expected.last { $0 <= length }, "previous of \(length)")
            length += 1
        }
    }

    @Test func theTopOfTheRangeIsStated() {
        let top = 15 << 59
        #expect(DSP.isFastLength(top))
        #expect(DSP.nextFastLength(top) == top && DSP.nextFastLength(1 << 62) == 1 << 62)
        #expect(DSP.nextFastLength(top + 1) == .max && DSP.nextFastLength(.max) == .max && !DSP.isFastLength(.max))
        #expect(DSP.previousFastLength(.max) == top && DSP.previousFastLength(top - 1) == 3 << 61)
    }

    @Test func paddingMatchesItsDefinitionForBothPlacements() {
        let samples: [Float] = [1, 2, 3, 4, 5]
        #expect(zeroPadded(samples, to: 8) == [1, 2, 3, 4, 5, 0, 0, 0])
        #expect(zeroPadded(samples, to: 8, placement: .centered) == [0, 1, 2, 3, 4, 5, 0, 0], "⌊3 / 2⌋ zeros before, the rest after")
        #expect(zeroPadded(samples, to: 9, placement: .centered) == [0, 0, 1, 2, 3, 4, 5, 0, 0])
        #expect(zeroPadded(samples, to: 5) == samples && zeroPadded(samples, to: 3) == samples && zeroPadded(samples, to: -1) == samples)
        #expect(zeroPadded([Float](), to: 3) == [0, 0, 0])
        #expect(zeroPadded([1.5, 2.5], to: 4) == [1.5, 2.5, 0, 0], "generic over the element")
        #expect(zeroPadded([Complex(1, 2)].map(\.real), to: 2) == [1, 0])

        // The pointer form against the array form, over a grid.
        var generator = SeededGenerator(seed: 116)
        for _ in 0 ..< 100 {
            let count = Int(generator.next() % 40)
            let padded = count + Int(generator.next() % 40)
            let source = TestSignal.whiteNoise(count: count, seed: generator.next())
            for placement in [ZeroPadding.trailing, .centered] {
                var destination = [Float](repeating: .nan, count: max(padded, 1))
                source.withUnsafeBufferPointer { input in
                    destination.withUnsafeMutableBufferPointer { output in
                        zeroPad(input.baseAddress ?? UnsafePointer(output.baseAddress!), count: count, into: output.baseAddress!, paddedCount: padded, placement: placement)
                    }
                }
                #expect(Array(destination.prefix(padded)) == zeroPadded(source, to: padded, placement: placement), "\(count) → \(padded), \(placement)")
            }
        }
    }

    @Test func thePointerFormNeverWritesPastItsDestination() {
        let source: [Float] = [1, 2, 3, 4]
        var destination: [Float] = [9, 9, 9]
        source.withUnsafeBufferPointer { input in
            destination.withUnsafeMutableBufferPointer { output in
                zeroPad(input.baseAddress!, count: 4, into: output.baseAddress!, paddedCount: 2)
                zeroPad(input.baseAddress!, count: 4, into: output.baseAddress!, paddedCount: 0)
                zeroPad(input.baseAddress!, count: -2, into: output.baseAddress! + 2, paddedCount: 1)
            }
        }
        #expect(destination == [1, 2, 0])
    }
}

@Suite("Rate hooks (WP-117)")
struct RateChangeTests {
    @Test func subsamplingKeepsEveryMthSample() {
        let samples = (0 ..< 10).map(Float.init)
        #expect(subsampled(samples, by: 3) == [0, 3, 6, 9])
        #expect(subsampled(samples, by: 3, phase: 1) == [1, 4, 7])
        #expect(subsampled(samples, by: 3, phase: 2) == [2, 5, 8])
        #expect(subsampled(samples, by: 3, phase: 4) == [1, 4, 7], "a phase is wrapped into 0 ..< factor")
        #expect(subsampled(samples, by: 3, phase: -1) == [2, 5, 8])
        #expect(subsampled(samples, by: 1) == samples && subsampled(samples, by: 0) == samples && subsampled(samples, by: -2) == samples)
        #expect(subsampled(samples, by: 100) == [0] && subsampled(samples, by: 100, phase: 50).isEmpty)
        #expect(subsampled([Float](), by: 2).isEmpty)
        #expect(subsampled(["a", "b", "c"], by: 2) == ["a", "c"], "any element")
    }

    @Test func upsamplingInsertsZeros() {
        #expect(upsampled([1, 2, 3] as [Float], by: 3) == [1, 0, 0, 2, 0, 0, 3, 0, 0])
        #expect(upsampled([1, 2] as [Float], by: 1) == [1, 2] && upsampled([1, 2] as [Float], by: 0) == [1, 2])
        #expect(upsampled([Float](), by: 4).isEmpty)
        #expect(upsampled([1.5, 2.5], by: 2) == [1.5, 0, 2.5, 0])
    }

    @Test func upThenDownByOneFactorIsTheIdentityBitForBit() {
        let samples = TestSignal.whiteNoise(count: 1_000, seed: 117)
        for factor in 1 ... 9 {
            #expect(subsampled(upsampled(samples, by: factor), by: factor) == samples, "factor \(factor)")
        }
    }

    @Test func thePointerFormsMatchTheArrayFormsAcrossIrregularBlocks() {
        let samples = TestSignal.whiteNoise(count: 1_000, seed: 1_170)
        var generator = SeededGenerator(seed: 1_171)
        for factor in [1, 2, 3, 5, 8] {
            var phase = 0
            var kept: [Float] = []
            var position = 0
            var destination = [Float](repeating: 0, count: 64)
            while position < samples.count {
                let block = min(Int(generator.next() % 37), samples.count - position)   // blocks of 0 … 36 samples
                samples.withUnsafeBufferPointer { input in
                    destination.withUnsafeMutableBufferPointer { output in
                        let result = subsample(input.baseAddress! + position, count: block, by: factor, phase: phase, into: output.baseAddress!)
                        kept.append(contentsOf: output.prefix(result.written))
                        phase = result.nextPhase
                    }
                }
                position += block
            }
            #expect(kept == subsampled(samples, by: factor), "factor \(factor): the phase is carried across blocks")

            var stuffed = [Float](repeating: .nan, count: samples.count * factor)
            samples.withUnsafeBufferPointer { input in
                stuffed.withUnsafeMutableBufferPointer { output in
                    upsample(input.baseAddress!, count: samples.count, by: factor, into: output.baseAddress!)
                }
            }
            #expect(stuffed == upsampled(samples, by: factor))
        }
    }

    @Test func thePointerFormsAreAllocationFree() throws {
        let source = try AlignedBuffer<Float>(copying: TestSignal.whiteNoise(count: 512, seed: 9))
        let destination = try AlignedBuffer<Float>(count: 2_048)
        expectNoAllocations {
            var round = 0
            var phase = 0
            while round < 1_000 {
                let result = subsample(UnsafePointer(source.baseAddress), count: 509, by: 3, phase: phase, into: destination.baseAddress)
                phase = result.nextPhase
                upsample(UnsafePointer(source.baseAddress), count: 512, by: 4, into: destination.baseAddress)
                round += 1
            }
        }
    }

    /// A factor near `Int.max` is a valid factor: one sample or none, and no trap (A-38, B-10).
    @Test func aHugeFactorIsAValidFactor() {
        let three: [Float] = [1, 2, 3]
        #expect(subsampled(three, by: .max, phase: 1) == [2])
        #expect(subsampled(three, by: .max) == [1])
        #expect(subsampled(three, by: .max, phase: -1) == [])
        #expect(subsampled(three, by: .max, phase: .min) == [])
        #expect(subsampled(three, by: .max, phase: .min + 2) == [2])
        #expect(subsampled((0 ..< 10).map(Float.init), by: Int.max / 2 + 1, phase: 3) == [3])
    }

    /// The pointer form keeps to its room for a factor near `Int.max` (A-39, B-10). Source and
    /// destination are passed at offset 1 of larger arrays, so that a read or a write past them
    /// lands where the test sees it.
    @Test func thePointerFormStaysInsideItsRoomForAHugeFactor() {
        let source: [Float] = [99] + (0 ..< 10).map(Float.init) + [99]
        var destination = [Float](repeating: -7, count: 9)
        let first = source.withUnsafeBufferPointer { from in
            destination.withUnsafeMutableBufferPointer { to in
                subsample(from.baseAddress! + 1, count: 10, by: .max, phase: 5, into: to.baseAddress! + 1)
            }
        }
        #expect(first.written == 1 && first.nextPhase == Int.max - 5)
        #expect(destination == [-7, 5, -7, -7, -7, -7, -7, -7, -7])
        var fresh = [Float](repeating: -7, count: 9)
        let second = source.withUnsafeBufferPointer { from in
            fresh.withUnsafeMutableBufferPointer { to in
                subsample(from.baseAddress! + 1, count: 3, by: .max, phase: 1, into: to.baseAddress! + 1)
            }
        }
        #expect(second.written == 1 && second.nextPhase == Int.max - 2)
        #expect(fresh == [-7, 1, -7, -7, -7, -7, -7, -7, -7])
    }

    /// One phase rule for both forms: a phase outside `0 ..< factor` is wrapped into it (A-40, B-9).
    @Test func bothFormsWrapAPhaseAlike() {
        let samples = (0 ..< 10).map(Float.init)
        for factor in [1, 2, 3, 4, 5, 7, 0, -2] {
            let step = max(factor, 1)
            for phase in -3 * step ... 3 * step {
                let wrapped = ((phase % step) + step) % step
                let expected = stride(from: wrapped, to: 10, by: step).map(Float.init)
                #expect(subsampled(samples, by: factor, phase: phase) == expected, "factor \(factor), phase \(phase)")
                var destination = [Float](repeating: -1, count: 10)
                let result = samples.withUnsafeBufferPointer { from in
                    destination.withUnsafeMutableBufferPointer { to in
                        subsample(from.baseAddress!, count: 10, by: factor, phase: phase, into: to.baseAddress!)
                    }
                }
                #expect(Array(destination.prefix(result.written)) == expected, "factor \(factor), phase \(phase)")
                #expect(result.nextPhase == wrapped + expected.count * step - 10, "factor \(factor), phase \(phase)")
            }
        }
    }
}

/// A stage whose lowering narrows `value` by the lowering form of `StageValidation.singlePrecision`,
/// and refuses itself, naming `returned`, where the `Float` it gets back is not `Float(value)` bit
/// for bit.
private struct Narrowing: SequenceStage {
    let value: Double

    func lower(_ context: inout LoweringContext) throws(DSPError) {
        let narrow = try StageValidation.singlePrecision(value, named: "level", in: context)
        guard narrow.bitPattern == Float(value).bitPattern else { throw context.invalid("returned", "\(value) came back as \(narrow)") }
        context.emit(.gain(factor: 1, ramp: 0))
    }
}

/// A stage whose lowering checks `length` by `StageValidation.transformLength` and allocates
/// nothing of that length.
private struct Lengths: SequenceStage {
    let length: Int

    func lower(_ context: inout LoweringContext) throws(DSPError) {
        _ = try StageValidation.transformLength(length, named: "frame", in: context)
        context.emit(.gain(factor: 1, ramp: 0))
    }
}

@Suite("The ranges StageValidation holds a value to (fix cycle 1 of M5b)")
struct StageValidationRangeTests {
    private let samples = TestSignal.whiteNoise(count: 256, seed: 342)

    /// The error the pipeline reports when `stage` is attached, or `nil` when it is attached.
    private func refusal<S: SequenceStage>(_ stage: S) -> DSPError? {
        do {
            _ = try Pipeline { stage }.process(samples, format: SignalFormat(sampleRate: 48_000))
            return nil
        } catch {
            return error
        }
    }

    private func failure(_ result: Result<Float, DSPError>) -> DSPError? {
        if case .failure(let error) = result { return error }
        return nil
    }

    static let singlePrecisionCases: [(Double, Bool)] = [
        (Double(Float.greatestFiniteMagnitude), true), (-Double(Float.greatestFiniteMagnitude), true),
        (Double(Float.greatestFiniteMagnitude).nextUp, false), (3.5e38, false), (1e39, false),
        (Double.greatestFiniteMagnitude, false), (-Double.greatestFiniteMagnitude, false),
        (Double(Float.leastNormalMagnitude), true), (-Double(Float.leastNormalMagnitude), true),
        (Double(Float.leastNormalMagnitude).nextDown, false), (1e-40, false), (1e-46, false), (5e-324, false),
        (0, true), (-0.0, true), (.nan, false), (.infinity, false), (-.infinity, false),
    ]

    /// D1 (A-10, A-18, A-20, B-20, A-32, B-28, A-35): a `Double` the signal path uses in single
    /// precision passes where `Float` holds it as itself, and is refused, by both forms, where it
    /// would become an infinity, 0 or a subnormal.
    @Test(arguments: StageValidationRangeTests.singlePrecisionCases)
    func aDoubleIsUsedInSinglePrecisionOnlyWhereItFits(value: Double, accepted: Bool) {
        let attached = refusal(Narrowing(value: value))
        let direct = Result { () throws(DSPError) -> Float in try StageValidation.singlePrecision(value, named: "level") }
        if accepted {
            #expect(attached == nil, "\(value) is attached: \(attached.map { "\($0)" } ?? "")")
            let narrow = try? direct.get()
            #expect(narrow?.bitPattern == Float(value).bitPattern, "\(value) comes back as Float(\(value)), not \(narrow.map { "\($0)" } ?? "an error")")
            return
        }
        let word = value.isFinite ? "single precision" : "finite"
        for (form, error, stageName) in [("in a lowering", attached, "Narrowing" as String?), ("outside one", failure(direct), nil)] {
            guard case .invalidParameter(let stage, let parameter, let reason)? = error else {
                Issue.record("\(value) is refused \(form) with invalidParameter, not \(error.map { "\($0)" } ?? "nothing")")
                continue
            }
            #expect(parameter == "level" && reason.contains(word), "\(value), \(form): \(parameter): \(reason)")
            #expect(stage.stageName == stageName, "\(value), \(form): the stage is \(stage)")
        }
    }

    /// D2.3 (A-24, A-NB20, A-NB22, BL-14; Verifier A's `t20HPSSExtremes`, Verifier B's
    /// `t532Frame`): a transform takes at most 2²⁴ points. A longer length is refused before the
    /// fast-length rule, so the nearest lengths that rule names are both at most 2²⁴ and
    /// `Int.max`, which is not one, is never named as one.
    @Test func theLongestTransformIsTwoToTheTwentyFour() {
        #expect(refusal(Lengths(length: 1 << 24)) == nil, "2²⁴ is the longest transform")
        #expect(refusal(Lengths(length: 15 << 20)) == nil, "15 · 2²⁰ is a transform length below it")
        #expect(DSP.longestTransformLength == 16_777_216)
        for length in [(1 << 24) + 1, 5 << 22, 3 << 23, 1 << 25, 1 << 40, Int.max] {
            guard case .invalidParameter(let stage, let parameter, let reason)? = refusal(Lengths(length: length)) else {
                Issue.record("\(length) is refused with invalidParameter")
                continue
            }
            #expect(stage.stageName == "Lengths" && parameter == "frame" && reason.contains("at most 16 777 216"), "\(length): \(parameter): \(reason)")
            #expect(!reason.contains("nearest"), "\(length) names no nearest length: \(reason)")
        }
        guard case .invalidParameter(_, let parameter, let reason)? = refusal(Lengths(length: (1 << 24) - 1)) else {
            Issue.record("2²⁴ − 1 is refused with invalidParameter")
            return
        }
        #expect(parameter == "frame" && reason.contains("the nearest are 15728640 and 16777216"), "\(reason)")
        #expect(!reason.contains("9223372036854775807"), "\(reason)")
    }
}
