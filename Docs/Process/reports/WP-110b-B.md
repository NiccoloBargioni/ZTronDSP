# Verifier report — WP-110b, lens R

| Field | Value |
|---|---|
| Package | WP-110b — Frame types `RealFrame`, `ComplexFrame`, `ScalarFrame`, `EnvelopeFrame`: borrowed views with index and time |
| Lens | R (real-time safety and performance): the second lens of the package's row in §12 |
| Verifier | B — Claude (agent). Not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; in the ledger the 74 fixed packages are set back to Verifying) |
| Fix cycle | 1 |
| Verdict | `pass` |

## What was received (VER-2)

- [x] The brief (`briefs/49-verifier-b-m1r.md`), the record of the fix cycle (`fix-cycle-1-WP-101-121.md`, repair round included: D9 for this package), this lens's wave-1 report and the audit of this lens (`audit-m1-B.md`)
- [x] The specification sections it cites
- [x] The revision under review, as a checkout that can be run and modified
- [x] The test, lint and coverage output (produced again by the verifier in that checkout)
- [x] Nothing of the other verifier's findings beyond what the fix record names, and nothing of the implementer's reasoning, before this report was filed

## Acceptance checks run by the verifier (VER-3)

Runs: iOS 27.0 simulator `ztdsp-27-vm1rb` (Xcode 27.0, Swift 6.4), every build and test through `Scripts/xc.sh`, with `TMPDIR="$PWD/.build/tmp"`. On arrival `Sources`, `Tests`, `Scripts` and `Package.swift` were copied to `.build/vb/pristine` (hashes in `.build/vb/pristine.sha256`); after every change the touched file was put back from that copy and the whole tree compared with it byte for byte, the verifier's probe file in `Tests/ZTronDSPCoreTests` the one expected difference. The six suite runs: without the probe file, `ZTronDSPCoreTests` three times in Debug and three times in Release, each "Test run with 578 tests in 65 suites passed". Probes (`VerifierB/tests/VerifierBM1RProbes.swift`): 24 observation tests and 26 crash probes, each alone in a test process of its own (`VerifierB/scripts/run-each.sh`), in Debug and in Release; their outputs are kept in `.build/vb/out-debug/` and `.build/vb/out-release/`. Fixes of wave-1 findings undone, and for the lens-T rows one line per acceptance check changed, by `VerifierB/scripts/undo.py` (Debug: build, the named tests, restore, byte-for-byte comparison). Allocation bites: `VerifierB/scripts/bites.py`, rounds 1 and 2, Debug and Release. Coverage: two instrumented runs of `ZTronDSPCoreTests` (`.build/covtools`, llvm-cov) merged and gated per file by `Scripts/lib/coverage_gate.py --mode changed-files` on the 25 files of the M1 rows: "coverage-gate: pass (changed-files)". Gates, on the Debug build of the tree as received, without the probe file: `lint-bans.sh` "clean (parts 1, 2, 3, 4; 631 files)"; `check-dependency-graph.sh` "the graph equals §4.2 (10 targets, 3 products, sources scanned)"; `api-digest.sh --check` "10 digests equal the built modules"; `compile-fixtures.sh --build` "8 valid fixtures compile, 142 invalid fixtures fail with their sentences"; `order-matrix.sh --check` "57 stages on 21 domains, 142 cells accepted; the committed matrix is current"; `golden.sh --check` "207 files of 29 generators match the manifest" and "11 golden MATLAB scripts pass the static check"; `golden.sh --octave` "11 of 11 golden MATLAB scripts ran under GNU Octave as they draw"; `ledger.sh --check` "293 rows, consistent with §12 and §11"; `docs.sh --audit` "every public symbol is documented with its threading contract (VIS-2)"; `check-perf-annotations.sh` "all checks passed" (its self-test "14 checks, 0 failed"); `check-disassembly.sh` "all checks passed (25 callers, no call inside a loop)" (its self-test "14 checks, 0 failed"). The checkout is left built (Debug, with the probe file). Reproductions: `VerifierB/README.md`.

