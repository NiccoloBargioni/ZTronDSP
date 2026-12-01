# Verifier report — WP-428a, lens N

| Field | Value |
|---|---|
| Package | WP-428a — `LTISystem` analysis: zeros, poles, gain, for digital and analog systems |
| Lens | N (the row's lenses are "N, A") |
| Verifier | A — Claude (agent); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; in the ledger the 74 fixed packages are set back to Verifying) |
| Fix cycle | 1 |
| Verdict | `blocking` (A-6) |

## What was received (VER-2)

- [x] The brief (`briefs/50-verifier-a-m4ar.md`)
- [x] The specification sections it cites
- [x] The revision under review, as a checkout that can be run and modified
- [x] The test and lint output, produced here by running them (coverage is lens T's and was not measured)
- [x] Nothing of Verifier B; of the implementer, only the record of the fix cycle, which the brief asks to be read

## Acceptance checks run by the verifier (VER-3)

All runs were made by me on this revision, on the simulator `ztdsp-27-vm4ara` only. Logs: `.build/logs/`;
scripts and records: `VerifierA/` (its README says how to run each).

- Whole target, `ZTD_DEVICE=ztdsp-27-vm4ara Scripts/xc.sh test ZTronDSPDesignTests`: Debug, 437 tests in 47 suites
  passed (82.6 s); Release (`ZTD_CONFIG=Release`), 437 passed; Release with `ZTD_XCARGS="-test-iterations 3"`, 437
  passed with no issue in any repetition.
- `Scripts/golden.sh --check`: "207 files of 29 generators match the manifest". `Scripts/api-digest.sh --check`: the
  ten digests equal the built modules. `Scripts/lint-bans.sh`: clean.
- Edge probes (`run-edge.sh`, tabulated by `check_edge.py`): 36 tests, each in a process of its own, 3 596 calls;
  every process ended normally.
- Reproductions of the blocking findings (`run-repro.sh 4`, checked by `check_repro.py`): the tests of the findings fail
  as stated below, the control `c1TheZeroPoleFormsAreRight` passes, and the sources were pristine afterwards.

The acceptance (SPEC:2048): "Fixtures including a pole on the unit circle and an analog system". The criteria (SPEC:1133–1135):
zeros, poles and gain read from the zero-pole form in closed form per section, or found from coefficients by the root
finder; digital stability max ‖p‖ < 1, margin 1 − max ‖p‖; analog max Re p < 0, margin −max Re p; minimum phase with the
zeros inside or on the unit circle (analog: in the closed left half plane).

| Check | How it was run | Result |
|---|---|---|
| The fixtures | `LTISystemTests` suite "LTISystem: zeros, poles, gain, stability (WP-428a)", 7 tests: `aDesignReportsTheSameRootsFromEveryForm`, `coefficientsGiveTheirRootsThroughTheRootFinder`, `aPoleOnTheUnitCircleIsNotStable`, `anAnalogSystemIsJudgedByTheHalfPlane`, `minimumPhaseLooksAtTheZeros`, `aSystemWithoutPolesIsStable`, `aConformerOnlyNeedsItsRoots`; and in `SystemAnalysisTests`, `theAnalogCriteriaUseTheHalfPlane` and `aPoleOnTheUnitCircleIsNotStableInEveryForm` | Passed in Debug, Release and Release ×3. Measured: poles found from coefficients (orders 1, 2) 9.6·10⁻¹⁴ relative (bound 10⁻⁹); poles read from sections 4.7·10⁻¹⁶ and zeros 1.5·10⁻¹⁵ (bound 10⁻¹²) |
| The same system in every form, independently | Edge probe `wp428aRootsAndGain` (34 calls, none typed, none non-finite): a digital fixture (zeros −1 and e^{±jπ/3}, poles 0.5 and ±0.9j, gain 3) and an analog one (zeros −1 and ±2j, poles −2 and −0.1 ± 0.99498743710662j, gain 3), each built as zeros and poles, as coefficients and as sections | The same roots and gain from each form: the digital poles found from coefficients have real parts of −4.9·10⁻³² where 0 is exact; the analog ones −0.09999999999999999 and 0.9949874371066199 (one ulp); gain 3.0 everywhere; margins 0.09999999999999998 (digital) and 0.1 or 0.09999999999999999 (analog); all stable and minimum phase |
| A pole on the unit circle; an analog system on its axis | The same probe | Poles at z = 1 and z = −1: not stable, margin 0. A pair at e^{±jπ/3} given as a section: not stable, margin 0. An analog pole at the origin: not stable, margin −0. Analog poles ±j: not stable, margin 0 |
| Coefficients → roots beyond the range (NUM-1) | `VerifierARepro/a6TransferFunctionRootsAndAnalysisAreRefusedOrFinite` (`run-repro.sh 4`) | **Fails**: A-6 |

## Lens checklist (§11.5): N — numerical correctness

**Edge cases** (records: `VerifierA/out/edge/wp428aRootsAndGain.txt`, 34 calls, none non-finite;
`wp428aAnalysisReport.txt`, 23 calls, 11 typed errors, 2 non-finite):

| Case | Fed | Came back |
|---|---|---|
| Empty | an analog system without roots, gain 2; an empty digital cascade | stable, margin gfm (−max Re p over no pole, the stated finite value); stable, margin 1, gain 1 |
| Length 1 / no poles | the FIR [1, 2, 1] as coefficients | zeros −1, −1; stable, margin 1 |
| DC, Nyquist | poles at z = 1 and z = −1 | not stable, margin 0 (above) |
| Silence | gain 0 with zero −1 and pole 0.5 | the roots kept; stable, margin 0.5 |
| The sample rate of the report | `analysis(sampleRate:)` at NaN, ±∞, −gfm, −5e-324, ±0 | typed "sampleRate: a sample rate must be positive and finite, not …" |
| | +gfm, +5e-324 | finite; the same roots |
| Full scale; a gain beyond the range | a digital or analog denominator [5e-324, 1] | typed "numerator: the gain of the system, the ratio of the leading coefficients, about 10^323, lies beyond the range of a double" |
| Subnormal leading coefficient | the digital numerator [5e-324, 1, 1] over [1, 0, 0.25]; the analog numerator [10⁻³⁰⁰, 10¹⁰] | zeros **[−∞, −1, …]** and **[−∞]** in the report (A-6); their `rootConditions` [gfm, 2, 1, 1] and [gfm, 2], finite (D1) |
| Root conditions of the fixtures | `rootConditions` of the coefficient fixtures | digital [0.667, 0.667, 0.667, 1.360, 1.360, 2.0]; analog [1.342, 1.342, 2.0, 2.348, 1.546, 1.546]; for zeros-and-poles input, `nil` for every root ("not found from coefficients"; the probe writes it as −1) |
| NaN, ±∞ in a value | — | the conversions refuse them (WP-403's records); the identity accessor `zeroPoleGain(sampleRate:)` returns them (backlog A-NB16, WP-403's report) |
| `Int` | — | no `Int` parameter |

**Precision.** `Double`: zeros, poles and gain of every form; the cascade's gain a scaled product (record D10.6, line
828). Right for the package (§6.1).

