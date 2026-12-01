# Audit of Verifier B: M4, second half, re-verification after fix cycle 1 (WP-418c, WP-422 … WP-427, WP-428b, WP-431a … WP-440)

| Field | Value |
|---|---|
| Audited | Verifier B's 24 reports `WP-<id>-B.md` of this round and its folder `VerifierB/` |
| Auditor | an agent; not the implementer, not Verifier A or B, not the integrator |
| Revision | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (checkpoint "fix-m5c"). In this checkout `Sources/` and `Tests/` are identical, file for file, to the main tree (`diff -rq`, before and after my runs) |
| Where | checkout `v-m4br-b`, simulator `ztdsp-27-vm4brb`, 2026-12-01 |
| Read | the brief `53-verifier-b-m4br.md`; §6.3.5, §6.3.8, §9.3, §11.4–§11.8, STG-1, the M4 rows of §12, Appendix A; the fix record `fix-cycle-1-WP-418c-440.md` and section 1 of the later records (M5a, M5b, M5c); CR-018, CR-029, CR-032, CR-033, CR-038, CR-040; `audit-m4b-B.md`; the cited sources |
| Not read | anything Verifier A wrote for these packages |

## In brief

- **Duty 1.** All 17 blocking findings stand and are blocking. 16 are confirmed. B-17 is confirmed in part: its sweep of centres below 20 Hz lies outside the acceptance domain of §6.3.5. I reproduced every finding with my own runs of the verifier's probes and with three exact checks of my own (Appendix).
- **Duty 2.** All 24 reports exist, each with the second lens of its row and the verdict I was given. Every acceptance check of every row is shown run, with how and with what result. The gaps of the last audit are closed except two: STG-1 and the lens-N edge cases. The new gaps are omitted statements of lens duties, listed below. None of them hides a defect that I could find.
- **Spot checks.** I ran the acceptance tests behind five `pass` verdicts: WP-433, 435, 436, 437 and 438a. All pass, and every recorded figure equals the verifier's to the last digit. I also reproduced WP-436's BL-2 exactly. Its non-blocking grade is a judgement the integrator should see (see "Gradings behind `pass` verdicts").

## What I ran

1. **The verifier's probes.** I ran them with one build, `ZTD_DEVICE=ztdsp-27-vm4brb .build/audit/run-audit.sh .build/audit/plan1.txt .build/audit/logs1`. This follows the same steps as `VerifierB/run-probes.sh`: copy `VerifierB/probes/*.swift` in as `Tests/ZTronDSPDesignTests/VB_*.swift`, build, then run one `Scripts/xc.sh test-only` call per filter. Each filter wrote to an output folder of mine.
   - **The 20 filters:**
     - `VBTrapTests`: `customEstimateIntMaxScheme()`, `customEstimateIntMaxRollOff()` and the two controls;
     - `VBGridExtraTests`: `savitzkyGolaySignalsAndDesigns()`, `alphaBetaParametersAndSignals()`, `polarRootsAndFIRResponses()`, `orderStrategies()`, `leastSquaresAndEstimates()`, `analysesOfExtremeSystems()` and `rateChangersGainAndFiltersOnExtremeSignals()`;
     - `VBGridArgumentTests` (13 tests) and `VBRangeKernels`;
     - `VBLensNSearch`: `analysisOfLargeFiniteSystems()`, `followUps()`, `bandBoostBandwidthForms()` and `butterworthOverCutoffs()`;
     - `VerifierBProbes`: `p439Inherited()`, `p426Weights()` and `p422Narrow()`.
   - **The outcome.** The two `Int.max` trap filters ended their process (exit 65). The other 18 passed. The copies were removed afterwards.
2. **The verifier's oracles, on my output folders:** `o418c_orders.py`, `o427_range.py`, `o434_range.py`, `o434_sg_overflow.py`, `grid_report.py`, `search_lens_n.py` (431a, 431b), `o426_weights.py`, `o426_symmetry.py`, `o426_oracle_check.py`, `o422_narrow.py` and `o422_sections.py`.
3. **My own exact checks** (Appendix):
   - `range_check.py`: the exact output of the realised FIR, interpolator and biquad kernels, in `Fraction` arithmetic;
   - `sg_exact.py`: exact Savitzky–Golay weights from Gram polynomials;
   - `dec_check.py`: the decimator, for the spot check.
4. **Spot checks.** `.build/audit/spot.sh` ran `ParityTests`, `RateStageTests`, `GainStageTests` and `PrecisionTests`, each in its own `Scripts/xc.sh test-only` call. It then ran `TMPDIR=$PWD/.build/tmp Scripts/order-matrix.sh --check`.

Everything under `.build/` is deleted at the end of this audit, so the key numbers are quoted below and my three scripts are in the Appendix.

## Duty 1: the blocking findings

