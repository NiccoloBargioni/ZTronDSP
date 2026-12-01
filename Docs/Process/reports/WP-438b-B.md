# Verifier report — WP-438b, lens A

| Field | Value |
|---|---|
| Package | WP-438b — `Interpolate` (and its offline twin `DSP.interpolate`) |
| Lens | A — API, architecture, platform |
| Verifier | B, an agent; not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (B-15) |

## What was received (VER-2)

- [x] The brief (`53-verifier-b-m4br.md`), the fix record `fix-cycle-1-WP-418c-440.md` (D7.5, D9), my wave-2 report (read before it was replaced) and `audit-m4b-B.md`
- [x] §6.12, ENV-1, ACT-3, REAL-5, RT-6, NUM-1, §5.3, §5.5.2, VIS-1, VIS-2, API-6, PLAT-1, §12 row WP-438b; CR-018 item 11, CR-032 item 2, CR-040 (its note on the kernels of M2)
- [x] The revision, as a checkout that builds and runs (`ztdsp-27-vm4brb`)
- [x] Test, gate and coverage output of my own runs
- [x] Nothing of Verifier A's findings for this batch

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| Image rejection ≥ 80 dB | `RateStageTests.theImagesOfAnInterpolatedToneAreEightyDecibelsDown` passes in Debug, in Release and in three repetitions (recorded: the image of a tone 94.31 dB below it). `o_rate_rejection.py` on the realised Float taps, at 2¹⁸ frequencies: `Interpolate(by: 2)`, 105 taps at 96 kHz, 81.02 dB from the old Nyquist frequency (24 kHz) up and 95.05 dB over 28.8–48 kHz (the images of the pass band 0–19.2 kHz), pass-band deviation 0.0007 dB; `Interpolate(by: 3)`, 157 taps at 144 kHz, 80.23 dB from 24 kHz up and 92.01 dB over 28.8–72 kHz | pass |
| Interpolate after Decimate restores a band-limited fixture to SNR ≥ 80 dB | `interpolationAfterDecimationRestoresABandLimitedSignal` passes (recorded SNR 87.96 dB, 7.955 dB above the bound). Independently (`o_rate_rejection.py`): `Decimate(by: 2)` then `Interpolate(by: 2)` with the realised Float taps on 12 sines from 100 Hz to 9 kHz (seeded phases, 2¹⁵ samples at 48 kHz), aligned at a delay of 104 samples: SNR 87.97 dB over the middle half | pass |
| The stage is zero-stuffing then the filter with gain the factor | `interpolationIsZeroStuffingThenTheFilterWithGainTheFactor` passes (recorded −135.46 dB). `o_range_kernels.py` (probe-out-5): the stage's output against the zero-stuffed input convolved in exact arithmetic with its Float taps times 2, on a step of 1.0: worst relative difference 1.61e-7 | pass |
| The rate and the latency downstream | `theFilterOfARateChangeHasAWholeDelayAtBothRates` passes; `Interpolate(by: 2)`: 26.0 frames at 48 kHz (105 taps: 52 output samples = 26 input samples). Through the plan compiler with a stage written outside the package (`VBRateWitness`): after `Interpolate(by: 3)` it lowers to `gain(factor: 3.0)` | pass |
| NUM-1 grid (audit kind 1) | `VBGridArgumentTests/theRateChangersRefuseOrChangeTheRate`: `Interpolate` and `DSP.interpolate` 92 calls each, 72 refused, every refusal under the argument that holds the value, no value returned that is not finite. Signals (`VBGridExtraTests/rateChangersGainAndFiltersOnExtremeSignals`, `VBRangeKernels`): 4 of 56 calls with ±∞ (constant and step of ±3.4028235e38); non-finite input replaced by 0 where it enters (12 calls) | B-15, BL-5 |

## Lens checklist (§11.5)

