import Foundation
import Testing
@testable import ZTronDSPCore
@testable import ZTronDSPDesign
import ZTronDSPTesting

/// Fix cycle 1 of M4b, D7.8 (Audit A's GA-1, Audit B's GB-4): every argument of every entry of
/// WP-418c, 422, 423, 424, 428b, 431a, 431c, 432a … c, 433, 434, 436, 437, 438a and 438b made
/// extreme, one at a time, over `ExtremeInputTests.doubles` and `.integers`, under the rule of
/// `ExtremeInputTests.expectRefusedOrFinite`: a typed `DSPError`, which for NaN and ±∞ is an
/// `invalidParameter` naming the parameter that was given the value, or a result whose every
/// value is finite; never a trap.
///
/// Two rules more: a refusal names an argument the entry has, so never `selectivity` (D7.4),
/// and a rate change never names `minimumAttenuation` (D7.5). A `Frequency` that is not a
/// finite number is refused, as everywhere in the package, under the name `frequency`; an
/// element of a system under its index, `element 0`; the edges of a `FilterResponse` under the
/// labels of its cases.
@Suite("Extreme arguments at every entry (fix cycle 1 of M4b)")
struct ExtremeArgumentTests {
    static let doubles = ExtremeInputTests.doubles
    static let integers = ExtremeInputTests.integers
    static let rate = 48_000.0

    /// One case under the rule of `ExtremeInputTests.expectRefusedOrFinite`, and an
    /// `invalidParameter` refusal that names one of `names`, the arguments of the entry.
    static func expect(
        _ label: String, _ value: Double?, parameter: String, names: Set<String>, _ body: () throws(DSPError) -> [Double],
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        ExtremeInputTests.expectRefusedOrFinite(label, value, parameter: parameter, { () throws(DSPError) -> [Double] in
            do throws(DSPError) {
                return try body()
            } catch {
                if case .invalidParameter(_, let name, _) = error {
                    #expect(names.contains(name), "\(label): refused as \"\(name)\", which is no argument of this entry: \(error)", sourceLocation: sourceLocation)
                }
                throw error
            }
        }, sourceLocation: sourceLocation)
    }

    /// `expect(_:_:parameter:names:_:)` for a body held in a table: before iOS 18, the runtime
    /// this package deploys to from iOS 15 has no metadata for a function type with a typed
    /// throw, so a table holds bodies that throw any error, and a refusal that is no `DSPError`
    /// is an issue.
    static func expect(
        _ label: String, _ value: Double?, parameter: String, names: Set<String>, untyped body: () throws -> [Double],
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        expect(label, value, parameter: parameter, names: names, { () throws(DSPError) -> [Double] in
            do {
                return try body()
            } catch let error as DSPError {
                throw error
            } catch {
                Issue.record("\(label): a refusal that is no DSPError: \(error)", sourceLocation: sourceLocation)
                return []
            }
        }, sourceLocation: sourceLocation)
    }

    /// The numbers of the kernels a pipeline lowers to at 48 kHz: coefficients, taps, factors,
    /// phases and ramps.
    static func lowered<Output>(_ pipeline: Pipeline<Samples, Output>, channelCount: Int = 1) throws(DSPError) -> [Double] {
        let kernels: [KernelSpec]
        do {
            kernels = try loweredKernels(pipeline, sampleRate: rate, channelCount: channelCount)
        } catch let error as DSPError {
            throw error
        } catch {
            Issue.record("a refusal that is no DSPError: \(error)")
            return []
        }
        return kernels.flatMap { kernel -> [Double] in
            switch kernel {
            case .gain(let factor, let ramp): [Double(factor), ramp]
            case .gainCascade(let factors, let ramp), .channelGains(let factors, let ramp): factors.map { Double($0) } + [ramp]
            case .biquad(let sections, _): sections.flatMap(\.coefficients)
            case .fir(let taps, _), .decimator(_, let taps, _), .interpolator(_, let taps, _): taps.map { Double($0) }
            case .alphaBeta(let alpha, let beta, let position, let velocity, _): [alpha, beta, position, velocity].map { Double($0) }
            case .subsample(let factor, let phase): [Double(factor), Double(phase)]
            case .zeroStuff(let factor): [Double(factor)]
            case .custom, .processor, .analysis: []
            }
        }
    }

    /// The numbers of a matched peak: its zeros, poles and gain, and its section.
    static func values(_ design: MatchedPeakDesign) -> [Double] {
        ExtremeInputTests.values(design.zeroPoleGain) + design.secondOrderSections.sections.flatMap(\.coefficients)
    }

    /// `IIRDesign` from a tolerance scheme, for a family held as an existential.
    static func scheme(
        _ family: any FilterFamily, passband: FilterResponse, stopband: FilterResponse,
        loss: Amplification, attenuation: Amplification, domain: IIRDesign.Domain
    ) throws(DSPError) -> IIRDesign {
        func open(_ family: some FilterFamily) throws(DSPError) -> IIRDesign {
            try IIRDesign(family, passband: passband, stopband: stopband, maximumLoss: loss, minimumAttenuation: attenuation, domain: domain)
        }
        return try open(family)
    }

    /// The four families with an order estimate.
    static let families: [any FilterFamily] = [
        ButterworthFamily(), Chebyshev1Family(ripple: .decibels(1)), Chebyshev2Family(stopband: .decibels(40)),
        EllipticFamily(ripple: .decibels(1), stopband: .decibels(40)),
    ]

    /// A tolerance scheme of each kind: its pass-band and stop-band edges in hertz, and the
    /// response its edges make.
    static let kinds: [(name: String, pass: [Double], stop: [Double], response: @Sendable ([Double]) -> FilterResponse)] = [
        ("low-pass", [1_000], [2_000], { .lowPass(cutoff: $0[0]) }),
        ("high-pass", [2_000], [1_000], { .highPass(cutoff: $0[0]) }),
        ("band-pass", [1_000, 2_000], [500, 4_000], { .bandPass(from: $0[0], to: $0[1]) }),
        ("band-stop", [500, 4_000], [1_000, 2_000], { .bandStop(from: $0[0], to: $0[1]) }),
    ]

    // MARK: WP-418c: the order from a tolerance scheme