| # | Packages | Verdict | Severity | Evidence (my runs) |
|---|---|---|---|---|
| B-1 | 424 | confirmed | blocking | `customEstimateIntMaxScheme()` and `customEstimateIntMaxRollOff()`, each in its own process, end it: exit 65, "Restarting after unexpected exit, crash, or test timeout". The controls (`Int.max − 1`) are refused `unsupportedConfiguration`: "needs about 9223372036854775807 taps, above the longest supported filter of 1048576". The trap is at `FIR/FIRDesign.swift:261`. It evaluates `max(estimate, 1) - 1 + step - 1` left to right, so `Int.max − 1 + step` overflows before the last `− 1`; the control's `Int.max − 2 + step` does not. §9.3 allows no trap, and no change request covers this one |
| B-2 | 432c, 434 | confirmed | blocking | `range_check.py` on `Filter(FIRSystem { Taps(Savitzky–Golay 7, 4) })`, input of ±3.4028235e38 with the signs of the weights: 146 of 512 outputs are ∞. The exact output of the realised kernel lies beyond the range at 73 of them. At the other 73 it is inside the range, as low as 0.6104·gfm. `o434_sg_overflow.py` agrees: a single-precision running sum leaves the range on the way. The `SavitzkyGolay` stage lowers to the same kernel: 18 of its 350 finite-input calls give ±∞. CR-040's note says these kernels return ±∞ "where their true output exceeds the range", which misdescribes the code |
| B-3 | 434 | confirmed | blocking | `alphaBetaParametersAndSignals()`: 50 of 336 finite-input tracker calls return ±∞, through the stage and through `DSP.alphaBeta` alike. `o434_range.py`: in 96 of 96 rows, ±∞ stands only where the exact output lies beyond the range, so nothing is spurious. The grade rests on the absence of a change request. CR-040's note names "the direct FIR, the biquad, the gain, the rate changers", not the tracker, and its item 1 is written for the analysis target. If the owner reads the note's list as examples only, B-3 becomes the same kind as BL-2 (non-blocking) |
| B-4 | 427 | confirmed | blocking | `savitzkyGolaySignalsAndDesigns()`: 14 of 350 finite-input calls of `DSP.savitzkyGolay` return ±∞, at ±3.4028235e38. `o427_range.py`: in 100 of 100 rows the count of ±∞ equals the count of samples whose exact output lies beyond the range. The footing is the same as B-3: an offline function of the design target, which CR-040 does not name |
| B-5 | 431d | confirmed | blocking | `polarRootsAndFIRResponses()`: `FIRSystem { Taps([1.8e308, 1.8e308]) }.frequencyResponse(at: [0, 1, π])` has 2 of its 6 parts ∞. The response at 0 is 2·gfm, beyond the range of a double, and Horner's rule in `FIRMath.response` overflows (`FIRSystem.swift:211–215`). The zero-pole analysis of the same taps clamps to gfm, as the convention at `LTISystem.swift:61–63` states. The FIR system's own response does not, and NUM-1 allows no ∞ |
| B-6 | 418c, 432a | confirmed | blocking | `orderStrategies()` and the scheme rows of `VBGridArgumentTests`, against `o418c_orders.py`. A loss of 1e-46 dB needs Butterworth 84 or Chebyshev 45, yet is refused "stopband: no finite order meets this scheme". A loss of 5e-324 dB needs elliptic 189, yet is refused "minimumAttenuation: the minimum attenuation must exceed the maximum loss". The stage `BandPass(.elliptic(…), …, maximumLoss: .decibels(5e-324), …)` carries the second refusal to plan compile "(at BandPass[0])". Every order named is ≤ 512. This is wave-4 B-3, inherited; no change request |
| B-7 | 428b, 432c, 439, 440 | confirmed | blocking | `analysisOfLargeFiniteSystems()` and `followUps()`: for x = 1e80, 1e90 and 1e100, `analysis(sampleRate:)` (the `async` entry, which runs `SystemAnalysis.analyse`) throws "Invalid parameter sections: a cascade to measure has at least one section and finite coefficients". x = 1e70 and 1e110 are analysed. `Filter(IIRSystem { … })` at 1e80 is refused "sections: a coefficient of the cascade is not a finite number (at Filter[0])". The system is finite and stable; `spreadingGain()` (`Realization.swift:25–59`) makes the coefficient infinite. The documented throws (`SystemAnalysis.swift:461–464`) do not include this one |
| B-8 | 428b, 440 | confirmed | blocking | `vbn428bLarge.json`: for x = 1e110 and 1e200, `groupDelay` is nil at all five frequencies, and the script holds 512 NaN. The delay does not depend on x: at 1e70 it is 3.75, 3.2690, 2.8305, 2.7582 and 3.1526 samples. The mask (`LTISystem.swift:332–341`, `magnitude < .greatestFiniteMagnitude`) reads the clamp as "undefined". §6.3.8 and MAT-3 allow undefined only where \|H\| < 10⁻¹² of its largest value |
| B-9 | 431b | confirmed | blocking | `search_lens_n.py 431b` and `followUps()` give the report's thresholds. At centre 1 kHz, +6 dB, order 1:<br>• the width is off by more than 10⁻⁶ from 7.8e-7 Hz;<br>• property 2 fails from 2.47e-10 Hz (`.octaves`) and 4.38e-10 Hz (`.hertz`);<br>• property 1 fails from 7.8e-10 Hz.<br>With `.q` at a centre of 20 Hz, properties 2, 1 and 5 fail from Q 5·10¹⁰, 8.9·10⁹ and 8.9·10¹². A band of 1e-11 Hz gives 5.456 dB at the centre; bands of 1e-12 and 1e-13 Hz give `isStable == false`. §6.3.5 bounds a band only from above (0.49·f_s), so these bands lie inside its acceptance domain. VB-CR-3 is only a proposal |
| B-10 | 418c, 422, 431a, 431c, 431d, 432a, 432b, 432c | confirmed | blocking | `grid.jsonl` and `extra.jsonl` give the names the reports cite:<br>• `cutoff: .hertz(.nan)` → `frequency`;<br>• `from: .hertz(1.8e308)` → `response`;<br>• `cutoff: .hertz(2.2e-308)` → `order`;<br>• `Zero(onUnitCircleAt: .hertz(.nan))` → `frequency`;<br>• an analog band-stop edge of 1e300 Hz → `transformation`;<br>• the matched peak's gains and centres → `bandwidth`;<br>• the shelves' `.q(1e±150 …)` → "Unstable design", with no argument named.<br>CR-038 item 8 says "A refusal names the argument that holds the value", and that a shelf names `slope`. The change request therefore misdescribes the code. Section 4 of the fix record keeps `frequency` on purpose ("A rename would need a change request") |
| B-11 | 418c, 424, 431c, 431d, 440 | confirmed | blocking | Each comment was read. `FIRDesignMethod.swift:300–302` (`leastSquares`) has no allocation half, although its twin at `:294–296` says it does not allocate. The same holds for `SystemElements.swift:17`, `:30`, `:591` and `:607`, and for `SystemAnalysis+MATLAB.swift:7–10`. The weakest case is WP-418c's `FilterOrderStrategy.swift:363–379`. There the protocol's statement ("the stock ones do not allocate") covers the strategies the accessors return, but not the accessors themselves. It is graded as the wave-4 audits graded scoped statements (B-6 … B-9) |
| B-12 | 432a, 432b | confirmed | blocking | `range_check.py`, exact recursion with the sections' double coefficients, on a constant 3.4028235e38:<br>• `LowShelf(1 kHz, −12 dB)` gives 512 NaN of 512, though its exact output never leaves the range (0 samples beyond, as little as 0.1778·gfm);<br>• `LowPass(.butterworth, 1 kHz, order 2)` gives 501 non-finite outputs (497 NaN). The exact output is beyond the range at 94 samples; 407 others are not finite where it is inside, from sample 11, as low as 0.5312·gfm.<br>CR-040's note ("±∞ where their true output exceeds the range") misdescribes the single-precision biquad, which returns NaN |
| B-13 | 428b, 439, 440 | confirmed | blocking | `analysesOfExtremeSystems()` and `p439Inherited()`: `FIRSystem { Taps([±5e-324, 0.5, 0.25]) }` reports a zero at ∓∞. `p439Inherited()` shows the `async` report equal to the synchronous one, and the script writes `Inf`. The exact zero, about ∓1.0e323, lies beyond the range of a double. NUM-1 allows no ∞, and the convention at `LTISystem.swift:61–63` states such values as ±gfm. This is wave-4 B-2 (WP-402), inherited and upheld then |
| B-14 | 431a | confirmed | blocking | `search_lens_n.py 431a` on `butterworthOverCutoffs()`, for `LowPass(.butterworth, cutoff: f, order: 4)` at 48 kHz:<br>• \|H\| is off by more than 0.01 dB from 1e-9 Hz (−3.023392 dB at the cutoff) and from 23 999.999 999 997 6 Hz;<br>• a pole is on the unit circle from 1.778e-12 Hz;<br>• at 3.16e-77 Hz the gain at 0 Hz is +18.7 dB;<br>• 278 of the 351 designs returned are off by more than 0.01 dB or unstable.<br>`Docs/Numerics/iir-design-digital.md:44` says that the zero-pole form "describes the design without it", which these figures contradict |
| B-15 | 438b | confirmed | blocking | `range_check.py` on `Interpolate(by: 2)`, constant 3.4028235e38: 961 of 1 024 outputs are ∞. The exact output is beyond the range at 487 of them. The other 474 are inside the range, from 0.9412·gfm, the first at output 55. `DSP.interpolate` gives the same counts (`extra-signals.jsonl`). CR-040's note misdescribes the code here |
| B-16 | 426 (427, 434 inherit it) | confirmed | blocking | `o426_weights.py`, and my own exact weights (`sg_exact.py`, Gram polynomials in `Fraction`). Each figure is the largest difference from the exact weights, relative to the largest exact weight: 65/40 gives 0.018, 101/50 1.35, 10 001/84 2.18 (asymmetric by 1.03; centre 0.00307 against 0.00544) and 65/64 first derivative 2.69 (centre −0.161 against 0). The finding's "from order 40" understates where the error begins. It exceeds STG-2's 10⁻¹⁰ from order 20 (31/20: 8.8e-10; 101/20: 3.7e-10) and a Float's 2⁻²⁴ by 31/24 (7.0e-8). At 65/32 it is 1.3e-5, and at 31/30 first derivative 8.6e-5. The report's own acceptance table gives the order-20 figures, so the record is consistent; only the finding's headline is late |
| B-17 | 422 | confirmed in part | blocking | `o422_narrow.py` and `o422_sections.py` on `p422Narrow()` reproduce every figure:<br>• Jury failures 27 of 88 (Q), 44 of 74 (hertz), 59 of 74 (centre) and 31 of 39 (rate);<br>• property 1 lost from Q 1.58e12, from 5e-11 Hz and from 4.8e17 Hz, and the section from 5e-10 Hz and 4.8e11 Hz;<br>• at a 1e-12 Hz centre, 28.97 dB (zero-pole form) and 322 dB (section);<br>• 17 designs the stage runs whose section misses the centre gain by more than 0.01 dB, worst −5.141 dB (0.86 dB at the centre of `MatchedPeak(…, bandwidth: .hertz(1.58e-12))`).<br>**In part:** §6.3.5's acceptance holds "for … centres from 20 Hz to 0.45·f_s", so the centre sweep (1e-4 Hz down) is outside the acceptance domain. The report's statement that §6.3.5 states no lowest centre is therefore inaccurate. That part stands only as a result returned without refusal. The Q, width and sample-rate sweeps keep a 1 kHz centre, inside the domain (the domain bounds a band only from above), and 16 of the 17 running designs are among them. Properties 1 and 5 are violated there |

