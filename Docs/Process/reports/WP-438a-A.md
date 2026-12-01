# Verifier report — WP-438a, lens N

| Field | Value |
|---|---|
| Package | WP-438a — `Subsample(by:)` and `Upsample(by:)` stages (§6.12) |
| Lens | N (the first lens of "N, A") |
| Verifier | A, re-verification of M4b (agent, Opus 5.5); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (A-35) |

## What was received (VER-2)

- [x] The brief (`briefs/52-verifier-a-m4br.md`)
- [x] The specification sections it cites (§6.12, §12's row of WP-438a, NUM-1, ENV-1, STG-1, VIS-2), and CR-040
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m4br-a`)
- [x] The test and lint output, produced here by running them (coverage is lens T's and was not measured)
- [x] Nothing of Verifier B; of the implementer, only the fix record `fix-cycle-1-WP-418c-440.md`, which the brief asks to be read; `audit-m4b-A.md`; my wave-2 report, read before this one replaced it; fix cycle 1 of M1's record (`fix-cycle-1-WP-101-121.md`, D1) for the toolkit functions these stages equal

## Acceptance checks run by the verifier (VER-3)

All runs were made by me on this revision, on the simulator `ztdsp-27-vm4bra` only. Scripts, probes and oracles:
`VerifierA/` (README); logs `.build/tmp/logs/` and `.build/va-logs/`, records `.build/va-out/`, oracle output
`.build/va-py/`.

- Whole targets (`VerifierA/run-baseline.sh`): `ZTronDSPDesignTests` in Debug with `-test-iterations 3`, 437 tests in
  47 suites passed in every repetition; in Release, 437 passed. Among them `subsampleAndUpsampleAreTheToolkitFunctions`,
  `aRateChangerThatIsSwitchedOffSuspendsWhatFollows`, the allocation audit `aThousandBlocksOfTheRateChangersAllocateNothing`,
  and `ExtremeArgumentTests.theRateChangersRefuseOrChangeTheRate` and `ExtremeSignalTests` (GA-1). The Core target
  (578 tests in 65 suites), which holds the toolkit's own tests, passed.
- Gates (`VerifierA/run-gates.sh`, each exit 0): lint-bans, dependency graph, `api-digest.sh --check --build`,
  `docs.sh --audit`, compile-fixtures, `order-matrix.sh --check`, `golden.sh --check`, `golden.sh --octave`,
  `api-digest.sh --spec-map`, `ledger.sh --check`, the spec cross-check.

The acceptance (§12): "≡ the toolkit functions; the rates in the environment follow".

| Check | How it was run | Result |
|---|---|---|
| ≡ the toolkit functions | Probe `VerifierAProbes/p436p438()`: 1 001 samples of seeded noise in blocks of 37. `Subsample(by: M, phase: p)` for M = 1, 2, 3, 7 and p = 0, ⌊M/2⌋, M − 1; `Upsample(by: L)` for L = 1, 2, 3, 7; each output compared with `subsampled(_:by:phase:)` and `upsampled(_:by:)`. `python3 -I -B VerifierA/wp436_438_rate.py` | Equal, bit for bit, in all 9 subsample runs and all 4 upsample runs. The counts: 501 and 500 for M = 2; 334, 334 and 333 for M = 3; 143 for M = 7; 1 001·L for an upsampler. `Upsample(by: L)` then `Subsample(by: L)` gives back the input bit for bit. A factor of 1 lowers to no kernel |
| The rates in the environment follow | The same probe: the environment after each stage | fs/M and fs·L exactly, 6 857.142857142857 Hz for M = 7 and 336 kHz for L = 7 among them |
| Phases outside 0 ..< factor (fix cycle 1 of M1, D1: the toolkit takes any `Int` phase and wraps it by one rule) | Probe `VAProbes10/aPhaseOutsideTheFactorIsWrappedAsTheToolkitWrapsIt()`: `Subsample(by: M, phase: p)` for M = 1, 3, 7, 4 096 and p = 0, −1, 3, 7, −7, 4 095, 4 096, −4 097, `Int.max`, `Int.min`, `Int.max − 1`, `Int.min + 1`, run and compared with `subsampled(_:by:phase:)` (`d10-phase.json`) | 48 of 48 equal, count and values. The stage wraps by `((phase % factor) + factor) % factor` (`RateStages.swift:187`), the toolkit by the remainder plus the factor when negative (`ZTronDSPCore/Toolkit/RateChange.swift:7`–`8`): the same index, and neither overflows, since a remainder is smaller than the factor |
| Factors at the edges | The same probes, and `p436p438`: `Subsample(by: 0)`, `(by: 5 000)` | Refused naming `factor`: "a rate changes by a whole factor between 1 and 4096, not 0" |
| NUM-1 grid (kind 1) | `VAGridProbes/g436()` (`Subsample(by: 3)`, `Upsample(by: 3)` among the rate changers): the samples at the grid's 21 values as one sample in noise, a constant and an alternating signal | Every output finite. A sample is kept or zeros are inserted, unchanged: ±`Float.greatestFiniteMagnitude`, ±10³⁸ and the subnormals pass as they are (1.4·10⁻⁴⁵ kept: neither stage holds state, so RT-6 has nothing to flush); ±0 gives zeros; NaN and ±∞ are replaced by 0 where the signal enters (`Core/Engine/OfflineRunner.swift:92`, `Core/Sources/SourceAdapter.swift:197`, NUM-1) |
| Short signals | `VAProbes7/theStagesAndFunctionsOnAnEmptyAndAOneSampleSignal()` | `Subsample(by: 3, phase: 1)`: empty → `[]`, `[1]` → `[]`, `[0.5, −0.25]` → `[−0.25]`; `Upsample(by: 3)`: `[]`, `[1, 0, 0]`, `[0.5, 0, 0, −0.25, 0, 0]`; each equal to the toolkit function |
| `Int` traps (kind 3) | Traps `subsampleFactor`, `subsamplePhase`, `subsampleRun`, `upsampleFactor`, `upsampleRun` at `Int.max`, `Int.min`, 0 and −1, each in its own process (`VerifierA/trap-tests.txt`), with controls at the factors 1 and 4 096 | No process stopped. The factors: refused naming `factor` at all four values, lowered and run. The phase: accepted at all four, 2 outputs each, wrapped as above. Controls: factor 1 no kernel, 256 outputs of 256 run; 4 096 one output of 256; an upsampler by 4 096 gives 1 048 576 outputs of 256 |
| STG-1 | `order-matrix.sh --check` and `compile-fixtures.sh` in the gates; `Stages/Fluent.swift`, `Tests/OrderMatrix/stages.txt`; `Sources/CZTronDSP/ztd_rate.c` | The matrix is current (`stages.txt:25`, `:26`). Fluent `subsample(by:phase:isActive:)` and `upsample(by:isActive:)` (`Fluent.swift:331`, `:337`). Latency 0, settling 0 (`ztd_rate.c:251`–`252`, `:297`–`298`) |

## Lens checklist (§11.5): N — numerical correctness

| Case | Fed | Came back |
|---|---|---|
| Empty | 0 samples | `[]` from both |
| Length 1 | one sample of 1 | `Subsample(by: 3, phase: 1)`: `[]` (the phase lies beyond the signal), as the toolkit; `Upsample(by: 3)`: `[1, 0, 0]` |
| DC | a constant of each amplitude of the grid | the constant (subsample), the constant and zeros (upsample), at every amplitude |
| Nyquist | an alternating signal | kept as it is: every M-th sample, or the samples and zeros |
| Silence, subnormal | ±0, ±10⁻⁴⁵, ±`leastNormal`, ±10⁻³⁸ | ±0 gives zeros; the subnormals are kept unchanged |
| Full scale | ±10³⁸, ±`Float.greatestFiniteMagnitude` | kept unchanged: neither stage computes anything |
| NaN, ±∞ | one sample, a constant, an alternating signal | 0 where they enter (NUM-1); all outputs finite |
| Parameters | factor and phase at the traps' values, phases on both sides of the factor | factor refused by name outside 1 … 4 096; every `Int` phase accepted and wrapped as the toolkit wraps it |

**Precision.** Neither stage does arithmetic on a sample: each copies samples or writes zeros, so each is its toolkit
function exactly, across block boundaries that do not line up with the factor. Nothing to round, no tolerance to set.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-35 (filed under WP-436; also WP-438b) | VIS-2 (`ZTronDSP-SPEC.md:961`): "Every public symbol is documented with its threading contract: which context may call it, and whether it may allocate" | `Sources/ZTronDSPDesign/Stages/RateStages.swift:173` (`Subsample.init`), `:212` (`Upsample.init`) | "A subsampler that keeps every `factor`-th sample from `phase` on. Usable on any thread." and "A zero-stuffer by `factor`. Usable on any thread.": nothing on allocation. The types' statements ("An immutable value, usable on any thread; `lower(_:)` runs on the control context and may allocate", `:156`–`157`, `:198`–`199`) cover lowering, not making the stage, which converts its `isActive:` (`isActive.stageActivation`). `docs.sh --audit` passes because it looks for the context only (`VerifierA/py/vis2_judge.py`) | **Blocking** (graded as every VIS-2 omission of this batch: A-18, A-33) |

What would resolve it: a clause on allocation in each initialiser's comment, or a statement on each type that covers
its members.

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| Gap of the audit: silence, DC, full scale and non-finite input not addressed | Yes | Closed: the edge table and the grid row above; nothing found in the numbers | Above |
| GA-1 for WP-438a (7.8, 7.9): `ExtremeArgumentTests.theRateChangersRefuseOrChangeTheRate` (the factor and the phase at the extreme integers), `ExtremeSignalTests` (`Subsample by 3`, `Upsample by 2`) | No | They pass; nothing broken in this lens's domain | The runs above |
| Other cycles' changes in this package's files (kind 4) | No | `ZTronDSPCore/Toolkit/RateChange.swift`, the functions the stages must equal: fix-m1 (D1: `subsampled` takes any `Int` factor and phase, wraps the phase by one rule, and no index passes `Int.max`) and m9-docs; `Stages/RateStages.swift`: fix-m4b and m9-docs (the rate changers' documentation); `ZTronDSPCore/Compiler/PlanCompiler.swift`: fix-m1 (D10: `DSPEnvironment.changingRate(by:)` counts a factor below 1 as 1), fix-m4b; `CZTronDSP/ztd_rate.c`: unchanged since the initial commit (`git log`, read only). Judged: the stage and the changed toolkit still agree, 48 of 48 phases including `Int.max` and `Int.min`, and the rates after the stages are exact | The phase row above |

## Change requests filed (FIX-4)

None.
