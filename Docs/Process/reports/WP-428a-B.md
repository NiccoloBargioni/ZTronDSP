# Verifier report — WP-428a, lens A

| Field | Value |
|---|---|
| Package | WP-428a — `LTISystem` analysis: zeros, poles, gain, for digital and analog systems |
| Lens | A, the second lens of "N, A" (§12, VER-1) |
| Verifier | B — Claude (agent). Not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; in the ledger the 74 fixed packages are set back to Verifying) |
| Fix cycle | 1 |
| Verdict | `blocking` (B-2, B-9) |

## What was received (VER-2)

- [x] The brief: `briefs/51-verifier-b-m4ar.md` (re-verification after fix cycle 1).
- [x] The specification sections it cites (§1.3, §3, §4 with §4.2, §4.5, §4.6, §5.3, §5.5.2, §5.11, §6.1, §6.3, §7.2, §7.3, §7.5, §8 with §8.3, §8.4, §8.6, §8.7, §9.2, §9.3, §9.5, §10, §11 with §11.4–§11.6, §12 with the M4 rows), Appendix A for the names, and the change requests it names (CR-014, CR-018, CR-020, CR-029, CR-030); CR-032 and CR-033 (Proposed) for `AnyStrategy` and the reading of VIS-2.
- [x] The revision under review, as a checkout that can be run and modified; a byte copy of `Sources/`, `Tests/`, `Docs/`, `Scripts/`, `ExternalParity/` and `Package.swift` in `.build/pristine/` before the first run.
- [x] The test, lint and coverage output: produced by my own runs on this revision (below); nobody else's output is used as evidence.
- [x] Nothing of the other verifier's findings and nothing of the implementer's reasoning beyond what a re-verification requires: the record of the fix cycle, `fix-cycle-1-WP-401-430.md`, which names Verifier A's findings and the decisions; for the files of this package that fix cycle 1 of M4b also changed, section 1 of `fix-cycle-1-WP-418c-440.md` and what it says about them; my wave-1 report of this package (read before this replaced it; its verdict: `pass`, no finding) and `audit-m4a-B.md`. No `WP-*-A.md`, no `audit-m4a-A.md`, no other `v-…` folder was opened.

## Acceptance checks run by the verifier (VER-3)

Runs on this revision, all mine, on the simulator `ztdsp-27-vm4arb` (logs in `VerifierB/final-runs/`, mutation results in `VerifierB/mutation-results/`, probe results in `VerifierB/probe-results/`):

- **D1** Debug build, then `Scripts/xc.sh test-only ZTronDSPDesignTests`: "Test run with 437 tests in 47 suites passed" (`design-debug-1.out`, `.log`).
- **D3** Debug, `ZTD_XCARGS="-test-iterations 3"`, the design target and `ZTronDSPCoreTests/RollOffTests`: 437 and 11 tests passed, no issue, repetitions 2 and 3 seen in the log (`final-debug-test.out`, `.full.log`).
- **R3** Release build and `-test-iterations 3`: 437 passed, no issue (`final-release-test.out`, `.full.log`).
- **M** 83 one-line mutations (`VerifierB/mutate.sh`, rows in `mutations.tsv`, `mutations-m4b.tsv`, `mutations-extra.tsv`), each built and run in an `xc.sh test-only` process of its own: every one built (exit 0), failed (exit 65; 82 by failing tests, FIX-D9b by the trap its guard prevents) and had its file restored `cmp`-identical to `.build/pristine` (`mutation-results/summary.tsv`).
- **C** Line coverage per file through llvm-cov (`.build/covtools/run.sh`; `VerifierB/coverage/`): BFULL, the whole design target; BNODD, the same without `CoverageDoubleDoubleTests`; BCORE, Core's `RollOffTests`.
- **P** Audit item 6: `VerifierB/run-probes.sh`, 11 probe tests, and `VerifierB/run-extreme-alone.sh`, the nine tests of `ExtremeInputTests`; each test in a process of its own, one `Scripts/xc.sh test-only` call with a filter on that test after one build (`test-only` is `test` without its build step).
- **G** Gates on the restored tree (`final-steps.out`): `docs.sh --audit`, `lint-bans.sh`, `api-digest.sh --check`, `golden.sh --check` ("207 files of 29 generators match the manifest"), `check-dependency-graph.sh`, `ledger.sh --check`, `order-matrix.sh --check`, `compile-fixtures.sh --build`, `external-parity.sh --step build --step test`: all exit 0.
- **Post** After the mutations and after the probes, `Sources/` and `Tests/` were compared with `.build/pristine` (identical), rebuilt and the design target rerun: 437 passed each time (post-runs 1–5: `post-test.out` … `post5-test.out`).

