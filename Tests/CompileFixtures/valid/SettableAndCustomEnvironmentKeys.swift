// Verifier A, WP-108 (ENV-3): the three settable keys and a key of the app's own are set by
// type and by key path, on an environment, a pipeline and a group.
import ZTronDSPCore

enum GateThresholdKey: SettableDSPEnvironmentKey { static var defaultValue: Double { -60 } }
enum HintKey: DSPEnvironmentKey { static var defaultValue: String { "none" } }
extension DSPEnvironment.SettableKeys { var gateThreshold: GateThresholdKey.Type { GateThresholdKey.self } }

struct Halve: SequenceStage {
    func lower(_ context: inout LoweringContext) throws(DSPError) { context.emit(.gain(factor: 0.5, ramp: 0)) }
}

func settable() -> (DSPEnvironment, Double, String, Double) {
    let environment = DSPEnvironment(sampleRate: 44_100)
        .setting(ImplementationKey.self, to: .native).setting(BiquadPrecisionKey.self, to: .double).setting(ResultRateKey.self, to: 60)
        .setting(\.implementation, to: .accelerate).setting(\.biquadPrecision, to: .single).setting(\.resultRate, to: 15)
        .setting(GateThresholdKey.self, to: -40).setting(\.gateThreshold, to: -30)
    let pipeline = Pipeline { Halve() }.environment(\.implementation, .native).environment(\.gateThreshold, -20)
    let group = ZTronDSPCore.Group { Halve() }.environment(\.resultRate, 20)
    _ = (pipeline, group)
    return (environment, environment[GateThresholdKey.self], environment[HintKey.self], environment.nyquistFrequency)
}
