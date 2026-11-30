import Accelerate
import ZTronDSPCore

/// The checks of NUM-1 on values a caller hands a one-shot or offline function (CR-040 item 6). They read every
/// value once and allocate only the error they throw; not for the analysis thread.
enum FiniteValues {
    /// Throws `invalidParameter` for the first value of `values` that is not finite, by name and index.
    static func check(_ values: [Float], named name: String, because reason: String) throws(DSPError) {
        var index = 0
        while index < values.count {
            let value = values[index]
            guard value.isFinite else {
                throw .invalidParameter(stage: .none, parameter: name, reason: "\(name)[\(index)] is \(value), not a finite number: \(reason)")
            }
            index += 1
        }
    }

    /// The same for magnitudes, which are finite and not negative.
    static func checkMagnitudes(_ values: [Float], named name: String) throws(DSPError) {
        var index = 0
        while index < values.count {
            let value = values[index]
            guard value.isFinite, value >= 0 else {
                throw .invalidParameter(stage: .none, parameter: name, reason: "\(name)[\(index)] is \(value): a magnitude is a finite number that is not negative")
            }
            index += 1
        }
    }
}

/// Powers of two that keep a computation inside the range of single precision (NUM-1, CR-040 item 1). Scaling by a
/// power of two is exact for every value single precision holds as a normal number, so a result scaled back is the
/// result of the computation on the values as given.
enum FloatScaling {
    /// The exponent of the largest magnitude of `count` values: the `e` of 2ᵉ ≤ |v| < 2ᵉ⁺¹, from −149 to 127; nil
    /// when every value is 0. A run that holds ±∞ (a frame node can be handed one by a stage upstream that
    /// overflowed) gives 127, so that no caller scales by more than the range. It allocates nothing and takes no lock.
    static func exponent(ofLargestIn values: UnsafePointer<Float>, count: Int) -> Int? {
        guard count > 0 else { return nil }
        var largest: Float = 0
        vDSP_maxmgv(values, 1, &largest, vDSP_Length(count))
        guard largest > 0 else { return nil }
        return largest.isFinite ? Int(largest.exponent) : Int(Float.greatestFiniteMagnitude.exponent)
    }

    /// The same for an array; nil for an empty one. Control or background context.
    static func exponent(ofLargestIn values: [Float]) -> Int? {
        values.withUnsafeBufferPointer { buffer in
            guard let base = buffer.baseAddress else { return nil }
            return exponent(ofLargestIn: base, count: buffer.count)
        }
    }
}

extension FloatScaling {
    /// The largest binary exponent of a frame, times its window, that a transform of the frame nodes takes as it
    /// is: the transform's input then stays below 2⁴², 23 octaves under the least input at which D0.6 measured a
    /// transform of vDSP that is not finite (2⁶⁵), and its bins below 2⁶⁶. Above it a node transforms the frame
    /// times 2^−e and scales back.
    static let band = 40

    /// `values · 2^k` into `output`, which may be `values`: `count` values, in steps of at most 2^126 either way
    /// (`vDSP_vsmul`); for k > 0 every value beyond the range is then ±`Float.greatestFiniteMagnitude`
    /// (`vDSP_vclip`, CR-040 item 1). Exact for every value that stays a normal number. It allocates nothing and
    /// takes no lock.
    static func scale(_ values: UnsafePointer<Float>, byPowerOfTwo k: Int, into output: UnsafeMutablePointer<Float>, count: Int) {
        let length = vDSP_Length(count)
        var remaining = k
        var source = values
        repeat {
            let step = Swift.min(Swift.max(remaining, -126), 126)
            var factor = Float(sign: .plus, exponent: step, significand: 1)
            vDSP_vsmul(source, 1, &factor, output, 1, length)
            source = UnsafePointer(output)
            remaining -= step
        } while remaining != 0
        if k > 0 {
            var low = -Float.greatestFiniteMagnitude, high = Float.greatestFiniteMagnitude
            vDSP_vclip(output, 1, &low, &high, output, 1, length)
        }
    }

    /// Whether the sum of `count` values (`vDSP_sve`) is finite: false where a value is ±∞ or NaN, and also where finite
    /// values add up beyond the range, which costs a caller that computes again on false only that pass. It allocates
    /// nothing and takes no lock.
    static func sumIsFinite(_ values: UnsafePointer<Float>, count: Int) -> Bool {
        var sum: Float = 0
        vDSP_sve(values, 1, &sum, vDSP_Length(count))
        return sum.isFinite
    }

    /// Every one of `count` values that is not finite replaced by the value at its index in `replacements`: what a
    /// computation done again, scaled, gives for the values that left the range, while every finite value keeps its
    /// bits. It allocates nothing and takes no lock.
    #if ZTRONDSP_PERF_ANNOTATIONS
    @_noAllocation @_noLocks
    #endif
    static func replaceNonFinite(in values: UnsafeMutablePointer<Float>, from replacements: UnsafePointer<Float>, count: Int) {
        var index = 0
        while index < count {
            if !values[index].isFinite { values[index] = replacements[index] }
            index &+= 1
        }
    }

    /// The magnitudes of `count` bins by `vDSP_zvabs`, whose squares overflow single precision for parts from about
    /// 1.3 · 10¹⁹ on: there it gives NaN, not +∞ (measured on the simulator, CR-040). So where the sum of the
    /// magnitudes is not finite, every magnitude that is not finite is formed again in double precision. It allocates
    /// nothing and takes no lock.
    static func magnitudes(_ real: UnsafePointer<Float>, _ imaginary: UnsafePointer<Float>, into magnitudes: UnsafeMutablePointer<Float>, count: Int) {
        let length = vDSP_Length(count)
        var split = DSPSplitComplex(realp: UnsafeMutablePointer(mutating: real), imagp: UnsafeMutablePointer(mutating: imaginary))
        vDSP_zvabs(&split, 1, magnitudes, 1, length)
        // A NaN or a +∞ among the magnitudes makes their sum NaN or +∞; a sum that overflows only costs the pass.
        var total: Float = 0
        vDSP_sve(magnitudes, 1, &total, length)
        if !total.isFinite { recomputeInfiniteMagnitudes(real, imaginary, in: magnitudes, count: count) }
    }

    /// Every magnitude among `count` that is not finite, formed from its bin in double precision, whose squares hold
    /// every pair of finite `Float` values: the nearest `Float`, or `Float.greatestFiniteMagnitude` beyond the range
    /// and for a part of ±∞ (CR-040 item 1). A bin with a NaN part keeps its NaN. Every finite magnitude stays as
    /// `vDSP_zvabs` gave it. It allocates nothing and takes no lock; it carries no `@_noAllocation @_noLocks`, which
    /// refuse `Double.squareRoot()` as a call whose body this module does not see.
    static func recomputeInfiniteMagnitudes(_ real: UnsafePointer<Float>, _ imaginary: UnsafePointer<Float>, in magnitudes: UnsafeMutablePointer<Float>, count: Int) {
        let largest = Double(Float.greatestFiniteMagnitude)
        var index = 0
        while index < count {
            if !magnitudes[index].isFinite {
                let r = Double(real[index]), i = Double(imaginary[index])
                let root = (r * r + i * i).squareRoot()
                if !root.isNaN { magnitudes[index] = root < largest ? Float(root) : .greatestFiniteMagnitude }
            }
            index &+= 1
        }
    }
}
