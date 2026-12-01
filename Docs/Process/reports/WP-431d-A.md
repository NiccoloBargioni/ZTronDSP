# Verifier report — WP-431d, lens A

| Field | Value |
|---|---|
| Package | WP-431d — `FIRSystem { }`: `Taps`, `Zero`, `LeastSquares`, the FIR design values |
| Lens | A (the first lens of "A, N") |
| Verifier | A, re-verification of M4b (agent, Opus 5.5); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (A-26; A-B8 of wave 2 is settled) |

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

The acceptance (§12): "Builder fixtures; a pole away from the origin is rejected".

| Check | How it was run | Result |
|---|---|---|
| Builder fixtures | `compile-fixtures.sh` in the gates; the suite "FIRSystem (WP-431d)" in the runs above | 8 valid fixtures compile (`Taps`, an FIR `LowPass`, a `Zero` under `if`, `Taps` in a `for` loop, `LeastSquares`, `Filter(comb, isActive: <Binding>)`); the 142 invalid fail with their sentences, among them `DesignIIRSystemInAnFIRSystem` and `DesignEqualizerInAnFIRSystem` ("An FIRSystem holds FIR elements") |
| A pole away from the origin is rejected | Probe `VerifierAProbes/p431()` at 48 kHz, one-element systems resolved with `taps(sampleRate:)`; `python3 -I -B VerifierA/wp431_builders.py` | Rejected, `invalidParameter`: `Pole(at: 0.5)` and `Pole(at: 10⁻³⁰⁰)` on `pole` ("an FIR system has no pole away from the origin, and this one lies at 0.5 + 0.0j: put it in an IIRSystem"); `Section(b: [1], a: [1, −0.5])` and `DifferenceEquation(b: [1], a: [1, 0.3])` on `a`; `LowPass(…, isActive: false)` on `isActive`. Accepted: `Pole(at: 0)`, now the factor 1, taps [1] (D4); `Section(b: [1, 0.5])`, [1, 0.5, 0]; `Zero(at: 0.5 + 0.5j)`, [1, −1, 0.5] with the conjugate |
| An element and a method written outside the package (kind 5), through the plan compiler | `VAExtProbes/ext()`; `VAProbes5/anOutsideFIRElementLowered()` | `VAOutsideFIRElement` gives its taps [0.1, 0.2, 0.4, 0.2, 0.1], lowered to an FIR kernel of those taps (in single precision) with latency 2 samples (4.17·10⁻⁵ s), and its impulse response is the taps; `VAOutsideBothElement` gives [1, 0.5, 0.25] in an `FIRSystem` and its zeros and poles in an `IIRSystem`; an outside `FIRDesignMethod` in an `FIRSystem` gives the taps of `FIRDesign` with that method |
| NUM-1 grid (kind 1) | `Taps` values through the analysis (`VAGridProbes/g428b()`, WP-428b); `LeastSquares` (`VAGridProbes/g425()`, WP-425) | Refused by name or designed. Two inherited findings are reached through this package, below |
| `Int` traps | traps `leastSquaresElementLength` at `Int.max`, `Int.min`, 0, −1 (each in its own process, with a control) | No process stopped; refused "length: a least-squares design has an odd number of taps between 1 and 4095" |

## Lens checklist (§11.5): A — API, architecture, platform

| Rule | Checked | Result |
|---|---|---|
| Names and shapes (§6.3.3, §6.3.7) | The digest; `api-digest.sh --check --build` | `Taps(_:)`; `LeastSquares(length:bands:desired:weights:)`; `Zero` as in `IIRSystem`; `FIRSystem(@FIRSystemBuilder _:)` with the six build functions. `FIRSystem.elementCount` and `isLinearPhase` are now in CR-018 item 11 |
| Strategy (§5.3), row by row | `FIRDesignMethod` (through the FIR response values); `FIRSystemElement` | Both `public protocol`s; the outside conformers work (above) |
| Decorator (§5.5.2) | Reading; the probes | An immutable description, resolved when analysed or lowered; direct below the crossover and partitioned from it (WP-432c) |
| VIS-1, API-6 | The digest | Protocols for the extension points, structs with `let` content; no settings object |
| Typed throws, signatures | The digest | `DSPError` throughout; no member made throwing by the fix cycles |
| Concurrency, platform | `grep` | `Sendable`, `Hashable`; no UIKit, Combine, `AnyView`, `@unchecked`; iOS 15 |
| VIS-2 | Every public member read by hand (`VerifierA/py/vis2_scan.py`, `vis2_judge.py`); stored `let` constants not counted, as in WP-431a | **A-26** |

**Precision.** Not this lens's.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-26 | VIS-2 (`ZTronDSP-SPEC.md:961`) | `Sources/ZTronDSPDesign/Systems/SystemElements.swift:487`, `:500` (`Taps.init`, `dependsOnSampleRate`), `:535`, `:566` (`LeastSquares.init`, `dependsOnSampleRate`); `Systems/FIRSystem.swift:97` (`elementCount`), `:142` (`dependsOnSampleRate`), `:173` (`domain`); and `Zero`'s five members, listed under WP-431c's A-25, since §12 names `Zero` in both packages | Each says "Usable on any thread" and nothing on allocation; the types' statements cover resolving only ("resolving it at a sample rate allocates"; `FIRSystem`: "Resolving it is design maths: it allocates") | **Blocking** |
| A-19 (this batch, WP-425) | as A-19 | `FIR/LeastSquaresFIR.swift:94`–`95`, `:107`–`142`, reached through the element `LeastSquares` | What this package adds: nothing. A wanted gain or a band weight at ±gfm is refused "Numerical failure in dposv" where the fit is finite | A-19's grade; not counted again here |
| A-6 (wave 4, WP-402, 403, 428a) | as A-6 | `Math/QuadraticRoots.swift:36`, reached through `Systems/FIRSystem.swift:246` (the taps' roots) | What this package adds: the roots of the taps are taken here; `FIRSystem { Taps([v, 0.5, 0.25]) }` with v = 10⁻³¹⁰ or 5·10⁻³²⁴ has the zeros [−∞, −0.5] in its analysis (`VAProbes3/theAnalysisOfATinyLeadingTap()`) | A-6's grade; not counted again here |

What would resolve A-26: a clause on allocation in each comment, or statements on the types that cover their members.

Backlog: none of this package's own.

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-B8 (wave 2, backlog; the audit read it as blocking): `FIRSystem.elementCount` and `isLinearPhase` named nowhere | Yes | Settled: CR-018 item 11, amended 2026-11-29, names both | `Docs/Process/changes/CR-018.md:25` |
| B-2 (D4; CR-038 item 3): a pole at the origin is the factor 1 in both systems | No | Nothing broken in this lens's domain: the documentation says so (`SystemElements.swift`, `Pole`) and the change request records it | `bothBuildersReadAPoleAtTheOriginAsTheSameFactor` passes; `p431` gives [1] |
| B-7 (D6): typed boxes; every refusal tested | No | Nothing broken in this lens's domain | `FIRSystemTests`' five new tests pass |
| GA-1, GB-4 (7.8): `theElementsOfASystemRefuseOrResolve` | No | Nothing broken in this lens's domain | It passes |
| Other cycles' changes in this package's files | No | `FIRSystem.swift`: m9-docs, fix-m4b (D1's latency text, D6); `SystemElements.swift`: m9-docs, fix-m4a (`try`), fix-m4b (D4, D6) | The probes above |

## Change requests filed (FIX-4)

None.
