# Verifier report — WP-110a, lens T

| Field | Value |
|---|---|
| Package | WP-110a — Signal domains, `SampledSequence`, the sink-capability protocols, run-time `DomainTag` |
| Lens | T (tests and coverage): the second lens of the package's row in §12 |
| Verifier | B — Claude (agent). Not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; in the ledger the 74 fixed packages are set back to Verifying) |
| Fix cycle | 1 |
| Verdict | `pass` |

## What was received (VER-2)

- [x] The brief (`briefs/49-verifier-b-m1r.md`), the record of the fix cycle (`fix-cycle-1-WP-101-121.md`, repair round included: D11 for this package), CR-036 (Proposed), this lens's wave-1 report and the audit of this lens (`audit-m1-B.md`)
- [x] The specification sections it cites
- [x] The revision under review, as a checkout that can be run and modified
- [x] The test, lint and coverage output (produced again by the verifier in that checkout)
- [x] Nothing of the other verifier's findings beyond what the fix record names, and nothing of the implementer's reasoning, before this report was filed

## Acceptance checks run by the verifier (VER-3)

Runs: iOS 27.0 simulator `ztdsp-27-vm1rb` (Xcode 27.0, Swift 6.4), every build and test through `Scripts/xc.sh`, with `TMPDIR="$PWD/.build/tmp"`. On arrival `Sources`, `Tests`, `Scripts` and `Package.swift` were copied to `.build/vb/pristine` (hashes in `.build/vb/pristine.sha256`); after every change the touched file was put back from that copy and the whole tree compared with it byte for byte, the verifier's probe file in `Tests/ZTronDSPCoreTests` the one expected difference. The six suite runs: without the probe file, `ZTronDSPCoreTests` three times in Debug and three times in Release, each "Test run with 578 tests in 65 suites passed". Probes (`VerifierB/tests/VerifierBM1RProbes.swift`): 24 observation tests and 26 crash probes, each alone in a test process of its own (`VerifierB/scripts/run-each.sh`), in Debug and in Release; their outputs are kept in `.build/vb/out-debug/` and `.build/vb/out-release/`. Fixes of wave-1 findings undone, and for the lens-T rows one line per acceptance check changed, by `VerifierB/scripts/undo.py` (Debug: build, the named tests, restore, byte-for-byte comparison). Allocation bites: `VerifierB/scripts/bites.py`, rounds 1 and 2, Debug and Release. Coverage: two instrumented runs of `ZTronDSPCoreTests` (`.build/covtools`, llvm-cov) merged and gated per file by `Scripts/lib/coverage_gate.py --mode changed-files` on the 25 files of the M1 rows: "coverage-gate: pass (changed-files)". Gates, on the Debug build of the tree as received, without the probe file: `lint-bans.sh` "clean (parts 1, 2, 3, 4; 631 files)"; `check-dependency-graph.sh` "the graph equals §4.2 (10 targets, 3 products, sources scanned)"; `api-digest.sh --check` "10 digests equal the built modules"; `compile-fixtures.sh --build` "8 valid fixtures compile, 142 invalid fixtures fail with their sentences"; `order-matrix.sh --check` "57 stages on 21 domains, 142 cells accepted; the committed matrix is current"; `golden.sh --check` "207 files of 29 generators match the manifest" and "11 golden MATLAB scripts pass the static check"; `golden.sh --octave` "11 of 11 golden MATLAB scripts ran under GNU Octave as they draw"; `ledger.sh --check` "293 rows, consistent with §12 and §11"; `docs.sh --audit` "every public symbol is documented with its threading contract (VIS-2)"; `check-perf-annotations.sh` "all checks passed" (its self-test "14 checks, 0 failed"); `check-disassembly.sh` "all checks passed (25 callers, no call inside a loop)" (its self-test "14 checks, 0 failed"). The checkout is left built (Debug, with the probe file). Reproductions: `VerifierB/README.md`.

Each line changed below was put in by `VerifierB/scripts/undo.py run <ID>` (Debug): the change applied, the package built, the named suites (and, for U-B30, `Scripts/compile-fixtures.sh` against that build) run, the file copied back from the pristine copy and the whole tree compared with it byte for byte ("Sources, Tests, Scripts and Package.swift are byte for byte the pristine copy (the probe file aside)" after every ID); the record of each is `.build/vb/undo/<ID>.Debug.log`.

