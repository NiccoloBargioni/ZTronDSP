// expect: Emit needs a sink that can hold the frames before it
//
// O-11: an envelope frame (minimum, maximum and RMS per bucket) is not a scalar.
import SwiftUI
import ZTronDSP

@MainActor func wrong(value: Binding<Float>) -> some PipelineContent { Pipeline { Waveform(); Emit(to: value) } }
