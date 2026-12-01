# Verifier report — WP-432b, lens A

| Field | Value |
|---|---|
| Package | WP-432b — Equaliser stages lowered to the cascade (`BandBoost`, `LowShelf`, `HighShelf`) |
| Lens | A — API, architecture, platform |
| Verifier | B, an agent; not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (B-10, B-12) |

## What was received (VER-2)

- [x] The brief (`53-verifier-b-m4br.md`), the fix record `fix-cycle-1-WP-418c-440.md`, my wave-2 report (read before it was replaced) and `audit-m4b-B.md`
- [x] §6.3.4, §6.3.5, §6.3.9, REAL-3, §5.3, §5.5.2, NUM-1, VIS-1, VIS-2, API-6, PLAT-1, §12 row WP-432b; CR-018 items 2 and 11, CR-029, CR-038 item 8, CR-040 (its note on the kernels of M2)
- [x] The revision, as a checkout that builds and runs (`ztdsp-27-vm4brb`)
- [x] Test, gate and coverage output of my own runs
- [x] Nothing of Verifier A's findings for this batch

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| As WP-432a: the running pipeline's measured response within 0.1 dB of the analysis | `SystemStageTests` ("Equaliser stages (WP-432b)": `theMeasuredResponseOfTheRunningPipelineIsTheAnalysis`, `aBoostAndItsCutInSeriesAreTheIdentity`, `theStagesEmitTheirDesignAndFollowTheRules`, `aGainAnimatedThroughZeroKeepsThePlanAndMakesNoClick`, `aThousandBlocksOfEachEqualiserAllocateNothing`) pass in Debug, in Release and in three repetitions. Through the plan compiler with an outside `RollOffRounding` (`VBNearestRounding`): `BandBoost(center: 1 kHz, gain: +9 dB, bandwidth: 1 octave, rollOff: 27 dB/octave, rounding:)` running against its analysis 1.53e-7 dB (bound 0.1) | pass |
| NUM-1 grid (audit kind 1) | `VBGridArgumentTests`: 526 calls (`BandBoost` 236, `LowShelf` 145, `HighShelf` 145) at every grid value of every numeric argument; no value returned that is not finite | refusals: B-10, BL-4 |
| Range of the stage's output (audit kind 1, signals) | `VBRangeKernels` (probe-out-5) with `o_range_kernels.py`: six equaliser stages on constant, alternating and step signals of ±gfm, 1e37 and 1, against the exact output of the realised sections | B-12 |

## Lens checklist (§11.5)

