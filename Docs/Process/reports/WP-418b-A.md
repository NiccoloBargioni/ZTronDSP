# Verifier report — WP-418b, lens N

| Field | Value |
|---|---|
| Package | WP-418b — `IIRDesign`, digital: pre-warp, bilinear, section pairing → SOS |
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
| Golden over the matrix (SPEC:1844: family × response × orders 1, 2, 5, 8; 512 frequencies; complex response within 10⁻⁹) | `IIRDesignTests` (13 tests; for this package `digitalDesignsMatchTheOracleInZeroPoleForm`, `digitalDesignsMatchTheOracleSectionForSection`, `digitalDesignsMatchTheOracleInCoefficientForm`, `aDigitalEdgeLandsExactlyWhereItWasAskedFor`, `aSampleRateOfOnePutsTheEdgesInCyclesPerSample`, `stressTheFiltersAtTheEdgesOfTheBandKeepTheirPoles`, `theSectionsOfADesignAtTheEdgesOfTheBandAreAsAccurateAsTheirCoefficients`, `invalidDesignsAreTypedErrors`); `GainRangeTests` (10); `ExtremeInputTests.aDigitalDesignRefusesOrDesigns` | Passed in Debug, Release and Release ×3. Measured: zeros 1.0·10⁻¹⁵, gain 5.7·10⁻¹⁵, poles 9.0·10⁻¹⁵ (relative; bound 10⁻⁹); the coefficient form 9.0·10⁻¹⁵ of each coefficient's scale; the sections against `iirfilter(output='sos')` 9.1·10⁻¹⁵ of each section's largest coefficient; the stress fixtures' pole radius in the warped plane 5.2·10⁻¹³ |
| The golden vectors, independently | `recompute_golden.py`: SciPy `iirfilter(…, analog=False, fs, output='zpk' / 'ba' / 'sos')` for the 80 digital cases of `iir_design` (five families × four responses × orders 1, 2, 5, 8, at the case's sample rate); the committed `sosfreqz` curves on the 512-point grid against `freqz_zpk` of the recomputed factored form; for orders 1 and 2 the committed `freqz` of b, a against SciPy's | Zeros, poles, gain, b, a and every section identical to the committed values; the committed response against the factored route 1.9·10⁻¹³ relative (my bound 10⁻¹²; the specification's 10⁻⁹); the coefficient-form curves identical to 10⁻¹⁴; the grid identical to `linspace(0, π, 512, endpoint=False)` |
| Stability note (`iir-design-digital.md:48`): "`stressTheFiltersAtTheEdgesOfTheBandKeepTheirPoles`: fails when any step of the chain is routed through coefficients" | Mutation M9 (`run-mutation.sh M9`, `Transformations/Bilinear.swift`; since D2 the route is inserted in `scaledBilinear`) | `stressTheFiltersAtTheEdgesOfTheBandKeepTheirPoles` fails (29 issues), with `stressTheBilinearTransformOfRootsKeepsWhatTheCoefficientFormLoses` (11); restored byte-identical; pristine |
| The pairing (WP-404's, which this package uses) | Mutation M3 (`sections.reverse()` in `SectionPairing.swift`) | `thePairingMatchesTheReferenceSectionForSection` (72 issues) and `stressTheOrderingKeepsPartialCascadesBelowThePeak` (2) fail; restored byte-identical |

## Lens checklist (§11.5): N — numerical correctness

**Edge cases** (record: `VerifierA/out/edge/wp418bDigitalDesign.txt`, 288 calls, 267 typed errors, none non-finite).
Each of the five families at order 4 and 48 kHz: low-pass and high-pass at 1 kHz, band-pass (1, 2) kHz, band-stop
(0.5, 2) kHz, with one edge, the order or the sample rate replaced by the value fed.

| Case | Fed | Came back |
|---|---|---|
| `Int` (order) | `Int.max`, `Int.min`, 0, −1, 513 | typed "a filter order must lie in 1 … 512, not …" (Bessel: "computed up to order 25") |
| | 1, 2 | finite, each family (order 1 Butterworth: zero −1, pole 0.8769764629927568, gain 0.061511768503621556) |
| | 512, low-pass at 1 kHz | Chebyshev II finite (2 049 values). Butterworth and Chebyshev I typed "order: the gain of the design, about 10^-615 (10^-760), lies below the smallest positive double: no filter of order 512 with these edges can be written as zeros, poles and a gain": true, the gain is a product of 512 factors of about 0.065; elliptic typed (the prototype's limit, WP-409) |
| NaN, ±∞, ±gfm, −5e-324, ±0 | each edge of the four responses | typed "a digital edge must lie strictly between 0 Hz and the Nyquist frequency, 24000.0 Hz, not […]" (`cutoff` or `response`) |
| DC and Nyquist | the low-pass cutoff at 0 Hz; at 24 kHz; at 24 kHz less one ulp; a band-pass up to 24 kHz | typed; typed; finite, each family (zeros at −1); typed |
| The sample rate: NaN, ±∞, −gfm, −5e-324, ±0 | the low-pass design | typed "a sample rate must be positive and finite, not …" |
| The sample rate: +gfm | the low-pass design at 1 kHz | Chebyshev II and elliptic finite (zeros within 2·10⁻³⁰⁴ of z = 1); Butterworth, Chebyshev I and Bessel typed "the gain of the design, about 10^-1219, lies below the smallest positive double" (true: 1 kHz is 5.6·10⁻³⁰⁶ of that sample rate) |
| The sample rate: +5e-324 | the low-pass design at 1 kHz | typed "a digital edge must lie strictly between 0 Hz and the Nyquist frequency, 0.0 Hz, not [1000.0]" (the Nyquist frequency of 5e-324 Hz rounds to 0) |
| Subnormal edges (+5e-324 Hz) | the low-pass and high-pass cutoff; the lower band-pass edge | typed "cutoff: an angular frequency must be positive and finite, not 0.0"; typed "the product of the band's edges, 0.0 and 0.5266099903495833 rad/s, leaves the range of a double". A refusal is right (no double holds such a design); the messages name the pre-warped 0, not the 5e-324 Hz that was given (the pre-warp of a subnormal frequency, backlog A-NB17 of WP-414) |
| The largest order, every form | a Butterworth high-pass of order 512 at 100 Hz, 48 kHz: its sections; its coefficient form; the sections' magnitude at [0, 100 Hz, π] | 1 280 finite values; 1 026 finite values; [0.0, 0.70710678118829, 1.0000000000000016] (−3.0103 dB at the edge: 0.70710678118829 against 1/√2 = 0.7071067811865476) |
| Empty, length 1, silence | — | not applicable: a design takes a family, a response, an order and edges (length 1 is order 1, above); there is no signal, and a design's gain is never 0 |

**Precision.** `Double` through the bilinear transform and the pairing; the sections' coefficients are `Double`; what the
kernel runs is the realisation's choice, M4b's (record D10.6). Right for the package (§6.1): the gain ratio of the
bilinear transform is a scaled product rounded once (D2; U2 shows what the plain running product lost), and the chain
stays in zero-pole form until the sections (M9).

**ALG: currency.** `iir-design-digital.md:1–3`: currency check of 2026-11-15, registered source confirmed (§7.2 row 4:
Parks & Burrus; Orfanidis 2006), no search possible offline; then `currency-2026-11.md` row 4, "Alternatives to the
pre-warped bilinear transform near Nyquist" (the matched-Z transform, impulse invariance, a 2025 third-order mapping):
"Current"; the second pass (2026-11-21), row 4, "New s-to-z mappings (2025–2026)": "Current". The pairing's rows (3 and
3a) are WP-404's. The record exists, is dated, names what was consulted and states an outcome.

**ALG: stability note against the code.** The claim holds: M9 makes the named test fail.

**Tolerances.** None loosened: 10⁻⁹ relative for zeros, poles, gain, coefficients and sections, as in the first wave.
The A-NB5 limit is pinned by a test at twice each measured figure; it is a documented property, not a loosened bound.

## Findings (VER-4)

None.

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-2 (blocking): the gain ratio of the bilinear transform, a plain running product, lost the gain at high order (0, or a level of 0.99999976) | Yes | Fixed (D2) | `aDigitalLowPassKeepsItsGainToOrder512`, `aDigitalHighPassKeepsItsGainToOrder512`, `theGainIsTheSameToTheBitWhereTheRunningProductStaysInRange` pass; measured, orders 64 … 512, gain relative to its reference 5.5·10⁻¹³ (low-pass, 10 kHz) and 9.6·10⁻¹³ (high-pass, 15 and 20 kHz), bound 10⁻¹⁰. Undo-fix U2: the first two fail, 11 and 29 issues; restored byte-identical |
| A-3 (blocking): a gain below the range of a double came back as 0 | Yes | Fixed (D2): refused as `order`, with its size | U3 makes two tests fail (6 issues); the probes: "about 10^-615", "about 10^-1219" refused; `aDigitalDesignIsNotRefusedForAnAnalogGainItNeverReturns` passes |
| A-NB5: the sections of a design at the edges of the band are as accurate as their rounded coefficients | Yes | Documented, not refused (D10.3), as the record says | `iir-design-digital.md:29–40` ("Known limit"); `theSectionsOfADesignAtTheEdgesOfTheBandAreAsAccurateAsTheirCoefficients` passes; measured here: order 16 at 0.001 Hz 1.76·10⁻² (pinned at 3.52·10⁻²), order 8 at 0.001 Hz −4.22·10⁻³, order 16 at 23 999.99 Hz −2.44·10⁻⁸ |
| Audit A's gap (D9): non-finite input not shown for WP-418b | Yes | Fixed: shown | `aDigitalDesignRefusesOrDesigns` passes; the probe record above, no non-finite value in 288 calls |
| N-4 (implementer; D2): the pre-warp overflowed at the largest sample rate | No | Nothing broken in this lens's domain | The probes: the sample rate +gfm designs Chebyshev II and elliptic, and refuses the others for their gain, not for an overflow |
| Gap of the audit: the precision choice not stated (D10.6) | Yes | Fixed: the record states it | `fix-cycle-1-WP-401-430.md:824` |

## Change requests filed (FIX-4)

None.