    /// Each edge, the loss and the attenuation of a scheme of each kind, for the four families
    /// with an order estimate, analog and digital; in the digital domain an edge at the Nyquist
    /// frequency as well (0 Hz is among the doubles).
    @Test func theSchemeInitialisersOfIIRDesignRefuseOrDesign() {
        let names: Set<String> = ["passband", "stopband", "maximumLoss", "minimumAttenuation", "sampleRate"]
        for family in Self.families {
            for domain in [IIRDesign.Domain.analog, .digital(sampleRate: Self.rate)] {
                let isDigital = domain != .analog
                for kind in Self.kinds {
                    func design(_ pass: [Double], _ stop: [Double], loss: Amplification = .decibels(1), attenuation: Amplification = .decibels(40)) throws(DSPError) -> [Double] {
                        let found = try Self.scheme(family, passband: kind.response(pass), stopband: kind.response(stop), loss: loss, attenuation: attenuation, domain: domain)
                        return ExtremeInputTests.values(found.zeroPoleGain) + found.response.edges
                    }
                    let label = "\(type(of: family)), \(kind.name), \(isDigital ? "digital" : "analog")"
                    for value in Self.doubles + (isDigital ? [Self.rate / 2] : []) {
                        for index in kind.pass.indices {
                            var edges = kind.pass
                            edges[index] = value
                            Self.expect("\(label), pass-band edge \(index) at \(value)", value, parameter: "passband", names: names) { () throws(DSPError) -> [Double] in
                                try design(edges, kind.stop)
                            }
                        }
                        for index in kind.stop.indices {
                            var edges = kind.stop
                            edges[index] = value
                            Self.expect("\(label), stop-band edge \(index) at \(value)", value, parameter: "stopband", names: names) { () throws(DSPError) -> [Double] in
                                try design(kind.pass, edges)
                            }
                        }
                    }
                    for value in Self.doubles {
                        for amplification in ExtremeInputTests.amplifications(value) {
                            Self.expect("\(label), loss \(amplification)", value, parameter: "maximumLoss", names: names) { () throws(DSPError) -> [Double] in
                                try design(kind.pass, kind.stop, loss: amplification)
                            }
                            Self.expect("\(label), attenuation \(amplification)", value, parameter: "minimumAttenuation", names: names) { () throws(DSPError) -> [Double] in
                                try design(kind.pass, kind.stop, attenuation: amplification)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: WP-422: the matched peak

    /// The centre, the gain, each form of the bandwidth and the rate of the design, and the
    /// centre, the gain and the bandwidth of the stage, lowered; 0 dB is the identity, whatever
    /// finite band it is given.
    @Test func theMatchedPeakRefusesOrDesigns() {
        let names: Set<String> = ["center", "gain", "bandwidth", "sampleRate"]
        let stageNames = names.union(["frequency"])
        for value in Self.doubles {
            Self.expect("MatchedPeakDesign, centre \(value) Hz", value, parameter: "center", names: names) { () throws(DSPError) -> [Double] in
                Self.values(try MatchedPeakDesign(center: value, gain: .decibels(6), bandwidth: .octaves(1), sampleRate: Self.rate))
            }
            Self.expect("MatchedPeakDesign, sample rate \(value)", value, parameter: "sampleRate", names: names) { () throws(DSPError) -> [Double] in
                Self.values(try MatchedPeakDesign(center: 1_000, gain: .decibels(6), bandwidth: .octaves(1), sampleRate: value))
            }
            Self.expect("MatchedPeak, centre \(value) Hz", value, parameter: "center", names: stageNames) { () throws(DSPError) -> [Double] in
                try Self.lowered(Pipeline { MatchedPeak(center: .hertz(value), gain: .decibels(6), bandwidth: .octaves(1)) })
            }
            for gain in ExtremeInputTests.amplifications(value) {
                Self.expect("MatchedPeakDesign, gain \(gain)", value, parameter: "gain", names: names) { () throws(DSPError) -> [Double] in
                    Self.values(try MatchedPeakDesign(center: 1_000, gain: gain, bandwidth: .octaves(1), sampleRate: Self.rate))
                }
                Self.expect("MatchedPeak, gain \(gain)", value, parameter: "gain", names: stageNames) { () throws(DSPError) -> [Double] in
                    try Self.lowered(Pipeline { MatchedPeak(center: .hertz(1_000), gain: gain, bandwidth: .octaves(1)) })
                }
            }
            for bandwidth in [Bandwidth.hertz(value), .octaves(value), .q(value)] {
                Self.expect("MatchedPeakDesign, bandwidth \(bandwidth)", value, parameter: "bandwidth", names: names) { () throws(DSPError) -> [Double] in
                    Self.values(try MatchedPeakDesign(center: 1_000, gain: .decibels(6), bandwidth: bandwidth, sampleRate: Self.rate))
                }
                Self.expect("MatchedPeak, bandwidth \(bandwidth)", value, parameter: "bandwidth", names: stageNames) { () throws(DSPError) -> [Double] in
                    try Self.lowered(Pipeline { MatchedPeak(center: .hertz(1_000), gain: .decibels(6), bandwidth: bandwidth) })
                }
                Self.expect("MatchedPeakDesign at 0 dB, bandwidth \(bandwidth)", value, parameter: "bandwidth", names: names) { () throws(DSPError) -> [Double] in
                    let flat = try MatchedPeakDesign(center: 1_000, gain: .decibels(0), bandwidth: bandwidth, sampleRate: Self.rate)
                    #expect(flat.secondOrderSections.sections == [.identity] && flat.zeroPoleGain.gain == 1, "0 dB, \(bandwidth): the identity")
                    return Self.values(flat)
                }
            }
        }
    }

    // MARK: WP-423, WP-424: the windowed sinc, and the FIR from a roll-off and from a scheme

    /// The cutoff, the edges of a band, the transition, the length, the window's parameter and
    /// the rate of the windowed sinc; the roll-off and the stop band of the design from a
    /// roll-off; each edge, the loss and the attenuation of the design from a scheme, with an
    /// edge at 0 Hz and at the Nyquist frequency.
    @Test func theFIRDesignsRefuseOrDesign() {
        let method = WindowedSincMethod()
        let byLength: Set<String> = ["cutoff", "response", "transition", "length", "window", "sampleRate"]
        let byRollOff: Set<String> = ["cutoff", "response", "rollOff", "stopband", "sampleRate"]
        let byScheme: Set<String> = ["passband", "stopband", "maximumLoss", "minimumAttenuation", "sampleRate"]
        for length in Self.integers {
            Self.expect("windowed sinc, length \(length)", nil, parameter: "length", names: byLength) { () throws(DSPError) -> [Double] in
                try FIRDesign(method, .lowPass(cutoff: 1_000), length: length, sampleRate: Self.rate).taps
            }
        }
        for value in Self.doubles {
            let responses: [(String, FilterResponse)] = [
                ("cutoff", .lowPass(cutoff: value)), ("cutoff", .highPass(cutoff: value)),
                ("response", .bandPass(from: value, to: 2_000)), ("response", .bandStop(from: 500, to: value)),
            ]
            for (parameter, response) in responses {
                Self.expect("windowed sinc, \(response)", value, parameter: parameter, names: byLength) { () throws(DSPError) -> [Double] in
                    try FIRDesign(method, response, length: 31, sampleRate: Self.rate).taps
                }
                Self.expect("FIR from a roll-off, \(response)", value, parameter: parameter, names: byRollOff) { () throws(DSPError) -> [Double] in
                    try FIRDesign(method, response, rollOff: .decibelsPerOctave(48), stopband: .decibels(60), sampleRate: Self.rate).taps
                }
            }
            Self.expect("windowed sinc, transition \(value) Hz", value, parameter: "transition", names: byLength) { () throws(DSPError) -> [Double] in
                try FIRDesign(method, .lowPass(cutoff: 1_000), length: 31, transition: value, sampleRate: Self.rate).taps
            }
            Self.expect("windowed sinc, Kaiser β \(value)", value, parameter: "window", names: byLength) { () throws(DSPError) -> [Double] in
                try FIRDesign(WindowedSincMethod(window: .kaiser(beta: value)), .lowPass(cutoff: 1_000), length: 31, sampleRate: Self.rate).taps
            }
            Self.expect("windowed sinc, sample rate \(value)", value, parameter: "sampleRate", names: byLength) { () throws(DSPError) -> [Double] in
                try FIRDesign(method, .lowPass(cutoff: 1_000), length: 31, sampleRate: value).taps
            }
            for slope in [RollOff.decibelsPerOctave(value), .decibelsPerDecade(value)] {
                Self.expect("FIR from a roll-off of \(slope)", value, parameter: "rollOff", names: byRollOff) { () throws(DSPError) -> [Double] in
                    try FIRDesign(method, .lowPass(cutoff: 1_000), rollOff: slope, stopband: .decibels(60), sampleRate: Self.rate).taps
                }
            }
            for amplification in ExtremeInputTests.amplifications(value) {
                Self.expect("FIR from a roll-off, stop band \(amplification)", value, parameter: "stopband", names: byRollOff) { () throws(DSPError) -> [Double] in
                    try FIRDesign(method, .lowPass(cutoff: 1_000), rollOff: .decibelsPerOctave(480), stopband: amplification, sampleRate: Self.rate).taps
                }
                Self.expect("FIR from a scheme, loss \(amplification)", value, parameter: "maximumLoss", names: byScheme) { () throws(DSPError) -> [Double] in
                    try FIRDesign(method, passband: .lowPass(cutoff: 1_000), stopband: .lowPass(cutoff: 2_000), maximumLoss: amplification, minimumAttenuation: .decibels(60), sampleRate: Self.rate).taps
                }
                Self.expect("FIR from a scheme, attenuation \(amplification)", value, parameter: "minimumAttenuation", names: byScheme) { () throws(DSPError) -> [Double] in
                    try FIRDesign(method, passband: .lowPass(cutoff: 1_000), stopband: .lowPass(cutoff: 2_000), maximumLoss: .decibels(1), minimumAttenuation: amplification, sampleRate: Self.rate).taps
                }
            }
        }
        for value in Self.doubles + [Self.rate / 2] {
            for kind in Self.kinds {
                for index in kind.pass.indices {
                    var edges = kind.pass
                    edges[index] = value
                    Self.expect("FIR from a scheme, \(kind.name), pass-band edge \(index) at \(value)", value, parameter: "passband", names: byScheme) { () throws(DSPError) -> [Double] in
                        try FIRDesign(method, passband: kind.response(edges), stopband: kind.response(kind.stop), maximumLoss: .decibels(1), minimumAttenuation: .decibels(60), sampleRate: Self.rate).taps
                    }
                }
                for index in kind.stop.indices {
                    var edges = kind.stop
                    edges[index] = value
                    Self.expect("FIR from a scheme, \(kind.name), stop-band edge \(index) at \(value)", value, parameter: "stopband", names: byScheme) { () throws(DSPError) -> [Double] in
                        try FIRDesign(method, passband: kind.response(kind.pass), stopband: kind.response(edges), maximumLoss: .decibels(1), minimumAttenuation: .decibels(60), sampleRate: Self.rate).taps
                    }
                }
            }
        }
    }

    /// Found by D7.5's test and fixed (a refusal under a name the entry has no argument for, of
    /// the kind of D7.4): the search for a length asked the method for one decibel more on each
    /// try, and past 1 000 dB, the most an attenuation can be, the method refused the request as
    /// `attenuation`, which neither FIR initialiser has; and the design from a roll-off named a
    /// stop band no length reaches `minimumAttenuation`, an argument of the scheme only. Now the
    /// search stops at 1 000 dB, the scheme names `minimumAttenuation` and the roll-off
    /// `stopband`, in the initialisers and in the stages.
    @Test func anAttenuationNoLengthReachesIsRefusedUnderItsOwnName() {
        let hann = WindowedSincMethod(window: .hann)
        let cases: [(String, String, () throws -> Void)] = [
            ("FIRDesign from a scheme, 1 000 dB", "minimumAttenuation", {
                _ = try FIRDesign(.windowedSinc(), passband: .lowPass(cutoff: 1_000), stopband: .lowPass(cutoff: 2_000),
                                  maximumLoss: .decibels(1), minimumAttenuation: .decibels(1_000), sampleRate: 48_000)
            }),
            ("FIRDesign from a roll-off, 1 000 dB", "stopband", {
                _ = try FIRDesign(.windowedSinc(), .lowPass(cutoff: 1_000), rollOff: .decibelsPerOctave(400), stopband: .decibels(1_000), sampleRate: 48_000)
            }),
            ("FIRDesign from a roll-off, a Hann window at 80 dB", "stopband", {
                _ = try FIRDesign(hann, .lowPass(cutoff: 1_000), rollOff: .decibelsPerOctave(80), stopband: .decibels(80), sampleRate: 48_000)
            }),
            ("LowPass from a roll-off, a Hann window at 80 dB", "stopband", {
                _ = try loweredKernels(Pipeline { LowPass(hann, cutoff: .hertz(1_000), rollOff: .decibelsPerOctave(80), stopband: .decibels(80)) })
            }),
            ("BandStop from a roll-off, 1 000 dB", "stopband", {
                _ = try loweredKernels(Pipeline { BandStop(.windowedSinc(), from: .hertz(500), to: .hertz(16_000), rollOff: .decibelsPerOctave(500), stopband: .decibels(1_000)) })
            }),
            ("LowPass from a scheme, 1 000 dB", "minimumAttenuation", {
                _ = try loweredKernels(Pipeline { LowPass(.windowedSinc(), passband: .hertz(1_000), stopband: .hertz(2_000), maximumLoss: .decibels(1), minimumAttenuation: .decibels(1_000)) })
            }),
        ]
        for (name, parameter, body) in cases {
            let error = thrownError(body)
            #expect(error?.invalidParameterName == parameter, "\(name): \(String(describing: error))")
        }
    }

    /// Found by the cases of this suite and fixed, each a refusal under a name the entry has no
    /// argument for, or under the name of another of its arguments (of the kind of D7.4): a
    /// denominator coefficient of a section that is not finite was refused as `b`; a section
    /// that leaves the range of a double, divided by its first denominator coefficient or with a
    /// zero beyond that range, as `sections`, the argument of a cascade; a shelf whose slope or
    /// gain gives a coefficient beyond that range as `sections`; and a maximum loss whose ripple
    /// a double cannot hold beside unity as `attenuation`, the argument of the method the
    /// search asks. What stays within range still resolves.
    @Test func aRefusalNamesTheArgumentThatHoldsTheValue() {
        let cases: [(String, String, () throws -> Void)] = [
            ("Section(b: [1], a: [1, .nan])", "a", {
                _ = try IIRSystem { Section(b: [1], a: [1, .nan]) }.zeroPoleGain(sampleRate: 48_000)
            }),
            ("Section(b: [.infinity], a: [1])", "b", {
                _ = try IIRSystem { Section(b: [.infinity], a: [1]) }.zeroPoleGain(sampleRate: 48_000)
            }),
            ("Section(b: [1], a: [5e-324, -0.5, 0.25])", "a", {
                _ = try IIRSystem { Section(b: [1], a: [5e-324, -0.5, 0.25]) }.zeroPoleGain(sampleRate: 48_000)
            }),
            ("Section(b: [5e-324, 0.5, 0.25], a: [1, -0.5])", "b", {
                _ = try IIRSystem { Section(b: [5e-324, 0.5, 0.25], a: [1, -0.5]) }.zeroPoleGain(sampleRate: 48_000)
            }),
            ("Filter of Section(b: [1], a: [5e-324])", "a", {
                _ = try loweredKernels(Pipeline { Filter(IIRSystem { Section(b: [1], a: [5e-324]) }) })
            }),
            ("LowShelf, a slope of 5e-324", "slope", {
                _ = try loweredKernels(Pipeline { LowShelf(midpoint: .hertz(1_000), gain: .decibels(6), slope: .slope(5e-324)) })
            }),
            ("EqualizerDesign.highShelf, a quality factor of 5e-324", "slope", {
                _ = try EqualizerDesign.highShelf(midpoint: 1_000, gain: .decibels(6), slope: .q(5e-324), sampleRate: 48_000)
            }),
            ("HighShelf, a gain of ×1.8e308", "gain", {
                _ = try loweredKernels(Pipeline { HighShelf(midpoint: .hertz(1_000), gain: .linear(.greatestFiniteMagnitude)) })
            }),
            ("EqualizerDesign.highShelf, a gain of ×1.8e308", "gain", {
                _ = try EqualizerDesign.highShelf(midpoint: 1_000, gain: .linear(.greatestFiniteMagnitude), sampleRate: 48_000)
            }),
            ("FIRDesign from a scheme, a loss of 1e-300 dB", "maximumLoss", {
                _ = try FIRDesign(.windowedSinc(), passband: .lowPass(cutoff: 1_000), stopband: .lowPass(cutoff: 2_000),
                                  maximumLoss: .decibels(1e-300), minimumAttenuation: .decibels(60), sampleRate: 48_000)
            }),
            ("LowPass from a scheme, a loss of 1e-300 dB", "maximumLoss", {
                _ = try loweredKernels(Pipeline {
                    LowPass(.windowedSinc(), passband: .hertz(1_000), stopband: .hertz(2_000), maximumLoss: .decibels(1e-300), minimumAttenuation: .decibels(60))
                })
            }),
            ("DifferenceEquation(b: [1], a: [1, .nan])", "a", {
                _ = try DifferenceEquation(b: [1], a: [1, .nan]).zeroPoleGain(sampleRate: 48_000)
            }),
            ("DifferenceEquation(b: [1], a: [])", "a", {
                _ = try DifferenceEquation(b: [1], a: []).zeroPoleGain(sampleRate: 48_000)
            }),
            ("DifferenceEquation(b: [1, 0.5], a: [5e-324, 0.5])", "a", {
                _ = try IIRSystem { DifferenceEquation(b: [1, 0.5], a: [5e-324, 0.5]) }.zeroPoleGain(sampleRate: 48_000)
            }),
            ("DifferenceEquation(b: [5e-324, 0.5, 0.25], a: [1, -0.5])", "b", {
                _ = try IIRSystem { DifferenceEquation(b: [5e-324, 0.5, 0.25], a: [1, -0.5]) }.zeroPoleGain(sampleRate: 48_000)
            }),
            ("DifferenceEquation(b: [5e-324, 0.5, 0.25, 0.125], a: [1, -0.5])", "b", {
                _ = try DifferenceEquation(b: [5e-324, 0.5, 0.25, 0.125], a: [1, -0.5]).zeroPoleGain(sampleRate: 48_000)
            }),
            ("DifferenceEquation of degree 3 whose finder finds no finite zero", "b", {
                _ = try DifferenceEquation(b: [1, 0.5, 0.25, 0.125], a: [1, -0.5], rootFinder: NonFiniteFinder(degree: 3)).zeroPoleGain(sampleRate: 48_000)
            }),
            ("DifferenceEquation of degree 2 whose finder finds no finite pole", "a", {
                _ = try DifferenceEquation(b: [0, 0, 1], a: [1, -0.5, 0.25], rootFinder: NonFiniteFinder(degree: 2)).zeroPoleGain(sampleRate: 48_000)
            }),
            ("Taps of DifferenceEquation(b: [1], a: [5e-324])", "a", {
                _ = try FIRSystem { DifferenceEquation(b: [1], a: [5e-324]) }.taps(sampleRate: 48_000)
            }),
        ]
        for (name, parameter, body) in cases {
            let error = thrownError(body)
            #expect(error?.invalidParameterName == parameter, "\(name): \(String(describing: error))")
        }
        // A zero far out but within range, and a shelf of 100 dB, still resolve.
        #expect(thrownError { _ = try IIRSystem { Section(b: [1e-300, 0.5], a: [1]) }.zeroPoleGain(sampleRate: 48_000) } == nil)
        #expect(thrownError { _ = try EqualizerDesign.highShelf(midpoint: 1_000, gain: .decibels(100), sampleRate: 48_000) } == nil)
    }

    // MARK: WP-428b: the figures of an analysis

    /// Every figure in decibels of an analysis of taps that are zero, of the identity as taps
    /// and as a section, and of a system whose single-precision run deviates by nothing is
    /// finite; the deviation and the levels are at least −160 dB, the round-off figures at
    /// least −400 dB, the floor that figure has (a unit gain in double precision is at −319 dB).
    @Test func everyFigureInDecibelsIsFiniteAndAtLeastItsFloor() throws {
        let reports: [(String, SystemAnalysis)] = [
            ("FIRSystem { Taps([0]) }", try SystemAnalysis.analyse(FIRSystem { Taps([0]) }, sampleRate: Self.rate)),
            ("FIRSystem { Taps([1]) }", try SystemAnalysis.analyse(FIRSystem { Taps([1]) }, sampleRate: Self.rate)),
            ("IIRSystem { Section(b: [1]) }", try SystemAnalysis.analyse(IIRSystem { Section(b: [1]) }, sampleRate: Self.rate)),
            ("IIRSystem { Section(b: [0.5]) }, a deviation of 0", try SystemAnalysis.analyse(IIRSystem { Section(b: [0.5]) }, sampleRate: Self.rate)),
        ]
        for (name, report) in reports {
            var floored: [(String, Double)] = []
            if let deviation = report.singleVersusDoubleDeviation { floored.append(("single against double", deviation)) }
            let levels = try report.magnitudeResponse(at: [.hertz(0), .hertz(1_000), .hertz(23_999), .hertz(24_000)], in: .decibels)
            floored += levels.map { ("level", $0) }
            for (figure, value) in floored {
                #expect(value.isFinite && value >= DSP.decibelFloor, "\(name): \(figure) is \(value) dB")
            }
            for precision in [BiquadPrecision.single, .double, .automatic] {
                guard let roundOff = report.roundOffNoiseGain(precision: precision) else { continue }
                #expect(roundOff.isFinite && roundOff >= -400, "\(name): round-off, \(precision), is \(roundOff) dB")
            }
        }
        // A deviation of nothing is the floor, not −∞; taps of zero are at the floor everywhere.
        #expect(reports[3].1.singleVersusDoubleDeviation == DSP.decibelFloor)
        #expect(try reports[0].1.magnitudeResponse(at: [.hertz(0), .hertz(12_000)], in: .decibels) == [DSP.decibelFloor, DSP.decibelFloor])
    }

    // MARK: WP-431a, WP-431c (GB-4): the response values and the elements of a system

    /// The four response values over an IIR family and over an FIR method with an edge made
    /// extreme, at 0 Hz and at the Nyquist frequency among them (the DC edge).
    @Test func theResponseValuesRefuseOrDesign() {
        let names: Set<String> = ["frequency", "cutoff", "response", "from", "to", "family", "method", "sampleRate", "order", "length"]
        for value in Self.doubles + [Self.rate / 2] {
            let edge = Frequency.hertz(value)
            let designs: [(String, () throws -> [Double])] = [
                ("Butterworth LowPass, cutoff", { () throws -> [Double] in ExtremeInputTests.values(try LowPass(.butterworth, cutoff: edge, order: 2).zeroPoleGain(sampleRate: Self.rate)) }),
                ("Butterworth HighPass, cutoff", { () throws -> [Double] in ExtremeInputTests.values(try HighPass(.butterworth, cutoff: edge, order: 2).zeroPoleGain(sampleRate: Self.rate)) }),
                ("Butterworth BandPass, lower edge", { () throws -> [Double] in ExtremeInputTests.values(try BandPass(.butterworth, from: edge, to: .hertz(2_000), order: 2).zeroPoleGain(sampleRate: Self.rate)) }),
                ("Butterworth BandStop, upper edge", { () throws -> [Double] in ExtremeInputTests.values(try BandStop(.butterworth, from: .hertz(500), to: edge, order: 2).zeroPoleGain(sampleRate: Self.rate)) }),
                ("windowed-sinc LowPass, cutoff", { () throws -> [Double] in try LowPass(.windowedSinc(), cutoff: edge, length: 31).taps(sampleRate: Self.rate) }),
                ("windowed-sinc HighPass, cutoff", { () throws -> [Double] in try HighPass(.windowedSinc(), cutoff: edge, length: 31).taps(sampleRate: Self.rate) }),
                ("windowed-sinc BandPass, lower edge", { () throws -> [Double] in try BandPass(.windowedSinc(), from: edge, to: .hertz(2_000), length: 31).taps(sampleRate: Self.rate) }),
                ("windowed-sinc BandStop, upper edge", { () throws -> [Double] in try BandStop(.windowedSinc(), from: .hertz(500), to: edge, length: 31).taps(sampleRate: Self.rate) }),
            ]
            for (name, body) in designs {
                Self.expect("\(name) at \(value) Hz", value, parameter: "frequency", names: names, untyped: body)
            }
        }
    }

    /// An `IIRSystem` of one element, each coefficient of a `Section`, each root of a `Zero`,
    /// a `Pole` and a `ZeroPoleGain`, and the gain of a `ZeroPoleGain` made extreme; a length
    /// of 1: `Section(b: [x])` and `Taps([x])`.
    @Test func theElementsOfASystemRefuseOrResolve() {
        let names: Set<String> = ["b", "a", "zero", "pole", "taps", "element 0", "gain", "system"]
        func resolve(_ system: IIRSystem) throws(DSPError) -> [Double] {
            try ExtremeInputTests.values(system.zeroPoleGain(sampleRate: Self.rate)) + system.secondOrderSections(sampleRate: Self.rate).sections.flatMap(\.coefficients)
        }
        for value in Self.doubles {
            Self.expect("Section(b: [\(value)])", value, parameter: "b", names: names) { () throws(DSPError) -> [Double] in
                try resolve(IIRSystem { Section(b: [value]) })
            }
            for index in 0 ..< 3 {
                var b = [1.0, 0.5, 0.25]
                b[index] = value
                Self.expect("Section(b: \(b), a: [1, -0.5])", value, parameter: "b", names: names) { () throws(DSPError) -> [Double] in
                    try resolve(IIRSystem { Section(b: b, a: [1, -0.5]) })
                }
                var a = [1.0, -0.5, 0.25]
                a[index] = value
                Self.expect("Section(b: [1], a: \(a))", value, parameter: "a", names: names) { () throws(DSPError) -> [Double] in
                    try resolve(IIRSystem { Section(b: [1], a: a) })
                }
                Self.expect("DifferenceEquation(b: \(b), a: [1, -0.5])", value, parameter: "b", names: names) { () throws(DSPError) -> [Double] in
                    try resolve(IIRSystem { DifferenceEquation(b: b, a: [1, -0.5]) })
                }
                Self.expect("DifferenceEquation(b: [1], a: \(a))", value, parameter: "a", names: names) { () throws(DSPError) -> [Double] in
                    try resolve(IIRSystem { DifferenceEquation(b: [1], a: a) })
                }
            }
            for root in [Complex(value), Complex(0.5, value), Complex(value, 0.5)] {
                let pair = root.imaginary == 0 ? [root] : [root, root.conjugate]
                Self.expect("Zero(at: \(root))", value, parameter: "zero", names: names) { () throws(DSPError) -> [Double] in
                    try resolve(IIRSystem { Zero(at: root) })
                }
                Self.expect("Pole(at: \(root))", value, parameter: "pole", names: names) { () throws(DSPError) -> [Double] in
                    try resolve(IIRSystem { Pole(at: root) })
                }
                Self.expect("ZeroPoleGain with zeros at \(pair)", value, parameter: "element 0", names: names) { () throws(DSPError) -> [Double] in
                    try resolve(IIRSystem { ZeroPoleGain(zeros: pair, poles: [], gain: 1, domain: .digital) })
                }
                Self.expect("ZeroPoleGain with poles at \(pair)", value, parameter: "element 0", names: names) { () throws(DSPError) -> [Double] in
                    try resolve(IIRSystem { ZeroPoleGain(zeros: [], poles: pair, gain: 1, domain: .digital) })
                }
            }
            Self.expect("ZeroPoleGain with a gain of \(value)", value, parameter: "element 0", names: names) { () throws(DSPError) -> [Double] in
                try resolve(IIRSystem { ZeroPoleGain(zeros: [Complex(0.5)], poles: [Complex(-0.5)], gain: value, domain: .digital) })
            }
            Self.expect("Taps([\(value)])", value, parameter: "taps", names: names) { () throws(DSPError) -> [Double] in
                try FIRSystem { Taps([value]) }.taps(sampleRate: Self.rate)
            }
        }
    }

    // MARK: WP-432a … c: the filter, equaliser and FIR response stages, lowered

    /// Each frequency, gain, bandwidth, slope, order and length of the response and equaliser
    /// stages, lowered as a plan lowers them.
    @Test func theResponseAndEqualiserStagesRefuseOrLower() {
        let names: Set<String> = ["frequency", "cutoff", "response", "from", "to", "passband", "stopband", "order", "rollOff", "length",
                                  "transition", "maximumLoss", "minimumAttenuation", "center", "midpoint", "gain", "bandwidth", "slope",
                                  "family", "method", "sampleRate"]
        for order in Self.integers {
            let stages: [(String, String, () throws -> [Double])] = [
                ("LowPass, Butterworth", "order", { () throws -> [Double] in try Self.lowered(Pipeline { LowPass(.butterworth, cutoff: .hertz(1_000), order: order) }) }),
                ("BandPass, elliptic", "order", { () throws -> [Double] in try Self.lowered(Pipeline { BandPass(.elliptic(ripple: .decibels(1), stopband: .decibels(40)), from: .hertz(500), to: .hertz(2_000), order: order) }) }),
                ("BandBoost", "order", { () throws -> [Double] in try Self.lowered(Pipeline { BandBoost(center: .hertz(1_000), gain: .decibels(6), bandwidth: .octaves(1), order: order) }) }),
                ("LowPass, windowed sinc", "length", { () throws -> [Double] in try Self.lowered(Pipeline { LowPass(.windowedSinc(), cutoff: .hertz(1_000), length: order) }) }),
                ("BandStop, least squares", "length", { () throws -> [Double] in try Self.lowered(Pipeline { BandStop(.leastSquares, from: .hertz(500), to: .hertz(2_000), transition: .hertz(200), length: order) }) }),
            ]
            for (name, parameter, body) in stages {
                Self.expect("\(name), \(parameter) \(order)", nil, parameter: parameter, names: names, untyped: body)
            }
        }
        for value in Self.doubles {
            let frequency = Frequency.hertz(value)
            let stages: [(String, String, () throws -> [Double])] = [
                ("LowPass, Chebyshev I, cutoff", "cutoff", { () throws -> [Double] in try Self.lowered(Pipeline { LowPass(.chebyshev1(ripple: .decibels(1)), cutoff: frequency, order: 4) }) }),
                ("HighPass, Bessel, cutoff", "cutoff", { () throws -> [Double] in try Self.lowered(Pipeline { HighPass(.bessel(), cutoff: frequency, order: 4) }) }),
                ("BandPass, Butterworth, lower edge", "from", { () throws -> [Double] in try Self.lowered(Pipeline { BandPass(.butterworth, from: frequency, to: .hertz(2_000), order: 2) }) }),
                ("BandStop, Chebyshev II, upper edge", "to", { () throws -> [Double] in try Self.lowered(Pipeline { BandStop(.chebyshev2(stopband: .decibels(40)), from: .hertz(500), to: frequency, order: 2) }) }),
                ("LowPass, Butterworth from a scheme, pass-band edge", "passband", { () throws -> [Double] in try Self.lowered(Pipeline { LowPass(.butterworth, passband: frequency, stopband: .hertz(2_000), maximumLoss: .decibels(1), minimumAttenuation: .decibels(40)) }) }),
                ("HighPass, elliptic from a scheme, stop-band edge", "stopband", { () throws -> [Double] in try Self.lowered(Pipeline { HighPass(.elliptic(ripple: .decibels(1), stopband: .decibels(40)), passband: .hertz(2_000), stopband: frequency, maximumLoss: .decibels(1), minimumAttenuation: .decibels(40)) }) }),
                ("LowPass, Butterworth from a roll-off, cutoff", "cutoff", { () throws -> [Double] in try Self.lowered(Pipeline { LowPass(.butterworth, cutoff: frequency, rollOff: .decibelsPerOctave(24)) }) }),
                ("HighPass, windowed sinc, cutoff", "cutoff", { () throws -> [Double] in try Self.lowered(Pipeline { HighPass(.windowedSinc(), cutoff: frequency, length: 31) }) }),
                ("LowPass, windowed sinc, transition", "frequency", { () throws -> [Double] in try Self.lowered(Pipeline { LowPass(.windowedSinc(), cutoff: .hertz(1_000), transition: frequency, length: 31) }) }),
                ("BandPass, windowed sinc from a roll-off, upper edge", "to", { () throws -> [Double] in try Self.lowered(Pipeline { BandPass(.windowedSinc(), from: .hertz(500), to: frequency, rollOff: .decibelsPerOctave(48), stopband: .decibels(60)) }) }),
                ("LowPass, windowed sinc from a scheme, stop-band edge", "stopband", { () throws -> [Double] in try Self.lowered(Pipeline { LowPass(.windowedSinc(), passband: .hertz(1_000), stopband: frequency, maximumLoss: .decibels(1), minimumAttenuation: .decibels(60)) }) }),
                ("BandStop, windowed sinc from a scheme, pass-band edge", "passband", { () throws -> [Double] in try Self.lowered(Pipeline { BandStop(.windowedSinc(), passband: (from: frequency, to: .hertz(4_000)), stopband: (from: .hertz(1_000), to: .hertz(2_000)), maximumLoss: .decibels(1), minimumAttenuation: .decibels(60)) }) }),
                ("BandBoost, centre", "center", { () throws -> [Double] in try Self.lowered(Pipeline { BandBoost(center: frequency, gain: .decibels(6), bandwidth: .octaves(1)) }) }),
                ("LowShelf, midpoint", "midpoint", { () throws -> [Double] in try Self.lowered(Pipeline { LowShelf(midpoint: frequency, gain: .decibels(6)) }) }),
                ("HighShelf, midpoint", "midpoint", { () throws -> [Double] in try Self.lowered(Pipeline { HighShelf(midpoint: frequency, gain: .decibels(6)) }) }),
            ]
            for (name, parameter, body) in stages {
                Self.expect("\(name) \(value) Hz", value, parameter: parameter, names: names, untyped: body)
            }
            for slope in [RollOff.decibelsPerOctave(value), .decibelsPerDecade(value)] {
                Self.expect("LowPass, Butterworth, roll-off \(slope)", value, parameter: "rollOff", names: names) { () throws(DSPError) -> [Double] in
                    try Self.lowered(Pipeline { LowPass(.butterworth, cutoff: .hertz(1_000), rollOff: slope) })
                }
                Self.expect("HighPass, windowed sinc, roll-off \(slope)", value, parameter: "rollOff", names: names) { () throws(DSPError) -> [Double] in
                    try Self.lowered(Pipeline { HighPass(.windowedSinc(), cutoff: .hertz(1_000), rollOff: slope, stopband: .decibels(60)) })
                }
                Self.expect("BandBoost, roll-off \(slope)", value, parameter: "rollOff", names: names) { () throws(DSPError) -> [Double] in
                    try Self.lowered(Pipeline { BandBoost(center: .hertz(1_000), gain: .decibels(6), bandwidth: .octaves(1), rollOff: slope) })
                }
            }
            for amplification in ExtremeInputTests.amplifications(value) {
                let entries: [(String, String, () throws -> [Double])] = [
                    ("BandBoost, gain", "gain", { () throws -> [Double] in try Self.lowered(Pipeline { BandBoost(center: .hertz(1_000), gain: amplification, bandwidth: .octaves(1)) }) }),
                    ("LowShelf, gain", "gain", { () throws -> [Double] in try Self.lowered(Pipeline { LowShelf(midpoint: .hertz(1_000), gain: amplification) }) }),
                    ("HighShelf, gain", "gain", { () throws -> [Double] in try Self.lowered(Pipeline { HighShelf(midpoint: .hertz(1_000), gain: amplification) }) }),
                    ("LowPass, windowed sinc from a roll-off, stop band", "stopband", { () throws -> [Double] in try Self.lowered(Pipeline { LowPass(.windowedSinc(), cutoff: .hertz(1_000), rollOff: .decibelsPerOctave(480), stopband: amplification) }) }),
                    ("BandPass, elliptic from a scheme, loss", "maximumLoss", { () throws -> [Double] in try Self.lowered(Pipeline { BandPass(.elliptic(ripple: .decibels(1), stopband: .decibels(40)), passband: (from: .hertz(1_000), to: .hertz(2_000)), stopband: (from: .hertz(500), to: .hertz(4_000)), maximumLoss: amplification, minimumAttenuation: .decibels(40)) }) }),
                    ("BandStop, Chebyshev I from a scheme, attenuation", "minimumAttenuation", { () throws -> [Double] in try Self.lowered(Pipeline { BandStop(.chebyshev1(ripple: .decibels(1)), passband: (from: .hertz(500), to: .hertz(4_000)), stopband: (from: .hertz(1_000), to: .hertz(2_000)), maximumLoss: .decibels(1), minimumAttenuation: amplification) }) }),
                ]
                for (name, parameter, body) in entries {
                    Self.expect("\(name) \(amplification)", value, parameter: parameter, names: names, untyped: body)
                }
            }
            for bandwidth in [Bandwidth.hertz(value), .octaves(value), .q(value)] {
                Self.expect("BandBoost, bandwidth \(bandwidth)", value, parameter: "bandwidth", names: names) { () throws(DSPError) -> [Double] in
                    try Self.lowered(Pipeline { BandBoost(center: .hertz(1_000), gain: .decibels(6), bandwidth: bandwidth) })
                }
            }
            for slope in [ShelfSlope.slope(value), .q(value)] {
                Self.expect("LowShelf, \(slope)", value, parameter: "slope", names: names) { () throws(DSPError) -> [Double] in
                    try Self.lowered(Pipeline { LowShelf(midpoint: .hertz(1_000), gain: .decibels(6), slope: slope) })
                }
                Self.expect("HighShelf, \(slope)", value, parameter: "slope", names: names) { () throws(DSPError) -> [Double] in
                    try Self.lowered(Pipeline { HighShelf(midpoint: .hertz(1_000), gain: .decibels(6), slope: slope) })
                }
            }
        }
    }

    // MARK: WP-433: the placed precision measurement

    /// The channel count (D7.6) and the block frames of the measurement at a stage's place.
    @Test func thePlacedMeasurementRefusesOrMeasures() {
        let sections = SecondOrderSections(sections: [.init(b0: 0.5, b1: 0, b2: 0, a1: -0.5, a2: 0)])
        let names: Set<String> = ["channelCount", "blockFrames"]
        for count in Self.integers {
            for accelerated in [true, false] {
                Self.expect("deviation, \(count) channels, accelerated \(accelerated)", nil, parameter: "channelCount", names: names) { () throws(DSPError) -> [Double] in
                    [try sections.singleVersusDoubleDeviation(accelerated: accelerated, channelCount: count, blockFrames: 512)]
                }
                Self.expect("deviation in blocks of \(count), accelerated \(accelerated)", nil, parameter: "blockFrames", names: names) { () throws(DSPError) -> [Double] in
                    [try sections.singleVersusDoubleDeviation(accelerated: accelerated, channelCount: 1, blockFrames: count)]
                }
                Self.expect("precision for \(count) channels, accelerated \(accelerated)", nil, parameter: "channelCount", names: names) { () throws(DSPError) -> [Double] in
                    [try sections.recommendedPrecision(accelerated: accelerated, channelCount: count, blockFrames: 512) == .double ? 1 : 0]
                }
                Self.expect("precision in blocks of \(count), three channels, accelerated \(accelerated)", nil, parameter: "blockFrames", names: names) { () throws(DSPError) -> [Double] in
                    [try sections.recommendedPrecision(accelerated: accelerated, channelCount: 3, blockFrames: count) == .double ? 1 : 0]
                }
            }
        }
    }

    // MARK: WP-434: Savitzky–Golay

    /// The window, the order and the derivative of the stage and of the offline function, and
    /// the constant an edge is continued with.
    @Test func theSavitzkyGolaySmootherRefusesOrSmooths() {
        let names: Set<String> = ["window", "polynomialOrder", "derivative", "edge"]
        let signal = TestSignal.whiteNoise(count: 64, seed: 434)
        for value in Self.integers {
            let cases: [(String, Int, Int, Int)] = [("window", value, 2, 0), ("polynomialOrder", 7, value, 0), ("derivative", 7, 2, value)]
            for (parameter, window, order, derivative) in cases {
                Self.expect("SavitzkyGolay, \(parameter) \(value)", nil, parameter: parameter, names: names) { () throws(DSPError) -> [Double] in
                    try Self.lowered(Pipeline { SavitzkyGolay(window: window, polynomialOrder: order, derivative: derivative) })
                }
                Self.expect("DSP.savitzkyGolay, \(parameter) \(value)", nil, parameter: parameter, names: names) { () throws(DSPError) -> [Double] in
                    try DSP.savitzkyGolay(signal, window: window, polynomialOrder: order, derivative: derivative).map { Double($0) }
                }
            }
        }
        for value in Self.doubles {
            Self.expect("DSP.savitzkyGolay, an edge continued with \(value)", value, parameter: "edge", names: names) { () throws(DSPError) -> [Double] in
                try DSP.savitzkyGolay(signal, window: 7, polynomialOrder: 2, edge: .constant(Float(value))).map { Double($0) }
            }
            Self.expect("SavitzkyGolay, an edge continued with \(value)", value, parameter: "edge", names: names) { () throws(DSPError) -> [Double] in
                try Self.lowered(Pipeline { SavitzkyGolay(window: 7, polynomialOrder: 2, edge: .constant(Float(value))) })
            }
        }
    }

    // MARK: WP-436, WP-438a, WP-438b: the rate changers

    /// The factor, the phase, the rejection and the share of the band of the four rate changers
    /// and of the offline functions. A rate change never names `minimumAttenuation`.
    @Test func theRateChangersRefuseOrChangeTheRate() {
        let names: Set<String> = ["factor", "phase", "rejection", "passband"]
        let signal = TestSignal.whiteNoise(count: 256, seed: 436)
        for factor in Self.integers + [DSP.maximumRateChangeFactor + 1] {
            let entries: [(String, () throws -> [Double])] = [
                ("Decimate", { () throws -> [Double] in try Self.lowered(Pipeline { Decimate(by: factor) }) }),
                ("Interpolate", { () throws -> [Double] in try Self.lowered(Pipeline { Interpolate(by: factor) }) }),
                ("Subsample", { () throws -> [Double] in try Self.lowered(Pipeline { Subsample(by: factor) }) }),
                ("Upsample", { () throws -> [Double] in try Self.lowered(Pipeline { Upsample(by: factor) }) }),
                ("DSP.decimate", { () throws -> [Double] in try DSP.decimate(signal, by: factor).map { Double($0) } }),
                ("DSP.interpolate", { () throws -> [Double] in try DSP.interpolate(signal, by: factor).map { Double($0) } }),
                ("DSP.rateChangeTaps", { () throws -> [Double] in try DSP.rateChangeTaps(by: factor) }),
            ]
            for (name, body) in entries {
                Self.expect("\(name), factor \(factor)", nil, parameter: "factor", names: names, untyped: body)
            }
        }
        for phase in Self.integers {
            Self.expect("Subsample by 4, phase \(phase)", nil, parameter: "phase", names: names) { () throws(DSPError) -> [Double] in
                try Self.lowered(Pipeline { Subsample(by: 4, phase: phase) })
            }
        }
        for value in Self.doubles {
            for rejection in ExtremeInputTests.amplifications(value) {
                let entries: [(String, () throws -> [Double])] = [
                    ("Decimate", { () throws -> [Double] in try Self.lowered(Pipeline { Decimate(by: 4, rejection: rejection) }) }),
                    ("Interpolate", { () throws -> [Double] in try Self.lowered(Pipeline { Interpolate(by: 4, rejection: rejection) }) }),
                    ("DSP.decimate", { () throws -> [Double] in try DSP.decimate(signal, by: 4, rejection: rejection).map { Double($0) } }),
                    ("DSP.interpolate", { () throws -> [Double] in try DSP.interpolate(signal, by: 4, rejection: rejection).map { Double($0) } }),
                    ("DSP.rateChangeTaps", { () throws -> [Double] in try DSP.rateChangeTaps(by: 4, rejection: rejection) }),
                ]
                for (name, body) in entries {
                    Self.expect("\(name), rejection \(rejection)", value, parameter: "rejection", names: names, untyped: body)
                }
            }
            let entries: [(String, () throws -> [Double])] = [
                ("Decimate", { () throws -> [Double] in try Self.lowered(Pipeline { Decimate(by: 4, passband: value) }) }),
                ("Interpolate", { () throws -> [Double] in try Self.lowered(Pipeline { Interpolate(by: 4, passband: value) }) }),
                ("DSP.decimate", { () throws -> [Double] in try DSP.decimate(signal, by: 4, passband: value).map { Double($0) } }),
                ("DSP.interpolate", { () throws -> [Double] in try DSP.interpolate(signal, by: 4, passband: value).map { Double($0) } }),
                ("DSP.rateChangeTaps", { () throws -> [Double] in try DSP.rateChangeTaps(by: 4, passband: value) }),
            ]
            for (name, body) in entries {
                Self.expect("\(name), share of the band \(value)", value, parameter: "passband", names: names, untyped: body)
            }
        }
    }

    // MARK: WP-437: the gain

    /// Each amount and the ramp of the gain, for every channel and per channel, lowered; and
    /// the ramp where the plan creates its kernel, which counts it in frames.
    @Test func theGainRefusesOrLowers() throws {
        let names: Set<String> = ["amount", "ramp", "channels"]
        let signal = TestSignal.whiteNoise(count: 512, seed: 437)
        let format = SignalFormat(sampleRate: Self.rate)
        for value in Self.doubles {
            for amount in ExtremeInputTests.amplifications(value) {
                // The rule judges the factor the amount states: −∞ dB is the factor 0, a mute,
                // which the stage applies as it applies `.linear(0)`; an amount whose factor is
                // not finite is refused.
                let factor = amount.linear
                Self.expect("Gain(\(amount))", factor, parameter: "amount", names: names) { () throws(DSPError) -> [Double] in
                    try Self.lowered(Pipeline { Gain(amount) })
                }
                Self.expect("Gain(channels: [\(amount), 1])", factor, parameter: "channels", names: names) { () throws(DSPError) -> [Double] in
                    try Self.lowered(Pipeline { Gain(channels: [amount, .linear(1)]) }, channelCount: 2)
                }
                Self.expect("Gain(channels: [0.5, \(amount)])", factor, parameter: "channels", names: names) { () throws(DSPError) -> [Double] in
                    try Self.lowered(Pipeline { Gain(channels: [.linear(0.5), amount]) }, channelCount: 2)
                }
            }
            Self.expect("Gain, ramp \(value) s", value, parameter: "ramp", names: names) { () throws(DSPError) -> [Double] in
                try Self.lowered(Pipeline { Gain(.decibels(-6), ramp: value) })
            }
            Self.expect("Gain(channels:), ramp \(value) s", value, parameter: "ramp", names: names) { () throws(DSPError) -> [Double] in
                try Self.lowered(Pipeline { Gain(channels: [.decibels(-6), .decibels(-3)], ramp: value) }, channelCount: 2)
            }
            Self.expect("Gain, ramp \(value) s, run", value, parameter: "ramp", names: names) { () throws(DSPError) -> [Double] in
                try Pipeline { Gain(.decibels(-6), ramp: value) }.process(signal, format: format).map { Double($0) }
            }
        }
        // −∞ dB is a mute: the factor 0, for every channel and per channel.
        #expect(try Self.lowered(Pipeline { Gain(.decibels(-.infinity)) }) == [0, 0.010])
        #expect(try Self.lowered(Pipeline { Gain(channels: [.decibels(-.infinity), .unity]) }, channelCount: 2) == [0, 1, 0.010])
    }
}

/// A root finder from outside the package that answers every polynomial of degree `degree`
/// with roots that are not finite, and leaves the others to the stock finder: what a
/// difference equation does with what its finder returns.
private struct NonFiniteFinder: PolynomialRootFinder {
    let degree: Int

    func roots(of polynomial: Polynomial) throws(DSPError) -> [Complex] {
        guard polynomial.degree == degree else { return try CompanionQRRootFinder().roots(of: polynomial) }
        return [Complex](repeating: Complex(.nan, 0), count: degree)
    }
}