| Check | How it was run | Result |
|---|---|---|
| A view reads its storage without copying | `FrameTests` (`aViewReadsItsStorageWithoutCopying`: the view's base address is the storage's and a write to the storage is read through the view; `complexFramesAreSplit`, `sampleFramesWrapABlock`, `envelopeFramesHoldPairs`, `scalarFramesCarryAValueAndAConfidence`, `typedFramesAreConstructible`, `formatsNameTheirKind`) in the six suite runs; the source read (Frames.swift:186-254): every initialiser stores the buffer's base address and count, every accessor rebuilds a view on the same pointer | Pass. No accessor copies: `real`, `complex` and `envelope` wrap `first`/`second` with the stored count; `samples` rebuilds the `AudioBlock` on the stored channel table. |
| Lifetime rules documented and tested | The documentation of each view (Frames.swift:27-29 `RealFrame`, :54-56 `ComplexFrame`, :84-86 `EnvelopeFrame`, :144-150 `FrameView`: "a borrowed view, valid for the call that delivers it"; not `Sendable`; the closure of `Task { }` is `sending` and may take one, so never hand one to a task); `ScalarFrame` a plain `Sendable` value (CR-005). The tree's fixture `Tests/CompileFixtures/invalid/BorrowedViewsAreNotSendable.swift` in `compile-fixtures.sh --build` (gates above) | Pass: the fixture fails with its six sentences (`RealFrame`, `ComplexFrame`, `EnvelopeFrame`, `FrameView`, `AudioBlock` not `Sendable`; a `@Sendable` closure cannot capture a `RealFrame`), and `ScalarFrame` is accepted. What a view may not outlive cannot be shown by a run without undefined behaviour; the rule is documented and the compiler holds the part it can. |
| Allocation audit (RT-2) | `readingAFrameAllocatesNothing` (1 000 reads through `FrameView.real`) in the six runs; the verifier's bite (`bites.py` round 1: one `malloc(32)` in `FrameView.real`), Debug and Release | Passes on the tree. Bitten, it fails in both configurations: "found 1000 allocation(s) of 32000 byte(s)"; restored, it passes (round 2, unbitten), and the tree compared equal. |

## Lens checklist (§11.5)

- **R — real-time safety and performance.**
  - RT-2: the views and `FrameView` are structs of pointers, counts, an index and a time; every initialiser and accessor is `@inlinable`; nothing allocates (the audit, which bites), takes a lock or dispatches dynamically.
  - RT-5: hot-path storage is raw pointers; no `Array` in the file.
  - No hidden copies: as above, every accessor wraps the memory it was given.
  - RT-7(2): the file has no loop.
  - `Int` extremes (audit item 6): no entry of the file computes with an `Int` it is given. `index` is stored as given; every count comes from an `UnsafeBufferPointer` (never negative) or from an `AudioBlock`, whose counts are clamped (WP-104); a complex or envelope frame takes the smaller of its two counts (:203, :217). So nothing here can trap at an extreme; the source was read for this, and no probe was needed.
  - Complexity, benchmark, setups, SEL-3: no row of §7.2 applies, the row asks for no benchmark, the package creates no setup and has one implementation.
  - COV-3: `Frames.swift` 100.00 % (89 of 89 lines) under `ZTronDSPCoreTests` (two instrumented runs merged).
  - VIS-2: 48 public declarations, none without a comment (`doc_coverage.py`); `docs.sh --audit` passes.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| — | — | — | No finding. | — |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-23 (the views not `Sendable`, held by a fixture) | No | Nothing broken in this lens's domain | `BorrowedViewsAreNotSendable.swift` fails with its sentences in the gate run (`compile-fixtures.sh --build`: "8 valid fixtures compile, 142 invalid fixtures fail with their sentences"). |
| A-24 (`sending` closures, documentation; also WP-104) | No | Nothing broken in this lens's domain | The caution is on each view (:27-29, :54-56, :84-86, :144-148); no executable line changed. |
| Gap WP-110b (audit; documentation, fixed by m9-docs) | No | Nothing broken in this lens's domain | 0 of 48 public declarations without a comment; the threading contract is on each type ("Reading a frame allocates nothing; it may be read on any thread for the length of that call", :149-150). |

## Change requests filed (FIX-4)

None.
