# Verifier report — WP-501f, lens N

| Field | Value |
|---|---|
| Package | WP-501f — `WindowAnalysis`, part 3: main-lobe width, side-lobe level and fall-off, scalloping loss; the overlap-add tests for a hop |
| Lens | N (the first lens of the row: N, T) |
| Verifier | A (agent); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` |

## What was received (VER-2)

- [x] The brief (`briefs/54-verifier-a-m5ar.md`)
- [x] The specification sections it cites; CR-012, CR-019, CR-039 and CR-040 (all Proposed)
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m5ar-a`)
- [x] The records of the six fix cycles, my lens's wave-2 report of this package (read before it was replaced) and `audit-m5a-A.md`; the wave-4 reports and audits of M1
- [x] Of the other verifier, only what the record of fix cycle 1 names; no `WP-5xx-B.md` and no `audit-m5a-B.md` was opened

## Acceptance checks run by the verifier (VER-3)

Runs, probes and references as in `WP-501a-A.md`.

| Check | How it was run | Result |
|---|---|---|
| Reference figures for the stock windows within 0.1 dB and 0.05 bin | `WindowAnalysisTests.theFiguresOfTheStockWindowsEqualTheReference(name:)` (88 cases, frames 64 to 4 096 with 100, 333, 999, 1 000, 1 001, 1 500, 2 000, 3 000) and `theFirstNullIsWhereTheTransformItselfIsZero` (both batches) | passed |
| The same, independent of the golden file | `check_window_analysis.py` on the probe `dumpWindowAnalysis` (half-power and null-to-null width, peak side lobe, scalloping loss from a transform padded 256 times; 5 windows at 64, 333, 1 000, 1 024, 4 096); `check_nulls.py` on the probe `dumpNullToNullWidths`: 16 windows (the stock set, Kaiser 2.5/8.6/20, Gaussian 0.1/0.25/0.45, symmetric Hann and Blackman, a triangle, sin³) at 16 frames from 7 to 5 003, the first null of the window's own transform found by a direct sum and Brent's method to 10⁻¹⁰ bin | passed: 50 cases, 0 failures (`runs/python-1.txt`); 256 pairs, worst null-to-null difference 7.98·10⁻⁶ bin (Gaussian σ 0.1 at 64, a minimum at −135 dB), worst half-power difference 2.46·10⁻³ bin, 0 beyond 0.05 bin (`runs/python-3.txt`) |
| The overlap-add tests for a hop | `overlapAddForAHop`, `theOverlapAddVerdictTurnsAtItsThreshold` (both batches); `check_window_analysis.py`, hop N/4: Σw and Σw² over the shifts, the verdicts, the ripple within 10⁻¹² | passed |

## Lens checklist (§11.5)

