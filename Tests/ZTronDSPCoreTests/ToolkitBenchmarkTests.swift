import Testing
import ZTronDSPCore
import ZTronDSPTesting

// The toolkit's primitives called from another module than the toolkit, one out-of-line function
// each, so that `Scripts/check-disassembly.sh` can read what the optimiser made of them (WP-113).
// Their names begin with `perElementCaller`: that is how the script finds them.

@inline(never) func perElementCallerAutomaticScale(_ source: UnsafePointer<Float>, _ result: UnsafeMutablePointer<Float>, _ count: Int) {
    Vector.scale(source, by: 0.5, into: result, count: count)
}
@inline(never) func perElementCallerAutomaticAdd(_ a: UnsafePointer<Float>, _ b: UnsafePointer<Float>, _ result: UnsafeMutablePointer<Float>, _ count: Int) {
    Vector.add(a, b, into: result, count: count)
}
@inline(never) func perElementCallerAutomaticSubtract(_ a: UnsafePointer<Float>, _ b: UnsafePointer<Float>, _ result: UnsafeMutablePointer<Float>, _ count: Int) {
    Vector.subtract(a, b, into: result, count: count)
}
@inline(never) func perElementCallerAutomaticMultiply(_ a: UnsafePointer<Float>, _ b: UnsafePointer<Float>, _ result: UnsafeMutablePointer<Float>, _ count: Int) {
    Vector.multiply(a, b, into: result, count: count)
}
@inline(never) func perElementCallerAutomaticClip(_ source: UnsafePointer<Float>, _ result: UnsafeMutablePointer<Float>, _ count: Int) {
    Vector.clip(source, low: -0.5, high: 0.5, into: result, count: count)
}
@inline(never) func perElementCallerAutomaticSum(_ source: UnsafePointer<Float>, _ count: Int) -> Float {
    Vector.sum(source, count: count)
}
@inline(never) func perElementCallerAutomaticDot(_ a: UnsafePointer<Float>, _ b: UnsafePointer<Float>, _ count: Int) -> Float {
    Vector.dot(a, b, count: count)
}
@inline(never) func perElementCallerAutomaticMeanSquare(_ source: UnsafePointer<Float>, _ count: Int) -> Float {
    Vector.meanSquare(source, count: count)
}
@inline(never) func perElementCallerAutomaticMinimum(_ source: UnsafePointer<Float>, _ count: Int) -> Float {
    Vector.minimum(source, count: count)
}
@inline(never) func perElementCallerAutomaticMaximum(_ source: UnsafePointer<Float>, _ count: Int) -> Float {
    Vector.maximum(source, count: count)
}

@inline(never) func perElementCallerNativeScale(_ source: UnsafePointer<Float>, _ result: UnsafeMutablePointer<Float>, _ count: Int) {
    Vector.Native.scale(source, by: 0.5, into: result, count: count)
}
@inline(never) func perElementCallerNativeAdd(_ a: UnsafePointer<Float>, _ b: UnsafePointer<Float>, _ result: UnsafeMutablePointer<Float>, _ count: Int) {
    Vector.Native.add(a, b, into: result, count: count)
}
@inline(never) func perElementCallerNativeSubtract(_ a: UnsafePointer<Float>, _ b: UnsafePointer<Float>, _ result: UnsafeMutablePointer<Float>, _ count: Int) {
    Vector.Native.subtract(a, b, into: result, count: count)
}
@inline(never) func perElementCallerNativeMultiply(_ a: UnsafePointer<Float>, _ b: UnsafePointer<Float>, _ result: UnsafeMutablePointer<Float>, _ count: Int) {
    Vector.Native.multiply(a, b, into: result, count: count)
}
@inline(never) func perElementCallerNativeClip(_ source: UnsafePointer<Float>, _ result: UnsafeMutablePointer<Float>, _ count: Int) {
    Vector.Native.clip(source, low: -0.5, high: 0.5, into: result, count: count)
}
@inline(never) func perElementCallerNativeSum(_ source: UnsafePointer<Float>, _ count: Int) -> Float {
    Vector.Native.sum(source, count: count)
}
@inline(never) func perElementCallerNativeDot(_ a: UnsafePointer<Float>, _ b: UnsafePointer<Float>, _ count: Int) -> Float {
    Vector.Native.dot(a, b, count: count)
}
@inline(never) func perElementCallerNativeMeanSquare(_ source: UnsafePointer<Float>, _ count: Int) -> Float {
    Vector.Native.meanSquare(source, count: count)
}
@inline(never) func perElementCallerNativeMinimum(_ source: UnsafePointer<Float>, _ count: Int) -> Float {
    Vector.Native.minimum(source, count: count)
}
@inline(never) func perElementCallerNativeMaximum(_ source: UnsafePointer<Float>, _ count: Int) -> Float {
    Vector.Native.maximum(source, count: count)
}

