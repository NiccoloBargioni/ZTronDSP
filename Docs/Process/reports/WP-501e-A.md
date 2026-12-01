# Verifier report — WP-501e, lens N

| Field | Value |
|---|---|
| Package | WP-501e — `WindowAnalysis`, part 2: continuity, smoothness, integrability, by grid refinement (WIN-6) |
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

Runs, probes and references as in `WP-501a-A.md`; the probes named here are in `VerifierA/probes/` (README §1), their
output in `VerifierA/out/follow/`.

| Check | How it was run | Result |
|---|---|---|
| Smoothness 0 for rectangular, 1 for triangular, 2 for Hann | `WindowAnalysisTests.smoothnessIsTheOrderOfTheLowestDerivativeThatJumps`, `higherOrdersAreToldApart`, `aKinkIsNotAJump` (both batches); my probe `smoothnessAtOtherFrames(frame:)` at 3, 333, 4 097 and 100 000 samples; `theAnalysisAtTheEndsOfTheFrameRange` at 1, 2, 3 and 2²⁰ samples | passed for the stock shapes: rectangular 0 (with its two edges), Hann 2, triangle 1, sin⁴ 4 at every frame run; Hamming 0 with edges of 0.08 |
| A closure with an interior jump is located within one sample | `WindowAnalysisTests.anInteriorJumpIsLocatedWithinOneSample(frame:position:)` (both batches); my `recheckA3AnInteriorJumpIsLocatedWithinOneSample` (14 frames from 1 000 to 262 144; `runs/probes-2.log`), `jumpsNearTheEdgesOfTheFrame`, `jumpsCloseTogetherAndNearTheEdge`, `staircasesAndPulsesInsideTheFrame` (`runs/followups-2.log`, `-3`, `-4`) | **failed (A-73).** A single jump far from every other is placed within 0.48 sample at every frame run (1 000 … 262 144); a jump within a few steps of the finest grid of another jump, or of an edge, is not reported, and a window whose jumps come in pairs is given smoothness 1 or 2 |
| Integrability | `WindowAnalysisTests.integrabilityOnTheFrame` (both batches); my probe `theTailVerdictsOfClosuresFollowedOutsideTheFrame` (`WP-501d-A.md`) | passed |

## Lens checklist (§11.5)

- **N — numerical correctness.** Result matches the cited definition and the golden vectors within the stated tolerance. Edge cases: empty, length 1, DC, Nyquist, silence, full scale, non-finite input (NUM-1). Precision choice. `ALG`: the currency record and the stability note, checked against the code. No tolerance loosened to make a test pass.
  - Definition: WIN-4's rows "Is it continuous?" and "How smooth is it?", within WIN-6, as CR-039 item 1 proposes to read them.
  - Edge cases. Empty: frame 0, −1, `Int.min` refused by name, `Int.max` refused by name (trap cases `analysis-frame-*`). Length 1: rectangular, smoothness 0 with its two edges of 1; Hamming, two edges of 0.08; Hann refused (zero everywhere, WIN-3). DC: the rectangular window and the `dc` stress window (two edges, exact). Nyquist: the `nyquist` stress window (1 025 jumps, within ⅛ sample) and full scale: `full-scale-square` (44 jumps), both through `StabilityTests.theJumpsOfEveryStressWindowAreFoundWhereTheyAre` (both batches). Silence: an all-zero window is refused (WIN-3). Non-finite input: a window with a sample that is not finite is refused before any figure (`WP-501c-A.md`); scaled windows from 10⁻⁴⁴ to `Float.greatestFiniteMagnitude` give finite figures (`out/num1/wp501-window-analysis.txt`, 2 321 values each, smoothness 2 throughout).
  - Precision: double for the grids and the frame's samples, as WIN-6 asks; right, since differences of order 4 amplify round-off as ε/h⁴.
  - First input at which accuracy is lost, by my own search over the distance between two jumps (`jumpsCloseTogetherAndNearTheEdge`, `staircasesAndPulsesInsideTheFrame`): two jumps of one sign are both lost from about three steps of the finest grid apart up to about twelve (30 to 60 samples at 32 768, 6 samples at 4 096, 1 and 2 samples at 1 024); see A-73.
  - `ALG`, register row 21: Current in `currency-2026-11.md`; the first lines of `window-smoothness.md` say no search was made, which the second pass did (A-NB30). The note's mutation (the noise threshold made absolute, group M2) makes `theJumpsOfEveryStressWindowAreFoundWhereTheyAre` fail with 9 issues (`runs/mut-M2-1.out`), as the note says; restored byte for byte, `git diff` empty. The note's line 19 ("an interior jump is located within one sample at frames of 64 to 65 536") and CR-039 item 1 ("within one sample at every frame length") are not true of the code (A-73). Hazard 5 of the note ("Jumps closer together than the stencil that looks for them cannot be told apart") would cover a merge into one jump, not jumps that vanish.
  - No tolerance was loosened: the package's test holds one sample (`1.0 / Double(frame)`).
  - Changes by other cycles: `WindowAnalysis.swift` was changed by fix cycle 1 of M5a only (D4, D5).

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-73 | The row's acceptance ("a closure with an interior jump is located within one sample"); a result that is wrong (WIN-4: "smoothness … 0 means the window itself jumps") | `Sources/ZTronDSPAnalysis/Windows/WindowAnalysis.swift:452–499`: the neighbourhood guard at `:472` (a candidate is dropped when a larger change lies within `2·order + 3` steps), the persistence test at `:476` (the change on the finest grid against the change on the middle and coarse grids, whose wider stencils sum two jumps of one sign), `index = high + 1` at `:493`; `Docs/Numerics/window-smoothness.md:19`; CR-039 item 1 | See the list after this table | blocking |