### Notes on the rules and the severities

- **Change requests.** None of the 17 is covered by an accurate change request:
  - CR-038 item 8 misdescribes the names (B-10).
  - CR-040's note misdescribes the single-precision kernels where they return NaN or a spurious ∞ (B-2, B-12, B-15), and does not name the tracker or the offline functions (B-3, B-4).
  - VB-CR-1, VB-CR-2 and VB-CR-3 are proposals for the owner.
- **The two closest calls are B-3 and B-4.** Their infinities stand only where the exact output lies beyond the range. Their grade follows from CR-040's note listing four kernels by name. The verifier applies that reading in every package: BL-2, for the kernels the note names, is non-blocking. So the grading is consistent.
- **An extra observation, not a finding of the verifier:**
  - Negative tiny losses (−2.2e-308 dB, −1e-150 dB) reach the scheme path of the stages. WP-418c-B's BL-4 records that they are refused under a wrong reason.
  - `ZeroPoleGain.groupDelay` and the analysis's group delay differ by one sample on the same system. This is a difference of representation, not a defect.

## Duty 2: gaps in the verification

All 24 reports exist, with the lens of the row's second column and the verdict I was given. Each states every acceptance check of its row with how it was run and what came back.

The gaps of the last audit (`audit-m4b-B.md`) are closed, with two exceptions:

- **Closed:**
  - WP-440's Octave check: `golden.sh --octave` 11 of 11, and 15 of the verifier's 18 scripts;
  - WP-422's coverage per file (`EqualizerStages.swift`, `Fluent.swift` at 100 %);
  - PLAT-1 in all eleven lens-A reports;
  - WP-437's settling time.
- **Not closed:**
  - STG-1 for the other stages;
  - the lens-N edge cases, which are still partial.

The later fix records (M5a, M5b, M5c) change no file of these packages. M5b's changes to `Convolve.swift` and `ztd_partitioned.c` lie in another batch, and M5c only mentions `Gain.swift` and `SmoothingStages.swift` as seen. The reports' silence on them is therefore no gap.

| Package (lens) | Gap | What I checked |
|---|---|---|
| WP-431a (N) | "No tolerance was loosened to make a test pass" (§11.5 lens N; the brief, line 31) is not stated. The edge cases empty, length 1 (the FIR responses by length), silence and full scale are neither shown nor marked not applicable, which the brief's binding item 2 asks for | Not re-verified (Duty 2) |
| WP-431b (N) | The tolerance statement is missing. Empty, length 1, silence and full scale are not addressed. DC and Nyquist appear only as "the centre at the edges of the band" | Not re-verified |
| WP-431c (N) | The tolerance statement is missing. Silence and full scale are not addressed | Not re-verified |
| WP-431d (N) | The tolerance statement is missing. A single tap (length 1), a zero at 0 Hz and at Nyquist, silence and full scale are not addressed | Not re-verified |
| WP-435 (N) | The tolerance statement is missing. The edge cases are delegated to the grids of other reports, with a pointer, which I accept | `ParityTests` run (spot check below) |
| WP-440 (N) | The tolerance statement is missing. The edge cases are the scale x of one system plus four kinds of system. Empty, length 1, silence, full scale and non-finite input are not addressed | Not re-verified |
| WP-422 (T), 432a, 432b, 432c, 436, 438a, 438b (A) | STG-1 is not shown. STG-1 is part of every stage row (the preamble of §12: "The rows do not repeat this") and of done (§11.8 item 4): fluent modifier, `isActive:`, order fixtures, the order matrix, latency and settling time, allocation audit. Only WP-434 and WP-437 state it. For WP-422 it concerns the `MatchedPeak` stage (CR-018 item 4) | `Scripts/order-matrix.sh --check`: "57 stages on 21 domains, 142 cells accepted; the committed matrix is current" (rows for `MatchedPeak`, the response and equaliser stages, `Filter`, and the four rate changers). `aThousandBlocksOfTheRateChangersAllocateNothing` passes. Nothing hidden in what I ran |
| WP-418c, 424, 428b (A) | Decorator conformance (§5.5.2) is neither stated nor marked not applicable, which binding item 4 of the brief asks for. WP-428b also omits VIS-1 | Not applicable in substance (a strategy, a design method, an analysis value) |
| All eleven lens-A reports (418c, 424, 428b, 432a, 432b, 432c, 434, 436, 437, 438a, 438b) | The UIKit boundary (§8.6) and approval-gated API (§9.5) are part of lens A (§11.5; the brief, line 33), but no report states them | `Sources/ZTronDSPDesign` has no `import UIKit`, `SwiftUI` or `Combine`, and no `AnyView`. Its two `@available(*, unavailable …)` are builder diagnostics. Nothing hidden |
| WP-434 (A) | No stage written outside the package is driven through the plan compiler (wave-4 binding item 5), and the report does not say why this does not apply. Its "Audit gaps" row lists PLAT-1, §5.3, Decorator and VIS-2 only | Not re-verified; the row's acceptance concerns the stage alone |
| WP-433 (R) | "No hidden copies" and complexity as registered in §7.2 are not stated. SEL-3 is stated in substance: the plan holds the chosen precision | Not re-verified |

