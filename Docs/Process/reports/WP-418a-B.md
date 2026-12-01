# Verifier report — WP-418a, lens A

| Field | Value |
|---|---|
| Package | WP-418a — `IIRDesign`, analog: family × response × order → ZPK and coefficient forms |
| Lens | A, the second lens of "N, A" (§12, VER-1) |
| Verifier | B — Claude (agent). Not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; in the ledger the 74 fixed packages are set back to Verifying) |
| Fix cycle | 1 |
| Verdict | `blocking` (B-8) |

## What was received (VER-2)

- [x] The brief: `briefs/51-verifier-b-m4ar.md` (re-verification after fix cycle 1).
- [x] The specification sections it cites (§1.3, §3, §4 with §4.2, §4.5, §4.6, §5.3, §5.5.2, §5.11, §6.1, §6.3, §7.2, §7.3, §7.5, §8 with §8.3, §8.4, §8.6, §8.7, §9.2, §9.3, §9.5, §10, §11 with §11.4–§11.6, §12 with the M4 rows), Appendix A for the names, and the change requests it names (CR-014, CR-018, CR-020, CR-029, CR-030); CR-032 and CR-033 (Proposed) for `AnyStrategy` and the reading of VIS-2.
- [x] The revision under review, as a checkout that can be run and modified; a byte copy of `Sources/`, `Tests/`, `Docs/`, `Scripts/`, `ExternalParity/` and `Package.swift` in `.build/pristine/` before the first run.
- [x] The test, lint and coverage output: produced by my own runs on this revision (below); nobody else's output is used as evidence.
- [x] Nothing of the other verifier's findings and nothing of the implementer's reasoning beyond what a re-verification requires: the record of the fix cycle, `fix-cycle-1-WP-401-430.md`, which names Verifier A's findings and the decisions; my wave-1 report of this package (read before this replaced it; its verdict: `pass`, no finding) and `audit-m4a-B.md`. No `WP-*-A.md`, no `audit-m4a-A.md`, no other `v-…` folder was opened.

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

The row's acceptance: "Golden over the matrix".

| Check (the row of §12) | How it was run | Result |
|---|---|---|
| Golden over the matrix, analog: family × response × order → ZPK and coefficient forms | `analogDesignsMatchTheOracleInZeroPoleForm`, `analogDesignsMatchTheOracleInCoefficientForm`, `anAnalogDesignHasNoSections`, `aDesignIsAValue`, `invalidDesignsAreTypedErrors` in D1, D3, R3 and post-runs 1–5 | Passed in every run, no issue |
| Extreme input (D9) | `anAnalogDesignRefusesOrDesigns` in D1, D3, R3 and post-runs 1–5 | Passed in every run, no issue. Alone in its own process too (P) |

## Lens checklist (§11.5)

**A — API, architecture, platform.**

