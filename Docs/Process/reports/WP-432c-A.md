# Verifier report — WP-432c, lens N

| Field | Value |
|---|---|
| Package | WP-432c — `Filter(_:)` for an `IIRSystem` or an `FIRSystem`; the FIR response stages; FIR lowering (REAL-4) and latency |
| Lens | N (the first lens of "N, A") |
| Verifier | A, re-verification of M4b (agent, Opus 5.5); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (A-28, A-29; A-2 of wave 2 is fixed, A-B4 is settled) |

## What was received (VER-2)

- [x] The brief (`briefs/52-verifier-a-m4br.md`)
- [x] The specification sections it cites, and CR-018, CR-024, CR-029, CR-030, CR-038 and CR-040
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m4br-a`)
- [x] The test and lint output, produced here by running them (coverage is lens T's and was not measured)
- [x] Nothing of Verifier B; of the implementer, only the fix record `fix-cycle-1-WP-418c-440.md`, which the brief asks to be read; `audit-m4b-A.md`; my wave-2 report, read before this one replaced it

## Acceptance checks run by the verifier (VER-3)

All runs were made by me on this revision, on the simulator `ztdsp-27-vm4bra` only. Scripts, probes and oracles:
`VerifierA/` (README); logs `.build/tmp/logs/`, records `.build/va-out/`, oracle output `.build/va-py/`.

- Whole targets (`VerifierA/run-baseline.sh`): `ZTronDSPDesignTests` in Debug with `-test-iterations 3`, 437 tests in
  47 suites passed in every repetition; in Release, 437 passed; `CZTronDSPTests`, 15 passed in both. Among them the
  allocation audit `aThousandBlocksOfEachFilterAllocateNothing`.
- Gates (`VerifierA/run-gates.sh`, each exit 0): lint-bans, dependency graph, `api-digest.sh --check --build`,
  `docs.sh --audit` (2 704 declarations, none without a comment), compile-fixtures, `order-matrix.sh --check`,
  `golden.sh --check` (207 files), `golden.sh --octave` (11 of 11), `api-digest.sh --spec-map`, `ledger.sh --check`.

The acceptance (§12): "Measured response within 0.1 dB; the direct and partitioned paths agree within −100 dB; latency
reported".

| Check | How it was run | Result |
|---|---|---|
| Measured response within 0.1 dB | Probe `VerifierAProbes/p432()` at 44.1 kHz: windowed-sinc low-pass of 255, 256 and 100 taps; a least-squares band-pass of 1 001 taps; a high-pass from a roll-off (317 taps); `Filter(FIRSystem { Taps(…) })` with 300 even-length symmetric taps, 5 antisymmetric, 3 non-symmetric, 6 with a delayed core (`[0, 0, 0, 1, 0.5, 1]`) and 2 taps; `Filter(IIRSystem)` for a hum notch in `.automatic`, `.single` and `.double`. A 16 384-sample impulse through each compiled plan; `python3 -I -B VerifierA/wp432_stages.py` compares the DFT of the output with the package's analysis (for the 1 001 taps, whose analysis is refused above degree 512 as CR-018 item 8 says, with the DFT of the taps) | FIR stages: worst 0.0009 dB (the 317-tap high-pass). Each impulse response equals the taps: exactly on the direct path, within 3.0·10⁻⁸ on the partitioned. `Filter(IIRSystem)`: 0.0000 dB in `.automatic` (which runs it double) and `.double`; forced `.single` 0.236 dB, the case CR-018 item 2 records |
| The direct and partitioned paths agree within −100 dB | The same filters on seeded noise, forced to the direct and to the partitioned path | −123.80 dB (317 taps) to −132.47 dB (5 taps) |
| Latency reported (REAL-5, with CR-038 item 2) | The environment's `latency` downstream and the kernel's whole frames, from the probe, set against (K − 1)/2 and the group delay of the taps measured at 100 Hz | The environment states (K − 1)/2 exactly: 127.0 (255 taps), 127.5 (256), 49.5 (100), 500.0 (1 001), 158.0 (317), 149.5 (300), 2.0 (5 antisymmetric), 0.5 (2); the group delay of the taps is 49.5000, 149.5000 and 0.5000 samples where measured. The kernels count the whole frames (127, 49, 149, 0 for the even lengths), as CR-038 item 2 states. The delayed core reports its true delay, 4.0; the non-symmetric taps report 0 |
| REAL-4: directly below the crossover, partitioned from it (CR-038 item 5) | The path `.automatic` chose in the same probe, its output compared bit for bit with both forced paths | Direct at 255 taps and below, partitioned at 256 and above |
| The undone fix of A-2 (mutation U2) | `VerifierA/run-mutations.sh u2`: `Systems/Realization.swift`, the half frame no longer added to the environment (`if fraction > 0 { try context.addLatency(…) }` removed); the suite "Filter and the FIR response stages (WP-432c)" | Fails: `theLatencyOfALinearPhaseFilterIsReported` (8 issues, `SystemStageTests.swift:333`, `:336`) and `aSwitchedEvenFilterIsBypassedThroughItsWholeSamples` (2 issues, `:468`, `:474`). Restored and compared byte for byte with the copy: identical |
| The stages at the top of the range (kind 1, then an exact computation) | `VAGridProbes/g432()`; `python3 -I -B VerifierA/py/true_outputs.py` (each output computed exactly from the input and the kernel's own coefficients, in 60-digit decimal arithmetic) | **Fails: A-28** (the IIR systems); the FIR stages pass |
| NUM-1 grid (kind 1) | `VAGridProbes/g432()`: the samples of `Filter(IIRSystem)`, `Filter(FIRSystem)`, a 255-tap windowed sinc and the 1 001-tap band-pass at the grid's 21 values in three signals (noise with the value at sample 20, a constant, an alternating signal); a section's `b0` and `a1`, a `ZeroPoleGain`'s gain, a tap and a pole radius at the grid's 21 values, lowered and run on a sine; the FIR forms' edges, transition, roll-off and scheme | 556 calls on this package's stages: 359 results, 197 refused. Non-finite outputs: A-28 below; besides it, ±∞ only where every true value lies beyond the range (CR-040 item 1's bullet): the 255-tap low-pass on a constant gfm (60 of 256), a section with `b0` = ±10¹⁵⁰ or ±10³⁰⁰ and a `ZeroPoleGain` with such a gain (255 of 256, none NaN). `Filter(FIRSystem { Taps([0.25, 0.5, 0.25]) })` and the 1 001-tap band-pass (partitioned) are finite at every amplitude. Refusals by name; the FIR `transition:` with a false name, A-NB29 (filed under WP-432a); `DifferenceEquation` with `b2` = ±gfm, A-27 |
| STG-1 | `order-matrix.sh --check` and `compile-fixtures.sh` in the gates; reading `Stages/Fluent.swift`, `Tests/OrderMatrix/stages.txt` and the FIR kernels | The matrix is current (`Filter` among its 57 stages). The invalid fixtures `DesignSystemFilterAfterASpectrum`, `DesignIIRSystemInAnFIRSystem`, `DesignTapsInAnIIRSystem` and `DesignStageInAnIIRSystem` fail with their sentences. Fluent `filter(_:)` for both systems (`Fluent.swift:272`, `:278`) and the FIR forms of the four response stages, each with a trailing `isActive:`. The FIR settling time is K − 1 on both paths (`ztd_fir.c:148`, `ztd_partitioned.c:501`). Latency as above |
| `Int` traps | traps `firStageLength` and `firValueLength` at `Int.max`, `Int.min`, 0, −1, each in its own process, with controls (1 and 65 535 taps lowered; 1 and 1 048 576 designed) | No process stopped; refused "length: an FIR filter has between 1 and 1048576 taps, not …" |

## Lens checklist (§11.5): N — numerical correctness

| Case | Fed | Came back |
|---|---|---|
| Empty | 0 samples through `Filter(IIRSystem)`, `Filter(FIRSystem)` and the 255-tap low-pass (`VAProbes7`, `d7-short.json`) | `[]` from each |
| Length 1 | one sample of 1 | one finite sample: 0.05 (the section's `b0`), 0.25 (the first tap), −3.35·10⁻⁶ (the sinc's first tap) |
| DC | a constant of each amplitude of the grid | FIR: finite up to ±10³⁸, at ±gfm ±∞ beyond the range only. `Filter(IIRSystem)`, which `.automatic` runs single: from ±10³⁸, A-28 |
| Nyquist | an alternating signal | finite at every amplitude (the systems tried have a zero at the Nyquist frequency or a small gain there) |
| Silence, subnormal | ±0, ±10⁻⁴⁵, ±`leastNormal`, ±10⁻³⁸, ±10⁻¹⁹ | finite; ±0 gives zeros |
| Full scale | ±10³⁸, ±gfm; a coefficient or gain at the grid's values | A-28; otherwise ±∞ beyond the range only |
| NaN, ±∞ | one sample, a constant, an alternating signal | replaced by 0 where the signal enters (`Core/Engine/OfflineRunner.swift:92`, `Core/Sources/SourceAdapter.swift:197`, NUM-1); every output finite |
| Lengths | 1, 2, odd and even lengths, the crossover length 256 and 255, 1 001 (above the analysis' cap), 65 535 | designed and lowered; a 1-tap low-pass is the factor 1, as SciPy's `firwin` gives it, and the plan compiler leaves no kernel for it |

**Precision.** IIR systems: `Float` samples through the biquad cascade, single or double as `.automatic` measures it
(REAL-3); FIR: single-precision taps, the direct path accumulating in single precision, the partitioned path scaled by
powers of two since fix-m5b. Right for an audio stage, with the exception A-28 shows. No tolerance was loosened.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-28 (this batch, WP-432a) | NUM-1 (`ZTronDSP-SPEC.md:1005`): "No NaN, no infinity" (wave 4's precedent A-5) | `Sources/CZTronDSP/ztd_biquad.c:82` (single precision) and `ztd_biquad_double.c:42`–`44` (double precision), reached through `Filter(IIRSystem)` | What this package adds, all from finite input (`true_outputs.out`): `Filter(IIRSystem { Zero(at: −1); Pole(radius: 0.9, frequency: .hertz(1_000)); Section(b: [0.05]) })`, which `.automatic` runs single, on a constant 10³⁸: 247 of 256 outputs non-finite, 245 of them NaN; 4 have a true value within single precision (output [9] is +∞ where the true value is 2.509·10³⁸), and the rest NaN where the true value lies beyond the range, which CR-040's bullet does not allow either. On a constant gfm: 252 (248 NaN). In double precision: `Filter(IIRSystem { Section(b: [±gfm, 0.5], a: [1, −0.5]) })` on a sine, 255 of 256 non-finite, 248 NaN (0 · ∞ in the recursion). With `b0` = ±10³⁰⁰ the same filter returns ±∞ and no NaN | **Blocking** (one finding, graded in each package whose stages reach it) |
| A-29 | VIS-2 (`ZTronDSP-SPEC.md:961`) | `Sources/ZTronDSPDesign/Stages/Filter.swift:55`, `:65` (the two initialisers) | Each says "Runs an IIR [FIR] system. Usable on any thread." and nothing on allocation; the type's statement covers lowering only ("The system is resolved when the stage is lowered, which allocates"), not making the stage, which converts its `isActive:` | **Blocking** (graded as every VIS-2 omission of this batch) |
| A-27 (this batch, WP-431c) | as A-27 | `Systems/SectionPairing.swift:73`–`88`, reached through `Filter` when the plan is compiled | What this package adds: the stage is where the refusal appears. `Filter(IIRSystem { DifferenceEquation(b: [0.05, 0.1, ±gfm], a: [1, −1.2, 0.61]) })` is refused "system: a coefficient of section 0 lies beyond the range of a double", while the equation itself is such a section | A-27's grade; not counted again here |

What would resolve A-28: as under WP-432a, or CR-VA-M4b-3 (filed there) decided and met. What would resolve A-29: a
clause on allocation in each comment, or a statement on the type that covers its members.

Backlog: A-NB29 (filed under WP-432a): the FIR forms' `transition:` refused with the name `frequency`.

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-2 (wave 2, blocking): an even-length linear-phase FIR reported ⌊(K − 1)/2⌋ | Yes | Fixed: the environment states (K − 1)/2 exactly; the kernels count whole frames, which CR-038 item 2 (Proposed) states and the documentation now says (`Filter.swift:20`–`26`, `ResponseStages.swift:37`–`40`, `FIRSystem.swift:71`–`75`) | The latency row above; mutation U2 fails the two named tests |
| A-B4 (wave 2, backlog): a 256-tap FIR runs partitioned where REAL-4 read "directly up to" 256 | Yes | Settled: CR-038 item 5 proposes "directly below the calibrated crossover length … and as a partitioned convolution from it on", which the code does; a Proposed change request that describes the code accurately | `anFIRRunsDirectlyBelowTheCrossoverAndPartitionedFromIt` passes; the probe's 255 and 256 taps |
| Gap of the audit: silence, DC, full scale and non-finite input not addressed | Yes | Closed: the edge table and A-28 | Above |
| I-1, I-2 (7.1, 7.2): a cascade beyond single precision runs in double; a numerator below single's normal range runs in double | No | Nothing broken in this lens's domain apart from A-28's double-precision NaN, which these changes route to | Their tests pass |
| GA-1 (`ExtremeSignalTests`), GB-4 (7.8) | No | Nothing broken in this lens's domain; GA-1's full scale is ±1 and does not reach A-28 | They pass |
| Other cycles' changes in this package's files | No | `Filter.swift`: m9-docs, fix-m4b (the latency text); `Systems/Realization.swift`: integration, fix-m4a, fix-m4b (the half frame, 7.1, 7.2); `Systems/FIRSystem.swift`: fix-m4b; `ResponseStages.swift`: m9-docs, fix-m4a, fix-m4b; `CZTronDSP/ztd_partitioned.c`: fix-m5b (windows and taps scaled by powers of two), which the FIR stages run from 256 taps. Nothing broken in this lens's domain: the partitioned path still agrees with the direct one within −123.8 dB and its impulse responses equal the taps within 3.0·10⁻⁸ | The probes above |

## Change requests filed (FIX-4)

None of this package's own; CR-VA-M4b-3 (filed under WP-432a) covers A-28 here.
