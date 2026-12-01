# Verifier report — WP-501d, lens N

| Field | Value |
|---|---|
| Package | WP-501d — `WindowAnalysis`, part 1: gains, noise bandwidth, symmetry, edge values, the tail limit (WIN-4) |
| Lens | N (the first lens of the row: N, T) |
| Verifier | A (agent); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `pass` |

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
| Reference values for the stock windows | `WindowAnalysisTests.theFiguresOfTheStockWindowsEqualTheReference(name:)` (88 cases) and `shapeAndEdgesOfTheStockWindows` against `window_analysis.json` (both batches); my `check_window_analysis.py` on the probe `dumpWindowAnalysis` (Hann periodic and symmetric, Kaiser 2.5 and 8.6, rectangular; frames 64, 333, 1 000, 1 024, 4 096): peak, coherent gain, noise gain, ENBW = N·Σw²/(Σw)², 2/|Σw| and √(2/(N·Σw²)) recomputed from the samples, relative 10⁻⁹ | passed; 50 cases, 0 failures (`runs/python-1.txt`) |
| The right verdict for closures that do not decay, diverge, or return NaN far out | `theTailOfACustomWindowIsFollowedWhenItsFunctionIsGiven`, `withoutItsFunctionACustomWindowIsNotExaminedOutsideTheFrame`; my probe `theTailVerdictsOfClosuresFollowedOutsideTheFrame` (11 closures: a Gaussian, 1/(1+t²), 1/(1+\|t\|), constant 1, 1 + 1/(1+t²), t², eᵗ, NaN beyond \|t\| = 1 000, sin t, −1/(1+\|t\|^1.5), a constant 10⁻³⁰⁰) | passed; the probe passed (`runs/probes-1.log`): zero, value, unbounded and undefined as the closures are, and integrability on the line as analysis gives it |

## Lens checklist (§11.5)

- **N — numerical correctness.** Result matches the cited definition and the golden vectors within the stated tolerance. Edge cases: empty, length 1, DC, Nyquist, silence, full scale, non-finite input (NUM-1). Precision choice. `ALG`: the currency record and the stability note, checked against the code. No tolerance loosened to make a test pass.
  - Definition: WIN-4's table, from the double-precision samples.
  - Edge cases (`out/num1/wp501-window-analysis.txt`, 40 calls, 16 refused, 0 not finite). Frame 0, −1, `Int.min`, `Int.max`: refused by name ("a window is analysed on a frame of 1 to 2²² samples"); hop 0, −1, `Int.min` refused, `Int.max` answered (ripple 1: a hop past the frame leaves gaps). A window scaled by 0, ±5·10⁻³²⁴ … ±10⁻¹⁵⁰ is refused ("zero everywhere in single precision"), by ±10¹⁵⁰ … ±`greatestFiniteMagnitude` refused ("sample 1 … is inf in single precision"): WIN-3 in both precisions, the reasons true. Scaled by 10⁻⁴⁴, 10⁻³⁸, 10³⁰, 10³⁸ and `Float.greatestFiniteMagnitude`: every figure finite (2 321 values each). Tails of ±0 … ±`greatestFiniteMagnitude`, NaN and ±∞: finite reports, with `.undefined` for NaN and `.unbounded` for ±∞. DC, Nyquist, silence and full scale as signals do not apply; the all-zero window is refused (WIN-3) and the rectangular window is the "DC" case (gains 1, ENBW 1).
  - Precision: double throughout, as WIN-6 asks; right for a design quantity.
  - First input at which accuracy is lost (own search, the scaled windows and the tails above): none that changes a figure; the verdict on a tail far below the window's peak is relative, see A-NB24.
  - `ALG`, register row 21: `currency-2026-11.md` row 21 is Current (first pass 2026-11-15, second pass 2026-11-21); the first lines of `window-gains.md` match it, except that they say no search was made, which the second pass did (A-NB30). The note against the code: the sum test `abs(sum) > Limit.sameValue * Double(count) * peak` (`WindowAnalysis.swift:234`) is the mitigation it names. The mutation it names ("the test of the sum reduced to 'not exactly zero'", `hasSum = sum != 0`, group M1 of `mutations.py`) makes `StabilityTests.theGainsOfEveryStressWindowAreNumbersOrNothing` fail with 5 issues (`runs/mut-M1-1.out`), as the note says; restored and compared byte for byte, `git diff` empty.
  - No tolerance was loosened (the golden test's 10⁻⁹ relative is unchanged).
  - Changes by other cycles: `WindowAnalysis.swift` was changed by fix cycle 1 of M5a only (D4, D5); none touches part 1.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-NB24 | N: a verdict at the bottom of the range | `Sources/ZTronDSPAnalysis/Windows/WindowAnalysis.swift:359`, `:367` (the limit is `.zero` below 10⁻¹² of the window's peak) and `:385` (a weighted tail at or below 10⁻³⁰⁰ counts as falling) | `Window.hann.analysis(frame: 256, tail: { _ in c })`: for c = ±5·10⁻³²⁴ and ± the least normal the tail reads `.zero` and `isAbsolutelyIntegrableOnLine` true; for ±10⁻³⁰⁰ and ±10⁻¹⁵⁰ `.zero` and false. A non-zero constant is neither zero at infinity nor integrable on the line. Non-blocking: WIN-6 makes the verdicts numerical, these tails lie 10¹⁵⁰ and more below the window's peak, no step reads these properties, and every closure of the acceptance gets its right verdict. Reproduce: `VerifierAEdges/num1WindowAnalysis()` | non-blocking |
| A-NB30 | `ALG`: the currency record against the stability notes; shared by the batch's notes, recorded here once and cited by WP-501e, 501f, 507, 508 and 535 | Line 3 of `Docs/Numerics/window-gains.md`, `window-smoothness.md`, `window-spectrum.md` (row 21), `spectral-centroid.md` (row 17), `mel-filter-bank.md` and `mel-projection.md` (row 18): "… so there was no method to look for a successor of, and no search was made for it" | `Docs/Numerics/currency-2026-11.md:72–74` ("Second pass of 2026-11-21"): "The register audit … searched every row again on 2026-11-21 … This time the rows marked '—' above were searched too"; its rows 17, 18 and 21 (`:94`, `:95`, `:98`) record the searches (the centroid of frames with little energy; Slaney and HTK banks; window figures, 2025–2026) and keep the three rows Current. The notes were written before the second pass and were not brought up to date | non-blocking: the outcome the notes state (Current, no successor method) is the outcome of the search, so nothing a reader acts on is wrong; what is stale is the sentence that no search was made. For the integrator: one line in each of the six notes pointing to the second pass |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| (none of wave 2 concerns this package) | — | nothing broken in lens N's domain by D1 (a window refused in either precision before any figure is computed) | the scaled windows above: refused with true reasons, or every figure finite |

## Change requests filed (FIX-4)

None.
