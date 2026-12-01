# Verifier report — WP-501e, lens T

| Field | Value |
|---|---|
| Package | WP-501e — `WindowAnalysis`, part 2: continuity, smoothness, integrability, by grid refinement (WIN-6) |
| Lens | T — tests and coverage (the second lens of the row "N, T" in §12) |
| Verifier | B, an agent; not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `pass` |

## What was received (VER-2)

- [x] The brief (`briefs/55-verifier-b-m5ar.md`), the record of the fix cycle (`fix-cycle-1-WP-501-540.md`), this lens's report of 2026-11-18 (read, then replaced by this one) and the audit of this lens (`audit-m5a-B.md`, which names this row's gap GB-5)
- [x] The specification sections it cites: §6.4 (WIN-6), §12 (row WP-501e); CR-039 item 1
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m5ar-b/ZTronDSP`, simulator `ztdsp-27-vm5arb`)
- [x] The test, lint and coverage output: produced here (`.build/runs/`)
- [x] Nothing of the other verifier's findings, and nothing of the implementer's reasoning, before this report was filed — with the exception the brief makes: the record of the fix cycle was read (it names the other lens's findings and holds the implementer's account). No `WP-*-A.md` of these packages and no `audit-m5a-A.md` was opened.

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| Smoothness 0 for rectangular, 1 for triangular, 2 for Hann | `WindowAnalysisTests.smoothnessIsTheOrderOfTheLowestDerivativeThatJumps(frame:)`, frames 16, 64, 1 024, 2 048, 16 384; `higherOrdersAreToldApart`; `aKinkIsNotAJump`. Debug ×2 and Release ×2 | pass |
| A closure with an interior jump is located within one sample | `anInteriorJumpIsLocatedWithinOneSample(frame:position:)`, eight cases from 64 to 65 536 samples, the same runs | pass. Placed off by (log of `debug-1`): 0.005 sample at 64; 0.075 and 0.086 at 1 024; 0.176 at 4 096; 0.480 at 8 192; 0.100 and 0.460 at 16 384; 0.180 at 65 536. "Within one sample" now holds above 4 096 samples (GB-5, B-10) |

## Lens checklist (§11.5)

- **T — tests and coverage.** Per expectation (`WindowAnalysisTests.swift`), the line of `WindowAnalysis.swift`
  changed and what failed (`.build/runs/gate-summary.txt`, `expectation-coverage.txt`):

  | Expectation | Line changed (gate) | Failed |
  |---|---|---|
  | `:169` rectangular: smoothness 0, fall-off −6 | `:268`, the smoothness one order too high (`m501e`) | `:169` (frame 16) |
  | `:170`, `:171` the rectangular window's jumps at 0 and 1 | `:492`, the jump's size × 1.01 (`m501e5`); `:478`, the jump placed without the search for the steepest step (`m501e2`) | `:170`, `:171` |
  | `:174` triangular: smoothness 1 | `m501e` | `:174` |
  | `:177` Hann: smoothness 2 | `m501e` | `:177` |
  | `:180`, `:182` Blackman 2; Hamming 0 with two jumps of 0.08 | `m501e`; `:469`, a jump below 0.75 not detected (`m501e6`) | `:180`, `:182` |
  | `:203` an interior jump makes smoothness 0 | `m501e` | `:203` |
  | `:205`, `:206` one interior jump | `m501e6` | `:205` |
  | `:208` within one sample | `m501e2`; `:490`, D5's refinement on the frame's samples skipped (`m501e3`); `:512`, the grid point 2.1 steps on (`m501e4`) | `:208` (at 4 096 for `m501e2` and `m501e4`; at 16 384, 0.59985595703125 for `m501e3`) |
  | `:209`, `:211` the jump's size, the edges | `m501e5` | `:209`, `:211` |
  | `:212` the edge values | `:246` (`m501d17`) | `:212` |

  Not part of the acceptance, and no gate fails them: `:194` (a smooth bump reported as 4) and `:213` (a jump does not
  stop integration). Every acceptance expectation has a failing line.
- **COV-3:** `WindowAnalysis.swift` 100.00 % (472 of 472 lines).
- Deterministic, no random input, no sleep. Negative paths: `whatCannotBeAnalysedIsATypedError`; cancellation.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| — | — | — | No finding through this lens. | — |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| B-10 ("within one sample" only up to 4 096; non-blocking) and the audit's gap GB-5 | yes | fixed by D5 and filed as CR-039 item 1; undone, the test fails | `m501e3` (D5's refinement skipped, `WindowAnalysis.swift:490`): `anInteriorJumpIsLocatedWithinOneSample` fails at `:208` for 16 384 at 0.59985595703125; `m501e2` and `m501e4` at 4 096. Restored byte for byte. The test's bound is now `1.0 / Double(frame)` at every frame (`:208`), up to 65 536 |
| A-3, GA-2 (the same defect, lens N) | no | nothing broken in this lens's domain: the smoothness expectations pass and fail under the same gates as before | the table above |
| A-4, GA-4, B-11 (D4, the first null) | B-11 yes (WP-501f) | nothing broken in this lens's domain | the runs above |
| Other cycles (kind 4) | — | no other cycle changed `WindowAnalysis.swift` or `WindowAnalysisTests.swift` | section 1 of the records of M1, M4a, M4b, M5b, M5c |

## Change requests filed (FIX-4)

None. GB-5 asked for one; the cycle filed it as CR-039 item 1 (Proposed), and the code now meets the acceptance
without it at every frame the test holds.