**ALG.** Not an `ALG` row.

**Tolerances.** None loosened: 10⁻⁹ for roots found from coefficients and 10⁻¹² for roots read from sections, as in the
first wave.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-6 | NUM-1 (`ZTronDSP-SPEC.md:1005`): "No NaN, no infinity." A numbered rule is violated (§11.6) | `Sources/ZTronDSPDesign/Systems/TransferFunction.swift:98–113` (`zeros`, `poles`) and `:158` ff. (`conditionedRoots`, used by `zeroPoleGain()` and by the analysis), through `Math/PolynomialRootFinder.swift:141` and `Math/QuadraticRoots.swift:36` (WP-402) | The analysis of `TransferFunction([5e-324, 1, 1] / [1, 0, 0.25], digital)` reports zeros [−∞, −1]; of the analog `[10⁻³⁰⁰, 10¹⁰] / …`, zeros [−∞]; analog `[1, 1] / [5e-324, 1]`: `.poles` → [−∞]. Records: `wp428aAnalysisReport` (2 non-finite of 23), `wp403TransferFunction` (15). Reproduction: `VerifierA/scripts/run-repro.sh 4` (or 3), test `a6TransferFunctionRootsAndAnalysisAreRefusedOrFinite` fails with 5 issues | **Blocking** |

What would resolve A-6: the coefficient form refuses a root beyond the range of a double with a typed error, as the
cascade does since D4, or states a finite result (see WP-402 and WP-403).

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-NB3: non-finite section coefficients gave NaN roots and a margin, "isStable true" (graded blocking in the fix cycle, NUM-1) | Yes | Fixed (D4): every form refuses non-finite values | `RepresentationTests.everyFormRefusesValuesThatAreNotFinite` and `aZeroBeyondTheRangeIsRefusedAndTheCascadeStillHasAMargin` pass. Undo-fix U5 (the cascade's check removed): `everyFormRefusesValuesThatAreNotFinite` fails, 162 issues; file restored byte-identical; pristine |
| N-1 (implementer; D3, D4): subnormal section coefficients gave NaN roots; a zero beyond the range | No | Fixed for the cascade; the coefficient form is not (A-6) | `aSectionWithSubnormalCoefficientsHasFiniteRoots` passes |
| Observation 3 of the audit (D4): `anAnalogSystemIsJudgedByTheHalfPlane` did not fail under the verifier's mutation | No | Nothing broken in this lens's domain | The test passes; the probe's analog cases are judged by the half plane (above) |
| Gap of the audit: the precision choice not stated (D10.6) | Yes | Fixed: the record states it | `fix-cycle-1-WP-401-430.md:828` |

## Change requests filed (FIX-4)

None.