| Check | How it was run | Result |
|---|---|---|
| Tags are distinct | `SignalDomainTests.tagsAreDistinct()` (the stock domains and a custom tag; values and descriptions) in the six suite runs; line changed (T110a1): SignalDomain.swift:165, `Chroma` takes the tag `.lags` | Pass on the tree. With T110a1 it fails with 2 issues (StorageAndDomainTests.swift:239, "Expectation failed: Set(tags).count == tags.count", and :240, the same for the descriptions). |
| Conformances equal the tables of §5.2 | `sampledSequencesAreSamplesNoveltyAndScalar()`, `sinkCapabilitiesFollowTheTable()`, `framesAreDeliveredAsTheTableSays()`, `valueKindsFollowTheirProtocols()` and, since D11, `everyStockDomainHasTheCapabilitiesOfSection52()` (every stock domain against the three columns, by its protocols and by its tag), in the six runs; the fixture `Tests/CompileFixtures/invalid/O-11-EnvelopeIntoAFloatBinding.swift` among the gates. Lines changed: T110a3, :286, `.scalar` no sampled sequence at run time; U-B30, :187 and :305, `Envelope` adopts `ScalarValuedDomain` and its tag says scalar-valued (wave 1's round 5, which passed every test and gate then, B-30) | Pass on the tree; compile-fixtures "8 valid fixtures compile, 142 invalid fixtures fail with their sentences". T110a3: 2 issues (`sampledSequencesAreSamplesNoveltyAndScalar()` at :256, `everyStockDomainHasTheCapabilitiesOfSection52()` at :305). U-B30: `everyStockDomainHasTheCapabilitiesOfSection52()` fails with 2 issues (:304, "Expectation failed: (sequence(domain), vector(domain), scalar(domain)) == (expected.0, expected.1, expected.2)"), and compile-fixtures against that build exits 1: "FAIL Tests/CompileFixtures/invalid/O-11-EnvelopeIntoAFloatBinding.swift: it is filed as invalid and compiles", "1 of 150 fixtures misbehave (8 valid, 142 invalid)". |
| The tag of a domain of the app's own (CR-036, Proposed; A-21) | `CustomDomainTests` (`theTagOfADomainOfTheAppsOwnSaysWhatItsTypeSays()`, `aPipelineOverADomainOfTheAppsOwnRunsAsItCompiles()`) in the six runs; line changed (T110a2): :371, the derived tag never says scalar-valued | Pass on the tree. With T110a2, `theTagOfADomainOfTheAppsOwnSaysWhatItsTypeSays()` fails with 3 issues (CustomDomainTests.swift:79, `AppControl.tag == .custom("ZTronDSPCoreTests.AppControl", sampledSequence: true, realVector: false, scalarValued: true)`; :80, the frame kind; :83, the three answers). |

## Lens checklist (§11.5)

- **T — tests and coverage.**
  - Every acceptance check exists as a test (and, for O-11, a fixture) and fails when the implementation is broken; the lines changed and what then fails: SignalDomain.swift:165 → `tagsAreDistinct()` (2 issues); :286 → `sampledSequencesAreSamplesNoveltyAndScalar()` and the row test (2); :187 with :305 → the row test (2) and the O-11 fixture (compile-fixtures exit 1); :371 → `theTagOfADomainOfTheAppsOwnSaysWhatItsTypeSays()` (3).
  - COV-3: `SignalDomain.swift` 100.00 % (87 of 87 lines) under `ZTronDSPCoreTests` (two instrumented runs merged).
  - Deterministic: StorageAndDomainTests.swift draws no random numbers and does not sleep; `CustomDomainTests` uses `TestSignal.whiteNoise(count: 2_048, seed: 7)`, seeded.
  - Negative paths: a custom tag that adopts nothing is no sampled sequence, no real vector and delivered as a real frame; a complex spectrum is no real vector; an envelope into a `Binding<Float>` does not compile (O-11).
  - VIS-2: 76 public declarations, none without a comment (`doc_coverage.py`).

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| — | — | — | No finding. | — |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| B-30 (wave 1: a conformance could depart from the sinks table unnoticed) | Yes | Fix confirmed | `VerifierB/scripts/undo.py run U-B30` (Debug): with wave 1's round 5 put back, the row test fails with 2 issues and the O-11 fixture compiles (compile-fixtures exit 1, `.build/vb/undo/U-B30.Debug.fixtures.log`); restored, both pass, and the tree compared equal. |
| A-21 (the tag of a domain of the app's own; CR-036) | No | Nothing broken in this lens's domain | The two tests of `CustomDomainTests` pass in the six runs, and T110a2 makes the first fail (3 issues). The record fixes A-21 on the reading CR-036 proposes and carries it until the owner decides (FIX-3). |

## Change requests filed (FIX-4)

None.
