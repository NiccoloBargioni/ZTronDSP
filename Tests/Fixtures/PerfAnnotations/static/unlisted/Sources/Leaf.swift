// A fixture of Scripts/tests/test-check-perf-annotations.sh: both leaf loops carry the
// annotations, and the list names only doubled.
#if ZTRONDSP_PERF_ANNOTATIONS
@_noAllocation @_noLocks
#endif
@inlinable
public func doubled(_ values: UnsafeMutablePointer<Float>, count: Int) {
    var index = 0
    while index < count { values[index] *= 2; index += 1 }
}

#if ZTRONDSP_PERF_ANNOTATIONS
@_noAllocation @_noLocks
#endif
@inline(__always)
func halved(_ values: UnsafeMutablePointer<Float>, count: Int) {
    var index = 0
    while index < count { values[index] *= 0.5; index += 1 }
}

public func plain() {}
