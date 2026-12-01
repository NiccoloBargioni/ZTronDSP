# Verifier report — WP-418a, lens N

| Field | Value |
|---|---|
| Package | WP-418a — `IIRDesign`, analog: family × response × order → ZPK and coefficient forms |
| Lens | N (the row's lenses are "N, A"; tag `ALG`) |
| Verifier | A — Claude (agent); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; in the ledger the 74 fixed packages are set back to Verifying) |
| Fix cycle | 1 |
| Verdict | `pass` |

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
- Recompute of the committed golden vectors from their parameters with SciPy's own routines, not the project's
  generators (`recompute_golden.py`): 6 460 comparisons, none above its bound.

| Check | How it was run | Result |
|---|---|---|
| Golden over the matrix (SPEC:1844: family × response × orders 1, 2, 5, 8; 512 frequencies; complex response within 10⁻⁹) | `IIRDesignTests` (13 tests; for this package `analogDesignsMatchTheOracleInZeroPoleForm`, `analogDesignsMatchTheOracleInCoefficientForm`, `anAnalogDesignHasNoSections`, `aDesignIsAValue`, `aFamilyWrittenOutsideThePackageIsDesignedTheSameWay`, `invalidDesignsAreTypedErrors`); `GainRangeTests` (10); `ExtremeInputTests.anAnalogDesignRefusesOrDesigns` | Passed in Debug, Release and Release ×3. Measured: gain 5.4·10⁻¹⁵, zeros 7.2·10⁻¹⁵, poles 1.39·10⁻¹¹ (relative; bound 10⁻⁹); the coefficient form 1.39·10⁻¹¹ of each coefficient's scale |
| The golden vectors, independently | `recompute_golden.py`: SciPy `iirfilter(N, Wn, rp, rs, btype, analog=True, ftype, output='zpk')` and `output='ba'` for the 80 analog cases of `iir_design` (five families × four responses × orders 1, 2, 5, 8); the committed `freqs` curves on the 512-point grid against `freqs_zpk` of the recomputed zeros, poles and gain, a route independent of the coefficient form | Zeros, poles, gain, b and a identical to the committed values; the committed response against the factored route 3.3·10⁻¹¹ relative to the curve's largest value (my bound 10⁻¹⁰; the specification's 10⁻⁹); the grid identical to `logspace(log10(2π·10), log10(2π·10⁵), 512)` |
| Stability note (`iir-design-analog.md:31`): "`stressAWideBandKeepsItsAccuracy`: fails when the smaller image is formed by subtraction" | Mutation M10 (`run-mutation.sh M10`, `Transformations/FrequencyTransformation.swift`) | `stressAWideBandKeepsItsAccuracy` fails, 8 issues; restored byte-identical; pristine |

## Lens checklist (§11.5): N — numerical correctness

**Edge cases** (record: `VerifierA/out/edge/wp418aAnalogDesign.txt`, 228 calls, 207 typed errors, none non-finite).
Each of the five families (Butterworth; Chebyshev I, 1 dB; Chebyshev II, 40 dB; elliptic, 1/40 dB; Bessel, phase) at
order 3, low-pass and high-pass at 1 rad/s, band-pass (1, 2), band-stop (1, 2), with one edge replaced by the value fed.

