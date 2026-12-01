# Audit of Verifier A, M4 second half after fix cycle 1 (WP-418c, 422 … 427, 428b, 431a … 440)

| Field | Value |
|---|---|
| Audited | Verifier A's 24 reports `WP-<id>-A.md` of the re-verification of M4b, its evidence under `VerifierA/` and its outputs under `.build/va-out`, `.build/va-py` |
| Auditor | An independent auditor (agent). Not Verifier A, not Verifier B, not the implementer. Nothing Verifier B wrote was read: no `WP-*-B.md` of these packages, nothing under another `v-…` folder |
| Revision | The checkout Verifier A reviewed (`checkouts/v-m4br-a/ZTronDSP`): `Sources`, `Tests`, `Scripts`, `Package.swift`, `Docs/Specification`, `Docs/Process/changes` and `Docs/Numerics` are identical to the main tree `/Users/admin/Documents/ZTronDSP` (`diff -rq`, at the start, after my probe run and at 07:41 after the spot checks) |
| Simulator | `ztdsp-27-vm4bra` only (`ZTD_DEVICE=ztdsp-27-vm4bra` on every `Scripts/xc.sh` call); every run was a Debug build |
| Date | 2026-12-01 |
| Read | Brief `52-verifier-a-m4br.md`; `ZTronDSP-SPEC.md` §6.3.2–6.3.8, §6.12, NUM-1, VIS-2, §10 (stability table, row 5), §11.4–11.6, §12 (STG-1, STG-2, the M4 rows), Appendix A; `Docs/Process/changes/` (CR-018, CR-024, CR-029, CR-030, CR-038, CR-040); the 24 reports |

## Outcome

- **All 30 blocking findings stand: 30 confirmed, all blocking under §11.6.** I reran every reproduction the
  findings name on this checkout, and for A-13, A-14, A-20, A-28 and A-41 I computed the reference values with code of
  my own (below). No change request describes any of them accurately: CR-040 item 1 (Proposed) leaves to the owner only
  M2's stock kernels returning ±∞ where the true output exceeds the range, not NaN and not ±∞ for a true output within
  it; CR-038 items 7 and 8 (Proposed) state limits the code does not keep (A-30, A-32, A-37); CR-018 item 5 states
  that tolerance designs are measured until they hold, which the code does not achieve (A-41).
- **Small corrections, none changing a verdict:** A-14's quoted cases (40, 80 and 120 dB) lie outside §6.3.5's
  acceptance domain (±1 … ±24 dB), but in-domain cases also miss 0.01 dB (10 dB at Q 10¹² and 10¹⁴). A-25's "(or
  nothing, for the requirement)" is inaccurate: `SystemElements.swift:16` does say "Usable on any thread"; the
  omission of allocation stands. A-16's defect lies in `ZTronDSPCore/Toolkit/Window.swift` (WP-501b's file), reached
  through WP-423's `FIRDesign`; the false refusal alone carries the grade.
- **Gaps of the verification:** four (below): STG-1 not reported for WP-432a and for WP-422's `MatchedPeak` stage;
  WP-425's empty case read, not run; WP-428b's open audit gap marked "Closed" without the model it asked for.
- **Spot checks:** the three `pass` verdicts (WP-435, WP-439, WP-440) were spot-checked by running their acceptance
  checks; all three agree with the verifier.

## How the reproductions were run

- **Probes.** I saved the verifier's `.build/va-out`, `.build/va-py` and `.build/va-logs` under `.build/audit/` first,
  then ran (07:15–07:17) `VerifierA/run-probes.sh` with every probe the findings name: `VAProbes3/naturalEdgesAsTheBandWidens`,
  `VAProbes4/digitalBandPassSchemes`, `VAGridProbes/g418c`, `VAProbes4/theMatchedPeakAtAHighQ`,
  `VAProbes2/theFirstInputWhereAResultIsLost`, `VAGridProbes/g425`, `VAProbes3/theSavitzkyGolayOrderAtWhichDigitsGo`,
  `VAGridProbes/g427`, `VAProbes2/outputsBehindTheNonFiniteRows`, `VAProbes6/g431c`, `VAGridProbes/g432`,
  `VAProbes7/theEqualiserStagesInSinglePrecisionAtFullScale`, both `VAProbes2ChannelLimit` probes, `VAGridProbes/g434`,
  `VAProbes9/theTrackersLimitsAtTheLimit`, `VAProbes8/theRecommendationForANumeratorBelowTheNormalRangeOfSinglePrecision`
  and the six `VAProbes10` probes. It rewrote 1 242 files; every one is byte-identical to the verifier's saved copy
  (`diff -rq`: no difference). The script restored `Tests/` and compared it with `.build/pristine/Tests` (identical).