The row's acceptance: "Fixtures including a pole on the unit circle and an analog system".

| Check (the row of §12) | How it was run | Result |
|---|---|---|
| Fixtures including a pole on the unit circle and an analog system: zeros, poles, gain, stability | `aPoleOnTheUnitCircleIsNotStable`, `anAnalogSystemIsJudgedByTheHalfPlane`, `aDesignReportsTheSameRootsFromEveryForm`, `coefficientsGiveTheirRootsThroughTheRootFinder`, `minimumPhaseLooksAtTheZeros`, `aSystemWithoutPolesIsStable`, `aConformerOnlyNeedsItsRoots` in D1, D3, R3 and post-runs 1–5; lines changed: OBS-3 (below) | Passed in every run, no issue; fails under every line changed. OBS-3 (the audit's observation 3) now fails the analog fixture on its own |

## Lens checklist (§11.5)

**A — API, architecture, platform.**

- **Names and shapes (§4–§8, Appendix A, the digest):** `LTISystem` (§6.3.1) with the analysis of §6.3.8: `zeros`, `poles`, `gain`, `stabilityMargin` (`get throws(DSPError)`, digest :799–804, unchanged since the initial commit), `isStable`, `isMinimumPhase`; `SystemDomain` (CR-018 item 11). `Scripts/api-digest.sh --check`: "Docs/API/spec-map.tsv lists every public symbol of 10 digests in 723 lines", exit 0.
- **Strategy conformance (§5.3) and VIS-1:** `LTISystem` is the extension point, a `public protocol` (VIS-1): a conformer only supplies its roots, gain and domain. Outside conformers: `aConformerOnlyNeedsItsRoots` (`Delay`, LTISystemTests.swift:190) and the `OutsideSystem` of SystemAnalysisTests.swift:391 pass. The root finder is `TransferFunction`'s strategy (WP-403). API-6: the protocol takes no options; plain values.
- **Decorator conformance (§5.5.2):** not applicable. A decorator wraps a stage's description; these packages add design values and protocols, not stages, and nothing in their files decorates or is decorated.
- **DEP, EXT:** `check-dependency-graph.sh`: "the graph equals §4.2"; the files import `ZTronDSPCore` and `Accelerate` only (and `Foundation` once), and LAPACK is called from `LinearAlgebra/` only (LA-1).
- **IMM-1…IMM-5, API-6, `Sendable`, typed errors, §8.6, §9.3, §9.5:** The greps of `VerifierB/lens_a_greps.sh` over the 26 production files of the batch (`final-runs/lens-a-greps.txt`; every pattern first matched its positive control in `lens-a-controls.swift`, `final-runs/lens-a-controls.txt`; comment lines excluded): 0 `open`, 0 `@available`/`#available`, 0 `@unchecked Sendable`/`nonisolated(unsafe)`, 0 untyped `throws`/`rethrows` (151 lines with `throws(DSPError)`), 0 `@_spi`/`package`/`@testable`, 0 types named `…Options`, `…Configuration`, `…Settings` or `…Style`, 0 `mutating`, 0 classes, 0 public stored `var`, 0 `fatalError`/`precondition`/`assert`/`try!`, 0 `AnyView`, Combine, SwiftUI or UIKit. Imports: `ZTronDSPCore` (25 files), `Accelerate` (11, each but `LAPACK.swift` noted "for the C maths library only: no LAPACK is called outside LinearAlgebra/ (LA-1)"), `Foundation` (1). Public protocols: `PolynomialRootFinder`, `LTISystem`, `FilterOrderStrategy`, `FilterFamily`, Core's `RollOffRounding`. Every public type of these files adopts `Sendable` (directly, or through `Hashable, Sendable` protocols it conforms to, or as a caseless namespace). `Docs/Process/approvals.md` is not needed: nothing approval-gated is used.
- **PLAT-1:** The design module is compiled with `-target arm64-apple-ios15.0-simulator` (`final-runs/plat1-target.txt`; `Package.swift:31` `platforms: [.iOS(.v15)]`) and uses no `@available`; the toolchain trap D9 met (a typed-throws function type in a generic container needs the iOS 18 runtime) was in a test and was rewritten. Runtimes iOS 15–17 were not run (only the brief's simulator).
- **VIS-2:** The reading applied to every package of this batch (audit item 1): every public symbol has a comment of its own (docs audit: 0 without); every type, and every member whose body the caller cannot see (function, initialiser, subscript, computed property) and every protocol requirement, states the context and the allocation, in its own comment or in its type's or protocol's statement whose allocation clause applies to it. A blanket clause ("it does not allocate", "allocates") covers every member; a scoped one ("its analysis allocates", "finding roots allocates", "designing allocates") covers that group only. A static member declared in `extension P where Self == T` is read with `T`'s statement as well. Stored properties, static stored constants and enum cases run no code: their context suffices. `python3 VerifierB/vis2_scan.py --gaps <files>` lists the public declarations whose own comment lacks a half, with the halves of the enclosing statement; protocol requirements are read in the source. B-9: the requirement `domain` states the context and not the allocation; the other requirements state both ("Control or background context; allocates.").
- **VIS-3:** The protocol's requirements did not change in this cycle. D4's change of `SecondOrderSections`' witnesses is graded under WP-403 (B-5).
- **Audit item 6, traps and overflow:** `responseEntries` reads `zeros`, `poles`, `gain` and `stabilityMargin` of six systems at every extreme value: no trap; the analog `TransferFunction` with numerator [±5e-324, 1] gives a zero at ∓∞ (B-2); a `ZeroPoleGain` returns the NaN or ±∞ it was given (B-NB2); `stabilityMargin` finite or refused everywhere. `responseEntries`: 530 probes, 138 refused with a typed error, 384 finite, 8 not finite; exit 65, 2 issues.
- **COV-3 of these files** (no lens of these rows owns it, audit observation 2; information): `Systems/LTISystem.swift` 100.00 % (160 of 160 lines): ok; `Systems/SystemAnalysis.swift` 98.76 % (239 of 242 lines; line 326, 343, 494 not reached): ok.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| B-2 | NUM-1 (§6.1); audit item 6 (a subnormal at every Double entry) | Sources/ZTronDSPDesign/Math/PolynomialRootFinder.swift:141 (degree 1, `-coefficients[1] / coefficients[0]`) and :143 → Sources/ZTronDSPDesign/Math/QuadraticRoots.swift:36 (degree 2, `q / a`); returned unchecked by Sources/ZTronDSPDesign/Systems/TransferFunction.swift:98 (`zeros`), :108 (`poles`) and :180 (`zeroPoleGain()`) | `rootFinderEntries`: `roots(of: [5e-324, 1, 1])` → [-inf, …] and `roots(of: [-5e-324, 1, 1])` → [inf, …] (2 issues; of 162 probes 57 refused, 103 finite). `representationEntries`: a `TransferFunction` with numerator [±5e-324, 1] gives `zeroPoleGain()` with a zero at ∓inf (2 issues). `responseEntries`: the analog `TransferFunction(numerator: [v, 1], denominator: [1, v])` with v = ±5e-324, read through `some LTISystem` (`zeros`, `poles`, `gain`) → a zero at ∓inf (2 issues). With ordinary numbers (`ordinaryInputBeyondRange`): `roots(of: [1e-200, 1e+200])` → [-inf]; `roots(of: [1e-200, 1e+200, 1.0])` → [-inf, …]; TF numerator [1e-200, 1e200]: `zeros` → [-inf], `zeroPoleGain()` → -inf; analog TF denominator [1e-200, 1e200, 1]: `poles` → [-inf, …]. The companion path refuses the same case at degree 3: `roots(of: [1e-200, 1e+200, 1.0, 1.0])` → "the coefficients are too far apart in size to be divided by the leading one" (PolynomialRootFinder.swift:158–160). The record of fix cycle 1 of M4b states it ("`TransferFunction.zeros`, `poles` and `zeroPoleGain()` return the finder's roots unchecked", fix-cycle-1-WP-418c-440.md:991–994) and did not run it. Reproduction: `VerifierB/run-probes.sh rootFinderEntries representationEntries responseEntries ordinaryInputBeyondRange`. Resolution: Refuse a root beyond the range in the closed forms as the companion path does (`invalidParameter`, `polynomial`), or have `TransferFunction` check what it returns as `SecondOrderSections` does after D4; add the cases above as tests. | blocking |
| B-9 | VIS-2; audit item 1 | Sources/ZTronDSPDesign/Systems/LTISystem.swift:68–70 (requirement `domain`: "The plane the system is described in. / Usable on any thread.") | No allocation half. The protocol's statement covers "the analysis" (:65–66: "The analysis allocates its results"); every other requirement of `LTISystem` says "Control or background context; allocates." A conformer outside the package implements `domain` (LTISystemTests.swift:190, SystemAnalysisTests.swift:391), and its comment is the only place the contract can be read. Reproduction: `sed -n '60,76p' Sources/ZTronDSPDesign/Systems/LTISystem.swift`. Resolution: Add the allocation half to the requirement's comment. | blocking |
| B-NB2 | backlog | — | A `ZeroPoleGain` given a NaN or ±∞ root returns it through `some LTISystem` (`zeros`, `poles`, `gain`: 6 probes of `responseEntries`, input not finite), as its documentation says ("the stored zeros, poles and gain are what the caller gave", ZeroPoleGain.swift:12–15; D4); `TransferFunction` and `SecondOrderSections` refuse it. Lens N's question; recorded. | non-blocking |
| B-NB4 | backlog | — | `SystemAnalysis.roundOffNoiseGain(precision:)` (SystemAnalysis.swift:256) says "Usable on any thread." and not whether it allocates; the type's statement covers its computation and its responses only. By the reading applied to B-6 … B-9 it is blocking for WP-428b; passed on to that package's verifiers. | non-blocking |
| B-NB5 | backlog | — | `Scripts/docs.sh --audit` reports "ZTronDSPDesign: 647 public symbols, 0 without a comment of their own, 0 without a contract" although B-6 … B-9 and B-NB4 lack the allocation half: its `[no contract]` check skips members of the module's own types and protocol requirements (CR-033, Proposed). A gate that passes these cannot replace the reading. | non-blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| Audit G-2: API-6 and Decorator conformance not named | Yes | Closed: stated in the lens block | — |
| Audit observation 3: the analog fixture checked its poles by count | Yes | Fix confirmed (D4: LTISystemTests.swift:130–132 compare the poles by value) | OBS-3 (SecondOrderSections.swift:70) now fails `anAnalogSystemIsJudgedByTheHalfPlane` (1 issue) besides the digital fixtures |
| Audit observation 2: COV-3 of the lens-A files | Yes | Stated as information | `coverage/gate-BFULL.txt` |
| A-NB3 (D4, graded blocking) | No | In this lens's domain: the change of the public surface is B-5 (WP-403); the analysis itself refuses NaN coefficients | `everyFormRefusesValuesThatAreNotFinite`; FIX-D4r |
| N-1 (D3, D4) | No | Nothing broken: internal closed forms; the tests can fail | `aSectionWithSubnormalCoefficientsHasFiniteRoots` fails under FIX-D3 |
| Verifier A's gap: the precision choice not stated (D10.6) | No | Nothing broken in this lens's domain: a record, no code | The record's "The records of D10.6": design maths in `Double` (§6.1), WP-410's values in double-double |

## Change requests filed (FIX-4)

None.