@inline(never) func perElementCallerNativeSIMDSum(_ source: UnsafePointer<Float>, _ count: Int) -> Float {
    Vector.Native.sumSIMD(source, count: count)
}
@inline(never) func perElementCallerNativeSIMDDot(_ a: UnsafePointer<Float>, _ b: UnsafePointer<Float>, _ count: Int) -> Float {
    Vector.Native.dotSIMD(a, b, count: count)
}
@inline(never) func perElementCallerNativeSIMDMeanSquare(_ source: UnsafePointer<Float>, _ count: Int) -> Float {
    Vector.Native.meanSquareSIMD(source, count: count)
}
@inline(never) func perElementCallerNativeSIMDMinimum(_ source: UnsafePointer<Float>, _ count: Int) -> Float {
    Vector.Native.minimumSIMD(source, count: count)
}
@inline(never) func perElementCallerNativeSIMDMaximum(_ source: UnsafePointer<Float>, _ count: Int) -> Float {
    Vector.Native.maximumSIMD(source, count: count)
}

// Two workloads of the stateful toolkit (A-11), timed and not disassembled: `append` copies a
// batch with up to two `memcpy` calls by design, which is not a call per element.

@inline(never) func workloadHistoryAppend(_ history: HistoryBuffer, _ block: UnsafePointer<Float>) { history.append(block, count: 256) }

@inline(never) func workloadOverlapAdd(_ adder: OverlapAdder, _ frame: UnsafePointer<Float>, _ output: UnsafeMutablePointer<Float>) { adder.add(frame, into: output) }

@Suite("Toolkit benchmarks (WP-113, WP-114, WP-118)", .serialized)
struct ToolkitBenchmarkTests {
    private typealias Elementwise = (UnsafePointer<Float>, UnsafePointer<Float>, UnsafeMutablePointer<Float>, Int) -> Void
    private typealias Reduction = (UnsafePointer<Float>, UnsafePointer<Float>, Int) -> Float

    /// A caller, by its primitive and form, with the same primitive called directly. A primitive
    /// of one operand leaves the second alone.
    private struct Caller<Call> {
        let primitive: String
        let form: String
        let caller: Call
        let direct: Call
    }

    private static var elementwise: [Caller<Elementwise>] { [
        Caller(primitive: "scale", form: "automatic", caller: { a, _, r, n in perElementCallerAutomaticScale(a, r, n) },
               direct: { a, _, r, n in Vector.scale(a, by: 0.5, into: r, count: n) }),
        Caller(primitive: "add", form: "automatic", caller: perElementCallerAutomaticAdd,
               direct: { a, b, r, n in Vector.add(a, b, into: r, count: n) }),
        Caller(primitive: "subtract", form: "automatic", caller: perElementCallerAutomaticSubtract,
               direct: { a, b, r, n in Vector.subtract(a, b, into: r, count: n) }),
        Caller(primitive: "multiply", form: "automatic", caller: perElementCallerAutomaticMultiply,
               direct: { a, b, r, n in Vector.multiply(a, b, into: r, count: n) }),
        Caller(primitive: "clip", form: "automatic", caller: { a, _, r, n in perElementCallerAutomaticClip(a, r, n) },
               direct: { a, _, r, n in Vector.clip(a, low: -0.5, high: 0.5, into: r, count: n) }),
        Caller(primitive: "scale", form: "native", caller: { a, _, r, n in perElementCallerNativeScale(a, r, n) },
               direct: { a, _, r, n in Vector.Native.scale(a, by: 0.5, into: r, count: n) }),
        Caller(primitive: "add", form: "native", caller: perElementCallerNativeAdd,
               direct: { a, b, r, n in Vector.Native.add(a, b, into: r, count: n) }),
        Caller(primitive: "subtract", form: "native", caller: perElementCallerNativeSubtract,
               direct: { a, b, r, n in Vector.Native.subtract(a, b, into: r, count: n) }),
        Caller(primitive: "multiply", form: "native", caller: perElementCallerNativeMultiply,
               direct: { a, b, r, n in Vector.Native.multiply(a, b, into: r, count: n) }),
        Caller(primitive: "clip", form: "native", caller: { a, _, r, n in perElementCallerNativeClip(a, r, n) },
               direct: { a, _, r, n in Vector.Native.clip(a, low: -0.5, high: 0.5, into: r, count: n) }),
    ] }