- **Oracles.** I reran (07:17–07:21) `search3.py`, `search4.py`, `grid_report.py 418c|431c|434 --refused`,
  `ellip_order.py`, `search_analysis.py`, `ls_fullscale.py`, `true_outputs.py` (plain, `d7`, `d10b`), `rejection.py`,
  `fir_schemes.py` (plain and `fine`), `vis2_scan.py` and `vis2_judge.py`. Each output equals the verifier's byte for
  byte, except `vis2_judge.out`, which holds the same 118 entries in another order.
- **My own reference computations** (scripts under `.build/audit/`, removed with `.build` at the end as the chore asks):
  - `a13_edges.py`: Butterworth order, natural-frequency ratio and both band-pass roots of the published schemes in
    60-digit decimal arithmetic, with the exact pre-warp and its inverse for the digital schemes.
  - `a14_matched.py`: the centre gain of the returned section and zeros/poles/gain, evaluated in 60-digit decimal
    at the exact centre angle.
  - `a20_savgol.py`: Savitzky–Golay smoothing weights in exact rational arithmetic (`Fraction`).
  - `a41_check.py`: the stop band of the taps the probes dumped (`d10s-*.f64`), from a 2²¹-point FFT with every local
    maximum refined by a direct sum in extended precision.
  - A SciPy 1.15.3 check (through `Tests/Golden/generators/_oracle.py`) of A-28's low-pass: `sosfilt` and a
    transposed-direct-form loop that records its largest intermediate.

## Findings

Every finding below was reproduced by me (column "Rep."). Locations are as the verifier gives them unless noted.

