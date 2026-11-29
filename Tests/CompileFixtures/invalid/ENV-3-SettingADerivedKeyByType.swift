// expect: cannot find 'SampleRateKey' in scope
// expect: cannot find 'NyquistFrequencyKey' in scope
// expect: cannot find 'ChannelCountKey' in scope
// expect: cannot find 'BlockSizeKey' in scope
// expect: cannot find 'FrameSizeKey' in scope
// expect: cannot find 'HopSizeKey' in scope
// expect: cannot find 'FrequencyResolutionKey' in scope
// expect: cannot find 'FeatureRateKey' in scope
// expect: cannot find 'FrequencyAxisKey' in scope
// expect: cannot find 'LatencyKey' in scope
// expect: cannot find 'IsRealTimeKey' in scope
// expect: cannot find 'SourceKindKey' in scope
//
// WP-108 (ENV-3): every built-in key but the three settable ones is derived. Its key type is
// not visible outside the package, so it cannot be set by type (after Verifier A's fixture).
import ZTronDSPCore

let environment = DSPEnvironment()
let a = environment.setting(SampleRateKey.self, to: 44_100)
let b = environment.setting(NyquistFrequencyKey.self, to: 22_050)
let c = environment.setting(ChannelCountKey.self, to: 2)
let d = environment.setting(BlockSizeKey.self, to: 256)
let e = environment.setting(FrameSizeKey.self, to: 1_024)
let f = environment.setting(HopSizeKey.self, to: 256)
let g = environment.setting(FrequencyResolutionKey.self, to: 46.875)
let h = environment.setting(FeatureRateKey.self, to: 187.5)
let i = environment.setting(FrequencyAxisKey.self, to: .pitchClasses)
let j = environment.setting(LatencyKey.self, to: 0.01)
let k = environment.setting(IsRealTimeKey.self, to: true)
let l = environment.setting(SourceKindKey.self, to: .push)