- **A — API, architecture, platform.**
  - *§5.3 catalogue.* No row is the interpolator's: §6.12 fixes its filter, `DSP.rateChangeTaps`, a Kaiser windowed sinc; the polyphase kernel runs under the environment's `Implementation`.
  - *Decorator (§5.5.2).* A `SequenceStage`; switched off it suspends the rest of its branch (ACT-3): `aRateChangerThatIsSwitchedOffSuspendsWhatFollows` passes.
  - *VIS-1/VIS-2.* `RateStages.swift`: 29 public members, each with its statement; the fluent `interpolate` (`Fluent.swift:344`) carries its own.
  - *API-6, PLAT-1, throws.* No options object; `rejection:` and `passband:` are arguments named by CR-018 item 11. iOS 15, no `@available`. No member made `throws` by fix cycle 1.
  - *The line changed:* none (lens A).

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| B-15 (the defect lies in M2's interpolator kernel, reached through the stage) | NUM-1 (no infinity); a result is wrong; CR-040's note misdescribes the code ("the rate changers … return ±∞ where their true output exceeds the range") | `Sources/CZTronDSP/ztd_rate.c:117–142` (`ztd_interpolator_process`, `vDSP_conv` per output phase at :132; the gain folded into the phase taps at :183) | `Interpolate(by: 2)` at 48 kHz on a constant 3.4028235e38 (512 input samples): 961 ∞ of 1 024 outputs. The exact output of the realised kernel (the zero-stuffed input convolved with its Float taps times 2, Fraction arithmetic) lies beyond the range at 487 of them; at the other 474 it is inside the range, every one below 0.999999·gfm and as low as 0.941·gfm (first at output 55). The step at 100: 761 ∞, 387 beyond, 374 inside, the first at 255. The same with −3.4028235e38. `DSP.interpolate`, which runs the stage, gives the same counts (961 and 761). A single-precision partial sum of a phase's taps, positive and negative, leaves the range on the way. Reproduction: `VB_PROBE_OUT=$PWD/.build/vb/probe-out-5 ZTD_DEVICE=ztdsp-27-vm4brb VerifierB/run-probes.sh "ZTronDSPDesignTests/VBRangeKernels"`, then `python3 -W ignore VerifierB/oracles/o_range_kernels.py .build/vb/probe-out-5` (rows "Interpolate(by: 2)"); `DSP.interpolate`: `VB_PROBE_OUT=$PWD/.build/vb/probe-out ZTD_DEVICE=ztdsp-27-vm4brb VerifierB/run-probes.sh "ZTronDSPDesignTests/VBGridExtraTests/rateChangersGainAndFiltersOnExtremeSignals()"` → `extra-signals.jsonl`; rebuild afterwards (`ZTD_DEVICE=ztdsp-27-vm4brb Scripts/xc.sh build`). Resolution: keep the phase sums inside the range (scale by a power of two, or accumulate in double), or amend CR-040's note to say the interpolator returns ±∞ where its true output lies inside the range | blocking |
| BL-5 (shared; see WP-434-B) | RT-6 against "zero-stuffing then the filter" | `Sources/CZTronDSP/ztd_history.c:45` | On signals of 1e-25 the stage and `DSP.interpolate` put out 0.0 throughout; zero-stuffing then filtering gives values near 1e-25. The history flushes each input below 10⁻²⁰ as it is copied in. Confined to signals 400 dB below full scale | non-blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| BL-2 (wave 2): `rejection:` and `passband:` public and unnamed in §6.12 and in every change request | yes | fixed (D9; graded blocking by GB-6) | CR-018 item 11 (amended 2026-11-29) names the `rejection:` and `passband:` arguments of `Interpolate`, its fluent form and `DSP.interpolate`, and their properties; CR-032 item 2 names `rateChangeTaps` and `maximumRateChangeFactor`. A rejection no length reaches is refused as `rejection`; the fix undone (`mutate.py undo-BL2-rejection`, `RateStages.swift:59`) fails `aRejectionNoLengthReachesIsRefusedAsTheRejection` (20 issues). Restored; identical |
| Audit gaps: PLAT-1, §5.3, Decorator, VIS-2 member by member, an outside stage through the plan compiler | — | closed | above |

## Change requests filed (FIX-4)

None. B-15 is a defect of the code; if the owner keeps the kernel as it is, CR-040's note must say that the interpolator returns ±∞ where its true output lies inside the range.