| # | Packages | Verdict | Severity | Rep. | Evidence (what I ran or read, what it showed; change request) |
|---|---|---|---|---|---|
| A-13 | WP-418c | confirmed | blocking | yes | `naturalEdgesAsTheBandWidens`, `digitalBandPassSchemes`, `search3.py`, `search4.py`: same values. My decimal recomputation (`a13_edges.py`): lower natural edge off by 5.03·10⁻⁹ (P = 10⁸), 9.20·10⁻⁷ (10¹⁰), 5.31·10⁻⁶ (10¹¹), 8.8·10⁻² (10¹⁶) relative, upper ≤ 1.3·10⁻¹⁶; from P = 10¹⁷ refused "an analog edge must be a positive, finite angular frequency, not [0.0, 1.088…e17]" where the exact edges are 0.919 and 1.088·10¹⁷. Digital 48 kHz: 7.40·10⁻⁹ (1 … 23 999 Hz), 5.95·10⁻⁷, 2.32·10⁻⁴, 6.43·10⁻³ (0.001 … 23 999.999 Hz). Band-stop: 284 of 300 schemes refused (`search3.out`). Cancellation read at `FilterOrderStrategy.swift:233`, `:236–237`. A false refusal and a wrong value (precedents A-8, A-12); no change request |
| A-8 | WP-418c | confirmed | blocking | yes | `g418c` + `grid_report.py 418c --refused`: maximum loss ±10⁻¹⁵⁰ dB refused "stopband: no finite order meets this scheme" for Butterworth and both Chebyshev families; elliptic at ±5·10⁻³²⁴ dB refused "minimumAttenuation: the minimum attenuation must exceed the maximum loss" (40 dB is not below 5·10⁻³²⁴ dB). `ellip_order.py`: Butterworth order 257 at 10⁻¹⁵⁰ dB, elliptic 189 at 5·10⁻³²⁴ dB, both within 1 … 512. Cause read at `FilterOrderStrategy.swift:245` (`pow(10, 0.1·loss) − 1` rounds to 0). Note: at `leastNormal` and 5·10⁻³²⁴ dB a Butterworth needs 519 and 545 (> 512), so there a refusal is right and only its reason is wrong; the finding does not claim otherwise. No change request |
| A-14 | WP-422 | confirmed | blocking | yes | `theMatchedPeakAtAHighQ` + `search4.py`: the quoted errors (×10⁴, Q 10¹⁰: section 1.53·10⁻³, ZPK 1.89·10⁻³; ×10⁶: 6.48·10⁻³; Q 10¹²: 8.10·10⁻² and 0.865; ×100, Q 10¹⁴: 0.866). My decimal evaluation (`a14_matched.py`) agrees. Rule: §6.3.5's acceptance holds property 1 for gains ±1 … ±24 dB, so the quoted cases are outside it (still wrong results for accepted inputs, §11.6); inside it, 10 dB at 1 kHz misses 0.01 dB at Q 10¹² (2.91·10⁻³ = 0.025 dB) and Q 10¹⁴ (0.121, about 1 dB; the stage runs it), and 10 dB at 15 kHz at Q 10¹⁴ (5.77·10⁻³). No change request bounds Q (CR-038 item 4 concerns the meaning of `.q`) |
| A-15 | WP-422 | confirmed | blocking | yes | `vis2_scan.py` + `vis2_judge.py`; read `EqualizerStages.swift:401`, `:439`: "Usable on any thread", nothing on allocation; the type's statement covers designing only. VIS-2 (SPEC:961) is a numbered rule; graded as audit-m4ar-B's VIS-2 omissions were. No change request |
| A-16 | WP-423 | confirmed | blocking | yes | `theFirstInputWhereAResultIsLost` + `search_analysis.py`: β = 713 exact to 1.541·10⁻¹⁴; β = 714, 715, 720, 750, 1 000, 10⁴ refused "window: sample 15 of the window is nan in double precision…", while the exact window is finite (ends 5.49·10⁻³⁰⁹ at 714) and so are the taps. Read `Window.swift:279` (accepts every finite β ≥ 0) and `:300–311` (the series overflows). The defect lies in WP-501b's file and is reached through WP-423's `FIRDesign`; §10 row 5 lists "Kaiser's I₀ from its convergent series" without a range, and the false refusal (precedent A-8) carries the grade. No change request |
| A-17 | WP-423 | confirmed | blocking | yes | `search_analysis.py`: error relative to the largest exact tap 7.66·10⁻¹⁰ at 10⁻³¹⁰ Hz, 5.66·10⁻⁸ at 10⁻³¹² Hz (STG-2: taps within 10⁻⁹), 6.28·10⁻² at 10⁻³¹⁸ Hz, 0.47 at 10⁻³¹⁹ Hz; from 10⁻³²⁰ Hz refused "length: the filter has no gain in its pass band: it is too short for these edges", a false reason. Read `FIRDesignMethod.swift:135–141`, `:152–154`. No change request |
| A-18 | WP-423 | confirmed | blocking | yes | `vis2_judge.py`; read `FIRDesign.swift:36` ("The number of taps. Usable on any thread.") and `:40`; the type's statement covers creating a design. VIS-2. No change request |
| A-19 | WP-425, 431d | confirmed | blocking | yes | `g425` + `ls_fullscale.py`: one desired gain at ±gfm refused "Numerical failure in dposv (info 0)" in 8 of 8 cases, true fits finite (largest taps 1.43·10³⁰⁷ … 7.51·10³⁰⁷); at 10³⁰⁰ the package equals SciPy (7.967425530502801·10²⁹⁸); weight `gfm` and `LeastSquaresMethod(stopbandWeight: gfm)` refused "dgelsd (info −4)" where the true fit is finite (1.93·10⁻³⁰⁰). No documented range; CR-038 item 1 concerns the ill-conditioned fixture only |
| A-20 | WP-426 | confirmed | blocking | yes | `theSavitzkyGolayOrderAtWhichDigitsGo` + `search3.py`: the thresholds quoted. Exact rational weights (`a20_savgol.py`, derivative 0): window 31, order 20: 4.30·10⁻¹⁰ absolute (bound 10⁻¹⁰); window 101: order 32 1.10·10⁻⁶, order 48 0.290 (0.889 of the largest coefficient), order 64 2.57 of it; window 201, order 48: 0.894 of it. Accepted without refusal (`SavitzkyGolayDesign.swift:144`). No change request |
| A-21 | WP-427 | confirmed | blocking | yes | `g427` + `outputsBehindTheNonFiniteRows` + `true_outputs.py`: `DSP.savitzkyGolay`, window 7, order 2, `.constant(0)`, constant gfm: 2 of 256 outputs ±∞; window 11, order 4, derivative 1, `.interpolate`, alternating ±gfm: 2 of 256; true values beyond single precision. NUM-1 (SPEC:1005), precedent A-5. CR-040 item 1's bullet leaves to the owner only M2's direct FIR, biquad, gain and rate changers; this is the design target's own loop (`SavitzkyGolayDesign.swift:114`) |
| A-22 | WP-428b | confirmed | blocking | yes | `vis2_judge.py`; read `SystemAnalysis.swift:256` (`roundOffNoiseGain(precision:)`): "Usable on any thread", nothing on allocation; the type's statements cover computing the report and its responses. VIS-2. No change request |
| A-23 | WP-431a, 432a | confirmed | blocking | yes | `vis2_judge.py`; read `ResponseStages.swift:215`, `:421`, `:641`, `:859` (`dependsOnSampleRate`): context only; the types' statement covers creating and designing. VIS-2 |
| A-24 | WP-431b, 432b | confirmed | blocking | yes | `vis2_judge.py`; read `EqualizerStages.swift:129`, `:140`, `:190`, `:234`, `:271`, `:314`, `:351`: context only. VIS-2 |
| A-25 | WP-431c | confirmed | blocking | yes | `vis2_judge.py`; read every cited line of `SystemElements.swift` and `IIRSystem.swift:104`, `:237`, `:268`: none states allocation (e.g. `Pole.replacingParameters`, `:233`: "The pole at another frequency. Usable on any thread."). Inaccuracy: the requirement's comment does say "Usable on any thread" (`:16`), contrary to "(or nothing, for the requirement)"; it says nothing on allocation, so the finding stands. VIS-2 |
| A-26 | WP-431d | confirmed | blocking | yes | `vis2_judge.py`; read `SystemElements.swift:487`, `:500`, `:535`, `:566`, `FIRSystem.swift:97`, `:142`, `:173`: context only; the types' statements cover resolving. VIS-2 |
| A-27 | WP-431c, 432c | confirmed | blocking | yes | `g431c` + `grid_report.py 431c --refused`: `DifferenceEquation(b: [0.05, 0.1, ±gfm], a: [1, −1.2, 0.61])` lowered: refused "a coefficient of section 0 lies beyond the range of a double: [0.05, 0.10000000000000045, inf, −1.2, 0.61]" (−gfm: [0.05, 5.95·10¹³⁷, −inf, …]); the system's only section is the equation itself, every coefficient a double. The documented refusal (`SectionPairing.swift:86–88`) is for a coefficient beyond the range; here an intermediate (`:75`, the squared magnitude of a zero) overflows. No change request |
| A-28 | WP-432a, 422, 432b, 432c | confirmed | blocking | yes | `g432`, `outputsBehindTheNonFiniteRows`, `VAProbes7` + `true_outputs.py` (plain and `d7`): (a) `LowPass(.butterworth, 1 kHz, order 4)` on constant 10³⁸: 221 of 256 non-finite (216 NaN), all 221 true values within single precision; constant gfm: 244 (242 NaN), 125 within; `MatchedPeak`, one sample of gfm: 236 (231 NaN), 235 within; `HighShelf` alternating 10³⁸: 256 (255 NaN), all within; `Filter(IIRSystem …)` constant 10³⁸: 247 (245 NaN), [9] +∞ where the true value is 2.509·10³⁸; `.double` finite at 10³⁸. SciPy (`sosfilt`) gives the low-pass's true peak 1.109·10³⁸ and its largest transposed-direct-form intermediate 2.094·10³⁸, both within single precision. (b) `Filter(IIRSystem { Section(b: [±gfm, 0.5], a: [1, −0.5]) })`: 255 of 256 non-finite, 248 NaN (`grid-432.json`); mechanism read at `ztd_biquad_double.c:42–44` (0·∞ in the state update). CR-040 item 1 allows only ±∞ where the true output exceeds the range |
| A-29 | WP-432c | confirmed | blocking | yes | `vis2_judge.py`; read `Filter.swift:55`, `:65`: "Runs an IIR [FIR] system. Usable on any thread."; the type's statement covers lowering. VIS-2 |
| A-30 | WP-433 | confirmed | blocking | yes | Both `VAProbes2ChannelLimit` probes: `singleVersusDoubleDeviation(accelerated: true, channelCount: 65 537, …)` refused "Could not allocate a block of 65537 channels of 512 frames"; at `UInt32.max` "Could not allocate the kernels of the precision measurement"; 3 and 300 channels accelerated, and 65 537 plain, measured (the `UInt32.max` plain control I did not rerun; its file is the verifier's). Documentation `Realization.swift:96–97` ("1 … `UInt32.max`, as a signal has"); the real cap is `AudioBlock.swift:116` (and `SourceAdapter.swift:53–54`), 2¹⁶ channels. CR-038 item 8 (Proposed) states the same 1 … 2³²−1, so it misdescribes the code |
| A-31 | WP-434 | confirmed | blocking | yes | `g434` + `true_outputs.py`: `DSP.alphaBeta(…, output: .velocity)` ±∞ on 24 (one sample of gfm), 29 (constant) and 256 (alternating) of 256; at 10³⁸: 22 and 21; the position 22 for a constant gfm, from the function and from the stage; every one with a true value beyond single precision. NUM-1, precedent A-5. The tracker is not among the M2 kernels CR-040's bullet leaves to the owner |
| A-32 | WP-434 | confirmed | blocking | yes | `theTrackersLimitsAtTheLimit` (`d9-tracker-limits.json`) and `g434`: β = −10⁻⁴⁶, −10⁻¹⁵⁰, −10⁻³⁰⁰, −`leastNormal`, −5·10⁻³²⁴ accepted by `DSP.alphaBeta` and the stage (run as β = 0); α = 1.99999999 refused "a tracker is stable for 0 < alpha < 2, not 1.99999999"; β = 2.99999999 at α = 0.5 refused; controls (β = −10⁻⁴⁴ refused naming beta; α = 1.9999999, β = 2.9999998 accepted) as stated. Read `SmoothingStages.swift:174–180` (checks `Double(Float(…))`). CR-038 item 7 (Proposed) says "accepted for 0 < α < 2 and 0 ≤ β < 4 − 2α … and refused otherwise": the code does not do that |
| A-33 | WP-434 | confirmed | blocking | yes | `vis2_judge.py`; read `SmoothingStages.swift:56`, `:136`: "Usable on any thread.", nothing on allocation; the types' statements cover lowering. VIS-2 |
| A-34 | WP-436, 438b | confirmed | blocking | yes | `theFirstConstantInputThatLosesAnOutputBisected` + `true_outputs.py d10b`: `Decimate(by: 4)` +∞ from a constant 3.119624846·10³⁸ (true output within the range, 0.999994 of gfm: a narrow margin, still within); `Interpolate(by: 4)` from 2.763250943·10³⁸, three +∞ whose true values are within the range; at a constant gfm (`true_outputs.py`) 13 of the decimator's 25 ±∞ and 244 of the interpolator's 909 have a true value within the range, offline and as stages. CR-040's bullet covers only ±∞ for a true output beyond the range |
| A-35 | WP-436, 438a, 438b | confirmed | blocking | yes | `vis2_judge.py`; read `RateStages.swift:132`, `:173`, `:212`, `:265`: context only; the types' statements cover lowering. VIS-2 |
| A-36 | WP-437 | confirmed | blocking | yes | `vis2_judge.py`; read `Gain.swift:48`, `:54`: "Usable on any thread.", nothing on allocation (the next member, `amounts`, does state it). VIS-2 |
| A-37 | WP-433, 428b | confirmed | blocking | yes | `VAProbes8` (`d8-precision.json`): one section `[b0, 0, 0, −0.5, 0]` at 48 kHz; for b0 = 10⁻⁴⁶, 10⁻⁵⁰, 10⁻⁶⁰, 10⁻⁸⁰, 10⁻¹⁵⁰ the measurement and the analysis give −160 dB and `.single`, the stock `Filter` is lowered `.double`; on a constant 10³⁸ the stock stage gives 2.0·10⁻⁸, 2.0·10⁻¹², 2.0·10⁻²², 2.0·10⁻⁴² (10⁻⁴⁶ … 10⁻⁸⁰) and the outside filter that follows the recipe gives 0. At 10⁻⁴⁰ and 10⁻⁴⁴ both choose `.double`. Read the contracts (`Realization.swift:82–87`, `:118–121`; `SystemAnalysis.swift:111–115`) against fix-m4b's rule in `FilterLowering.emit` (`.automatic` with a numerator below single precision's normal range runs `.double`). CR-038 item 8 describes the stock stage's rule, not the measurement or the recommendation |
| A-38 | WP-436, 438b | confirmed | blocking | yes | `theLeastSharesOfThePassBand` (`d10-passband.json`): pass band 5·10⁻³²⁴ at M = 3 and 4, 10⁻³²³ at M = 4, and up to 1.012·10⁻³²⁰ at M = 4096 refused by `DSP.rateChangeTaps`, `Decimate` and `Interpolate`: "a pass-band edge must lie strictly between 0 Hz and the Nyquist frequency, 1.0 Hz, not [0.0]"; just above, they design (e.g. 1.5·10⁻³²³ at M = 4: 49 taps, equal to those at 10⁻³⁰⁰). Documented range "strictly between 0 and 1" (`RateStages.swift:32–34`); the product underflows at `:54`. No change request |
| A-39 | WP-437 | confirmed | blocking | yes | `aGainRampAcrossMoreThanTheRange` (`d10-ramp.json`): −2¹²⁷ → 2¹²⁷, −10³⁸ → 3·10³⁸, −3·10³⁸ → 3·10³⁸, gfm → −gfm: 479 of 2 048 outputs ±∞ (samples 1 024 … 1 502), alone and fused; controls (−10³⁸ → 10³⁸, ±(2¹²⁷ − 2¹⁰³), gfm → 0) finite. Input amplitude 10⁻³, so every true output ≤ 3.4·10³⁵. Cause read at `ztd_gain.c:111` and `ztd_engine.c:99`. CR-040's bullet covers only true outputs beyond the range |
| A-40 | WP-436, 438b | confirmed | blocking | yes | `aHighRejectionAsDesignedAndAsRun` + `rejection.py`: the kernels' single-precision taps reach, M = 2: 143.23 dB at 145, 153.36 at 200, 147.08 at 240, 157.33 at 280; M = 4: 148.07 at 200, 151.83 at 280; M = 16: 157.50 at 200, 155.48 at 280; M = 4096: 177.80 at 200; the default 80 dB is met (81.02). Documentation `RateStages.swift:28–31` ("Any rejection the taps can reach is designed and met: up to about 280 dB, as the taps are double-precision numbers"); the taps are rounded to `Float` at `:145` and `:280`. No change request describes it |
| A-41 | WP-423, 424, 436, 438b | confirmed | blocking | yes | `toleranceSchemesBetweenTheGridPoints`, `aFineSweepOfTheRejectionAndTheScheme` + `fir_schemes.py` (plain and `fine`): same figures. My own measurement of the dumped taps (`a41_check.py`): low-pass asked 130 dB (173 taps) reaches 129.850 dB at 12 029.3 Hz; asked 180 dB (243 taps) 179.632 dB at 12 015.2 Hz; roll-off 240 dB/oct to 150 dB (885 taps) 149.928 dB at 1 547.6 Hz. `rejection.py`: the rate changers' double taps 129.85 dB at 130 (M = 2). The search judges the scheme on `FIRMath.magnitudeGrid` with a 0.1 dB margin (`FIRDesign.swift:188–190`, `:266–272`), which lobes between grid points exceed. CR-018 item 5 promises that such designs are measured and lengthened until they hold; the code does not achieve it |