- **A — API, architecture, platform.**
  - *§5.3 catalogue.* `RollOffRounding` (CR-029): a protocol; the stock rules and an outside one lower alike (above). `BiquadPrecision` (closed enum, CR-029) from the environment. The equaliser designs are functions of `EqualizerDesign` (WP-420, M4a), not strategies; no row of the catalogue is a closed enum that should be open.
  - *Decorator (§5.5.2).* The stages are `SequenceStage` values; the shared activation and bypass wrap them (`theStagesEmitTheirDesignAndFollowTheRules`).
  - *VIS-1/VIS-2.* `EqualizerStages.swift` (49 members) and the fluent twins in `Fluent.swift`: every public member read with its statement; none without the allocation half.
  - *API-6, PLAT-1, throws.* No options object; iOS 15, no `@available`; no member made `throws` by fix cycle 1.
  - *The line changed:* none (lens A).

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| B-12 (with WP-432a; the defect lies in M2's single-precision biquad kernel) | NUM-1 (no NaN, no infinity); CR-040's note misdescribes the code (it says the kernels return ±∞ where their true output exceeds the range) | `Sources/CZTronDSP/ztd_biquad.c:64–88` (`vDSP_biquad` at :82), chosen by `.automatic` for the stage's cascade | At 48 kHz, on a constant input of 3.4028235e38: `BandBoost(center: 1 kHz, gain: −12 dB, bandwidth: 1 octave)` (single precision chosen) puts out 512 NaN of 512 from sample 0, where the exact output of its section is 0.937·gfm and lies beyond the range at only 62 (Float coefficients) or 88 (double) samples; on the alternating signal 512 NaN against 73–78 beyond. `LowShelf(midpoint: 1 kHz, gain: −12 dB)` (single): 512 NaN of 512 where the exact output never leaves the range (0 samples beyond it; 0.937·gfm at sample 0, and as little as 0.178·gfm). `HighShelf(midpoint: 10 kHz, gain: +12 dB)` (single): 512 NaN from sample 0; the first sample whose exact output is a Float is sample 1 (0.493·gfm). The step at 100: the same from sample 100. Stages that run in double precision (`BandBoost` +12 dB of order 2, `LowShelf` at 100 Hz, `HighShelf` at 1 kHz −12 dB, `MatchedPeak`) give ±∞ only where the exact output lies beyond the range (0 spurious). Reproduction: `VB_PROBE_OUT=$PWD/.build/vb/probe-out-5 ZTD_DEVICE=ztdsp-27-vm4brb VerifierB/run-probes.sh "ZTronDSPDesignTests/VBRangeKernels"`, then `python3 -W ignore VerifierB/oracles/o_range_kernels.py .build/vb/probe-out-5` (rows "BandBoost", "LowShelf", "HighShelf"); rebuild afterwards. Resolution: as WP-432a-B. | blocking |
| B-10 (shared; VB-CR-1 in WP-418c-B) | CR-038 item 8: "a shelf names `slope` for a slope or Q it cannot realise and `gain` for a gain that takes its coefficients out of range"; "A refusal names the argument that holds the value" | the shelf and band-boost resolution at plan compile (`Stages/EqualizerStages.swift`, through `EqualizerDesign`) | `LowShelf`/`HighShelf` with `slope: .q(1.7976931348623157e+308)`, `.q(1e±150)`, `.q(1e±300)`, `.q(2.2e-308)`, `.slope(1e-150)`, `.slope(2.2e-308)` … (17 values each) are refused "Unstable design: the largest pole radius is 1.0, which is not below 1" with no argument named; the item says they name `slope`. `BandBoost(center: .hertz(5e-324), …)` is refused naming `bandwidth` ("the band's upper half-gain frequency would be 0.0 Hz, at or beyond 0.49 of the sample rate"); the value is held by `center`, and 0.0 Hz is not beyond 23 520 Hz. Reproduction: `VerifierB/run-probes.sh ZTronDSPDesignTests/VBGridArgumentTests` → `grid.jsonl` | blocking |
| BL-4 | Typed errors, reason only | the equaliser stages at plan compile | Gains of ×1.8e308, ×3.4e38, ×1e±150, ×1e±300, ×5e-324, ×2.2e-308, ×1e-46 (`BandBoost` 11, `LowShelf` 9, `HighShelf` 10), centres and midpoints of 1e-46 … 2.2e-308 Hz, and `BandBoost` bandwidths of 1e-150 Hz or `.q(1e150)`: refused "Unstable design" with no argument named. True of the rounded design (the cut's poles reach the unit circle); the cause is the argument. Refused and typed. | non-blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| Wave 2: none raised for WP-432b | — | — | — |
| B-5 (wave 2, WP-432a and 432c): COV-3 of the response files | no | nothing broken in this lens's domain | `ResponseCore.swift` 98.69 %, `ResponseStages.swift` 100 %; `EqualizerStages.swift` 100 % (GB-2) |
| CR-018 item 2 (a forced single band boost, 0.133 dB) | — | holds as recorded | the figure is the owner's to decide; `theMeasuredResponseOfTheRunningPipelineIsTheAnalysis` passes for `.automatic` and `.double` |
| Audit gaps: §5.3, Decorator, VIS-2 member by member, an outside strategy through the plan compiler | — | closed | above |

## Change requests filed (FIX-4)

VB-CR-1 (WP-418c-B) for B-10; it covers the shelves' `slope` and the band boost's centre (its list amended in WP-418c-B). None for B-12 (see WP-432a-B).