- **N — numerical correctness.** Result matches the cited definition and the golden vectors within the stated tolerance. Edge cases: empty, length 1, DC, Nyquist, silence, full scale, non-finite input (NUM-1). Precision choice. `ALG`: the currency record and the stability note, checked against the code. No tolerance loosened to make a test pass.
  - Definition: WIN-4's spectrum row (a transform zero-padded 16 times) and its overlap-add row; the first null from the window's own transform (D4).
  - Edge cases (`out/follow/wp501ef-frame-range.txt`). Frame 1: rectangular and Hamming answered, ENBW 1, half-power width 1, no null and no side lobe (`nil`); Hann refused (zero everywhere, WIN-3). Frames 2 and 3: answered (rectangular of 3: null to null 2 bins). Frame 2²⁰: answered for rectangular, Hann and Hamming (Hann: null to null 4.0 bins, side lobe −31.47 dB, ripple 3.3·10⁻¹⁶ at hop 2¹⁸; 21.5 s each in Debug). **Frames above 2²⁰ are refused for a wrong reason (A-90).** Hop 0, −1, `Int.min` refused by name; `Int.max` answered with ripple 1 (gaps between frames). DC: the rectangular window; Nyquist and full scale: the stress windows through `StabilityTests.theSpectralFiguresOfEveryStressWindowAreNumbersOrNothing` (both batches). Silence: refused (WIN-3). Non-finite: refused before any figure (`WP-501c-A.md`); scaled windows from 10⁻⁴⁴ to `Float.greatestFiniteMagnitude`: every figure finite.
  - Precision: double, with the powers floored at −400 dB; right for figures read in decibels down to the side lobes of a Kaiser β 20.
  - First input at which accuracy is lost (own search over windows and frames, `check_nulls.py`): none within the row's tolerance among 256 pairs; the worst, 7.98·10⁻⁶ bin, is a Gaussian whose first minimum is 135 dB down.
  - `ALG`, row 21: Current; `window-spectrum.md`'s first lines say no search was made (A-NB30). The note's mutation (the floor of the powers removed, group M2) makes `theSpectralFiguresOfEveryStressWindowAreNumbersOrNothing` fail with 13 issues (`runs/mut-M2-1.out`); restored byte for byte.
  - No tolerance was loosened: 0.1 dB and 0.05 bin in the golden test; 10⁻⁶ bin in the new null test.
  - Changes by other cycles: `WindowAnalysis.swift` was changed by fix cycle 1 of M5a only.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-90 | A refusal with a wrong reason (the precedent B-34 of wave 4); a documented range not kept | `Sources/ZTronDSPAnalysis/Windows/WindowAnalysis.swift:599–601` (`DSP.nextFastLength(16 * count)`, then `DoubleDFT(length:)`, which admits at most 2²⁴); the guard at `:213–214` ("a window is analysed on a frame of 1 to 2²² samples"); the documentation at `:175` ("at least 1") and `:181–182` (Throws: a frame "that holds nothing") | `Window.rectangular`, `.hann` and `.hamming`, `.analysis(frame: 1_048_577, hop: 262_144)`: refused with "Invalid parameter length: a transform takes at most 16 777 216 points (2²⁴), not 20971520"; at `frame: 4_194_304` the same with "not 67108864". The caller gave no length; the guard and its message admit these frames; the documentation names no upper bound. Control: `frame: 1_048_576` is answered (above). Reproduce: `VerifierAFollowUps/theAnalysisAtTheEndsOfTheFrameRange()` (README §1) | blocking |

What would resolve it: either the transform capped at 2²⁴ points for frames above 2²⁰, with the padding factor that then
applies stated in the documentation of `spectrum`; or the guard lowered to 2²⁰ with a reason that names the frame, and
the bound documented under `Throws`.

Cited above and entered once for the batch: A-NB30 (the stability notes say no currency search was made; the second pass of 2026-11-21 made one) is entered in `WP-501d-A.md`, in its findings table, with its location and the argument for its severity.

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-4 (the first null of Blackman off by up to 0.106 bin) | yes | fixed (D4) | with the chord block put back (group UB), the golden test fails with 7 issues (Blackman at 100, 999, 1 000, 1 001, 1 500, 2 000, 3 000) and `theFirstNullIsWhereTheTransformItselfIsZero` with 10 (`runs/undo-UB-1.out`); restored, compared byte for byte, `git diff` empty. `check_nulls.py`: 0 failures at 16 frames, Blackman and symmetric Blackman included |
| B-11 (the overlap-add threshold) | no (B) | nothing broken in lens N's domain | `theOverlapAddVerdictTurnsAtItsThreshold` passes; no production line changed; the ripples agree with `check_window_analysis.py` within 10⁻¹² |
| GA-4 (the first null of a window whose transform has no zero) | yes (my audit) | fixed (D4.1: the first local minimum) | `check_nulls.py`: the three Gaussians and Kaiser β 20 at 16 frames, within 7.98·10⁻⁶ bin |

## Change requests filed (FIX-4)

None: A-90 needs no change of the specification (§6.4.1 and CR-040 item 3 bound the transform; WIN-4 bounds no frame).
