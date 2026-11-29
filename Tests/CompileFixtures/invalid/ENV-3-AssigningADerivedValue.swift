// expect: cannot assign to property: 'sampleRate' is a get-only property
// expect: cannot assign to property: 'nyquistFrequency' is a get-only property
// expect: cannot assign to property: 'latency' is a get-only property
//
// WP-108 (ENV-3, IMM-5): the environment is a value without setters (after Verifier A's fixture).
import ZTronDSPCore

var environment = DSPEnvironment()
environment.sampleRate = 44_100
environment.nyquistFrequency = 100
environment.latency = 0.5