    private static var reductions: [Caller<Reduction>] { [
        Caller(primitive: "sum", form: "automatic", caller: { a, _, n in perElementCallerAutomaticSum(a, n) },
               direct: { a, _, n in Vector.sum(a, count: n) }),
        Caller(primitive: "dot", form: "automatic", caller: perElementCallerAutomaticDot,
               direct: { a, b, n in Vector.dot(a, b, count: n) }),
        Caller(primitive: "meanSquare", form: "automatic", caller: { a, _, n in perElementCallerAutomaticMeanSquare(a, n) },
               direct: { a, _, n in Vector.meanSquare(a, count: n) }),
        Caller(primitive: "minimum", form: "automatic", caller: { a, _, n in perElementCallerAutomaticMinimum(a, n) },
               direct: { a, _, n in Vector.minimum(a, count: n) }),
        Caller(primitive: "maximum", form: "automatic", caller: { a, _, n in perElementCallerAutomaticMaximum(a, n) },
               direct: { a, _, n in Vector.maximum(a, count: n) }),
        Caller(primitive: "sum", form: "native", caller: { a, _, n in perElementCallerNativeSum(a, n) },
               direct: { a, _, n in Vector.Native.sum(a, count: n) }),
        Caller(primitive: "dot", form: "native", caller: perElementCallerNativeDot,
               direct: { a, b, n in Vector.Native.dot(a, b, count: n) }),
        Caller(primitive: "meanSquare", form: "native", caller: { a, _, n in perElementCallerNativeMeanSquare(a, n) },
               direct: { a, _, n in Vector.Native.meanSquare(a, count: n) }),
        Caller(primitive: "minimum", form: "native", caller: { a, _, n in perElementCallerNativeMinimum(a, n) },
               direct: { a, _, n in Vector.Native.minimum(a, count: n) }),
        Caller(primitive: "maximum", form: "native", caller: { a, _, n in perElementCallerNativeMaximum(a, n) },
               direct: { a, _, n in Vector.Native.maximum(a, count: n) }),
        Caller(primitive: "sum", form: "nativeSIMD", caller: { a, _, n in perElementCallerNativeSIMDSum(a, n) },
               direct: { a, _, n in Vector.Native.sumSIMD(a, count: n) }),
        Caller(primitive: "dot", form: "nativeSIMD", caller: perElementCallerNativeSIMDDot,
               direct: { a, b, n in Vector.Native.dotSIMD(a, b, count: n) }),
        Caller(primitive: "meanSquare", form: "nativeSIMD", caller: { a, _, n in perElementCallerNativeSIMDMeanSquare(a, n) },
               direct: { a, _, n in Vector.Native.meanSquareSIMD(a, count: n) }),
        Caller(primitive: "minimum", form: "nativeSIMD", caller: { a, _, n in perElementCallerNativeSIMDMinimum(a, n) },
               direct: { a, _, n in Vector.Native.minimumSIMD(a, count: n) }),
        Caller(primitive: "maximum", form: "nativeSIMD", caller: { a, _, n in perElementCallerNativeSIMDMaximum(a, n) },
               direct: { a, _, n in Vector.Native.maximumSIMD(a, count: n) }),
    ] }