### Gradings behind `pass` verdicts

These are for the integrator, not gaps. I change no verdict.

- **WP-436, BL-2.** I reproduced it exactly with `dec_check.py`. On a constant 3.4028235e38, `Decimate(by: 2)` puts out 218 ∞ of 256. The exact output of the realised kernel lies beyond the range at 14 of them, and at the other 204 it is inside the range by about 1.1·10⁻⁸ relative (≥ 0.9999999888·gfm). On the step at 100 the counts are 168, 14 and 154. CR-040's note says the rate changers return ±∞ "where their true output exceeds the range". By the letter, the note misdescribes these 204 outputs, and the brief makes such a change request blocking. The verifier's argument is that the difference lies below the rounding of a 105-term single-precision sum, so no arithmetic on the Float taps can tell those values from values beyond the range. I find that argument sound in engineering terms, but it is a judgement, and `pass` rests on it. Unlike B-15, where outputs as low as 0.94·gfm are ∞, nothing here stands well inside the range.
- **WP-440, BL-8.** This is the report's own grading; I did not run Octave. The scripts of finite, stable systems with subnormal roots do not run under Octave. The report keeps this non-blocking by reading the row's "it runs under Octave" as the golden scripts. The package is blocking anyway, but once B-7, B-8, B-11 and B-13 are fixed, this reading will decide its verdict.

## Spot checks: the `pass` verdicts with the thinnest evidence

Each was run with `ZTD_DEVICE=ztdsp-27-vm4brb Scripts/xc.sh test-only <suite>` on this revision's stock tests (`.build/audit/spot.sh`).

