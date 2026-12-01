# Verifier report — WP-432a, lens N

| Field | Value |
|---|---|
| Package | WP-432a — IIR filter stages: `LowPass` … `BandStop` as sequence stages, lowered to the cascade |
| Lens | N (the first lens of "N, A") |
| Verifier | A, re-verification of M4b (agent, Opus 5.5); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (A-23, A-28; A-B2 of wave 2 is settled) |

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
  47 suites passed in every repetition; in Release, 437 passed; `CZTronDSPTests`, 15 passed in both.
- Gates (`VerifierA/run-gates.sh`, each exit 0): lint-bans, dependency graph, `api-digest.sh --check --build`,
  `docs.sh --audit` (2 704 declarations, none without a comment), compile-fixtures, `order-matrix.sh --check`,
  `golden.sh --check` (207 files), `golden.sh --octave` (11 of 11), `api-digest.sh --spec-map`, `ledger.sh --check`.

The acceptance (§12): "The running pipeline's measured response is within 0.1 dB of the analysis" (with CR-018 item 2
for a forced `.single`).

| Check | How it was run | Result |
|---|---|---|
| Measured response within 0.1 dB of the analysis | Probe `VerifierAProbes/p432()` at 44.1 kHz: seven IIR stages (Butterworth low-pass 4 at 2 kHz, Chebyshev I high-pass 5 at 300 Hz, Chebyshev II band-pass 3, elliptic band-stop 3, elliptic low-pass 7 at 18 kHz, Butterworth high-pass 8 at 20 Hz, Bessel low-pass 6), each in `.automatic`, `.single` and `.double`, a 16 384-sample impulse through the compiled plan; `python3 -I -B VerifierA/wp432_stages.py` compares the DFT of the output with the package's analysis and with SciPy's own design, at 1 025 frequencies wherever the response is within 60 dB of its peak | `.automatic`: worst 0.0024 dB; `.double`: 0.0019 dB; the analysis equals SciPy's design within 7.9·10⁻¹¹ relative. Forced `.single` where the measurement recommends double: 0.167 dB (Chebyshev I, 300 Hz) and 1.418 dB (Butterworth 8, 20 Hz), the figures CR-018 item 2 now records |
| The stage at the top of the range (kind 1, then an exact computation) | `VAGridProbes/g432()`; `VAProbes2/outputsBehindTheNonFiniteRows()`; `VAProbes7/theEqualiserStagesInSinglePrecisionAtFullScale()` (the double-precision control); `python3 -I -B VerifierA/py/true_outputs.py` and `true_outputs.py d7` (each output computed exactly from the input and the kernel's own coefficients, in 60-digit decimal arithmetic) | **Fails: A-28** |
| NUM-1 grid (kind 1) | `VAGridProbes/g432()` (WP-432a … c): the samples as one sample, a constant and an alternating signal of 256 at the grid's 21 values; every frequency, scheme value and roll-off of the stages at the grid's 19 | 1 371 calls: 765 results, 606 refused. 42 results hold non-finite values: A-28, and ±∞ where every true value lies beyond the range (the double-precision biquad, the FIR; CR-040 item 1's bullet). A refusal with a false name: A-NB29 |
| `Int` traps | traps `iirStageOrder` (the stage's `order:`, through the plan compiler) and `iirValueOrder` at `Int.max`, `Int.min`, 0, −1, each in its own process, with controls | No process stopped; refused "order: a filter order must lie in 1 … 512, not …" |

## Lens checklist (§11.5): N — numerical correctness

| Case | Fed | Came back |
|---|---|---|
| Empty | 0 samples through `LowPass(.butterworth, 1 kHz, order 4)` (`VAProbes7`, `d7-short.json`) | `[]` |
| Length 1 | one sample of 1 | one finite sample (1.555·10⁻⁵) |
| DC | a constant of each amplitude of the grid | finite up to ±10¹⁹; from ±10³⁸, A-28 |
| Nyquist | an alternating signal | Butterworth low-pass finite at every amplitude; elliptic high-pass at ±gfm: 128 of 256 ±∞, every true value beyond the range |
| Silence, subnormal | ±0, ±10⁻⁴⁵, ±`leastNormal`, ±10⁻³⁸ | finite; ±0 gives zeros |
| Full scale | ±10³⁸, ±gfm | A-28 |
| NaN, ±∞ | one sample, a constant, an alternating signal | replaced by 0 where the signal enters (`Core/Engine/OfflineRunner.swift:92`, `Core/Sources/SourceAdapter.swift:197`, NUM-1); every output finite |
| Frequencies at the ends | cutoffs and edges at the grid's values | refused by name above Nyquist, at 0 and below; a band from 10⁻¹⁵⁰ Hz refused as unstable (its poles round to radius 1); the inherited refusals named under A-NB29 |

**Precision.** `Float` samples through the biquad cascade, single or double as `.automatic` measures it (REAL-3, WP-433);
designs in `Double`. Right for an audio stage, with the exception A-28 shows at the top of the single-precision range.
No tolerance was loosened.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-28 | NUM-1 (`ZTronDSP-SPEC.md:1005`): "No NaN, no infinity" (wave 4's precedent A-5) | `Sources/CZTronDSP/ztd_biquad.c:82` (`vDSP_biquad`, the single-precision path `.automatic` chooses); `Sources/CZTronDSP/ztd_biquad_double.c:42`–`44` (the double-precision recursion); reached through every stage that lowers to the cascade (WP-422, 432a, 432b, 432c) | (a) Single precision, NaN and ±∞ where the true output lies within the range: `LowPass(.butterworth, 1 kHz, order 4)` (`.automatic` runs it single) on a constant 10³⁸, 0.29 of full scale: 221 of 256 outputs non-finite (216 NaN), every true value within the range (the step response peaks near 1.1·10³⁸); at a constant gfm 244 (242 NaN), 125 of them within the range. The same low-pass forced `.double` is finite at 10³⁸. (b) Double precision, NaN where an intermediate passes the range of a double: `Filter(IIRSystem { Section(b: [±gfm, 0.5], a: [1, −0.5]) })` on a sine: 248 of 256 outputs NaN (0 · ∞ in the state update); its true values lie beyond single precision, where CR-040's bullet allows ±∞, not NaN. At 10³⁷ every output of every stage tried is finite. CR-040 item 1 leaves M2's kernels "±∞ where their true output exceeds the range" to the owner, and says nothing of NaN or of outputs within the range | **Blocking** |
| A-23 (this batch, WP-431a) | VIS-2 | `Stages/ResponseStages.swift:215`, `:421`, `:641`, `:859` | The four stages' `dependsOnSampleRate`, as under WP-431a: the same declarations are the stages of this package | **Blocking** (one omission, graded in both packages that declare the types) |

What would resolve A-28: a kernel whose intermediates stay within the range where the output does (scaling, or the
double path chosen when the signal's level makes the single path overflow), and no NaN from finite input; or the change
request CR-VA-M4b-3 below, which asks the owner what a stage returns beyond the range, decided and met.

Backlog:

| # | Location | What, and why not blocking |
|---|---|---|
| A-NB29 (also WP-432c, whose FIR forms these are) | `Stages/ResponseStages.swift`, the FIR forms of the response stages: the error of resolving `transition:` (`Core/Units/Frequency.swift:94`) is passed on with its own name | `LowPass(.windowedSinc(), cutoff: .hertz(1_000), transition: .hertz(v), …)` with v negative, NaN or ±∞ is refused naming `frequency` ("frequency: -1e+150 Hz is negative or not finite"), where a positive transition too wide is named `transition` and every other frequency argument of these stages is named as written (`cutoff`, `from`, `center`, `midpoint`). Refusing is right; a typed error with a false name is backlog (wave 4's grading). Two other refusals the grid meets through these stages are inherited and not counted again: `BandPass(.butterworth, from: leastNormal or 5·10⁻³²⁴ Hz, …)`, refused as `response`, "the product of the band's edges … leaves the range of a double" (`IIR/IIRDesign.swift:217`, graded a right refusal in wave 4 under WP-418a and WP-418b, with A-NB17 of WP-414 for the pre-warped value it prints); and a band boost whose band rounds to zero width, refused with the reason of the 0.49·f_s limit (A-NB21 of WP-420 and WP-421, under WP-432b) |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-B2 (wave 2, backlog; the audit asked whether an understating change request is blocking): CR-018 item 2 gave 0.133 dB where a forced single deviates 1.418 dB | Yes | Settled: CR-018 item 2, amended 2026-11-29, records 1.418 dB at my frequencies, 0.093 dB over the package's band and 32.9 dB below the corner; a Proposed change request that describes the code accurately (the batch's grading) | `aForcedSingleHighPassAtTwentyHertzIsMeasuredAgainstItsAnalysis` passes; my figure is 1.4184 dB |
| Gap of the audit: silence, DC, full scale and non-finite input not addressed | Yes | Closed: the edge table and A-28 | Above |
| I-1, I-2 (7.1, 7.2): a cascade beyond single precision measured as such and run in double; a numerator below single's normal range run in double | No | Nothing broken in this lens's domain | `aCascadeBeyondSinglePrecisionIsMeasuredAsSuchAndRunsInDouble` and `aNumeratorBelowTheNormalRangeOfSinglePrecisionRunsInDouble` pass |
| GA-1 (`ExtremeSignalTests`, 4 × 43 cases) | No | Nothing broken in this lens's domain. Its "full scale" is ±1 (`ExtremeSignalTests.swift:193`–`194`), so it does not reach A-28 | It passes |
| Other cycles' changes in this package's files | No | `ResponseStages.swift`: m9-docs, fix-m4a (the rounding rule), fix-m4b (D1); `Realization.swift`: m9-docs, fix-m4a, fix-m4b (7.1, 7.2); the biquad kernels: unchanged since the integration. Nothing broken in this lens's domain apart from A-28, which none of them touched | The probes above |

## Change requests filed (FIX-4)

**CR-VA-M4b-3 — Results at the edge of single precision in the design target's stages and offline functions
(WP-432a, 432b, 432c, 422, 427, 434, 436, 437, 438b; extends CR-040 item 1)**

| Field | Value |
|---|---|
| Status | Proposed |
| Kind | Clarification of NUM-1 (§6.1) for the design target; extends CR-040 item 1 and its bullet on M2's kernels |
| Raised by | Verifier A, re-verification of M4b (A-21, A-28, A-31, A-34, A-39) |
| Raised on | 2026-12-01 |
| Packages paused | none: a NaN, and ±∞ within the range, are defects of the code either way; the change request decides what is returned beyond the range |

*What.* CR-040 item 1 (Proposed) gives the rule for the analysis target and leaves M2's stock time-domain kernels to the
owner, saying they "return ±∞ where their true output exceeds the range". Three cases are not covered:

1. Within the range. The single-precision biquad returns NaN and ±∞ where the true output lies within single precision,
   from an amplitude of 10³⁸ (0.29 of full scale): a Butterworth low-pass of order 4 (221 of 256 outputs, all within
   the range); a high shelf as `.automatic` runs it (an alternating signal: 256 of 256, 255 NaN, the largest true value
   2.14·10³⁸); a low shelf and a band boost forced single (253 and 234 of 256). The rate changers' single-precision
   partial sums return +∞ where the true output lies within the range: `Decimate(by: 4)` from a constant of
   3.119624846·10³⁸ (0.917 of full scale) on, one output of 64 whose true value is 0.999994 of
   `Float.greatestFiniteMagnitude`; `Interpolate(by: 4)` from a constant of 2.763250943·10³⁸ (0.812 of full scale)
   on, three outputs of 1 024 whose true values are 0.76 to 0.92 of it; at a constant `Float.greatestFiniteMagnitude`,
   13 of `Decimate`'s 25 non-finite outputs and 244 of `Interpolate`'s 909 lie within the range (A-34). A `Gain` whose
   amount an update moves across more than the range (−2¹²⁷ to 2¹²⁷, −10³⁸ to 3·10³⁸, `Float.greatestFiniteMagnitude`
   to its negative) returns ±∞ on 479 outputs, from the update to the end of its 10 ms ramp, alone and fused with a
   second gain, because the ramp's step (target − current) / R is formed in single precision (`ztd_gain.c:111`,
   `ztd_engine.c:99`); every true output is at most 3.4·10³⁵ (A-39).
2. NaN beyond the range. The double-precision biquad turns an intermediate beyond the range of a double into NaN
   (0 · ∞): 248 of 256 outputs of `Filter(IIRSystem { Section(b: [±gfm, 0.5], a: [1, −0.5]) })`.
3. The design target's own loops. `DSP.savitzkyGolay`, `DSP.alphaBeta` and the `AlphaBeta` stage's kernel return ±∞
   where the true output lies beyond the range; CR-040's rule names the analysis target only.

Proposed, after CR-040 item 1's paragraph: "The same holds for the design target's offline functions and for every
kernel a stage of the design target lowers to: for finite input, a value that single precision holds is returned
finite, and no output is NaN; a true result beyond the range is returned as ±`Float.greatestFiniteMagnitude`." If the
owner keeps ±∞ beyond the range for M2's kernels (CR-040's bullet), the bullet should read "return ±∞, and never NaN,
where their true output exceeds the range, and a finite value where it does not", and NUM-1 should name the design
target's two loops under the same exception.

*Why.* NUM-1 forbids NaN and infinity. The outputs above come from finite input, most of them from an input a gain
stage can produce, and a NaN does not recover: a recursive stage passes it on.

*Evidence.* `VerifierA/py/true_outputs.py` (batch 2), `true_outputs.py d7` (batch 7) and `true_outputs.py d10b`
(batch 10, the rate changers' first loss found by bisection): each true output computed exactly from the stated input
and the kernel's own coefficients (`.build/va-py/true_outputs.out`, `true_outputs_d7.out`, `true_outputs_d10b.out`);
the gain's ramp in `VAProbes10/aGainRampAcrossMoreThanTheRange` (`.build/va-out/d10-ramp.json`, with the finite
controls −10³⁸ to 10³⁸ and ±(2¹²⁷ − 2¹⁰³)). The control: the same low-pass forced `.double` is finite at 10³⁸ and, at full scale, gives ±∞
only where the true value lies beyond the range (119 of 256, no NaN). At 10³⁷ every output of the stages tried is
finite.

*Sections affected.* §6.1 (NUM-1); CR-040 item 1; §6.2 (the gain's ramp), §6.3.6 (the smoothing filters), §6.3.9
(REAL-3, if the choice of precision must keep the single path's intermediates within the range), §6.12 (the rate
changes).
