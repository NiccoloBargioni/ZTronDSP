// A fixture of Scripts/tests/test-check-perf-annotations.sh: halved has lost its block, and the
// list still names it.
#if ZTRONDSP_PERF_ANNOTATIONS
@_noAllocation @_noLocks
#endif
@inlinable
public func doubled(_ values: UnsafeMutablePointer<Float>, count: Int) {
    var index = 0
    while index < count { values[index] *= 2; index += 1 }
}

@inline(__always)
func halved(_ values: UnsafeMutablePointer<Float>, count: Int) {
    var index = 0
    while index < count { values[index] *= 0.5; index += 1 }
}

public func plain() {}