| Package (lens) | What I ran | Result |
|---|---|---|
| WP-435 (N) | `ZTronDSPDesignTests/ParityTests` | 12 of 12 pass (`row01ButterworthPrototype` … `row12ZeroPoleGainAndTransferFunctionAnalysis`). Appendix A has 13 rows; the FFT row is WP-502's, so the row's "one passing test per row" holds |
| WP-436 (A) | `ZTronDSPDesignTests/RateStageTests` (12 tests) | All pass:<br>• `decimationIsFilterThenSubsample`: −132.62621729823104 dB;<br>• the alias of a full-scale tone above the new Nyquist frequency: −90.07 dB;<br>• the default filter's rejection: 0.2313 dB above 80 dB;<br>• `downstreamOfADecimatorTheRateIsTheReducedOne` and `everyRejectionFromTenToTwoHundredDecibelsIsMet` pass.<br>Every figure equals the report's. Also `dec_check.py` above |
| WP-438a (A) | the same run | `subsampleAndUpsampleAreTheToolkitFunctions` and `aRateChangerThatIsSwitchedOffSuspendsWhatFollows` pass; `aThousandBlocksOfTheRateChangersAllocateNothing` passes. The same run gives WP-438b's figures: −135.46 dB, the image 94.31 dB down, SNR 87.96 dB |
| WP-437 (A) | `ZTronDSPDesignTests/GainStageTests` (8 tests) | All pass. The gain during a ramp against the straight line is 4.808108011733481e-08 (bound 1e-5), equal to the report's |
| WP-433 (R) | `ZTronDSPDesignTests/PrecisionTests` (11 tests) | All pass, the grid test and `theMeasurementRunsOnTheControlContextNotOnTheMainThread` among them:<br>• −100.20530926056364 dB on the measurement's signals (bound −100) and −97.22339839898368 dB on unseen noise (held to −95);<br>• 180 of 448 designs run in single precision;<br>• the kernels' figures: −99.13 dB (`vDSP_biquad`), −111.14 dB (the C loop), −115.86 dB (`vDSP_biquadm`), and −144.50 dB for the stress design.<br>Every figure equals the report's |

WP-423 and WP-425 were not spot-checked: their evidence (mutations per expectation, golden files reproduced bit for bit, coverage per file) is the fullest of the batch.

## Housekeeping

- **Writes.** I wrote only `.build/audit/` and this file, plus the checkpoint rsync. The probe copies in `Tests/` were removed by the runner. `Sources/` and `Tests/` were compared with the main tree before and after: identical.
- **One cache file restored.** My run of the verifier's `o426_weights.py` wrote a bytecode cache, `VerifierB/oracles/__pycache__/o426_high_derivative.cpython-310.pyc` (05:37). I removed it and reset the folder's time to what it was (05:16:18). The verifier's own `dmath.cpython-310.pyc` (05:16:18, before this audit began) is left as found.
- **No git writes, and Verifier A not read.**
- **At the end:**
  - the checkpoint rsync of `Docs/Process/reports/` and `VerifierB/`;
  - `xcrun simctl shutdown ztdsp-27-vm4brb`;
  - `rm -rf .build` in the checkout, which removes my scripts and outputs (hence the Appendix).

## Appendix: my three exact checks

### `range_check.py` (B-2, B-12, B-15)

