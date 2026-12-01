# Verifier report — WP-431a, lens A

| Field | Value |
|---|---|
| Package | WP-431a — Response values `LowPass`, `HighPass`, `BandPass`, `BandStop` over an IIR family or an FIR method |
| Lens | A (the first lens of "A, N") |
| Verifier | A, re-verification of M4b (agent, Opus 5.5); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (A-23) |

## What was received (VER-2)

- [x] The brief (`briefs/52-verifier-a-m4br.md`)
- [x] The specification sections it cites, and CR-018, CR-024, CR-029, CR-030, CR-038 and CR-040
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m4br-a`)
- [x] The test and lint output, produced here by running them (coverage is lens T's and was not measured)
- [x] Nothing of Verifier B; of the implementer, only the fix record `fix-cycle-1-WP-418c-440.md`, which the brief asks to be read; `audit-m4b-A.md`; my wave-2 report, read before this one replaced it

## Acceptance checks run by the verifier (VER-3)

All runs were made by me on this revision, on the simulator `ztdsp-27-vm4bra` only. Scripts, probes and oracles:
`VerifierA/` (README); logs `.build/tmp/logs/`, records `.build/va-out/`, oracle output `.build/va-py/`.

- Whole targets (`VerifierA/run-baseline.sh`): `ZTronDSPDesignTests` in Debug with `-test-iterations 3`, 437 tests in
  47 suites passed in every repetition; in Release, 437 passed; `CZTronDSPTests`, 15 passed in both.
- Gates (`VerifierA/run-gates.sh`, each exit 0): lint-bans, dependency graph, `api-digest.sh --check --build`,
  `docs.sh --audit` (2 704 declarations, none without a comment), compile-fixtures, `order-matrix.sh --check`,
  `golden.sh --check` (207 files), `golden.sh --octave` (11 of 11), `api-digest.sh --spec-map`, `ledger.sh --check`.

The acceptance (§12): "Each resolves to the design its arguments name; value semantics".

| Check | How it was run | Result |
|---|---|---|
| Each resolves to the design its arguments name | The suite "Response values (WP-431a)" in the runs above. Probe `VerifierAProbes/p431()` at 48 kHz, `python3 -I -B VerifierA/wp431_builders.py`: `LowPass(.butterworth, cutoff: 1 kHz, order: 4)`, `BandStop(Chebyshev1Family(ripple: 0.5 dB), 300 … 900 Hz, order: 3)`, `LowPass(.windowedSinc(), 4 kHz, length: 101)` and `BandPass(.leastSquares, 300 … 3 400 Hz, transition 200 Hz, length: 101)`, each resolved through a system and compared with `==` against `IIRDesign` or `FIRDesign` called directly | All four equal, bit for bit (`lowpass-iir-equal`, `bandstop-iir-equal`, `lowpass-fir-equal`, `bandpass-ls-equal`). The scheme form: `ParityTests.row07OrderEstimationThroughTheResponseStages` passes, and fails under my mutation of the order strategy (WP-435, batch b4) |
| Value semantics | The same probe (a copy reassigned); the digest `Docs/API/ZTronDSPDesign.txt` | The original still equals a fresh value and differs from the reassigned copy (`value-semantics` True). The four stages are structs, `Hashable`, `Sendable`; their public properties are `let` or computed |
| The same, for a family, an order strategy, a rounding rule and a method written outside the package (kind 5), driven through the plan compiler (`PlanCompiler.lower`, as `attach` does) | `VAExtProbes/ext()`: `VAOutsideFamily` (a Butterworth prototype written here), `VAOutsideFamilyWithOrder` with `VAOutsideOrderStrategy` (§6.3.2's estimate), `VAOutsideRounding` (always order 7), `VAOutsideMethod` (a Hann-windowed sinc with its own length estimate); `python3 -I -B VerifierA/py/sections5.py` | Family: the design equals the stock Butterworth's within 1.11·10⁻¹⁵ in magnitude; the lowered cascade's response is within 5.79·10⁻¹⁴ of the design's zeros, poles and gain (stock 5.72·10⁻¹⁴); values compare as values. Strategy: order 8 and natural edge 1 087.834 Hz, equal to the stock's; lowered within 6.25·10⁻¹⁴ (stock 6.18·10⁻¹⁴). A family without a strategy given a scheme: `DSPError` "this filter family has no order estimation: give an order or a roll-off instead of a tolerance scheme (at LowPass[0])". Rounding: `LowPass` lowers to 4 sections (order 7) and `BandBoost` to 7. Method: taps equal to `FIRDesign`'s (difference 0); latency 31 samples at 63 taps and 31.5 at 64 (environment), the design's delay; the scheme form takes the method's own length (149 taps) |

## Lens checklist (§11.5): A — API, architecture, platform

| Rule | Checked | Result |
|---|---|---|
| Names and shapes (§6.3.2–6.3.4) | The digest against the spellings; `api-digest.sh --check --build`; `compile-fixtures.sh` | Six initialisers per stage (three per family, three per method), the design first, each ending in `isActive:` (66 initialisers of 43 stage types do); 8 valid fixtures compile, 142 invalid fail with their sentences |
| Strategy (§5.3), row by row | `FilterFamily`, `FilterOrderStrategy`, `RollOffRounding`, `FIRDesignMethod`, `Window` | The first four are `public protocol`s with the stock values of the row as static members, each passed where the stage is declared; the outside conformers above work as the stock ones. `RollOffRounding` became a protocol in fix-m4a, as CR-029 item 2 decided. `Window` is Core's value, passed through `.windowedSinc(window:)`; its row belongs to Core's packages |
| Decorator (§5.5.2) | Reading; the probes above | The stages are immutable descriptions; designing happens when the plan compiler lowers them (a roll-off is turned into an order when the stage is made, and a refusal surfaces when the plan is compiled) |
| VIS-1, API-6 | The digest | Extension points are public protocols; values are structs. A tolerance scheme is plain labelled arguments, not a specification object |
| Typed throws, signatures | The digest | 164 `throws(DSPError)` in the target's digest, none untyped. The only signature change of the fix cycles here is `rounding: some RollOffRounding` (CR-029 item 2) |
| Concurrency, platform | `grep` of the target | `Sendable` and `Hashable`; no `import UIKit`, `import Combine`, `AnyView`, `@unchecked Sendable`, `open class`; iOS 15 floor (`Package.swift:31`), nothing that needs `@available` |
| VIS-2 | `docs.sh --audit` passes (context only); every public member read by hand with `VerifierA/py/vis2_scan.py` and `vis2_judge.py` | **A-23**. Stored `let` constants are not counted: the audit of M4a's re-verification graded `ZeroPoleGain`'s initialiser and computed members, not its stored constants with the same comment (`audit-m4ar-B.md`, B-7) |

**Precision.** Not this lens's (lens N of WP-431a is Verifier B's).

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-23 | VIS-2 (`ZTronDSP-SPEC.md:961`): "Every public symbol is documented with its threading contract: which context may call it, and whether it may allocate" | `Sources/ZTronDSPDesign/Stages/ResponseStages.swift:215`, `:421`, `:641`, `:859` (`dependsOnSampleRate` of `LowPass`, `HighPass`, `BandPass`, `BandStop`) | Each says "Usable on any thread" and nothing on allocation. The types' statement covers creating a stage ("creating one allocates, to keep its edges in a list") and designing ("Designing, which allocates, happens when the stage is resolved or lowered"), not reading this property | **Blocking** (graded as every VIS-2 omission of this batch) |

The comments are unchanged since the initial commit; my wave-2 report read the context half only and missed them.
What would resolve A-23: a clause on allocation in each comment ("it does not allocate"), or a statement on the type
that covers its members.

Backlog: none.

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| — (no finding of wave 2 against this package; the audit named no gap) | — | — | — |
| B-5 (coverage; fixed by fix-m4a, D11.5) | No | Nothing broken in this lens's domain | — |
| GA-1, GB-4 (7.8): `theResponseValuesRefuseOrDesign`; F-A … F-E, the refusals under a name the entry has no argument for | No | Nothing broken in this lens's domain: the refusals are typed and name an argument of the initialiser | The test passes in Debug ×3 and Release |
| Other cycles' changes in this package's files | No | `ResponseStages.swift` was changed by m9-docs (documentation), fix-m4a (the rounding rule as a protocol, applied when the stage is made; CR-030's skirt text) and fix-m4b (D1: the latency of an even FIR); `ResponseCore.swift` by m9-docs and fix-m4a; `RollOff.swift` (Core) by m9-docs, fix-m1 and fix-m4a. Nothing broken in this lens's domain apart from A-23, which the comments had before | The outside rounding rule reaches the design (above); the digest is current |

## Change requests filed (FIX-4)

None.
