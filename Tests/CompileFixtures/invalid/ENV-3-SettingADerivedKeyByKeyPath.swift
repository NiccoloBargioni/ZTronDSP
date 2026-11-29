// expect: value of type 'DSPEnvironment.SettableKeys' has no member 'sampleRate'
// expect: value of type 'DSPEnvironment.SettableKeys' has no member 'frameSize'
// expect: value of type 'DSPEnvironment.SettableKeys' has no member 'nyquistFrequency'
// expect: value of type 'DSPEnvironment.SettableKeys' has no member 'latency'
//
// WP-108 (ENV-3): the key-path spelling reaches the settable keys only, on an environment, on
// a pipeline and on a group (after Verifier A's fixture).
import ZTronDSPCore

struct Halve: SequenceStage {
    func lower(_ context: inout LoweringContext) throws(DSPError) { context.emit(.gain(factor: 0.5, ramp: 0)) }
}

let a = DSPEnvironment().setting(\DSPEnvironment.SettableKeys.sampleRate, to: 44_100)
let b = DSPEnvironment().setting(\DSPEnvironment.SettableKeys.frameSize, to: 1_024)
let c = Pipeline { Halve() }.environment(\.nyquistFrequency, 100)
let d = ZTronDSPCore.Group { Halve() }.environment(\.latency, 0.5)
