# Verifier report — WP-110b, lens A

| Field | Value |
|---|---|
| Package | WP-110b — Frame types `RealFrame`, `ComplexFrame`, `ScalarFrame`, `EnvelopeFrame`: borrowed views with index and time |
| Lens | A |
| Verifier | A (agent); not the implementer, not the other verifier, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; in the ledger the 74 fixed packages are set back to Verifying) |
| Fix cycle | 1 |
| Verdict | `pass` |

## What was received (VER-2)

- [x] The brief (`briefs/48-verifier-a-m1r.md`), the fix record `Docs/Process/reports/fix-cycle-1-WP-101-121.md`, `audit-m1-A.md`, and this lens's report of cycle 0, which this one replaces
- [x] The specification sections it cites (§5.2, §9.2, VIS-2, the row of §12)
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m1r-a`); before and after every run the tree was compared byte for byte with a SHA-256 baseline of 1 381 files (`VerifierA/tree-check.sh`)
- [ ] The test, lint and coverage output: not handed over; the verifier ran tests and gates itself; coverage was not measured (lens T)
- [x] Nothing of the other verifier's findings beyond the B-numbers and subjects in the fix record's table; no report of Verifier B read. The fix record is the implementer's account: none of its claims is taken as evidence

## Acceptance checks run by the verifier (VER-3)

Runs (simulator `ztdsp-27-vm1ra`; logs in `.build/logs/` of the verifier's checkout; scripts and probes in `VerifierA/`, see its README):

- **[D]** `VerifierA/run-m1.sh r1-debug-1 test`: the 28 M1 suites, 204 tests, Debug: all pass. **[X3]** `VerifierA/final.sh` (`r1-debug-x3`), from the clean tree: 204 tests × 3 repetitions, 0 issues.
- **[R]** `VerifierA/release.sh r1-release`: the 28 suites in Release, serially, allocation audits armed: all pass.
- **[G]** `VerifierA/gates.sh g1`: compile fixtures, api-digest, docs audit, `doc-coverage.sh`, lint-bans: every gate exit 0.
- **[U]** `VerifierA/undo-gates.sh u3` (`undo-A-23-sendable`): the fixtures compiled on the changed tree; restored, tree identical.
- **[P]** `VerifierA/run-each.sh r1-int2-each VerifierAR1_Int110b`, its own process.

| Check | How it was run | Result |
|---|---|---|
| A view reads its storage without copying | [D][X3][R] `FrameTests/aViewReadsItsStorageWithoutCopying()`, `readingAFrameAllocatesNothing()`, `sampleFramesWrapABlock()`, `complexFramesAreSplit()`, `envelopeFramesHoldPairs()` | pass |
| Lifetime rules documented and tested | the comments (`Frames.swift:27–29`, `:54–56`, `:84–86`, `:144–146`); [G] fixture `BorrowedViewsAreNotSendable.swift`; [U] u3 | pass; the fixture fails with its six sentences ("type 'RealFrame' does not conform to the 'Sendable' protocol", the same for `ComplexFrame`, `EnvelopeFrame`, `FrameView`, `AudioBlock`, and the capture in a `@Sendable` closure). With `RealFrame` declared `@unchecked Sendable` the fixture misbehaves; restored. pass |
| Index and time kept as given | [P] Int110b | `FrameView` (samples, real, complex, scalar, envelope), `RealFrame`, `ComplexFrame` and `EnvelopeFrame` over index {Int.max, Int.min, −1, 0} × 12 times (±0, ±1, subnormals, ±gFM, NaN, ±∞): 0 changed; `ScalarFrame` over 12 × 12 `Float` edges: 0 changed, confidence 2 kept as 2.0 |

## Lens checklist (§11.5)

- **A — API, architecture, platform.** Names and shapes per §4–§8. Strategy and Decorator conformance. DEP, EXT and VIS rules. Immutability and no configuration objects (IMM, API-6). Sendable, concurrency and background rules (§9.2). Availability (PLAT-1). UIKit boundary (§8.6). Approval-gated API (§9.5). Typed errors. Public API documented with its threading contract.

- Names and shapes (§5.2): `RealFrame`, `ComplexFrame`, `EnvelopeFrame` (borrowed `UnsafeBufferPointer` views with `index` and `time`), `ScalarFrame` (a value with a confidence), `FrameView` and `FrameFormat`.
- Strategy and Decorator (§5.3, §5.5.2): not applicable; frames are the values a sink receives. VIS-1: not an extension point (a domain of the app's own is, WP-110a). API-6: no options object.
- IMM: every stored property is `let`. Sendable (§9.2): `ScalarFrame` is `Sendable`; the borrowed views are not, which the fixture checks; a `sending` closure can still take one, which the comments say (D9). Availability: none needed. UIKit, Combine, `AnyView`: none ([G] lint-bans). Typed errors: none thrown; the initialisers take the figures as given.
- VIS-2: [G] docs audit; doc-coverage `Domains/Frames.swift` 48 public symbols, 0 undocumented.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-69 | Documentation of a public initialiser; `count` | `Sources/ZTronDSPCore/Domains/Frames.swift:81`, `:111` | `ComplexFrame.count` is `real.count` and `EnvelopeFrame.count` is `minima.count`, while `FrameView` takes the smaller of the two parts. A frame made by hand with parts of unequal length reports a count its second part does not hold, and the initialisers' comments do not ask for equal lengths. Reproduce: [P] `VerifierAR1_Int110b`: parts of 3 and 2 values give `FrameView` counts 2 and `ComplexFrame.count`, `EnvelopeFrame.count` 3. Resolve: say that the parts have one length, or take the smaller count. | non-blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-23 | yes | Fix confirmed | [U] u3 with `undo-A-23-sendable`: `compile-fixtures` exit 1, `BorrowedViewsAreNotSendable.swift` "not with the sentence: type 'RealFrame' does not conform to the 'Sendable' protocol"; restored, tree identical |
| A-24 | yes | Fix confirmed (documentation, as D9 decided) | the comments of the views say that a `Task { }` closure is `sending` and can take one, and not to hand one to a task |
| A-25 | yes | Fix confirmed | [G] doc-coverage `Domains/Frames.swift` 48 public symbols, 0 undocumented; `ScalarFrame` states its contract |
| gap WP-110b (audit A: VIS-2 by members) | yes | closed | as A-25; read: each member has its own comment |
| audit A, point 4 (Strategy, Decorator, VIS-1, API-6) | yes | closed in this report | the lens block |

## Change requests filed (FIX-4)

None.
