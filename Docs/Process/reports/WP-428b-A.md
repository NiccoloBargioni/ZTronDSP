# Verifier report — WP-428b, lens N

| Field | Value |
|---|---|
| Package | WP-428b — Stability, minimum and linear phase; the numerical figures of §6.3.8 |
| Lens | N (the first lens of "N, A") |
| Verifier | A, re-verification of M4b (agent, Opus 5.5); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (A-22, A-37) |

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

The acceptance (§12): "Figures for the stress fixtures (WP-016) equal recorded values; analog criteria use the half
plane".

| Check | How it was run | Result |
|---|---|---|
| Figures for the stress fixtures equal the recorded values | The suite "System analysis: verdicts and numerical figures (WP-428b)" in the runs above. Probe `VerifierAProbes/p428b()` analyses the seven Butterworth stress fixtures (`StressFixture.filtersNearZero` and `filtersNearNyquist`); `python3 -I -B VerifierA/wp428b_figures.py` recomputes each figure: the margin from SciPy's `butter`; the round-off level as the sum over the sections of the power gain from each section's node to the output, times the rounding unit squared | The margin equals SciPy's to the 11 digits printed on all 7. The round-off level equals my node-injection sum on all 7 (−82.647, −54.058, −34.746, −63.613, −124.122, −127.894 and −112.569 dB in single precision; 174.6 dB lower in double). Single against double and the recommended precision equal the recorded values on all 7 (for example −60.15 dB, double, for the 90 Hz high-pass of order 8) |
| Single against double, against a model of its kernel (the audit's gap) | `theSingleAgainstDoubleFigureIsThatOfAnIndependentModelOfItsKernel` (`SystemAnalysisTests.swift:300`, GA-2) in the runs above; WP-433's probe, which measures the chosen single path against the double path directly | The test passes: the C loop's figure equals the test's model of it; the figure of `vDSP_biquad` lies 16.56 dB from that model and is recorded with no bound, as the fix record (7.7) says. My own model of the single-precision kernel was not built (not verified); WP-433 measures the paths themselves |
| The recommendation is what `.automatic` chooses (the documentation, `SystemAnalysis.swift:114`–`115`; kind 4) | `VAProbes8/theRecommendationForANumeratorBelowTheNormalRangeOfSinglePrecision()`: the report of one section `[b0, 0, 0, −0.5, 0]`, b0 = 10⁻³⁰ … 10⁻¹⁵⁰, against the precision the stock `Filter` of that section is lowered in | Equal for 10⁻³⁰ (`.single`), 10⁻⁴⁰ and 10⁻⁴⁴ (`.double`); different for 10⁻³⁸, 10⁻⁴⁶, 10⁻⁵⁰, 10⁻⁶⁰, 10⁻⁸⁰ and 10⁻¹⁵⁰ (report `.single`, stage `.double`): A-37 |
| Analog criteria use the half plane | The same probe: an analog Chebyshev I low-pass, Butterworth high-pass, Chebyshev II low-pass, elliptic band-stop, a system with a right-half-plane zero, poles on the imaginary axis | The margin −max Re p equals mine on all six; stable and minimum phase as the half plane gives them; the poles on the axis give margin 0 and "not stable"; the right-half-plane zero "not minimum phase" |
| The margin near the circle (kind 7) | `VAProbes3/theMarginAsAPoleApproachesTheCircle()` (`d3-margin.json`): a pole pair at radius 1 − 10⁻ᵏ, k = 1 … 16, at 1 − 2⁻⁵², 1 − 2⁻⁵³ and at 1 | The margin is 1 − r as the double r gives it, to the last digit (1.11·10⁻¹⁵ at k = 15, 1.11·10⁻¹⁶ at 1 − 2⁻⁵³), and stable; at r = 1 the margin is 0 and the system not stable. No input loses the figure before the radius itself rounds to 1 |
| NUM-1 grid (kind 1) | `VAGridProbes/g428b()`: the gain, a tap, a coefficient, a pole or zero radius, the sample rate, a frequency of the responses and the floor of the decibel scale at the grid's 19 values; an empty `IIRSystem` and `Taps([])` | 363 calls: 204 results, 159 refused. Two results hold a non-finite value: the zero of `Taps([±5·10⁻³²⁴, 0.5, 0.25])` (wave 4's A-6, below). Accepted: a NaN or ±∞ floor of `.decibels(floor:)` (A-NB27). False reasons: A-NB26 |
| `Int` traps | — | this package takes no `Int` argument (the response counts are WP-430's: refused by name at `Int.max`, `Int.min`, −1; 0 gives `[]`) |

## Lens checklist (§11.5): N — numerical correctness

| Case | Fed | Came back |
|---|---|---|
| Empty | `IIRSystem { }`; `FIRSystem { Taps([]) }` | margin 1, gain 1, 0 dB at every frequency, no deviation and no round-off figure (`nil`: "a system that has no real sections"); the empty taps refused by name (`taps`) |
| A zero response | `Taps([±0])` | magnitude at the floor, −160 dB; round-off −144.49 dB (one rounding unit: a system that runs as taps has gain 1) |
| A figure beyond range | the fix record's case (I-1) | `.greatestFiniteMagnitude`, as CR-038 item 8 says |
| Poles on the boundary | analog poles on the axis; digital radius 1 − 2⁻⁵³ and 1 | margin 0 and not stable; margin 1.11·10⁻¹⁶ and stable; margin 0 and not stable |
| Subnormal and tiny values | a leading tap of 10⁻³¹⁰ or 5·10⁻³²⁴; one section `[b0, 0, 0, −0.5, 0]` with b0 = 10⁻³⁰ … 10⁻¹⁵⁰ (`VAProbes8`) | the zero beyond the range comes back as −∞ (A-6, below); every figure of this package stays finite. For a numerator below single precision's normal range the report recommends `.single` where `.automatic` runs `.double` (A-37, below) |
| NaN, ±∞ | every argument | refused by name; the floor of `.decibels(floor:)` accepted (A-NB27) |

**Precision.** `Double`; the measured figures from the realised kernels. No tolerance was loosened.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-22 | VIS-2 (`ZTronDSP-SPEC.md:961`): "Every public symbol is documented with its threading contract: which context may call it, and whether it may allocate" | `Sources/ZTronDSPDesign/Systems/SystemAnalysis.swift:256` (`roundOffNoiseGain(precision:)`) | Its documentation ends "Usable on any thread" and says nothing on allocation. The type's statement covers computing the report ("computed in the background, which allocates") and its responses ("allocate what they return"); this member is neither. `docs.sh --audit` passes because it looks for the context only (`VerifierA/py/vis2_judge.py`) | **Blocking** (graded as every VIS-2 omission of this batch) |
| A-37 (also WP-433, where it is described in full) | A contract that a change of this cycle no longer keeps (wave 4's kind 4) | `Sources/ZTronDSPDesign/Systems/SystemAnalysis.swift:111`–`115` (`recommendedPrecision`: "It is what `BiquadPrecision.automatic` chooses for the same cascade on `vDSP_biquad`") and `:424`–`426` (the recommendation from the measured deviation alone), against fix-m4b's I-2 in `Systems/Realization.swift:258`, `:263`–`266` | `SystemAnalysis.analyse` of one section `[b0, 0, 0, −0.5, 0]` at 48 kHz gives `singleVersusDoubleDeviation` −160 dB and `recommendedPrecision` `.single` for b0 = 10⁻⁴⁶, 10⁻⁵⁰, 10⁻⁶⁰, 10⁻⁸⁰, 10⁻¹⁵⁰ (−132.07 dB and `.single` for 10⁻³⁸), while the stock `Filter` of the same section with `.automatic` is lowered in `.double` (`VAProbes8`, `.build/va-out/d8-precision.json`). Run in the recommended precision, the section returns 0 on a constant 10³⁸ where the stock stage returns 2.0·10⁻⁸ … 2.0·10⁻⁴² (WP-433's row). At 10⁻⁴⁰ and 10⁻⁴⁴ the report and the stage agree (`.double`) | **Blocking** (A-37's grade; one finding, counted once) |
| A-6 (wave 4, WP-402, 403, 428a) | as A-6 | `Math/QuadraticRoots.swift:36`, reached here through `FIRSystem.swift:246` (the taps' roots) | What this package adds: nothing of its own. `Taps([v, 0.5, 0.25])` with v = 10⁻³¹⁰ or 5·10⁻³²⁴ has the zeros [−∞, −0.5] in its analysis (the true zero, −0.5/v, lies beyond the range of a double; at 10⁻³⁰⁰ it is −5·10²⁹⁹). The figures of this package stay right: margin 1, the magnitude at three frequencies equal to that at v = 10⁻¹⁰⁰ (`VAProbes3/theAnalysisOfATinyLeadingTap()`, `d3-tinytap.json`) | A-6's grade; not counted again here |

What would resolve A-22: one sentence on allocation in the member's documentation ("it does not allocate"). What would
resolve A-37: the report recommending what `.automatic` runs (I-2's rule applied to the figure), or its documentation
saying that it does not; CR-VA-M4b-4, filed under WP-433, asks the owner which.

Backlog:

| # | Location | What, and why not blocking |
|---|---|---|
| A-NB26 | `Systems/SystemAnalysis.swift`, the responses' frequency check | `magnitudeResponse`, `phaseResponse` and `groupDelay` at `.hertz(Double.greatestFiniteMagnitude)`, and the responses of a section analysed at a sample rate of `leastNormalMagnitude` or 5·10⁻³²⁴ (at 1 kHz), are refused "frequencies: every frequency must be finite"; the frequency is finite, its angular value overflows. Refusing is right; a typed error with a false reason is backlog (wave 4's grading) |
| A-NB27 | `Systems/LTISystem.swift:45`–`47` (`MagnitudeScale.decibels(floor:)`) | A floor of NaN or ±∞ is accepted and the response comes back finite, clamped at −160 dB (the rule of Core's `Amplification`, `Units/Amplification.swift:49`–`51`, which this member does not state). A finite value for invalid input is backlog (wave 4's A-NB10 … 12) |
| A-NB28 | `Docs/Numerics/biquad-precision.md:53` | Still says the round-off figure "reports `.infinity`"; since fix-m4b it reports `Double.greatestFiniteMagnitude` (CR-038 item 8). The fix record names the note as stale and outside its brief. A note, not code |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| Gap of the audit: NUM-1 (the floors of the dB figures, an empty system); single against double checked only against records | Yes (my report) | Closed: the edge table and the grid above; the model of the kernel is GA-2's test; my own model was not built | Above |
| I-1 (implementer, 7.1): `roundOffNoiseGain` was `.infinity` beyond range | No | Fixed: `.greatestFiniteMagnitude` (`SystemAnalysis.swift:258`), CR-038 item 8 | `aCascadeBeyondSinglePrecisionIsMeasuredAsSuchAndRunsInDouble` (`PrecisionTests.swift:245`) passes; the stale note is A-NB28 |
| GA-2 (7.7) | No | Fixed in the test suite, as described above | The test passes in Debug ×3 and Release |
| GA-1: `everyFigureInDecibelsIsFiniteAndAtLeastItsFloor` | No | Nothing broken in this lens's domain | It passes |
| Other cycles' changes in this package's files | No | `SystemAnalysis.swift` was changed by fix-m4a (root conditions at `greatestFiniteMagnitude`, the response count capped at 2²⁴, a throwing zero-pole-gain form), fix-m4b and m9-docs; nothing broken by them. Fix-m4b's I-2 in `Realization.swift` (the stock stages' own rule for a numerator below single precision's normal range) makes this package's sentence "It is what `BiquadPrecision.automatic` chooses" false: A-37 | The figures, the grid and the traps above; `VAProbes8` |

## Change requests filed (FIX-4)

None of this package's own. CR-VA-M4b-4 (the measured precision of a cascade whose numerator single precision does not
hold), written in full in `WP-433-A.md`, names this package and covers A-37's sentence here.