| Case | Fed | Came back |
|---|---|---|
| `Int` (order) | `Int.max`, `Int.min`, 0, −1, 513, each family | typed "a filter order must lie in 1 … 512, not …" (Bessel: "computed up to order 25" from 26 on) |
| | 1, 2, 512 | finite (order 1 Butterworth: the pole −1, gain 1; order 512: 1 025 finite values for Butterworth and Chebyshev I, 2 049 for Chebyshev II); the elliptic order 512 typed "puts the stop band closer to the pass band than double precision resolves" |
| NaN, ±∞ | each edge of the four responses | typed "an analog edge must be a positive, finite angular frequency, not …" (`cutoff` or `response`) |
| DC (±0), negative (−5e-324, −gfm) | each edge | typed, the same reason |
| Full scale (+gfm) | the low-pass cutoff | typed "order: the gain of the design, about 10^925, lies beyond the range of a double: no filter of order 3 with these edges can be written as zeros, poles and a gain" (Butterworth, Chebyshev I, Bessel); `transformation` "a zero or a pole of the result … lies beyond the range of a double" (Chebyshev II, elliptic) |
| | the high-pass cutoff | Butterworth finite (13 values: zeros at 0, poles at gfm times the prototype's); the others typed `transformation`, as above |
| | the lower band edge; the upper band-stop edge | typed "the lower edge of a band must lie below its upper edge"; typed `transformation` |
| Subnormal (+5e-324) | the low-pass cutoff; the high-pass cutoff | typed "the gain of the design, about 10^-970, lies below the smallest positive double"; finite for every family (Chebyshev II zeros at ±5e-324·j, the nearest subnormal) |
| | the lower band-pass edge | typed "the product of the band's edges, 5e-324 and 2.0 rad/s, leaves the range of a double" |
| The coefficient form | an order-4 design; Butterworth low-pass order 512 at 1 rad/s | [1, 1, 2.613125929752753, 3.4142135623730954, 2.613125929752753, 1]; 514 finite values |
| | Butterworth low-pass order 64 at 10¹⁰ and 10⁻¹⁰ rad/s; order 512 at 1 000 rad/s | typed "about 10^640 … beyond", "about 10^-640 … below", "about 10^1536 … beyond" |
| Sections | `.secondOrderSections` of an analog design | typed `unsupportedConfiguration` (sections are formed for a digital system) |
| Bands | equal edges (1, 1); reversed edges (2, 1) | typed "the lower edge of a band must lie below its upper edge" |
| Empty, length 1, Nyquist, silence | — | not applicable: a design takes a family, a response, an order and edges (length 1 is order 1, above); an analog system has no Nyquist frequency; there is no signal, and a design's gain is never 0 |

**Precision.** `Double`; the analog gain carried as a scaled product from the transformation and rounded once (D2;
record D10.6). Right for the package (§6.1): U3 and the probes show the gain refused with its size where no double holds
it, and returned where one does; M10 shows why the band transformation forms its smaller image as a quotient.

**ALG: currency.** `iir-design-analog.md:1–3`: currency check of 2026-11-15, registered source confirmed (§7.2 row 4:
Parks & Burrus; Orfanidis 2006), no search possible offline; then the search of `currency-2026-11.md`, rows 4 and 4a
to 4c: row 4 searched "Alternatives to the pre-warped bilinear transform near Nyquist", outcome "Current"; 4a, the
closed forms of the Butterworth and Chebyshev prototypes, "Current"; 4b, Landen's transformation for the elliptic
functions (Orchard & Willson 1997; Orfanidis 2006; Ochs & Vollmer 2000), "Current"; 4c, the Bessel roots (Campos &
Calderón 2011; Dunster et al. 2021), "Current for the orders the package's row asks for". The second pass (2026-11-21),
row 4, "New s-to-z mappings (2025–2026); elliptic functions": "Current". The record exists, is dated, names what was
consulted and states an outcome.

**ALG: stability note against the code.** The claim holds: M10 makes the named test fail.

**Tolerances.** None loosened: 10⁻⁹ relative for zeros, poles, gain and coefficients, as in the first wave.

## Findings (VER-4)

None.

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-3 (blocking): a gain below the range of a double came back as 0, a zero filter | Yes | Fixed (D2): refused as `order`, with its size | `aGainThatNoDoubleHoldsIsRefusedWithItsSize`, `aValueNoDoubleHoldsIsRefusedWithWhatItIs` and `aSubnormalGainIsReturned` pass. Undo-fix U3 (`ScaledProduct.swift` returning 0 below the range): the first two fail, 6 issues; restored byte-identical. The probes: "about 10^-970", "about 10^-640" refused |
| A-NB8: the currency search of row 4 did not cover the prototypes behind the analog design | Yes | Fixed (the fix record: "already fixed", the notes' line 3): rows 4a to 4c of the supplement | `iir-design-analog.md:3`; `currency-2026-11.md:38–41` |
| Audit A's gap (D9): non-finite input not shown for WP-418a | Yes | Fixed: shown | `anAnalogDesignRefusesOrDesigns` passes; the probe record above, no non-finite value in 228 calls |
| Gap of the audit: the precision choice not stated (D10.6) | Yes | Fixed: the record states it | `fix-cycle-1-WP-401-430.md:823` |

## Change requests filed (FIX-4)

None.
