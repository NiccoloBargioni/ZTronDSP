# Verifier report — WP-501g, lens T

| Field | Value |
|---|---|
| Package | WP-501g — Window diagnostics at attach: `.logged()`; MATLAB export of the analysis |
| Lens | T — tests and coverage (the second lens of the row "A, T" in §12) |
| Verifier | B, an agent; not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `pass` |

## What was received (VER-2)

- [x] The brief (`briefs/55-verifier-b-m5ar.md`), the record of the fix cycle (`fix-cycle-1-WP-501-540.md`), the record of M5b for `Steps/InverseSTFT.swift`, this lens's report of 2026-11-18 (read, then replaced by this one) and the audit of this lens (`audit-m5a-B.md`, which names this row's gap GB-2)
- [x] The specification sections it cites: §6.4 (WIN-5), §6.14 (MAT-1…MAT-4), §12 (row WP-501g); CR-039 item 6
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m5ar-b/ZTronDSP`, simulator `ztdsp-27-vm5arb`)
- [x] The test, lint and coverage output: produced here (`.build/runs/`)
- [x] Nothing of the other verifier's findings, and nothing of the implementer's reasoning, before this report was filed — with the exception the brief makes: the record of the fix cycle was read (it names the other lens's findings and holds the implementer's account). No `WP-*-A.md` of these packages and no `audit-m5a-A.md` was opened.

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| The report is logged once per attachment when asked and never otherwise | `WindowAnalysisTests.aLoggedWindowIsReportedOncePerAttachmentAndNeverOtherwise`, `aLoggedSynthesisWindowIsReportedOncePerAttachment`, `aLoggedAndAnUnloggedInverseAreDifferentSteps`, `theConstantQStepsAndTheTempogramReportALoggedWindow`; Debug ×2, Release ×2 | pass |
| Golden script | `ExportTests.aWindowAnalysisIsTheWindowAndItsSpectrumWithMarkers` (against `script_window-analysis.m` of `matlab_scripts.py`, within 10⁻⁹); `Scripts/golden.sh --check` and `--octave` ("11 of 11 golden MATLAB scripts ran under GNU Octave as they draw"); the script the package writes, run by me under Octave: `python3 -I -B VerifierB/check_scripts.py` (`.build/runs/check-scripts.out`) | pass. `script-window-analysis.m`: exit 0, no error or warning line, one figure with the spectrum panel (4 lines, labels and title as written) and the window panel; `coherent_gain`, `equivalent_noise_bandwidth` and `scalloping_loss` read back equal to the analysis bit for bit |

## Lens checklist (§11.5)

- **T — tests and coverage.** Per expectation, the line changed and what failed (`.build/runs/gate-summary.txt`,
  `expectation-coverage.txt`; test lines of `WindowAnalysisTests.swift` unless named):

  | Expectation | Line changed (gate) | Failed |
  |---|---|---|
  | `:319` never otherwise (an unlogged window is silent) | `Steps/STFT.swift:130`, logged although not asked (`m501g`) | `:319`; also `:339`, `:355`, `:372`, `:397` |
  | `:322`, `:323` once when asked | the same line, not logged although asked (`m501g10`); logged twice (`m501g3`) | `:322`, `:323` |
  | `:324`, `:325` the report's lines | `Windows/WindowDiagnostics.swift:24`, the last line dropped (`m501g9`); `WindowAnalysis.swift:268` (`m501e`) | `:324`, `:325` |
  | `:332`, `:339` one report for a shared framing, two for two windows | `m501g3`; `m501g` | `:332`, `:339` |
  | `:355`–`:363` the synthesis window, once per attachment | `Steps/InverseSTFT.swift:146`, not logged although asked (`m501g11`), logged although not (`m501g4`); `:170` (`m501g5`); `m501g`, `m501g3`, `m501g9`, `m501g10` | `:355`, `:356`, `:357`, `:358`, `:359`, `:363` |
  | `:372` a logged and an unlogged inverse are different steps | `m501g11`, `m501g4`, `m501g` | `:372` |
  | `:397`–`:406` the constant-Q steps and the tempogram (D6) | `Steps/ConstantQ.swift:157` (`m501g6`), `Steps/Tempogram.swift:225` (`m501g7`), `Steps/ConstantQScale.swift:168` (`m501g8`); `m501g`, `m501g9` | `:397`, `:398`, `:401`–`:406` |
  | golden script, `ExportTests.swift:134` | `Windows/WindowAnalysisExport.swift:40`, the x label `"samples"` (`m501g2`) | `ExportTests.swift:134` |

  Outside the acceptance and failed by no gate: `ExportTests.swift:135` (33 lines and the first statements), `:136`
  (equal input, equal text, MAT-4), `:139` (NaN for what is undefined, MAT-3).
- **COV-3** (GB-2 closed): `Windows/WindowDiagnostics.swift` 100.00 % (47 of 47), `Windows/WindowAnalysisExport.swift`
  100.00 % (44 of 44), `Steps/STFT.swift` 100.00 % (55 of 55), `Steps/InverseSTFT.swift` 100.00 % (70 of 70). The
  files D6 changed for this row: `Steps/ConstantQ.swift` 100.00 % (63 of 63), `Steps/Tempogram.swift` 100.00 % (59 of
  59), `Steps/ConstantQScale.swift` 98.94 % (93 of 94; the line not run, `:104`, is a rethrow).
- Deterministic: the hook is task-local, so parallel tests do not hear each other; seeded noise; no sleep.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| — | — | — | No finding through this lens. | — |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| GB-2 (no COV-3 figure for `Steps/STFT.swift`) | yes (the audit's gap of this lens) | closed: `STFT.swift` 100.00 % (55 of 55) | `.build/runs/cov-files.out` |
| A-6 (D6: every step of the analysis target that takes a window logs it; CR-039 item 6) | no | nothing broken in this lens's domain: each of the five new hooks has a test that fails when it is broken (`m501g4`, `m501g5`, `m501g6`, `m501g7`, `m501g8`, `m501g11`), and the change "a logged and an unlogged inverse are different steps" is pinned (`:372`) | the table above |
| A-8 (documentation, already fixed), GA-3 / GB-4 (Octave) | no | nothing broken: `docs.sh --audit` passes ("every public symbol is documented with its threading contract"); 11 of 11 golden scripts run under Octave | `.build/runs/scripts/docs-audit.out`, `golden-octave.out` |
| Other cycles (kind 4) | — | M5b changed `Steps/InverseSTFT.swift` (D6 of M5b, documentation only): the logging lines `:146` and `:170` are as this cycle left them and their gates are caught. M1 left `WindowAnalysisExport.swift` unchanged (its record says so). No other cycle changed this row's files | `fix-cycle-1-WP-513-612.md` section 1; `fix-cycle-1-WP-101-121.md` section 1 |

## Change requests filed (FIX-4)

None.