```python
"""Auditor's check of B-2, B-12 and B-15 on VBRangeKernels' output (rangeKernels.json).

For a stage row: the realised kernel (as recorded by the probe), the exact output of that kernel
in rational arithmetic (FIR: Float taps; interpolator: zero-stuffed input, Float taps, times a
gain found on the control; biquad: the double coefficients of the section, exact recursion), the
alignment found on the control row (step at 100 of 1.0), then for the row asked: how many of the
stage's outputs are not finite, and how many of those stand where the exact value is inside the
range of a Float (|v| < 2^128 - 2^104/2, i.e. it would round to a finite Float).

    python3 -I range_check.py FOLDER "STAGE" "PATTERN" X
"""
import json
import math
import struct
import sys
from fractions import Fraction as F

folder, stage, pattern, xtext = sys.argv[1:5]
rows = [r for r in json.load(open(folder + "/rangeKernels.json"))["rows"] if r["stage"] == stage]
LIMIT = F(2) ** 128 - F(2) ** 103
GFM = F(2) ** 128 - F(2) ** 104


def f32(v):
    return struct.unpack("<f", struct.pack("<f", float(v)))[0]


def fval(text):
    t = text.strip()
    if t in ("inf", "+inf"):
        return math.inf
    if t == "-inf":
        return -math.inf
    if t in ("nan", "-nan"):
        return math.nan
    return float(t)


def build(pattern, x, n=512, signs=None):
    if pattern == "constant":
        return [x] * n
    if pattern == "alternating":
        return [x if m % 2 == 0 else -x for m in range(n)]
    if pattern == "step at 100":
        return [x if m >= 100 else F(0) for m in range(n)]
    if pattern == "the weights' signs":
        w = len(signs)
        half = (w - 1) // 2
        return [(-x if signs[((w + half - m) % w + w) % w] < 0 else x) for m in range(n)]
    raise SystemExit("pattern?")


def exact(kernel, xs, gain=1):
    kind = kernel["kind"]
    if kind == "fir":
        h = [F(f32(fval(t))) for t in kernel["taps"]]
        return [sum((h[k] * xs[m - k] for k in range(len(h)) if 0 <= m - k < len(xs)), F(0)) for m in range(len(xs))]
    if kind == "interpolator":
        L = kernel["factor"]
        u = []
        for v in xs:
            u.append(v)
            u.extend([F(0)] * (L - 1))
        h = [F(f32(fval(t))) for t in kernel["taps"]]
        return [gain * sum((h[k] * u[m - k] for k in range(len(h)) if 0 <= m - k < len(u)), F(0)) for m in range(len(u))]
    if kind == "biquad":
        seq = list(xs)
        for s in kernel["sections"]:
            b0, b1, b2, a1, a2 = [F(fval(c)) for c in s]
            out, x1, x2, y1, y2 = [], F(0), F(0), F(0), F(0)
            for v in seq:
                y = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
                out.append(y)
                x2, x1, y2, y1 = x1, v, y1, y
            seq = out
        return seq
    raise SystemExit("kind " + kind)


row0 = rows[0]
kernel = row0["kernels"][0]
signs = [fval(t) for t in kernel.get("taps", [])]
# Alignment and gain on the control: step at 100 of 1.0.
control = next(r for r in rows if r["pattern"] == "step at 100" and fval(r["x"]) == 1.0)
code = [fval(v) for v in control["output"]]
best = None
for gain in ([1, kernel.get("factor", 1)] if kernel["kind"] == "interpolator" else [1]):
    ex = exact(kernel, build("step at 100", F(1), signs=signs), gain)
    for d in range(-40, 41):
        err = 0.0
        for n, c in enumerate(code):
            m = n + d
            e = float(ex[m]) if 0 <= m < len(ex) else 0.0
            err = max(err, abs(e - c))
        if best is None or err < best[0]:
            best = (err, d, gain)
err, d, gain = best
print("kernel %s (%s), aligned at offset %d, gain %s, control's worst difference %.3g" % (
    kernel["kind"], kernel.get("precision", "%d taps" % len(kernel.get("taps", []))), d, gain, err))
for row in rows:
    if row["pattern"] != pattern or f32(fval(row["x"])) != f32(float(xtext)):
        continue
    x = F(f32(float(xtext)))
    ex = exact(kernel, build(pattern, x, signs=signs), gain)
    code = [fval(v) for v in row["output"]]
    nonfinite = [n for n, c in enumerate(code) if not math.isfinite(c)]
    nans = [n for n in nonfinite if math.isnan(code[n])]
    beyond = [n for n in range(len(code)) if 0 <= n + d < len(ex) and abs(ex[n + d]) >= LIMIT]
    spurious = [n for n in nonfinite if 0 <= n + d < len(ex) and abs(ex[n + d]) < LIMIT]
    low = min((abs(ex[n + d]) / GFM for n in spurious), default=None)
    print("%s | %s of %s: %d outputs, %d not finite (%d NaN); exact beyond range at %d; not finite where exact is inside: %d; "
          "smallest |exact|/gfm there: %s; first such index: %s" % (
              stage, pattern, xtext, len(code), len(nonfinite), len(nans), len(beyond), len(spurious),
              "%.4f" % float(low) if low is not None else "-", spurious[0] if spurious else "-"))
```

### `sg_exact.py` (B-16)

```python
"""Auditor's own exact Savitzky-Golay weights (B-16), independent of the verifier's oracles.

Monic orthogonal polynomials on the points x = -m .. m (symmetric, so the three-term recurrence
has no linear term): P0 = 1, P1 = x, P(k+1) = x Pk - (|Pk|^2 / |P(k-1)|^2) P(k-1), in exact
rational arithmetic. The least-squares estimate of the value (derivative 0) or the slope
(derivative 1) at x = 0 is sum_k Pk^(d)(0) Pk(x_i) / |Pk|^2 * y_i. Compared with the weights
the probe recorded (p426Weights.json): the largest difference relative to the largest exact
weight, in either orientation (fit order or convolution order), and the asymmetry of the
returned weights relative to their largest.

    python3 -I sg_exact.py FOLDER window,order,derivative ...
"""
import json
import sys
from fractions import Fraction as F


def exact(window, order, derivative):
    m = (window - 1) // 2
    xs = [F(i - m) for i in range(window)]
    prev = [F(1)] * window          # P0
    cur = list(xs)                  # P1
    norms = [F(window), sum(x * x for x in xs)]
    values = [F(1), F(0)]           # Pk(0)
    slopes = [F(0), F(1)]           # Pk'(0)
    polys = [prev, cur]
    for k in range(1, order):
        beta = norms[k] / norms[k - 1]
        nxt = [x * c - beta * p for x, c, p in zip(xs, cur, prev)]
        values.append(-beta * values[k - 1])                 # x*Pk at 0 is 0
        slopes.append(values[k] - beta * slopes[k - 1])
        norms.append(sum(v * v for v in nxt))
        polys.append(nxt)
        prev, cur = cur, nxt
    at = values if derivative == 0 else slopes
    weights = [F(0)] * window
    for k in range(order + 1):
        factor = at[k] / norms[k]
        if factor:
            poly = polys[k]
            for i in range(window):
                weights[i] += factor * poly[i]
    return weights


folder = sys.argv[1]
data = json.load(open(folder + "/p426Weights.json"))
for key in sys.argv[2:]:
    window, order, derivative = (int(v) for v in key.split(","))
    got = [float(v) for v in data[key]]
    w = exact(window, order, derivative)
    largest = max(abs(v) for v in w)
    diffs = []
    for orient in (w, list(reversed(w))):
        diffs.append(max(abs(F(g) - e) for g, e in zip(got, orient)) / largest)
    asym = max(abs(got[i] - (got[-1 - i] if derivative == 0 else -got[-1 - i])) for i in range(window)) / max(abs(g) for g in got)
    centre = (window - 1) // 2
    print("(%d, %d, %d): largest exact weight %.6g; returned minus exact, largest, relative: %.3g (fit order) / %.3g (reversed); "
          "returned weights' asymmetry %.3g of their largest; centre returned %.6g, exact %.6g" % (
              window, order, derivative, float(largest), float(diffs[0]), float(diffs[1]), asym, got[centre], float(w[centre])))
```

