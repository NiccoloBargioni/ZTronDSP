# Verifier report — WP-531a, lens N

| Field | Value |
|---|---|
| Package | WP-531a — Streaming `HarmonicPercussive(select:)`: history ring, causal mode (`ALG`) |
| Lens | N (the row's lenses are "N, R"; the first is used, VER-1) |
| Verifier | A (agent); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of waves 4 and 5, the re-verifications of M1, M4a, M4b and M5a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (A-101, A-102) |

## What was received (VER-2)

- [x] The brief (`briefs/56-verifier-a-m5br.md`); the record of the fix cycle `fix-cycle-1-WP-513-612.md` (read in full; D1, D6, D7, D8 and D12 concern this package); the record of M5c, `fix-cycle-1-WP-517-524.md`, for what it added to `Nodes/FloatRange.swift`; `audit-m4br-A.md`/`audit-m4br-B.md` for the open findings of `OverlapAdder` (WP-118); the earlier report of this lens for this package, read before this one replaced it; `audit-m5b-A.md` (it confirms A-20, A-21 and A-22 and names no gap for WP-531a). The ledger's row also names a gap from the audit of lens B; that audit is closed to this lens by the brief, so the gap is lens B's to cover and was not looked for here.
- [x] The specification sections it cites: §5.3, §5.8 (O-2, O-6), §6.1, §6.10 (lines 1259–1268), §7.2 and §7.5 row 16, NUM-1, RT-2, RT-7, §11.4–§11.6, §12 (the row, STG-1); `CR-040` items 1, 2, 4, 5 and 12 (Proposed); `CR-033` (CR-VA-4); the stability note `harmonic-percussive.md` and rows 16 and 22 of `currency-2026-11.md`.
- [x] The revision under review, as a checkout that can be run and modified: `checkouts/v-m5br-a/ZTronDSP`, built and run on the simulator `ztdsp-27-vm5bra` only.
- [x] The test, lint and coverage output: produced here (three full runs, Debug twice and Release once, and the gates; `VerifierA/out/*.summary.txt`, `VerifierA/out/gates/`). Coverage belongs to lens T and was not measured.
- [x] Nothing of the other verifier's findings, and nothing of the implementer's reasoning beyond the record the brief directs me to, before this report was filed. Three slips are disclosed. (a) A grep whose file pattern `WP-53[4-9]-[AB].md` also covered `WP-539-B.md` returned no line from that file, so nothing of it was seen. (b) A recursive grep over `Docs/Process/reports/` was refused by the session's permission check before it ran, twice: once in the checkout and once in its pristine copy (`.build/va-pristine/`); nothing was read. (c) A listing of `Docs/Process/*` printed the names of the files in the reports folder, those of Verifier B among them; no file of Verifier B was opened or read.

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| §12: ≡ offline on interior frames (causal) | `run-full.sh` debug-run1, debug-run2, release-run1: `HarmonicPercussiveTests.theCausalStepEqualsTheOfflineMediansOnInteriorFrames(caseIndex:)` (2 cases) | Passed in all three runs. Printed (debug-run2, release-run1): speech, kernels 17 and 17, 69 interior frames of 513 bins; music, kernels 31 and 31, 56 interior frames; each "equal the offline medians exactly, for each component" |
| The same, by my own computation | `check_refs.py masks`: 24 000 samples (noise, a 1.5 kHz sine, clicks), `STFT(512, 128)`, kernels 17 and 31; the causal step against masks from the running median of the frames so far (reflected at the start) and the median along frequency of the same frame | 184 frames; harmonic 1.49·10⁻⁷, percussive 5.34·10⁻⁸, residual 1.28·10⁻⁷ of the frame maximum |
| The components | `theThreeComponentsAddUpToTheSpectrum`, `onAComplexSpectrumTheMaskIsAppliedAndThePhaseKept`, `theSeparationIsTheSameOnEitherSide`; the stress test `theSeparationOfEveryStressSignalStaysWithinTheSpectrumAndStartsCold()` | Passed in the three runs. "measured stability WP-531a": 261 frames of 513 bins, H + P + R within 8.0·10⁻⁸ of each bin, the harmonic part within 1.37·10⁻⁷ of the frame maximum of its definition |
| Stability note (`ALG`), a cold start | `mutate.sh M7`: `timeMedian.reset()` removed (`HarmonicPercussiveNode.swift:182`) | `aColdStartRefillsTheHistoryOfTheMedian()` (4 issues) and `theSeparationOfEveryStressSignalStaysWithinTheSpectrumAndStartsCold()` (4) fail; restored, `cmp` identical |
| Fixes undone (FIX-1) | `mutate.sh G3` (D6: `FloatScaling.band` raised out of reach and the magnitudes not formed again, `FloatRange.swift:61`, `:118`); `mutate.sh G5` (D1's checks) | G3: `aLargeSignalIsSeparatedAsItsScaledCopy(scale:)` fails (12 issues), with three tests of other packages; G5: `marginsAndFloorsBeyondSinglePrecisionAreRefused(alignment:)` fails (20 issues), with the other tests of D1; both restored, `cmp` identical |
| The whole range, large end (A-21) | `VAFollowUps/e16SeparationAboveTheSquareRootOfTheRange()` (`out/edge-digest.txt`, lines 1230–1279): noise × 10¹⁸ … 10²⁰ through `HPSS(256/64, 17/17)`, both alignments, scaled back | Within 1.2·10⁻⁷ of the unit-scale output at every scale, 0 values not finite (before the fix: 0.13 … 0.19 off from 3·10¹⁸) |
| The whole range, small end (A-101) | `VRHypotheses/h07ComplexSeparationOfSmallSignals()`: `STFT(256/64); HarmonicPercussive(select:, timeKernel: 5, frequencyKernel: 7, floor: 0); InverseSTFT()`, noise × 2^e against × 1 times 2^e; `VRTraps/h09ComplexSeparationControls()`: the STFT and its inverse alone, and `FloatScaling.magnitudes` on bins of parts 1.25·2^e | **h07: exact to 2^-58; 2.5·10⁻⁷ of the largest value at 2^-64, 8.7·10⁻⁶ at 2^-68, 3.8·10⁻⁴ at 2^-70, 0.176 at 2^-75, 0.999 (harmonic) and 1.001 (percussive) from 2^-80 on.** h09: the STFT and its inverse are exact to 2^-90 (6·10⁻⁸ at 2^-100); the magnitudes are exact to 1.25·2^-70 (1.1·10⁻²¹), 13.1 % off at 1.25·2^-75 (3.3·10⁻²³) and 0 from 1.25·2^-80 (1.0·10⁻²⁴), where the true magnitudes are normal floats |
| Parameters at their extremes | `VAEdges/e10SeparationParameters()` (lines 810–940); `VATraps/t19HarmonicPercussiveExtremes()` | Margins and floors single precision does not hold refused by name ("harmonicMargin: 3.5e+38 is larger in magnitude than 3.4028235e+38 …", "floor: 1e-40 is not 0 and smaller in magnitude than 1.1754944e-38 …"), on the step and offline; a steady bin gets the definition's share at every accepted margin |
| Edge cases | `VAEdges/e11HPSS()` (lines 941–989), e15 (lines 1179–1229), h07, h09 | See the lens block |
| RT-7 layer 2 | `perf-leaves.sh`, `p3-leaves.swift` item c (`MedianKernels.swift:163–167`, run per frame by this node) | Compiles with the attributes; none carried (A-102) |

## Lens checklist (§11.5)

- **N — numerical correctness.**
  - *Definition.* §6.10, causal mode: H the median of frames t − L_h + 1 … t, reflected at the start, P the median along frequency of frame t, the masks of WP-530 with CR-040 item 12's floor. On a complex spectrum the mask multiplies both parts and the phase is kept; on magnitudes the component's magnitudes come back. Read against `HarmonicPercussive.swift:122–138`, `:167–204` and `HarmonicPercussiveNode.swift:129–179`; held to the offline separation and to my own definition above.
  - *Tolerance.* No tolerance was loosened: 10⁻⁶ in `HarmonicPercussiveTests`; the interior frames exactly.
  - *Precision.* `Float` magnitudes and masks. On a complex spectrum the node forms the magnitudes with `FloatScaling.magnitudes` (`HarmonicPercussiveNode.swift:137`). That is `vDSP_zvabs`, √(re² + im²) in single precision, with the non-finite magnitudes formed again in double precision since D6 (`FloatRange.swift:111–119`). The large end is mended. At the small end the squares lose digits below parts of about 2^-62 and vanish below about 2^-75, and nothing forms those magnitudes again (A-101).
  - *Edge cases* (through `HPSS`, which frames the step centred, e11; and the step itself, h07, e10, e15):
    - empty and length 1: no frame, 0 samples;
    - DC: finite, 0 … 0.50000006; Nyquist: finite, ±0.50000006; silence: zeros; a full-scale square: finite, within ±1.02;
    - NaN and ±∞ samples: replaced by 0 at the source (NUM-1); the output is finite;
    - subnormal noise: zeros, the true components being subnormal (the format's limit);
    - large values: noise × 10¹⁸ … 10³⁰ finite and the scaled copy (e15, e16). A DC of FLT_MAX gives finite output, but not the signal: the caveat that CR-040 item 1 writes for a spectrum beyond single precision;
    - small values with a floor of 0: wrong from 2^-64 of the level, nothing from 2^-80 (A-101);
    - the causal step on a causally framed STFT and its inverse: largest sample 70.4 for noise within ±0.5 (e15). This is hazard 5 of `harmonic-percussive.md`, stated on the type (a causal separation is best framed centred); `HPSS` frames it so.
  - *`ALG`.* Currency: `currency-2026-11.md` rows 16 and 22, "Current" in both passes, and the first lines of `harmonic-percussive.md` (check of 2026-11-16); no network here, so the record was checked. Stability note: M7 above, and the stress test's figures reproduced.
  - *First loss of accuracy, by my own search.* Small end: from parts of about 2^-62 (≈ 2·10⁻¹⁹) with a floor below them (A-101). Large end: none up to 10³⁰; beyond the range the spectrum saturates, as CR-040 item 1 says.
  - *CR-040 tested as written.* Item 1: holds at the large end (e16, and the test lines "measured D6 (A-21)": within 3.1·10⁻⁷ at × 3·10¹⁸, 10¹⁹ and 10²⁰). It does not hold at the small end: magnitudes single precision holds as normal numbers become 0 (A-101). Item 2: e10. Items 4 and 5: the node holds `any MedianFilter` twice and `any MaskFunction` once, each called once per frame (`HarmonicPercussiveNode.swift:147`, `:166`, `:167`), never per bin; the item waits for the owner. Item 12: as WP-530.
  - *Carried findings.* The open findings of `OverlapAdder` (WP-118) and of `Framer` (WP-503) do not show here: the step takes and returns spectra, and resynthesis is the recipe's (WP-532) or the caller's `InverseSTFT`.
- **STG-1** (the step `HarmonicPercussive`, shared with WP-531b):

| Item | Where | Seen |
|---|---|---|
| Fluent modifier | `HarmonicPercussive.swift:230–238` (complex spectrum) and `:242–250` (magnitudes on any axis) | Used by the valid fixture, `valid/OrderRulesOfConvolutionRhythmAndSeparation.swift:135` and `:141` |
| Trailing `isActive:` | the initialiser, `HarmonicPercussive.swift:83–86`, and both modifiers, `:233`, `:245` | Present in all three |
| Fixtures per order rule | O-2: `O-02-HarmonicPercussiveAfterComplexConstantQ`, `…AfterDecibels`, `…AfterPower`, `…AfterPowerFluent`, `…AfterSamples`, `…BeginsABranch`, `…InsideIf`; O-6: `O-06-InverseSTFTAfterSeparatedMagnitudes`. Must-compile: `valid/OrderRulesOfConvolutionRhythmAndSeparation.swift:78–86` (O-2 on the complex spectrum, then O-6's `analysis.inverse`), `:88–96` (magnitudes, mel), `:97–102` (constant-Q magnitudes) | `Scripts/compile-fixtures.sh`: 8 valid fixtures compile, 142 invalid fixtures fail with their sentences |
| Order matrix | `Docs/OrderMatrix.md:59` | `Scripts/order-matrix.sh --check`: current |
| Latency and settling time | latency the look-ahead: 0 causal, (L_h − 1)/2 centred (`HarmonicPercussive.swift:115–117`); settling L_h − 1 less the look-ahead (`:199`) | `theLookAheadIsLatencyAndFramesKeepTheirTimes()` and `aColdStartRefillsTheHistoryOfTheMedian()` passed in the three runs |
| Allocation audit | `HarmonicPercussiveTests.theNodeRunsWithoutAllocating()` | Passed in the three runs |

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-101 | N: §6.10 for a floor the step accepts (0, or any floor below the bins); CR-040 item 1 ("this changes no value that single precision holds as a normal number") | `Sources/ZTronDSPAnalysis/Nodes/FloatRange.swift:111–119` (`FloatScaling.magnitudes`: `vDSP_zvabs`, and a second pass in double precision only where a magnitude is not finite), called for a complex spectrum at `Sources/ZTronDSPAnalysis/Nodes/HarmonicPercussiveNode.swift:137` | h09: `FloatScaling.magnitudes` exact to parts of 1.25·2^-70, 13.1 % off at 1.25·2^-75, 0 from 1.25·2^-80, against true magnitudes of 1.5·10⁻²⁴ and up, normal floats. h07 with `floor: 0`, kernels 5 and 7: the separated and resynthesised noise is off by 3.8·10⁻⁴ of the largest value at 2^-70, by 0.176 at 2^-75, and by the whole of it from 2^-80. With every magnitude 0, both medians are 0 and each mask is ½, so harmonic and percussive both return half the input. The STFT and its inverse alone are exact to 2^-90 (h09), so the loss is the step's. With the default floor of 10⁻¹⁰ such bins get no share by the definition, so it shows where a caller lowers the floor, as §6.10 and CR-040 item 12 allow. `Magnitude()` calls the same helper (`SpectralValueNode.swift:27`, WP-534, not of this batch). Reproduce: probes copied in (README), `run-probes.sh 'VRHypotheses/h07ComplexSeparationOfSmallSignals()'` and `'VRTraps/h09ComplexSeparationControls()'`; read `out/vr-h07-complex-separation.txt`, `out/vr-h09-complex-separation-controls.txt`. Resolution: form small magnitudes without squaring in single precision. For example, scale a frame whose largest part lies below 2^-40 up by a power of two before `vDSP_zvabs` and the magnitudes back, as D6 does at the large end; or form in double precision every magnitude whose parts lie below 2^-60. Add a test at 2^-70 and 2^-90 with a floor of 0 | blocking |
| A-102 | RT-7, layer 2 (WP-525's report holds the full entry) | `Sources/ZTronDSPAnalysis/Nodes/MedianKernels.swift:163–167`, run for every frame by this node's median along frequency | `p3-leaves.swift` item c compiles with the attributes; the loop carries none (`out/perf-leaves.txt`) | blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-20 (blocking) | yes | Fix confirmed | D1. e10: margins from 3.5·10³⁸ and floors 10⁻⁴⁰ … 5·10⁻³²⁴ refused by name, on the step and offline; the steady bin gets 1 at margins 1 … 10³⁰. `marginsAndFloorsBeyondSinglePrecisionAreRefused(alignment:)` passes in debug-run2 and release-run1 (`check_named_tests.py`); debug-run1 had no failing test; G5 makes it fail; restored |
| A-21 (blocking) | yes | Fix confirmed, at the large end | D6. e16 within 1.2·10⁻⁷ from 10¹⁸ to 10²⁰; `aLargeSignalIsSeparatedAsItsScaledCopy(scale:)` passes in debug-run2 and release-run1; G3 makes it fail; restored. The small end is A-101, new |
| A-22 (blocking, VIS-2) | yes | Fix confirmed | "Already fixed (WP-901b)". `vis2_contract.py` 105 declarations `[ok]` (`HarmonicPercussive.swift` among them); `vis2_scan.py` 0; `docs.sh --audit` exit 0; V1 makes the audit report 3 findings; restored |
| CR-VA-1 | yes | Filed as CR-040 items 1 and 2 (Proposed) | Tested as written above: item 2 holds; item 1 holds at the large end, not at the small end (A-101) |
| CR-VA-4 | yes | Already filed as CR-033 (Proposed) | `Docs/Process/changes/CR-033.md` present |
| B-20 | no | Fix confirmed, as A-20 | The record maps it to D1 "as A-20"; e10 |
| The other lens's VIS-2 findings ("Already fixed (WP-901b)" in the record: B-1, B-3, B-5, B-7, B-9 … B-12, B-14, B-19, B-21, B-22, B-26) | no | Nothing broken in this lens's domain | VIS-2 measured for the whole batch as for A-22 |

## Change requests filed (FIX-4)

None. A-101 and A-102 are defects of the code; CR-040 item 1 already says what A-101's resolution must achieve.