## Gaps in the verification (Duty 2)

I read the §12 row and the report of each of the 24 packages. Every package has a report; every `pass` has evidence;
the `ALG` rows (WP-423, 425, 426) show the currency record and a stability-note mutation; WP-435's lens T shows the
changed line and the failing test for each expectation, and gives COV-6 as the reason COV-3 does not apply (the
package adds tests only). What is missing:

| Package | Gap |
|---|---|
| WP-432a | STG-1 is not reported for the four IIR stages: no fluent modifier, trailing `isActive:`, latency and settling time or allocation audit (RT-7) is shown checked; only the gates `compile-fixtures` and `order-matrix.sh --check` were run. The brief asks for STG-1 for each stage, and the other stage reports (432b, 432c, 434, 436, 437, 438a, 438b) do it |
| WP-422 | The `MatchedPeak` stage this package delivers (`EqualizerStages.swift:401`, graded here under A-15) has no STG-1 check: latency and settling time, allocation audit and trailing `isActive:` are not reported, and the fluent `matchedPeak` appears only as a coverage item passed over ("Nothing broken in this lens's domain") |
| WP-425 | Lens N's edge case "empty" was not run: the report says "not run (the guard of `LeastSquaresFIR.swift:74–75`, read only)" |
| WP-428b | The previous audit's gap ("single against double checked only against records") is marked "Closed", yet the report says the verifier's own model of the single-precision kernel was not built: the figure of `vDSP_biquad`, 16.56 dB from the test's model and recorded with no bound, is not checked by the verifier |

