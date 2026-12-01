# Verifier report — WP-501f, lens T

| Field | Value |
|---|---|
| Package | WP-501f — `WindowAnalysis`, part 3: main-lobe width, side-lobe level and fall-off, scalloping loss; the overlap-add tests for a hop |
| Lens | T — tests and coverage (the second lens of the row "N, T" in §12) |
| Verifier | B, an agent; not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `pass` |

## What was received (VER-2)

- [x] The brief (`briefs/55-verifier-b-m5ar.md`), the record of the fix cycle (`fix-cycle-1-WP-501-540.md`), this lens's report of 2026-11-18 (read, then replaced by this one) and the audit of this lens (`audit-m5a-B.md`)
- [x] The specification sections it cites: §6.4 (WIN-4, WIN-5), §12 (row WP-501f, the oracle table); CR-039 item 6
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m5ar-b/ZTronDSP`, simulator `ztdsp-27-vm5arb`)
- [x] The test, lint and coverage output: produced here (`.build/runs/`)
- [x] Nothing of the other verifier's findings, and nothing of the implementer's reasoning, before this report was filed — with the exception the brief makes: the record of the fix cycle was read (it names the other lens's findings and holds the implementer's account). No `WP-*-A.md` of these packages and no `audit-m5a-A.md` was opened.

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| Reference figures for the stock windows within 0.1 dB and 0.05 bin | `WindowAnalysisTests.theFiguresOfTheStockWindowsEqualTheReference(name:)`: the 88 cases of the `window_analysis` golden (8 stock windows × 64, 100, 333, 999, 1 000, 1 001, 1 024, 1 500, 2 000, 3 000, 4 096 samples): −3 dB and null-to-null widths within 0.05 bin, side lobe, scalloping loss and fall-off within 0.1 dB; `theFirstNullIsWhereTheTransformItselfIsZero`. Debug ×2 and Release ×2; `Scripts/golden.sh --check` | pass. Null-to-null widths read (log of `debug-1`): Blackman 6.0000 bins at 98, 100, 162, 206, 330, 999, 1 000 and 1 001 samples (largest deviation 3.2e-10); Hann 4.0000 at 100 and 1 000, exactly 4 at 64 |
| The overlap-add tests for a hop (in the row's title; the acceptance names the figures) | `overlapAddForAHop`, `theOverlapAddVerdictTurnsAtItsThreshold`, and the golden's overlap verdicts against `check_NOLA` and `check_COLA` (`:63`, `:64`), the same runs | pass |

## Lens checklist (§11.5)

- **T — tests and coverage.** Per expectation (`WindowAnalysisTests.swift`), the line of `WindowAnalysis.swift`
  changed and what failed (`.build/runs/gate-summary.txt`, `expectation-coverage.txt`):

  | Expectation | Line changed (gate) | Failed |
  |---|---|---|
  | `:46` main lobe at −3 dB | `:627`, the width read at a quarter of the power (`m501f`) | `:46` |
  | `:48` there is a null-to-null width | `:646`, no null-to-null width (`m501f11`) | `:48`, and `:79` |
  | `:50` null to null within 0.05 bin | `:648`, the width + 0.06 bin (`m501f5`) | `:50`; `:81` |
  | `:53` peak side lobe | `:661`, the side-lobe search's curvature test off (`m501f6`) | `:53`, and `:57` (first issue: Hann, 64) |
  | `:55` scalloping loss | `:692`, + 0.11 dB (`m501f4`) | `:55` |
  | `:57` side-lobe fall-off | `:684`, the regression's spread × 1.05 (`m501f7`); `m501f6` | `:57` |
  | `theFirstNullIsWhereTheTransformItselfIsZero` `:79`, `:81`, `:87`, `:89` | `m501f11`; `m501f5` | `:79`; `:81` |

  Without a failing gate, and why: `:59` (`sideLobeFallOff == nil`) is never reached, since all 88 golden cases have a
  fall-off; `:85` (Hann's `#require`) is not reached under `m501f11`, because `:79`'s `#require`, broken by the same
  line, ends the test first; `:64`, `:67`, `:68` (the half-hop verdicts, the transform's size, the frame and hop) are
  outside the acceptance. The overlap-add expectations, outside the acceptance as well: `:63` and `:266` fail under
  `:312` (the threshold × 10⁶, `m501f2`; × 10, `m501f3`), `:241` and `:248` under `:310` (`m501f8`), `:239` under
  `:313` (`m501f9`); `:238`, `:242`, `:244`, `:246`, `:264`, `:267`, `:270`, `:271` under none.
- **COV-3:** `WindowAnalysis.swift` 100.00 % (472 of 472 lines).
- Deterministic, no sleep. Negative paths: `whatCannotBeAnalysedIsATypedError` (a hop of 0 among them); my `Int`
  probes of `analysis(frame:hop:)` (WP-501d) are refused by name.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| — | — | — | No finding through this lens. | — |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| B-11 (the constant overlap-add threshold not tested; non-blocking) | yes | fixed by D4.2; undone, the test fails | `m501f2` (threshold × 10⁶, `WindowAnalysis.swift:312`): `theOverlapAddVerdictTurnsAtItsThreshold` fails at `:266` ("isConstantOverlapAdd == row.isConstant") and the golden at `:63` (Blackman 1 001); `m501f3` (× 10): `:266`. Restored byte for byte |
| A-4, GA-4 (D4.1: the first null from the window's own transform) | no | nothing broken in this lens's domain: the change is pinned by two failing lines (`m501f11`, `m501f5`), and the widths read 6 and 4 bins at the frames that are not powers of two | the table above |
| A-3, B-10 (D5) | B-10 yes (WP-501e) | nothing broken in this lens's domain: the spectral figures of the 88 cases pass with D5 | the runs above |
| Other cycles (kind 4) | — | no other cycle changed `WindowAnalysis.swift`, `WindowAnalysisTests.swift` or `window_analysis.py` | section 1 of the records of M1, M4a, M4b, M5b, M5c |

## Change requests filed (FIX-4)

None.
