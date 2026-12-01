# Verifier report — WP-432a, lens A

| Field | Value |
|---|---|
| Package | WP-432a — IIR filter stages lowered to the cascade (`LowPass`, `HighPass`, `BandPass`, `BandStop` with an IIR family) |
| Lens | A — API, architecture, platform |
| Verifier | B, an agent; not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (B-6, B-10, B-12) |

## What was received (VER-2)

- [x] The brief (`53-verifier-b-m4br.md`), the fix record `fix-cycle-1-WP-418c-440.md`, my wave-2 report (read before it was replaced) and `audit-m4b-B.md`
- [x] §6.3.3, §6.3.9, REAL-3, §5.3, §5.5.2, NUM-1, VIS-1, VIS-2, API-6, PLAT-1, §12 row WP-432a; CR-018 items 2 and 11, CR-029, CR-038 items 5 and 8, CR-040 (item 1 and its note on the kernels of M2); the wave-4 reports of M4a
- [x] The revision, as a checkout that builds and runs (`ztdsp-27-vm4brb`)
- [x] Test, gate and coverage output of my own runs
- [x] Nothing of Verifier A's findings for this batch

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| The running pipeline's measured response is within 0.1 dB of the analysis | `FilterStageTests` ("IIR filter stages (WP-432a)", 12 tests: `theMeasuredResponseOfTheRunningPipelineIsTheAnalysis`, `aLiveSessionMeasuresAsTheAnalysisPredictsOnSines`, …) pass in Debug, in Release and in three repetitions. Through the plan compiler with components written outside the package (`VBLensATests/outsideComponentsKeepTheRowsAcceptance()`, `lensA.jsonl`): an outside family (`VBButterworth`) by order 4 at 1 kHz, running pipeline against its analysis 4.22e-4 dB (bound 0.1); an outside `RollOffRounding` lowers to the same kernels as `.nearest` | pass |
| NUM-1 grid (audit kind 1) | `VBGridArgumentTests`: the four response stages at every grid value of every numeric argument (0, −0, 5e-324, 2.2e-308, 1e±150, 1e±300, ±gfm, 1e±39, 1e-46, 1.4e-45, 1.18e-38, NaN, ±∞; as values and factors): 654 calls of `LowPass`, `HighPass`, `BandPass`, `BandStop` (IIR and FIR forms), no value returned that is not finite | refusals: B-6, B-10, BL-4 |
| Range of the stage's output (audit kind 1, signals) | `VBRangeKernels/kernelsAndOutputsOnExtremeSignals()` (probe-out-5) and `python3 -W ignore VerifierB/oracles/o_range_kernels.py .build/vb/probe-out-5`: the kernels the plan realises and the stage's output on constant, alternating and step signals of ±gfm, 1e37 and 1, against the exact output of the realised sections (Decimal, 80 digits) | B-12 |

## Lens checklist (§11.5)