## Spot checks of `pass` verdicts

The batch has three `pass` verdicts; I spot-checked all three.

- **WP-435 (T).** `Scripts/xc.sh test ZTronDSPDesignTests/ParityTests …` (07:38:53–07:39:11, together with the two
  suites below): the 12 tests `row01ButterworthPrototype` … `row12ZeroPoleGainAndTransferFunctionAnalysis` passed, one
  per Appendix A row except the FFT row (WP-502's). Then one line changed, as the verifier's Q10c:
  `SavitzkyGolayDesign.swift:51`, the coefficients `.reversed().map { $0 * 1.000001 }`. `ParityTests` (07:39:42–49):
  `row10SavitzkyGolayAndItsFiveModes` failed with 27 issues, all at `ParityTests.swift:266`, the expectation the
  verifier's table names for Q10c (27 failures). Restored from my copy; `cmp` identical to the copy and to the main
  tree; `ParityTests` again 12 of 12 passed (07:40:48–56). Agrees with `pass`.
- **WP-439 (A).** "System analysis: the asynchronous entry point (WP-439)", 8 tests passed in the same run: off the
  main thread, `aCancelledCallThrowsCancelled`, cancellation between elements, inside a long FIR element's taps and
  in a root finder's first call, `theResultIsAnImmutableValue`, each element resolved once, the roots found once.
  Agrees with `pass`.
- **WP-440 (A).** "System analysis: MATLAB export (WP-440)", 8 tests passed in the same run, among them
  `theScriptOfASystemIsTheGoldenScript` and `theExportRunsOffTheMainThreadOnTheBackgroundExecutor`. `Scripts/golden.sh
  --octave` (GNU Octave 11.3.0, 07:40:22–31): `Tests/ZTronDSPDesignTests/Golden/system_analysis.m` "exit 0, no error
  and no warning, 1 figure: 6 axes (6 lines, 2 stems)", and 11 of 11 golden scripts ran as they draw. Agrees with
  `pass`.

## Conduct of this audit

- Sources and tests were changed once, for the WP-435 mutation, and restored as described (byte-identical).
- The probe and oracle reruns overwrote the verifier's outputs under `.build/va-out` and `.build/va-py`; its copies
  were saved first under `.build/audit/` and are identical to what my runs wrote (except the order of
  `vis2_judge.out`). Everything under `.build` was removed at the end, as the chore asks.
- The Octave run had `TMPDIR` and `XDG_CONFIG_HOME`, `XDG_CACHE_HOME`, `XDG_DATA_HOME`, `XDG_STATE_HOME` set under
  `.build/`; Octave wrote only `octave-gui.ini` there. In the places I checked afterwards (`~/.cache`, `~/.config`,
  `~/.local/share`, `~/Library/Caches`, `~/Library/Preferences`, Homebrew's fontconfig cache, `~/.octave_hist`) no
  Octave, Qt or fontconfig file was newer than the run's start.
- One breach of the rule "write only inside ROOT": early on, a `diff` redirect created an empty file
  `/tmp/null-ignore`; I deleted it at once. I wrote nothing else outside the checkout; the tools keep their own
  state outside it (the simulator `ztdsp-27-vm4bra`'s data, Xcode's caches, this session's task logs).
- Not graded, for the owner: the lowering of `Section(b: [±gfm, 0.5], a: [1, −0.5])` (and ±10³⁰⁰) records b₁ as
  0.25, not 0.5 (`grid-432.json`, "Filter of Section"); beside b₀ the difference lies far below double precision,
  so no output I saw changes.