    /// Every caller computes what its primitive computes, bit for bit: empty, one element, both
    /// sides of the 8-lane block, and the two sizes of the benchmark. It also keeps all 25 callers
    /// in use, so that none is stripped from the binary the disassembly check reads.
    @Test func everyCallerGivesTheBitsOfItsPrimitive() throws {
        #expect(Self.elementwise.count + Self.reductions.count == 25)
        for count in [0, 1, 7, 8, 9, 64, 4_096] {
            let a = try AlignedBuffer<Float>(copying: TestSignal.whiteNoise(count: count, seed: 113, amplitude: 2))
            let b = try AlignedBuffer<Float>(copying: TestSignal.whiteNoise(count: count, seed: 1_130, amplitude: 2))
            let viaCaller = try AlignedBuffer<Float>(count: count), direct = try AlignedBuffer<Float>(count: count)
            for caller in Self.elementwise {
                caller.caller(UnsafePointer(a.baseAddress), UnsafePointer(b.baseAddress), viaCaller.baseAddress, count)
                caller.direct(UnsafePointer(a.baseAddress), UnsafePointer(b.baseAddress), direct.baseAddress, count)
                var index = 0, same = true
                while index < count {
                    same = same && viaCaller[index].bitPattern == direct[index].bitPattern
                    index += 1
                }
                #expect(same, "\(caller.primitive), \(caller.form), \(count) elements")
            }
            for caller in Self.reductions {
                let viaCaller = caller.caller(UnsafePointer(a.baseAddress), UnsafePointer(b.baseAddress), count)
                let direct = caller.direct(UnsafePointer(a.baseAddress), UnsafePointer(b.baseAddress), count)
                #expect(viaCaller.bitPattern == direct.bitPattern, "\(caller.primitive), \(caller.form), \(count) elements: \(viaCaller) against \(direct)")
            }
        }
    }

    /// Each caller at 64 and at 4 096 elements, then the two workloads: 52 rows, recorded when the
    /// run records benchmarks (Scripts/benchmarks.sh). No row is held against a budget: they make
    /// no performance claim (PERF-1). Without recording, every workload runs once.
    @Test func theToolkitIsBenchmarked() throws {
        let recording = Benchmark.isRecording
        let samples = recording ? 21 : 1, warmUp = recording ? 3 : 0
        let a = try AlignedBuffer<Float>(copying: TestSignal.whiteNoise(count: 4_096, seed: 113, amplitude: 2))
        let b = try AlignedBuffer<Float>(copying: TestSignal.whiteNoise(count: 4_096, seed: 1_130, amplitude: 2))
        let result = try AlignedBuffer<Float>(count: 4_096)
        var results: [BenchmarkResult] = []
        for count in [64, 4_096] {
            let iterations = recording ? (count == 64 ? 10_000 : 1_000) : 1
            for caller in Self.elementwise {
                results.append(Benchmark.measure("toolkit.\(caller.primitive).\(caller.form).\(count)", warmUp: warmUp, samples: samples, iterations: iterations) {
                    caller.caller(UnsafePointer(a.baseAddress), UnsafePointer(b.baseAddress), result.baseAddress, count)
                })
                Benchmark.blackHole(result[count - 1])
            }
            for caller in Self.reductions {
                var total: Float = 0
                results.append(Benchmark.measure("toolkit.\(caller.primitive).\(caller.form).\(count)", warmUp: warmUp, samples: samples, iterations: iterations) {
                    total += caller.caller(UnsafePointer(a.baseAddress), UnsafePointer(b.baseAddress), count)
                })
                Benchmark.blackHole(total)
            }
        }
        let iterations = recording ? 1_000 : 1
        let history = try HistoryBuffer(count: 1_024)
        results.append(Benchmark.measure("toolkit.history.append.256", warmUp: warmUp, samples: samples, iterations: iterations) {
            workloadHistoryAppend(history, UnsafePointer(a.baseAddress))
        })
        Benchmark.blackHole(history.window[1_023])
        let adder = try OverlapAdder(frameSize: 1_024, hopSize: 256, window: [Float](repeating: 0.5, count: 1_024))
        results.append(Benchmark.measure("toolkit.overlapAdd.add.1024-256", warmUp: warmUp, samples: samples, iterations: iterations) {
            workloadOverlapAdd(adder, UnsafePointer(a.baseAddress), result.baseAddress)
        })
        Benchmark.blackHole(result[255])
        Benchmark.record(results)
        let names = Set(results.map { $0.name })
        #expect(results.count == 52)
        #expect(names.count == 52, "every row has a name of its own")
    }
}
