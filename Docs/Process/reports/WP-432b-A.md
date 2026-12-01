# Verifier report — WP-432b, lens N

| Field | Value |
|---|---|
| Package | WP-432b — `BandBoost`, `LowShelf`, `HighShelf` stages |
| Lens | N (the first lens of "N, A") |
| Verifier | A, re-verification of M4b (agent, Opus 5.5); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (A-24, A-28) |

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
  allocation audit `aThousandBlocksOfEachEqualiserAllocateNothing` (a band boost, both shelves, the matched peak).
- Gates (`VerifierA/run-gates.sh`, each exit 0): lint-bans, dependency graph, `api-digest.sh --check --build`,
  `docs.sh --audit` (2 704 declarations, none without a comment), compile-fixtures, `order-matrix.sh --check`,
  `golden.sh --check` (207 files), `golden.sh --octave` (11 of 11), `api-digest.sh --spec-map`, `ledger.sh --check`.

The acceptance (§12): "As WP-432a", that is, the running pipeline's measured response is within 0.1 dB of the analysis
(with CR-018 item 2 for a forced `.single`).

| Check | How it was run | Result |
|---|---|---|
| Measured response within 0.1 dB of the analysis | Probe `VerifierAProbes/p432()` at 44.1 kHz: `BandBoost` of order 1 (+9 dB, one octave at 1 kHz), 4 (−12 dB) and 7 (+15 dB, 60 Hz wide at 150 Hz), `LowShelf` (300 Hz, −8 dB), `HighShelf` (6 kHz, +5 dB, `.q(0.9)`), each in `.automatic`, `.single` and `.double`, a 16 384-sample impulse through the compiled plan; `python3 -I -B VerifierA/wp432_stages.py` compares the DFT of the output with the package's analysis and with an independent evaluation of the stages' zeros and poles, at 1 025 frequencies within 60 dB of the peak | `.automatic` and `.double`: worst 0.0001 dB. Forced `.single`: worst 0.061 dB (order 7, which `.automatic` runs in double), so within 0.1 dB everywhere. The analysis agrees with the independent evaluation within 8.3·10⁻¹² relative. `.automatic` chooses double for the three band boosts and the low shelf, single for the high shelf |
| The stages at the top of the range (kind 1, then an exact computation) | `VAGridProbes/g432()` (`.automatic`); `VAProbes7/theEqualiserStagesInSinglePrecisionAtFullScale()`: `BandBoost(1 kHz, +12 dB, 1 octave)` of order 1 and 4, `LowShelf(300 Hz, −8 dB)`, `HighShelf(3 kHz, +6 dB)` in `.automatic` and forced `.single`, with a forced-`.double` low-pass as the control, at gfm, 10³⁸ and 10³⁷ in three signals (noise with the value at sample 20, a constant, an alternating signal); `python3 -I -B VerifierA/py/true_outputs.py` and `true_outputs.py d7` (each output computed exactly from the input and the kernel's own coefficients, in 60-digit decimal arithmetic) | **Fails: A-28** |
| NUM-1 grid (kind 1) | `VAGridProbes/g432()`: the samples at the grid's 21 values in the three signals; centre, midpoint, gain (dB and linear), bandwidth (hertz, octaves, Q) and slope (slope, Q) at the grid's 21 values, lowered by the plan compiler | 373 calls on these three stages: 146 results, 227 refused. Non-finite outputs only at ±gfm in `.automatic` (`BandBoost` 1, 133 and 129 of 256; `LowShelf` 127 of 256 on the alternating signal), each ±∞ where the true value lies beyond the range (CR-040 item 1's bullet), none NaN. Refusals by name, or as unstable where the design's poles round onto the unit circle (linear gains of 10¹⁵⁰ and more or 10⁻¹⁵⁰ and less, centres, midpoints and bands of 10⁻¹⁵⁰ Hz and less, a Q of 10¹⁵⁰ and more); fix-m4b's guards name `slope` (`slope(5e-324)`, `q(5e-324)`: "too small: the shelf's α … would be beyond the range of a double") and `gain`. One false reason, inherited: A-NB21 |
| STG-1 | `order-matrix.sh --check` and `compile-fixtures.sh` in the gates; reading `Stages/Fluent.swift` and `Tests/OrderMatrix/stages.txt`; latency from `p432` | The matrix is current (57 stages, 142 cells, `BandBoost`, `LowShelf`, `HighShelf` among them); the invalid fixtures `DesignEqualizerAfterASpectrum` and `DesignEqualizerInAnFIRSystem` fail with their sentences. Fluent `bandBoost` (two forms, `Fluent.swift:229`, `:237`), `lowShelf` (`:254`), `highShelf` (`:262`), each with a trailing `isActive:` and a statement on threads and allocation. Latency 0 for every stage of the probe |
| `Int` traps | traps `boostStageOrder`, `boostValueOrder` and `boostRollOffOrder` at `Int.max`, `Int.min`, 0, −1, each in its own process, with controls (orders 1 and 64 designed) | No process stopped; refused "order: a band-boost order must lie in 1 … 64, not …", and for the roll-off "rollOff: a roll-off must be positive and finite, not order …" or "order … asks for an order above 4 096" |

## Lens checklist (§11.5): N — numerical correctness

| Case | Fed | Came back |
|---|---|---|
| Empty | 0 samples through `BandBoost`, `LowShelf`, `HighShelf` (`VAProbes7`, `d7-short.json`) | `[]` from each |
| Length 1 | one sample of 1 | one finite sample: 1.0676, 0.98719, 1.8151 |
| DC | a constant of each amplitude of the grid | `.automatic`: finite up to ±10³⁸; at ±gfm, ±∞ only beyond the range. Forced single from 10³⁸, and the high shelf at gfm: A-28 |
| Nyquist | an alternating signal | `.automatic` band boost and low shelf: finite up to ±10³⁸, at ±gfm ±∞ beyond the range only. The high shelf (single in `.automatic`) at 10³⁸: A-28 |
| Silence, subnormal | ±0, ±10⁻⁴⁵, ±`leastNormal`, ±10⁻³⁸, ±10⁻¹⁹ | finite; ±0 gives zeros |
| Full scale | ±10³⁸, ±gfm | A-28 |
| NaN, ±∞ | one sample, a constant, an alternating signal | replaced by 0 where the signal enters (`Core/Engine/OfflineRunner.swift:92`, `Core/Sources/SourceAdapter.swift:197`, NUM-1); every output finite |
| Frequencies and gains at the ends | the grid's values | refused by name, or as unstable where the poles round onto the unit circle; A-NB21 (inherited) |

**Precision.** `Float` samples through the biquad cascade, single or double as `.automatic` measures it (REAL-3, WP-433);
designs in `Double`. Right for an audio stage, with the exception A-28 shows at the top of the single-precision range.
No tolerance was loosened.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-28 (this batch, WP-432a) | NUM-1 (`ZTronDSP-SPEC.md:1005`): "No NaN, no infinity" (wave 4's precedent A-5) | `Sources/CZTronDSP/ztd_biquad.c:82` (`vDSP_biquad`, the single-precision path), reached through these three stages | What this package adds, all from finite input and all with the true value within single precision (`true_outputs_d7.out`): `HighShelf(3 kHz, +6 dB)`, which `.automatic` runs single, on an alternating signal of 10³⁸ (0.29 of full scale): 256 of 256 outputs non-finite (255 NaN), the largest true value 2.14·10³⁸; on noise with one sample of 10³⁸: 234 of 256 NaN. Forced `.single` (the public `\.biquadPrecision`): `LowShelf(300 Hz, −8 dB)` on a constant 10³⁸, 253 of 256 (248 NaN); on a constant gfm, 256 of 256 NaN, every true value within the range; `BandBoost(1 kHz, +12 dB, 1 octave)`, order 1 and 4, on noise with one sample of 10³⁸, 234 of 256 NaN. At 10³⁷ every output of these runs is finite; the forced-double control is finite at 10³⁸ | **Blocking** (one finding, graded in each package whose stages reach it) |
| A-24 (this batch, WP-431b) | VIS-2 (`ZTronDSP-SPEC.md:961`) | `Stages/EqualizerStages.swift:129`, `:140`, `:190`, `:234`, `:271`, `:314`, `:351` | The three types' initialisers and `dependsOnSampleRate`, as under WP-431b: the same declarations are the stages of this package | **Blocking** (one omission, graded in both packages that declare the types) |

What would resolve A-28 here: as under WP-432a, a kernel that keeps its intermediates within the range where the output
is, and no NaN from finite input, or CR-VA-M4b-3 (filed under WP-432a) decided and met.

Backlog:

| # | Location | What, and why not blocking |
|---|---|---|
| A-NB21 (wave 4, WP-420 and WP-421) | `Equalizers/EqualizerDesign.swift`, `bandEdgeTangent` | What this package adds: the stage reaches it. `BandBoost(center: .hertz(5·10⁻³²⁴), …)` is refused naming `bandwidth`: "the band's upper half-gain frequency would be 0.0 Hz, at or beyond 0.49 of the sample rate (23520.0 Hz)", which 0 Hz is not. Refusing is right; a typed error with a false reason is backlog. Not counted again here |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-B2 (wave 2, backlog, reported under WP-432a; the audit names this package with it) | Yes | Settled: CR-018 item 2, amended 2026-11-29, records the forced-single deviation. For these stages the deviation is 0.061 dB at worst, within 0.1 dB | `wp432_stages.out` |
| Gap of the audit: silence, DC, full scale and non-finite input not addressed | Yes | Closed: the edge table and A-28 | Above |
| GA-1, GB-4 (7.8): `theResponseAndEqualiserStagesRefuseOrLower`; `ExtremeSignalTests` | No | Nothing broken in this lens's domain. `ExtremeSignalTests`' full scale is ±1 (`ExtremeSignalTests.swift:193`–`194`), so it does not reach A-28 | Both pass |
| I-1, I-2 (7.1, 7.2): the choice of precision | No | Nothing broken in this lens's domain | Their tests pass; `p432`'s `.automatic` rows above |
| Other cycles' changes in this package's files | No | `EqualizerStages.swift`: m9-docs, fix-m4a (D8, the rounding rule applied when the stage is made), fix-m4b (`MatchedPeak`'s `.q` documented, CR-038 item 4); `Equalizers/EqualizerDesign.swift`: fix-m4a (typed `try`), fix-m4b (the shelf's guards on `slope` and `gain`, seen working in the grid); `Fluent.swift`: m9-docs, fix-m4a; `Realization.swift`: integration, fix-m4a, fix-m4b; the biquad kernels: unchanged since the integration. Nothing broken in this lens's domain apart from A-28, which none of them touched | The probes above |

## Change requests filed (FIX-4)

None of this package's own; CR-VA-M4b-3 (filed under WP-432a) covers A-28 here.