- **A — API, architecture, platform.**
  - *§5.3 catalogue, row by row.* `FilterFamily` (a protocol, Strategy): the stock families and an outside one lower through the same path (above). `FilterOrderStrategy` (one per family except Bessel): the scheme initialisers of the stages take it from the family; WP-418c-B covers its row. `RollOffRounding` (CR-029): a protocol with `.exact()`, `.nearest`, `.up`; an outside conformer gives the stock kernels. `BiquadPrecision` (closed enum, CR-029): `.automatic`, `.single`, `.double` from the environment. No row is a public enum of strategies that should be open.
  - *Decorator (§5.5.2).* The stages are `SequenceStage` values; activation, bypass and the environment wrap them without subclassing (`aBoundSwitchBypassesTheFilterWithoutAClick`, `aStageThatIsSwitchedOffForGoodLeavesNoKernel` pass).
  - *VIS-1/VIS-2.* `ResponseStages.swift` (60 members), `ResponseCore.swift` (3), `Fluent.swift` (39): each public member or requirement read with its statement; none without the allocation half (`VerifierB/vis2_alloc.py` as a reading aid, then each comment read).
  - *API-6, PLAT-1, throws.* No options object; `Package.swift` iOS 15, no `@available` in these files, the target builds; no member made `throws` by fix cycle 1 (the API digest is unchanged in `ZTronDSPDesign.txt`).
  - *The line changed:* none (lens A).

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| B-12 (with WP-432b; the defect lies in M2's single-precision biquad kernel) | NUM-1 (no NaN, no infinity); CR-040's note misdescribes the code ("the stock time-domain kernels of M2 … return ±∞ where their true output exceeds the range") | `Sources/CZTronDSP/ztd_biquad.c:64–88` (`ztd_biquad_process_accelerate`, `vDSP_biquad` at :82), chosen by `.automatic` (`Systems/Realization.swift`, `recommendedPrecision`) for the cascade the stage lowers to | `LowPass(.butterworth, cutoff: .hertz(1_000), order: 2)` at 48 kHz runs in single precision. On a constant input of 3.4028235e38 it puts out 497 NaN and 4 ∞ of 512 samples, every sample from 11 on. The exact output of the realised section is 0.531·gfm at sample 11 and lies beyond the range at 94 samples (coefficients as the spec's doubles) or 445 (rounded to Float); in either reading 56 or more outputs are NaN or ∞ where the exact output is a Float, 48 of them below 0.999999·gfm. The step at 100: 397 NaN + 4 ∞, the first at 111. `o432a_state.py` (SciPy's design of the same filter) agrees: exact beyond the range from sample 25 to 186 only. A double-precision stage (`HighPass(.chebyshev1(ripple: 1 dB), cutoff: 100 Hz, order: 4)`) has no such value. Reproduction: `VB_PROBE_OUT=$PWD/.build/vb/probe-out-5 ZTD_DEVICE=ztdsp-27-vm4brb VerifierB/run-probes.sh "ZTronDSPDesignTests/VBRangeKernels"`, then `python3 -W ignore VerifierB/oracles/o_range_kernels.py .build/vb/probe-out-5` (rows "LowPass(.butterworth, 1 kHz, order 2)"), and `PYTHONPATH=VerifierB/pyshim python3 VerifierB/oracles/o432a_state.py`; rebuild afterwards (`ZTD_DEVICE=ztdsp-27-vm4brb Scripts/xc.sh build`). Resolution: keep the single-precision kernel's arithmetic inside the range (scale, or run such input in double), or amend CR-040's note to say what the kernel returns, NaN included, for the owner. | blocking |
| B-10 (shared; VB-CR-1 in WP-418c-B) | CR-038 item 8, "A refusal names the argument that holds the value" (the change request misdescribes the code) | the stages' resolution (`Stages/ResponseCore.swift`, `ResponseStages.swift`) | `LowPass(.chebyshev1(…), cutoff: .hertz(2.2250738585072014e-308), order: 4)` and `LowPass(.butterworth, cutoff: .hertz(1e-150), rollOff: …)`, `1e-300`: refused naming `order` ("the gain of the design, about 10^-617, lies below the smallest positive double"); the value is held by `cutoff`. `BandPass(.butterworth, from: .hertz(5e-324), …)` and `2.2e-308`: refused naming `response`; the value is held by `from`. Reproduction: `VerifierB/run-probes.sh ZTronDSPDesignTests/VBGridArgumentTests` → `grid.jsonl` | blocking |
| B-6 (WP-418c, wave-4 B-3; reached through the stage) | a result is wrong | `IIR/FilterOrderStrategy.swift` (`minimumOrder`), reached through the scheme initialisers of the stages | `BandPass(.elliptic(…), passband:…, stopband:…, maximumLoss: .decibels(5e-324), minimumAttenuation: .decibels(40))` is refused "minimumAttenuation: the minimum attenuation must exceed the maximum loss (at BandPass[0])", a false statement; an order ≤ 512 meets the scheme (WP-418c-B). What this package adds: the stage carries the false refusal to plan compile. | blocking |
| BL-1 (A-NB5 of wave 4, inherited) | numerics near 0 Hz | the sections of a design whose cutoff is near 0 Hz (WP-431a) | Order 4 at 48 kHz: at ≤ 5.62e-5 Hz a pole rounds to z = 1 and the stage is refused "Unstable design"; at 1e-4 Hz the realised sections are off by +7.54 dB at the cutoff. See WP-431a-B. Refused or, below the audible range, off; non-blocking as in wave 4. | non-blocking |
| BL-4 | Typed errors, reason only | the stages at plan compile | Cutoffs of 1e-46 … 1e-300 Hz (Bessel high-pass, Chebyshev I low-pass, Butterworth band-pass and from a scheme) are refused "Unstable design: the largest pole radius is 1.0, which is not below 1" with no argument named. True of the rounded design; the cause is the cutoff. Refused and typed. | non-blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| B-5 (wave 2): COV-3, `ResponseCore.swift` 97.33 %, `ResponseStages.swift` 97.25 % | yes | fixed (fix-m4a, D11.5) | my instrumented run of `ZTronDSPDesignTests`: `ResponseCore.swift` 98.69 % (lines 110 and 115 unreached), `ResponseStages.swift` 100 %; the per-file gate (`Scripts/lib/coverage_gate.py --mode changed-files`) passes both |
| A-B2 / CR-018 item 2 (a forced single high-pass at 20 Hz) | no | nothing broken; the record holds | `aForcedSingleHighPassAtTwentyHertzIsMeasuredAgainstItsAnalysis` passes; CR-018 item 2 states the three figures (1.418, 0.093 and 32.9 dB) |
| GB-4, F-A … F-E (refusals of the response values) | no | nothing broken in this lens's domain | `theResponseAndEqualiserStagesRefuseOrLower` passes; names: B-10 |
| Audit gaps: §5.3 row by row, Strategy/Decorator, VIS-2 member by member, outside strategy through the plan compiler | — | closed | above |

## Change requests filed (FIX-4)

VB-CR-1 (WP-418c-B) for B-10. None for B-12: the defect is the kernel's; if the owner prefers to keep the kernel, CR-040's note must be amended to state that the single-precision biquad returns NaN for finite input whose exact output lies inside the range.