What the evidence for A-73 shows (frames in samples; "steps of the finest grid" are 2⁻¹² of the frame):

1. **A window that jumps is reported continuous.** A window that is 0 at both edges, with two steps up of 0.5 near 0.3 of
   the frame and two steps down of 0.5 near 0.7: with the steps of each pair 1 or 2 samples apart at 1 024, 6 at 4 096,
   30 at 32 768, the report lists **no discontinuity and smoothness 1**. A Hann window plus a pulse of height 1 and 10
   samples at 32 768: **smoothness 2, no discontinuity**. The true smoothness is 0 in every case.
2. **Jumps vanish.** Same staircase, 60 samples apart at 32 768: one jump of four reported; 10 apart at 4 096: three of
   four. A step of 0.25 then one of 0.5, 30, 40 or 60 samples apart at 32 768, 6 at 4 096, 1 at 1 024: neither is
   reported. A step of 0.5 at 1.2 or 2.5 samples into a frame of 2 048: neither it nor the leading edge (0 to 0.5) is
   reported; the report holds the trailing edge alone.
3. **Jumps near an edge merge into it.** A step of 0.5 at 32 764.7, 32 760.5, 32 756.5, 32 750.5, 3.28 or 7.5 of
   32 768, at 8 190.5 or 1.5 of 8 192, at 16 381.5 of 16 384, at 65 530.3, 65 520.5 or 3.3 of 65 536, at 4 094.5 of
   4 096: the frame's own samples separate it, and it is not reported; the edge beside it is reported with the wrong size
   (0.5 for the trailing edge of 1, or 1.0 for a leading edge of 0.5). My re-check of A-3 fails at 32 768, 0.9999:
   "reported 1.0, 3.2768 samples off".
4. **What does hold.** A single jump far from every other is placed within 0.48 sample at every frame run, 1 000 to
   262 144 (D5 works); at 1 024 a jump 1.5 samples from the end is placed 0.125 off; jumps of a pair farther apart than
   about twelve steps of the finest grid are all found (90 apart at 32 768, 100 at 4 096, 3 at 1 024).
5. **Why it is not hazard 5.** At 1 024 samples the grids are N, 2N and 4N points, as WIN-4 states them, and the steps
   1 and 2 samples apart are 4 and 8 steps of the finest grid apart, more than its stencil of 3; still neither is
   reported, and the window is given smoothness 1. The persistence test takes 0.5 on the finest grid against 1.0 on the
   middle grid, whose stencil spans both steps, and drops each step (0.5 < 0.75 · 1.0); order 1 then finds the steps as
   jumps of the derivative.

Reproduction (README §1): the follow-up tests `staircasesAndPulsesInsideTheFrame()`, `jumpsCloseTogetherAndNearTheEdge()`
and `jumpsNearTheEdgesOfTheFrame()` of `VerifierAFollowUps`, and `recheckA3AnInteriorJumpIsLocatedWithinOneSample` of
`VerifierAProbes`; the figures land in `VerifierA/out/follow/wp501e-*.txt`.