- **Names and shapes (§4–§8, Appendix A, the digest):** `IIRDesign(family, response, order:, domain: .analog)` read as `.transferFunction` or `.zeroPoleGain` (Appendix A row 6): digest `IIRDesign.init(_:_:order:domain:)` (Docs/API/ZTronDSPDesign.txt:488), `transferFunction` (:785), `zeroPoleGain` (:786). `FilterFamily` (§5.3, the strategy of an IIR family; spec line 570), `FilterResponse` and the family types (CR-018 item 11). `IIRDesign` is a `public struct` of `let`s, with `Domain` an enum (`.analog`, `.digital(sampleRate:)`). `Scripts/api-digest.sh --check`: "Docs/API/spec-map.tsv lists every public symbol of 10 digests in 723 lines", exit 0.
- **Strategy conformance (§5.3) and VIS-1:** `FilterFamily` is a `public protocol` (VIS-1, FilterFamily.swift:19) with the stock families `ButterworthFamily`, `Chebyshev1Family`, `Chebyshev2Family`, `EllipticFamily`, `BesselFamily` and their static members (`.butterworth`, `.chebyshev1(ripple:)` …); `IIRDesign` takes `some FilterFamily` and stores it as `AnyStrategy` (CR-032 item 1). Families written outside the package are designed the same way: `aFamilyWrittenOutsideThePackageIsDesignedTheSameWay` (`Notched` and `Confused`, IIRDesignTests.swift:205 and 224, analog and digital) passes, and the external package's `CriticallyDampedFamily` (public API only, ExternalParity/Sources/ExtensionGuide/Designs/CriticallyDampedFamily.swift:14) passes `theCutoffIsTheHalfPowerPointAtEveryOrder`, `itsStepResponseNeverOvershoots`, `theFamilyIsAValueLikeAStockOne` in the external-parity run (its suite "Guide 7: a design or a strategy" passed, and "Test run with 44 tests in 12 suites passed"; `final-runs/external-parity-test-verdicts.txt`). `FilterOrderStrategy` is one per family except Bessel (§5.3): `BesselFamily` keeps the default `orderStrategy`, `nil`. API-6: the design takes plain arguments (§6.3.2), no options object.
- **Decorator conformance (§5.5.2):** not applicable. A decorator wraps a stage's description; these packages add design values and protocols, not stages, and nothing in their files decorates or is decorated.
- **DEP, EXT:** `check-dependency-graph.sh`: "the graph equals §4.2"; the files import `ZTronDSPCore` and `Accelerate` only (and `Foundation` once), and LAPACK is called from `LinearAlgebra/` only (LA-1).
- **IMM-1…IMM-5, API-6, `Sendable`, typed errors, §8.6, §9.3, §9.5:** The greps of `VerifierB/lens_a_greps.sh` over the 26 production files of the batch (`final-runs/lens-a-greps.txt`; every pattern first matched its positive control in `lens-a-controls.swift`, `final-runs/lens-a-controls.txt`; comment lines excluded): 0 `open`, 0 `@available`/`#available`, 0 `@unchecked Sendable`/`nonisolated(unsafe)`, 0 untyped `throws`/`rethrows` (151 lines with `throws(DSPError)`), 0 `@_spi`/`package`/`@testable`, 0 types named `…Options`, `…Configuration`, `…Settings` or `…Style`, 0 `mutating`, 0 classes, 0 public stored `var`, 0 `fatalError`/`precondition`/`assert`/`try!`, 0 `AnyView`, Combine, SwiftUI or UIKit. Imports: `ZTronDSPCore` (25 files), `Accelerate` (11, each but `LAPACK.swift` noted "for the C maths library only: no LAPACK is called outside LinearAlgebra/ (LA-1)"), `Foundation` (1). Public protocols: `PolynomialRootFinder`, `LTISystem`, `FilterOrderStrategy`, `FilterFamily`, Core's `RollOffRounding`. Every public type of these files adopts `Sendable` (directly, or through `Hashable, Sendable` protocols it conforms to, or as a caseless namespace). `Docs/Process/approvals.md` is not needed: nothing approval-gated is used.
- **PLAT-1:** The design module is compiled with `-target arm64-apple-ios15.0-simulator` (`final-runs/plat1-target.txt`; `Package.swift:31` `platforms: [.iOS(.v15)]`) and uses no `@available`; the toolchain trap D9 met (a typed-throws function type in a generic container needs the iOS 18 runtime) was in a test and was rewritten. Runtimes iOS 15–17 were not run (only the brief's simulator).
- **VIS-2:** The reading applied to every package of this batch (audit item 1): every public symbol has a comment of its own (docs audit: 0 without); every type, and every member whose body the caller cannot see (function, initialiser, subscript, computed property) and every protocol requirement, states the context and the allocation, in its own comment or in its type's or protocol's statement whose allocation clause applies to it. A blanket clause ("it does not allocate", "allocates") covers every member; a scoped one ("its analysis allocates", "finding roots allocates", "designing allocates") covers that group only. A static member declared in `extension P where Self == T` is read with `T`'s statement as well. Stored properties, static stored constants and enum cases run no code: their context suffices. `python3 VerifierB/vis2_scan.py --gaps <files>` lists the public declarations whose own comment lacks a half, with the halves of the enclosing statement; protocol requirements are read in the source. B-8: the `FilterFamily` requirements `orderStrategy` and `fitted(maximumLoss:minimumAttenuation:)`, the default `orderStrategy` and four witnesses state the context and not the allocation. The other declarations of the three files state both.
- **VIS-3:** D2, D8 and D9 changed `IIRDesign.swift` without adding a public symbol (the record: "No public symbol is added"); the digest equals the code (`api-digest.sh --check`, exit 0), and the `rounding:` parameter's new type is CR-029's (WP-419).
- **Audit item 6, traps and overflow:** `anAnalogDesignRefusesOrDesigns` (exit 0: "✔ Test run with 1 test in 1 suite passed after 0.012 seconds."): edges and orders at the extremes are refused (`response`, `order`) or design finitely; `IIRDesign`'s new range guard (D9) refuses band edges whose product is not a normal double.
- **COV-3 of these files** (no lens of these rows owns it, audit observation 2; information): `IIR/IIRDesign.swift` 100.00 % (84 of 84 lines): ok; `IIR/FilterFamily.swift` 100.00 % (53 of 53 lines): ok; `IIR/FilterResponse.swift` 100.00 % (38 of 38 lines): ok.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| B-8 | VIS-2; audit item 1 | Sources/ZTronDSPDesign/IIR/FilterFamily.swift:28–31 (requirement `orderStrategy`), :33–37 (requirement `fitted(maximumLoss:minimumAttenuation:)`), :41–42 (the default `orderStrategy`), and the witnesses `orderStrategy` of `ButterworthFamily` :63–64, `Chebyshev1Family` :86–87, `Chebyshev2Family` :118–119, `EllipticFamily` :153–154 | Each says "Usable on any thread." and nothing about allocation. The protocol's statement covers designing only ("Designing allocates", :17–18); the families' cover creating one and designing with it. The default `fitted` says "It does not allocate." (:44–46), so the omission is not a convention. A requirement's body is the conformer's, so its comment is the only place its contract can be read (CR-033 says a witness takes the requirement's contract). The file is shared with WP-418b and WP-419; the protocol is declared with WP-418a (the family of the analog design), and the finding is graded once, here. Reproduction: `sed -n '14,46p;61,65p;84,88p;116,120p;151,155p' Sources/ZTronDSPDesign/IIR/FilterFamily.swift ; python3 VerifierB/vis2_scan.py --gaps Sources/ZTronDSPDesign/IIR/FilterFamily.swift` (the scan lists the public lines; the two requirements are read in the source). Resolution: State the allocation of both requirements (and of the default and the witnesses, or let the protocol's statement cover them). | blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| Audit G-2: Decorator conformance not named | Yes | Closed: stated in the lens block | — |
| Audit observation 2: COV-3 of the lens-A files | Yes | Stated as information | `coverage/gate-BFULL.txt` |
| A-3 (D2): a gain beyond the range | No | Nothing broken in this lens's domain: `ScaledComplex` is internal (`struct ScaledComplex`, ScaledProduct.swift:21), no public symbol added | digest check exit 0 |
| Verifier A's gap: non-finite input not shown (D9) | No | Nothing broken: the new refusal is a typed error naming `response`; no public symbol added | `anAnalogDesignRefusesOrDesigns` alone: exit 0 |
| A-NB8: line 3 of `iir-design-analog.md` (already fixed) | No | Nothing broken: documentation | — |
| Verifier A's gap: the precision choice not stated (D10.6) | No | Nothing broken in this lens's domain: a record, no code | The record's "The records of D10.6": design maths in `Double` (§6.1), WP-410's values in double-double |

## Change requests filed (FIX-4)

None.
