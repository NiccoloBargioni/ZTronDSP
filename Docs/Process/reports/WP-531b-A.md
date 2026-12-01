# Verifier report — WP-531b, lens N

| Field | Value |
|---|---|
| Package | WP-531b — Centred mode with look-ahead; latency |
| Lens | N (the row's lenses are "N, R"; the first is used, VER-1) |
| Verifier | A (agent); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of waves 4 and 5, the re-verifications of M1, M4a, M4b and M5a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (A-101, A-102) |

## What was received (VER-2)

- [x] The brief (`briefs/56-verifier-a-m5br.md`); the record of the fix cycle `fix-cycle-1-WP-513-612.md` (read in full; D1, D6 and D12 concern this package, and its table gives A-23 as "Already fixed (WP-901b)"); the record of M5c, `fix-cycle-1-WP-517-524.md`, for what it added to `Nodes/FloatRange.swift`; the earlier report of this lens for this package, read before this one replaced it; `audit-m5b-A.md` (it confirms A-20, A-21 and A-23 and names no gap for WP-531b).
- [x] The specification sections it cites: §5.3, §5.8 (O-2, O-6), §6.1, §6.10 (lines 1259–1268), REAL-5, STG-1, ACT-10, NUM-1, RT-7, §11.4–§11.6, §12 (the row); `CR-040` items 1, 2 and 6, which name this package, and item 12 (Proposed); `CR-033` (CR-VA-4); the stability note `harmonic-percussive.md` and row 16 of `currency-2026-11.md`.
- [x] The revision under review, as a checkout that can be run and modified: `checkouts/v-m5br-a/ZTronDSP`, built and run on the simulator `ztdsp-27-vm5bra` only.
- [x] The test, lint and coverage output: produced here (three full runs, Debug twice and Release once, and the gates; `VerifierA/out/*.summary.txt`, `VerifierA/out/gates/`). Coverage belongs to lens T and was not measured.
- [x] Nothing of the other verifier's findings, and nothing of the implementer's reasoning beyond the record the brief directs me to, before this report was filed. Three slips are disclosed. (a) A grep whose file pattern `WP-53[4-9]-[AB].md` also covered `WP-539-B.md` returned no line from that file, so nothing of it was seen. (b) A recursive grep over `Docs/Process/reports/` was refused by the session's permission check before it ran, twice: once in the checkout and once in its pristine copy (`.build/va-pristine/`); nothing was read. (c) A listing of `Docs/Process/*` printed the names of the files in the reports folder, those of Verifier B among them; no file of Verifier B was opened or read.

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| §12: ≡ offline (centred) | `run-full.sh` debug-run1, debug-run2, release-run1: `HarmonicPercussiveTests.theCentredStepEqualsTheOfflineSeparation(caseIndex:)` (3 cases; every component; each frame against the offline separation bit for bit, the left edge included; as many frames as the spectrogram less the look-ahead) | Passed in all three runs. Printed (debug-run2, release-run1): music, kernels 31 and 31, 71 frames of 513 bins; speech, 17 and 31, 77 frames; music, 5 and 3, 84 frames; each "equal the offline separation exactly, for each component" |
| The same, by my own computation | `check_refs.py masks`: 24 000 samples (noise, a 1.5 kHz sine, clicks), `STFT(512, 128)`, kernels 17 and 31; the centred step against the offline function, and both against the definition computed with `scipy.ndimage.median_filter(mode='reflect')` in double precision | 176 frames for each component, equal to the offline frames 0…175 bit for bit, each at its own index (offset 0); interior frames against the definition: harmonic 1.427·10⁻⁷, percussive 3.689·10⁻⁸, residual 1.424·10⁻⁷ of the frame maximum. The stream holds back 8 = (17 − 1)/2 frames, the look-ahead |
| §12: latency equals the look-ahead | `theLookAheadIsLatencyAndFramesKeepTheirTimes()` (kernel 17, hop 256: latency exactly 8 · 256 / 48 000 s, 8 frames fewer, the frames' times equal to those of the plain framing to the bit; causal: latency 0, a frame for every frame; the node's latency 8 and settling 8 frames; D12: on the node a plan makes, causal 0 and 16, centred 8 and 8); on samples, `check_refs.py hpss` (`HPSS`, `STFT(512, 128)`, kernels 17 and 31, centred, the three components summed, the delay found by least squares) | Passed in the three runs. The recipe's components add up to the input delayed by 1 408 samples, the declared latency: 384 for the round trip plus 8 hops of 128, the look-ahead; SNR 139.81 dB |
| A cold start | `aColdStartRefillsTheHistoryOfTheMedian()` (causal and centred, on magnitudes and on a complex spectrum; centred, the second pass waits for its look-ahead again); `mutate.sh M7` (`timeMedian.reset()` removed, `HarmonicPercussiveNode.swift:182`) | Passed in the three runs; M7 makes it fail (4 issues), with the stress test (4); restored, `cmp` identical |
| Fixes undone (FIX-1) | `mutate.sh G3` (D6: `FloatScaling.band` raised out of reach and the magnitudes not formed again, `FloatRange.swift:61`, `:118`); `mutate.sh G5` (D1's checks) | G3: `aLargeSignalIsSeparatedAsItsScaledCopy(scale:)` fails (12 issues); G5: `marginsAndFloorsBeyondSinglePrecisionAreRefused(alignment:)`, run for both alignments, fails (20 issues); both restored, `cmp` identical |
| The whole range, large end (A-21) | `VAFollowUps/e16SeparationAboveTheSquareRootOfTheRange()` (`out/edge-digest.txt`, lines 1230–1279): noise × 10¹⁸ … 10²⁰ through `HPSS(256/64, 17/17)`, both alignments, scaled back | Within 1.2·10⁻⁷ of the unit-scale output at every scale, centred as causal; 0 values not finite |
| The whole range, small end, centred (A-101) | New probe `VRFigures/h14CentredAndRecipeSeparationOfSmallSignals()` part (a), run by `probe-cycle-h14.sh`: `STFT(256/64)` (framed causally, its default); `HarmonicPercussive(select:, timeKernel: 5, frequencyKernel: 7, alignment: .centered, floor: 0)`; `InverseSTFT()`; noise × 2^e against the unit-scale output × 2^e | **Exact to 2^-58. Harmonic (percussive): 3.8·10⁻⁸ (4.6·10⁻⁸) of the largest value at 2^-60, 1.5·10⁻⁷ (1.8·10⁻⁷) at 2^-64, 5.3·10⁻⁶ (6.5·10⁻⁶) at 2^-68, 7.3·10⁻⁵ (8.9·10⁻⁵) at 2^-70, 0.067 (0.081) at 2^-75, 0.41 (0.50) from 2^-80 on**, where both components come out the same, half the delayed input (−2.07·10⁻²⁵ … 2.07·10⁻²⁵ at 2^-80). `out/vr-h14-centred-and-recipe-small-signals.txt`; probe build, pristine rebuild and `tree-check.sh` ("identical to the pristine copy") in the same script |
| Parameters at their extremes | `VATraps/t19HarmonicPercussiveExtremes()` (`out/trap-t19.txt`); `VAEdges/e10SeparationParameters()` (lines 810–940) | `timeKernel` Int.max, Int.min, 0, −1, 2 and 257 with `.centered` refused by name ("a median is taken over an odd number of values from 1 to 255, not …"); 255 on 31 frames gives 0 frames, the look-ahead of 127 frames not having arrived. Margins and floors single precision does not hold refused by name, on the step and offline; floor 0 gives the isolated value ½ (soft) and 0 (hard), the shares the type documents |
| CR-040 item 6, as written | `VAEdges/e12OfflineData()` (digest lines 1021–1032): the offline separation given NaN and +∞ magnitudes, through the CPU lanes, Metal and the automatic choice | Refused on every side with "Invalid parameter magnitudes: magnitudes[0] is nan (inf): a magnitude is a finite number that is not negative". The negative magnitude: `OfflineSeparationTests.magnitudesThatAreNotFiniteOrAreNegativeAreRefusedOnEverySide(median:)` passed in the three runs |
| Edge cases | `VAEdges/e11HPSS()` (lines 941–989, centred rows), e15 (lines 1179–1229), e16, h14 | See the lens block |
| RT-7 layer 2 | `perf-leaves.sh`, `p3-leaves.swift` item c (`MedianKernels.swift:163–167`, run per frame by this node in either alignment) | Compiles with the attributes; none carried (A-102) |

## Lens checklist (§11.5)

- **N — numerical correctness.**
  - *Definition.* §6.10, centred: H the median of frames t − (L_h − 1)/2 … t + (L_h − 1)/2, reflected at the start; frame t is emitted once frame t + (L_h − 1)/2 has arrived, and keeps its own time; the latency the step declares is that look-ahead (`HarmonicPercussive.swift:115–117`, `:179`, `:196`), and the node settles after `timeKernel − 1 − ahead` frames (`:199`). On a complex spectrum the node is a delay line of the look-ahead and begins with frames of silence (`HarmonicPercussiveNode.swift:67–72`, `:146–165`). Read against the offline separation and against my own definition above.
  - *Tolerance.* No tolerance was loosened. The centred step is held to the offline separation bit for bit; `HarmonicPercussiveTests.swift` and `HPSSTests.swift` have only gained lines since the initial commit of 2026-11-18 (161 and 87 added, none removed), and the tests added hold 10⁻⁶ of the peak or absolute 10⁻⁶.
  - *Precision.* `Float` magnitudes and masks, as WP-531a: on a complex spectrum the node forms the magnitudes with `FloatScaling.magnitudes` (`HarmonicPercussiveNode.swift:137`), the same line in either alignment. The large end is mended (D6). At the small end the magnitudes of bins whose parts lie below about 2^-62 are formed by squaring in single precision and are not formed again: A-101, measured here in centred mode (h14).
  - *Edge cases* (through `HPSS(256/64, 17/17, centered)`, which frames the centred step causally, e11; the step itself, h14, e10, t19):
    - empty and length 1: no frame, 0 samples;
    - DC: finite, 0 … 0.50000006; Nyquist: finite, ±0.50000006; silence: zeros; a full-scale square: finite, −1.0000002 … 1.0000001;
    - NaN and ±∞ samples: replaced by 0 at the source (NUM-1); the output is finite;
    - subnormal noise: zeros, the true components being subnormal (the format's limit);
    - large values: noise × 10¹⁸ … 10²⁰ the scaled copy within 1.2·10⁻⁷ (e16), × 10³⁰ finite (e11, e15). A DC of FLT_MAX gives finite output (−5.5·10³⁴ … 3.6·10³⁶), not the signal: the caveat CR-040 item 1 writes for a spectrum beyond single precision;
    - small values with a floor of 0: wrong from 2^-68 of the level, by half the signal from 2^-80 (A-101, h14);
    - `timeKernel` 255 on 31 frames: 0 frames, by the definition (the look-ahead has not arrived).
  - *`ALG`.* Currency: row 16 of `currency-2026-11.md`, "Current", and the first lines of `harmonic-percussive.md` (check of 2026-11-16); no network here, so the record was checked.
  - *First loss of accuracy, by my own search.* Small end, centred: from about 2^-60 of the level (3.8·10⁻⁸, one rounding), plainly from 2^-68 (5.3·10⁻⁶) with a floor below the bins (A-101). Large end: none up to 10³⁰.
  - *CR-040 tested as written.* Item 1: holds at the large end (e16, both alignments), not at the small end (A-101). Item 2: e10, on the step and offline, centred as causal. Item 6: e12 above. Item 12: the isolated value at floor 0, as WP-530.
  - *Carried findings.* The open findings of `OverlapAdder` (WP-118) and `Framer` (WP-503) do not show here: the step takes and returns spectra; resynthesis is the recipe's (WP-532).
- **STG-1** (the step `HarmonicPercussive`; the table of `WP-531a-A.md`, which this package shares, checked again for the centred mode):

| Item | Where | Seen |
|---|---|---|
| Fluent modifier | `HarmonicPercussive.swift:230–238` and `:242–250`, both with `alignment:` | Used by the valid fixture, `valid/OrderRulesOfConvolutionRhythmAndSeparation.swift:135` and `:141`; `theLookAheadIsLatencyAndFramesKeepTheirTimes()` builds the centred step with the modifier |
| Trailing `isActive:` | the initialiser, `HarmonicPercussive.swift:83–86`, and both modifiers, `:233`, `:245` | Present in all three |
| Fixtures per order rule | O-2: `O-02-HarmonicPercussiveAfterComplexConstantQ`, `…AfterDecibels`, `…AfterPower`, `…AfterPowerFluent`, `…AfterSamples`, `…BeginsABranch`, `…InsideIf`; O-6: `O-06-InverseSTFTAfterSeparatedMagnitudes`; must-compile: `valid/OrderRulesOfConvolutionRhythmAndSeparation.swift:78–86`, `:88–96`, `:97–102` | `Scripts/compile-fixtures.sh`: 8 valid fixtures compile, 142 invalid fixtures fail with their sentences |
| Order matrix | `Docs/OrderMatrix.md:59` | `Scripts/order-matrix.sh --check`: current |
| Latency and settling time | latency the look-ahead, (L_h − 1)/2 frames centred (`HarmonicPercussive.swift:115–117`, `:196`); settling L_h − 1 less the look-ahead (`:199`) | `theLookAheadIsLatencyAndFramesKeepTheirTimes()` (centred 8 and 8 on the node a plan makes) and `aColdStartRefillsTheHistoryOfTheMedian()` passed in the three runs |
| Allocation audit | `HarmonicPercussiveTests.theNodeRunsWithoutAllocating()` | Passed in the three runs |

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-101 | N: §6.10 for a floor the step accepts; CR-040 item 1 (the full entry is in `WP-531a-A.md`) | `Sources/ZTronDSPAnalysis/Nodes/FloatRange.swift:111–119`, called for a complex spectrum at `Sources/ZTronDSPAnalysis/Nodes/HarmonicPercussiveNode.swift:137`, in either alignment | Measured in centred mode by h14 (a): the separated and resynthesised noise at a floor of 0 is off by 5.3·10⁻⁶ of the largest value at 2^-68, 7.3·10⁻⁵ at 2^-70, 0.067 at 2^-75 and 0.41 (harmonic) and 0.50 (percussive) from 2^-80 on, where each component is half the delayed input. The bins' true magnitudes there are normal floats. Reproduce: `VerifierA/probe-cycle-h14.sh`; read `out/vr-h14-centred-and-recipe-small-signals.txt`, part (a). Resolution: as `WP-531a-A.md` | blocking |
| A-102 | RT-7, layer 2 (`WP-525-A.md` holds the full entry) | `Sources/ZTronDSPAnalysis/Nodes/MedianKernels.swift:163–167`, run for every frame by this node's median along frequency | `p3-leaves.swift` item c compiles with the attributes; the loop carries none (`out/perf-leaves.txt`) | blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-23 (blocking, VIS-2) | yes | Fix confirmed | "Already fixed (WP-901b)". `HarmonicPercussive.swift:72–74` documents `alignment` (which frames, the look-ahead declared as latency); `vis2_contract.py` 105 declarations `[ok]`, `vis2_scan.py` 0, `docs.sh --audit` exit 0; V1 makes the audit report 3 findings; restored |
| A-20 (blocking) | yes | Fix confirmed, centred as causal | D1. e10: floors 10⁻⁴⁰ … 5·10⁻³²⁴ and 10³⁹ refused by name on the step and offline; floor 0 gives ½ (soft), the documented equal share. `marginsAndFloorsBeyondSinglePrecisionAreRefused(alignment:)` passes for `.centered` in debug-run2 and release-run1; G5 makes it fail; restored |
| A-21 (blocking) | yes | Fix confirmed, at the large end | D6. e16 within 1.2·10⁻⁷ from 10¹⁸ to 10²⁰, both alignments; before the fix the centred components were zero from × 10¹⁹. G3 makes `aLargeSignalIsSeparatedAsItsScaledCopy(scale:)` fail; restored. The small end is A-101, new |
| CR-VA-1 | yes | Filed as CR-040 items 1 and 2 (Proposed) | Tested as written above: item 2 holds; item 1 holds at the large end, not at the small end (A-101) |
| CR-VA-4 | yes | Already filed as CR-033 (Proposed) | `Docs/Process/changes/CR-033.md` present |
| The other lens's VIS-2 findings ("Already fixed (WP-901b)" in the record) | no | Nothing broken in this lens's domain | VIS-2 measured for the whole batch as for A-23 |

## Change requests filed (FIX-4)

None. A-101 and A-102 are defects of the code; CR-040 item 1 already says what A-101's resolution must achieve.