What would resolve it: in the code, a jump of the window itself (order 0, no finite difference, so WIN-6's round-off
limit does not apply) confirmed on the frame's own samples and by refinement on the closure between them, not by
comparing stencils of different widths; every step a pair hides reported; the test extended with pairs of steps of one
sign and of opposite signs a few finest steps apart, and with a step beside each edge. And CR-039 item 1 amended as
below, because no grid of 2¹² points separates two jumps closer than its stencil.

Cited above and entered once for the batch: A-NB30 (the stability notes say no currency search was made; the second pass of 2026-11-21 made one) is entered in `WP-501d-A.md`, in its findings table, with its location and the argument for its severity.

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-3 (a jump placed up to 7.68 samples off above 8 192) | yes | fixed for a jump far from every other (D5); not fixed near an edge or another jump (A-73) | with the placing on the frame's samples undone (group UB), `anInteriorJumpIsLocatedWithinOneSample` fails with 2 issues, at 16 384 and 65 536 (`runs/undo-UB-1.out`); restored, compared byte for byte, `git diff` empty. My re-check passes at 13 of 14 frames and fails at 32 768, 0.9999 |
| B-10 (the defect of A-3) | no (B) | as A-3 | as A-3 |
| GA-2, GB-5 (WIN-4 against WIN-6; a change request) | GA-2 (my audit) | filed as CR-039 item 1, but its wording claims more than the code does (A-73); amendment below | `CR-039.md` item 1 |

## Change requests filed (FIX-4)

**CR (amendment of CR-039 item 1) — What a window's analysis can separate, and the acceptance of WP-501e**

| Field | Value |
|---|---|
| Status | Proposed |
| Kind | Specification defect (FIX-4): amends CR-039 item 1 (WIN-4, WIN-6) and §12's row of WP-501e |
| Raised by | Verifier A, lens N; WP-501e |
| Raised on | 2026-12-01 |
| Packages paused | WP-501e (FIX-4) |

**What.** CR-039 item 1 proposes for WIN-4's continuity row: "… A jump of the window itself is placed between the two
samples of the frame it separates, within one sample at every frame length; a discontinuity of a derivative is placed
within one step of the finest grid, 2⁻¹² of the frame." Proposed instead: "… Every jump of the window itself is
reported, the frame edges included: a jump is placed between the two samples of the frame it separates, within one
sample at every frame length, and a window with a jump has smoothness 0. Jumps closer together than three steps of the
finest grid, 3·2⁻¹² of the frame, and a jump that close to an edge, are reported as one, at the place of the larger, with
their summed size; this is the method's resolution (WIN-6). A discontinuity of a derivative is placed within one step of
the finest grid, 2⁻¹² of the frame." And §12, row WP-501e, acceptance: "Smoothness 0 for rectangular, 1 for triangular,
2 for Hann, and 0 for every window with a jump; a closure with an interior jump at least 3·2⁻¹² of the frame from every
other jump and from the edges is located within one sample; jumps closer than that are reported as one."

**Why.** The proposed wording says every jump is placed within one sample at every frame length. No grid of 2¹² points
separates two jumps that lie within one stencil of it, so the claim cannot be met above about 1 365 samples, where three
finest steps exceed one sample; the code merges such jumps (or drops them, A-73). WIN-4 as written (grids of N, 2N, 4N)
would separate them, and WIN-6 forbids that grid above 1 024 samples. The owner's choice is between the method's
resolution, stated, and a method that finds order-0 jumps on the frame's own samples (which WIN-6's round-off argument
does not forbid, since order 0 takes no difference): the wording above states the first; with the second, the clause
"Jumps closer together … are reported as one" is dropped and the acceptance keeps "within one sample" for every jump.

**Evidence.** A-73: the figures above (`VerifierA/out/follow/wp501e-jumps-near-the-edges.txt`,
`wp501e-jumps-close-together.txt`, `wp501e-staircases-and-pulses.txt`).

**Sections affected.** §6.4.2 WIN-4 (the continuity row) and WIN-6; §12 row WP-501e; `Docs/Numerics/window-smoothness.md`
(lines 19 and 44); the documentation of `WindowAnalysis.discontinuities` (`WindowAnalysis.swift:99–102`).

**Open blocking findings carried (FIX-3).** A-73: carried into this change request and the code change above.