### `dec_check.py` (the spot check of WP-436's BL-2)

```python
"""Auditor's check of WP-436-B's BL-2 on VBRangeKernels' output (rangeKernels.json), stage "Decimate(by: 2)".

The decimator's exact output: the input convolved with the realised Float taps in rational arithmetic,
then every `factor`-th sample from an offset found on the control row (step at 100 of 1.0). For the row
asked: how many outputs are not finite, how many of those stand where the exact value lies beyond the
range of a Float (|v| >= 2^128 - 2^103, which rounds to infinity), and the smallest |exact|/gfm among the
others.

    python3 -I dec_check.py FOLDER PATTERN X
"""
import json
import math
import struct
import sys
from fractions import Fraction as F

folder, pattern, xtext = sys.argv[1:4]
rows = [r for r in json.load(open(folder + "/rangeKernels.json"))["rows"] if r["stage"] == "Decimate(by: 2)"]
LIMIT = F(2) ** 128 - F(2) ** 103
GFM = F(2) ** 128 - F(2) ** 104


def f32(v):
    return struct.unpack("<f", struct.pack("<f", float(v)))[0]


def fval(t):
    t = str(t).strip()
    return {"inf": math.inf, "+inf": math.inf, "-inf": -math.inf, "nan": math.nan, "-nan": math.nan}.get(t, None) if t in ("inf", "+inf", "-inf", "nan", "-nan") else float(t)


def build(pattern, x, n=512):
    if pattern == "constant":
        return [x] * n
    if pattern == "alternating":
        return [x if m % 2 == 0 else -x for m in range(n)]
    if pattern == "step at 100":
        return [x if m >= 100 else F(0) for m in range(n)]
    raise SystemExit("pattern?")


kernel = rows[0]["kernels"][0]
factor = kernel["factor"]
h = [F(f32(fval(t))) for t in kernel["taps"]]


def exact(xs):
    return [sum((h[k] * xs[m - k] for k in range(len(h)) if 0 <= m - k < len(xs)), F(0)) for m in range(len(xs))]


control = next(r for r in rows if r["pattern"] == "step at 100" and fval(r["x"]) == 1.0)
code = [fval(v) for v in control["output"]]
n_in = len(code) * factor
ex = exact(build("step at 100", F(1), n_in))
best = None
for d in range(-60, 61):
    err = max(abs((float(ex[factor * n + d]) if 0 <= factor * n + d < len(ex) else 0.0) - c) for n, c in enumerate(code))
    if best is None or err < best[0]:
        best = (err, d)
err, d = best
print("decimator, %d taps, factor %d; aligned at offset %d; control's worst difference %.3g" % (len(h), factor, d, err))
for row in rows:
    if row["pattern"] != pattern or f32(fval(row["x"])) != f32(float(xtext)):
        continue
    code = [fval(v) for v in row["output"]]
    ex = exact(build(pattern, F(f32(float(xtext))), len(code) * factor))
    nonfinite = [n for n, c in enumerate(code) if not math.isfinite(c)]
    idx = lambda n: factor * n + d
    beyond = [n for n in nonfinite if 0 <= idx(n) < len(ex) and abs(ex[idx(n)]) >= LIMIT]
    inside = [n for n in nonfinite if 0 <= idx(n) < len(ex) and abs(ex[idx(n)]) < LIMIT]
    low = min((abs(ex[idx(n)]) / GFM for n in inside), default=None)
    print("%s of %s: %d outputs, %d not finite; of those, exact beyond the range %d, inside %d; smallest |exact|/gfm inside: %s" % (
        pattern, xtext, len(code), len(nonfinite), len(beyond), len(inside), "%.10f" % float(low) if low is not None else "-"))
```
