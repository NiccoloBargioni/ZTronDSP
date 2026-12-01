# Verifier report — WP-438b, lens N

| Field | Value |
|---|---|
| Package | WP-438b — `Interpolate(by:)` stage (§6.12) |
| Lens | N (the first lens of "N, A") |
| Verifier | A, re-verification of M4b (agent, Opus 5.5); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (A-34, A-35, A-38, A-40, A-41) |

## What was received (VER-2)

- [x] The brief (`briefs/52-verifier-a-m4br.md`)
- [x] The specification sections it cites (§6.12, §12's row of WP-438b, NUM-1, RT-6, ENV-1, REAL-5, STG-1, VIS-2), and CR-018, CR-032 and CR-040
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m4br-a`)
- [x] The test and lint output, produced here by running them (coverage is lens T's and was not measured)
- [x] Nothing of Verifier B; of the implementer, only the fix record `fix-cycle-1-WP-418c-440.md`, which the brief asks to be read; `audit-m4b-A.md`; my wave-2 report, read before this one replaced it

## Acceptance checks run by the verifier (VER-3)

All runs were made by me on this revision, on the simulator `ztdsp-27-vm4bra` only. Scripts, probes and oracles:
`VerifierA/` (README); logs `.build/tmp/logs/` and `.build/va-logs/`, records `.build/va-out/`, oracle output
`.build/va-py/`.

- Whole targets (`VerifierA/run-baseline.sh`): `ZTronDSPDesignTests` in Debug with `-test-iterations 3`, 437 tests in
  47 suites passed in every repetition; in Release, 437 passed. Among them
  `interpolationIsZeroStuffingThenTheFilterWithGainTheFactor`, `theImagesOfAnInterpolatedToneAreEightyDecibelsDown`,
  `interpolationAfterDecimationRestoresABandLimitedSignal`, `theFilterOfARateChangeHasAWholeDelayAtBothRates`, fix
  cycle 1's `aRejectionNoLengthReachesIsRefusedAsTheRejection`, the allocation audit
  `aThousandBlocksOfTheRateChangersAllocateNothing`, and `ExtremeArgumentTests` and `ExtremeSignalTests` (GA-1).
- Gates (`VerifierA/run-gates.sh`, each exit 0): lint-bans, dependency graph, `api-digest.sh --check --build`,
  `docs.sh --audit`, compile-fixtures, `order-matrix.sh --check`, `golden.sh --check`, `golden.sh --octave`,
  `api-digest.sh --spec-map`, `ledger.sh --check`, the spec cross-check.

The acceptance (§12): "Image rejection ≥ 80 dB; `Interpolate` after `Decimate` restores a band-limited fixture to
SNR ≥ 80 dB".

| Check | How it was run | Result |
|---|---|---|
| Image rejection ≥ 80 dB | Probe `VerifierAProbes/p436p438()`: the kernel of `Interpolate(by: L)` for L = 2, 3, 4, 5, 8 at 48 kHz. `python3 -I -B VerifierA/wp436_438_rate.py` computes the taps' response on a 2²⁰-point grid and reads it from the input's Nyquist frequency up, against the pass-band gain L | K = 105, 157, 209, 261, 417, with K − 1 a multiple of 2L; the taps sum to 1 and the kernel applies the gain L. The images are 81.02, 80.23, 80.39, 80.49 and 80.65 dB down |
| ≡ zero-stuff, then filter with gain L | The same probe: 1 200 samples of seeded noise per factor, in blocks of 512 and of 37, and through `DSP.interpolate`; zero-stuffed here and filtered with L times the taps in float64 | Every output within 1.77·10⁻⁷, 1.50·10⁻⁷, 1.13·10⁻⁷, 1.73·10⁻⁷ and 1.67·10⁻⁷ of the output's peak, at both block sizes and offline; N·L outputs. The environment after: rate fs·L exactly; latency 26 input samples for every L, (K − 1)/2 output samples |
| `Interpolate` after `Decimate` restores a band-limited fixture to SNR ≥ 80 dB | My own fixture: five tones at 0.07, 0.31, 0.52, 0.66 and 0.78 of the low Nyquist frequency fs/2M, 0.18 each, 48 000 samples at 48 kHz, through `Decimate(by: M); Interpolate(by: M)` for M = 2, 3, 4, 6 in blocks of 256, compared with the input delayed by the reported latency, 4 000 samples left out at each end | SNR 85.42, 82.93, 82.62 and 82.33 dB. The reported latency (104, 156, 208 and 312 samples) is also the best alignment among ±3 samples. The rate is back at 48 kHz |
| The rejection fix cycle 1 documents (7.5): "Any rejection the taps can reach is designed and met: up to about 280 dB" | `VAProbes10/aHighRejectionAsDesignedAndAsRun()` (factors 2, 4, 16, 4 096; 80 to 300 dB): the single-precision taps the `Interpolate` kernel runs, beside the double taps and the decimator's; `python3 -I -B VerifierA/py/rejection.py` | **Fails: A-40 and A-41**, as under WP-436: the interpolator's single-precision taps are the decimator's, number for number, and the images they leave are the stop band measured there (first short at 112 dB for M = 4; 153.36 dB for 200 dB at M = 2; 151.83 for 280 at M = 4; the double taps 129.850 for 130 dB at M = 2) |
| Full scale and beyond (kind 7: a search, then an exact computation) | `VAProbes10/theFirstConstantInputThatLosesAnOutput()` and `…Bisected()` (over the bit patterns from 10³⁷ up, with the floats below and above the first loss run as well); `python3 -I -B VerifierA/py/true_outputs.py d10` and `d10b` | **Fails: A-34.** `Interpolate(by: 4)` (209 taps; the largest partial sum of a polyphase branch, scaled by 4, 1.1279): from a constant of 2.763250943·10³⁸ (0.812 of full scale; bits `0x7F4FE247`) on, 3 of 1 024 outputs are +∞ (outputs 106, 110, 114) whose true values are 0.916, 0.764 and 0.835 of `Float.greatestFiniteMagnitude`; none is lost at 2.763250740·10³⁸, the float below. On the coarse grid every non-finite output from 2.95·10³⁸ to 3.0·10³⁸ (251 and 689 of 1 024) has a true value within the range; at a constant ±`Float.greatestFiniteMagnitude`, 909 of 1 024 are ±∞, 244 of them within the range. Every finite output is within 1.32·10⁻⁷ of the largest true value |
| The pass band near 0 | `VAProbes10/theLeastSharesOfThePassBand()`, the stage lowered at the same shares as `DSP.rateChangeTaps` | **Fails: A-38**, as under WP-436: the same shares refused with "a pass-band edge must lie strictly between 0 Hz and the Nyquist frequency, 1.0 Hz, not [0.0]" |
| NUM-1 grid (kind 1) | `VAGridProbes/g436()` (the interpolator's stage and `DSP.interpolate` among the rate changers) | The non-finite results are the constants ±`Float.greatestFiniteMagnitude` (909 of 1 024), A-34; every other output finite. Refusals as under WP-436 |
| Short signals | `VAProbes7/theStagesAndFunctionsOnAnEmptyAndAOneSampleSignal()` | `Interpolate(by: 4)` and `DSP.interpolate`: empty → `[]`; `[1]` → `[−2.8073·10⁻⁵, −2.0674·10⁻⁵, 8.0145·10⁻⁶, 4.9173·10⁻⁵]`, four times the first four taps (the stream starts from silence); `[0.5, −0.25]` → 8 outputs. Stage and offline equal |
| `Int` traps (kind 3) | Traps `interpolateStage`, `interpolateOffline` at `Int.max`, `Int.min`, 0 and −1, each in its own process, with controls at the factors 1 and 4 096 | No process stopped; each refused naming `factor`. Controls: factor 1 no kernel (256 outputs of 256 offline); 4 096 designs 212 993 taps and gives 1 048 576 outputs of 256 |
| STG-1 | `order-matrix.sh --check` and `compile-fixtures.sh` in the gates; `Stages/Fluent.swift`, `Tests/OrderMatrix/stages.txt`; `Sources/CZTronDSP/ztd_rate.c` | The matrix is current (`stages.txt:24`). Fluent `interpolate(by:rejection:passband:isActive:)` (`Fluent.swift:344`). Latency (K − 1)/(2L) input samples (`ztd_rate.c:192`); settling the history of one polyphase branch, ⌈K/L⌉ − 1 input samples (`:193`) |

## Lens checklist (§11.5): N — numerical correctness

| Case | Fed | Came back |
|---|---|---|
| Empty | 0 samples, stage and `DSP.interpolate` | `[]` |
| Length 1 | one sample of 1; two samples | four times the first taps; 8 outputs (above) |
| DC | a constant of each amplitude of the grid | ±1: the step response, up to 1.1279; ±10¹⁹, ±10³⁸ finite; from 2.763250943·10³⁸ on, A-34 |
| Nyquist | an alternating signal at each amplitude | finite at every amplitude (at most 2.8·10³⁸ at ±gfm); the input's Nyquist frequency lies in the transition band, so part of it passes (0.83 for ±1) |
| Silence, subnormal | ±0; constants and alternating signals of ±10⁻⁴⁵, ±`leastNormal`, ±10⁻³⁸; ±10⁻¹⁹ | ±0: zeros. A value below 10⁻²⁰ becomes 0 as it enters the kernel's history (`ztd_history.c:45`), as RT-6 sets for state below 10⁻²⁰: the constants of 10⁻³⁸ and below give zeros; 10⁻¹⁹ is kept (1.1·10⁻¹⁹) |
| Full scale | ±10³⁸, ±`Float.greatestFiniteMagnitude` | A-34 |
| NaN, ±∞ | one sample in noise, a constant, an alternating signal | replaced by 0 where the signal enters (NUM-1); every output finite |
| Parameters | `factor`, `rejection`, `passband` | as under WP-436: the factor refused by name outside 1 … 4 096; `rejection` taken by its magnitude, refused by name at 0, beyond 1 000 dB and when not finite; `passband` A-38 near 0, A-NB33 near 1 |

**Precision.** The taps are designed in double (`DSP.rateChangeTaps`, WP-423's search) and run, scaled by L, as
single-precision polyphase branches through `vDSP_conv` (`ztd_rate.c`). The output is within 1.77·10⁻⁷ of the peak of a
float64 reference, and the round trip through `Decimate` keeps 82 dB or more. The limits are those of WP-436: the
single-precision taps hold no stop band beyond about 150 dB and fall short from 112 dB (A-40); the branches' partial
sums overflow from 0.81 of full scale, where the outputs do not (A-34); the search measures on its grid (A-41). No
tolerance was loosened.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-34 (filed under WP-436) | NUM-1 (`ZTronDSP-SPEC.md:1005`): "No NaN, no infinity" (wave 4's precedent A-5) | `Sources/CZTronDSP/ztd_rate.c` (the interpolator's per-branch `vDSP_conv`, a single-precision sum), fed the single-precision taps of `Sources/ZTronDSPDesign/Stages/RateStages.swift:280` | `Interpolate(by: 4)` returns +∞ from a constant of 2.763250943·10³⁸ on, where the true outputs are 0.76 … 0.92 of `Float.greatestFiniteMagnitude`; at a constant gfm, 244 of the 909 ±∞ outputs have a true value within the range. The same offline (`DSP.interpolate`). Reproduce: `VerifierA/run-probes.sh "ZTronDSPDesignTests/VAProbes10/theFirstConstantInputThatLosesAnOutputBisected()" && python3 -I -B VerifierA/py/true_outputs.py d10b` | **Blocking** |
| A-35 (filed under WP-436) | VIS-2 | `RateStages.swift:265` (`Interpolate.init`) | "Usable on any thread." and nothing on allocation; the type's statement ("The filter is designed when the stage is lowered, which allocates", `:242`–`243`) covers lowering, not making the stage, which converts its `isActive:` | **Blocking** (graded as every VIS-2 omission of this batch) |
| A-38 (filed under WP-436) | A false refusal where a finite result exists (precedent A-8) | `RateStages.swift:54` (`passband * stop` underflows) | The stage refuses the least shares of the pass band that `DSP.rateChangeTaps` refuses, inside the documented range "strictly between 0 and 1" | **Blocking** |
| A-40 (filed under WP-436) | A wrong result against the documentation fix cycle 1 wrote: `Interpolate.rejection` "any the taps can reach, up to about 280 dB, is designed and met" (`RateStages.swift:247`–`248`), `Interpolate.init` (`:259`–`261`) | `RateStages.swift:280` (`taps.map { Float($0) }`) | The interpolator runs the decimator's single-precision taps; the images they leave are short of the rejection asked from 112 dB at M = 4 and 126 dB at M = 2, and at 147 … 158 dB whatever is asked above about 155 dB (figures under WP-436) | **Blocking** |
| A-41 (filed under WP-423) | A wrong result: the stop band "at least `rejection` down" (`RateStages.swift:14`–`17`) | `FIR/FIRDesign.swift:266`–`272` (measured on the grid only), through `RateStages.swift:54` | The double taps miss 130 dB at M = 2 and 4, and 180 dB at M = 2, 4 and 16 (figures under WP-436 and WP-423) | **Blocking** (graded under WP-423) |

What would resolve them: as under WP-436 (A-34, A-35, A-38, A-40) and WP-423 (A-41); CR-VA-M4b-3 (filed under
WP-432a) covers A-34 in its case 1, CR-VA-M4b-5 (filed under WP-436) A-40.

Backlog: A-NB33 (filed under WP-436), the internal unit printed as hertz in the refusals the search gives through a
rate change; the interpolator's are the same.

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| Gap of the audit: silence, DC, full scale and non-finite input not addressed | Yes | Closed: the edge table above; A-34, A-38 | Above |
| BL-2 (7.5): a rejection no length reaches is refused as `rejection` | No | Confirmed for the refusals (the package's test at 1 000 dB, `Interpolate` among its entries); the documentation written with it is A-40 and A-41 | Under WP-436 |
| GA-1 for WP-438b (7.8, 7.9): `ExtremeArgumentTests.theRateChangersRefuseOrChangeTheRate`, `ExtremeSignalTests` (`Interpolate by 2`) | No | They pass; nothing broken in this lens's domain. They do not reach A-34 (full scale ±1 and a step of 1) or A-38 (a refusal by name is accepted) | The runs above |
| Other cycles' changes in this package's files (kind 4) | No | As under WP-436: `Stages/RateStages.swift` (fix-m4b 7.5, m9-docs), `PlanCompiler.swift` (fix-m1 D10, fix-m4b), `KernelSpec.swift` (documentation); `ztd_rate.c` and `ztd_history.c` unchanged since the initial commit. Judged: the rate fs·L and the latency after the stage are exact for L = 2 … 8; the documentation of the rejection is what A-40 and A-41 contradict | The probes above |

## Change requests filed (FIX-4)

None of this package's own: CR-VA-M4b-3 (filed under WP-432a) and CR-VA-M4b-5 (filed under WP-436) cover it.
