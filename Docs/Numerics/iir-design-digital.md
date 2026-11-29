Currency check (§7.3): 2026-11-15. Registered source confirmed from the specification's register (§7.2 row 4: Parks & Burrus; Orfanidis 2006). No literature search possible offline.

Search of §7.3, made afterwards with network access on 2026-11-15: see `currency-2026-11.md`, row 4. Outcome: the selected algorithm is still current; what the search found beside it, if anything, is in `Docs/Process/changes/CR-020.md`.

# IIRDesign, digital (WP-418b, register row 4)

`IIRDesign(_:_:order:domain: .digital(sampleRate:))`: `Sources/ZTronDSPDesign/IIR/IIRDesign.swift`. Pre-warp, frequency transformation, bilinear transform, section pairing.

## Hazard

Row 4 of the stability register: expanding poles and zeros into coefficients is ill-conditioned for clustered poles. A low cutoff at a high order puts every pole within a few thousandths of z = 1; the expanded order-16 Butterworth denominator at 1 kHz / 48 kHz returns roots that are wrong by 1e-1 (`polynomial-roots.md`).

The analog gain of a digital design can lie beyond the range of a double when the digital gain does not: the Butterworth low-pass of order 512 at 0.3·fs has an analog gain of about 10^379 and a digital gain of about 10^-97.7. Rounded between the steps, such a design is refused; formed as a running product, the gain of the bilinear transform underflows on the way (the Butterworth low-pass of order 395 at 10 kHz: gain 0 at 44.1 kHz, |H(0)| = 0.99999976 at 48 kHz).

## Measured behaviour

- Against `scipy.signal.iirfilter` over the matrix (5 families × 4 responses × orders 1, 2, 5, 8; 80 designs at 48 kHz): poles within 9.0e-15, zeros within 1.0e-15, gain within 5.7e-15, relative; sections against `output='sos'` within 9.1e-15 of each section's largest coefficient; coefficient form within 9.0e-15 of each coefficient's scale (tolerance 1e-9 throughout).
- The seven stress fixtures (`StressFixture.filtersNearZero`, `.filtersNearNyquist`: 10 Hz at 192 kHz to 0.49·fs, orders 2…8): every pole, mapped back through the bilinear transform, lies on the Butterworth circle of the pre-warped cutoff within 5.2e-13 relative, and the response is −3 dB at the cutoff within 1e-9.
- An edge lands where it was asked for: −3 dB at the cutoff within 1e-11 for orders 1…8 and cutoffs from 50 Hz to 0.45·fs at 44.1 kHz.
- The gain at high orders (`GainRangeTests.aDigitalLowPassKeepsItsGainToOrder512`, `.aDigitalHighPassKeepsItsGainToOrder512`: Butterworth and Chebyshev I 1 dB, orders 64, 128, 256, 395, 405 and 512), against log₁₀|k| summed in logarithms. The low-pass at 10 kHz, at 44.1, 48 and 96 kHz: within 5.5e-13 relative, its level at 0 Hz within 5.4e-14; two gains are subnormal and returned (Chebyshev I of orders 395 and 405 at 96 kHz), one lies below the smallest positive double and is refused (order 512). The high-pass at 15 kHz (44.1, 48 and 96 kHz) and 20 kHz (48 kHz): within 9.6e-13, its level at the Nyquist frequency within 3.3e-14; at 20 kHz four gains lie below the smallest positive double and are refused, the Butterworth of order 512 with its size, 10^-330. Tolerances 1e-10 and 1e-9.

## Mitigation

- No polynomial is expanded between the prototype and the sections (REAL-1). Each step maps roots to roots; see `bilinear-transform.md`, `iir-design-analog.md`, `section-pairing.md`.
- The pre-warp is done in double precision, on the oracle's normalisation (an internal sample rate of 2), so the tangent is taken of a number in 0 … π/2.
- An edge at 0 Hz or at the Nyquist frequency and beyond is rejected with `DSPError.invalidParameter`.
- The gain is carried from the frequency transformation into the bilinear transform with its exponent (`ScaledProduct.swift`), and rounded once: the analog gain of a digital design is never rounded, and a design is refused only when its own gain lies outside the range of a double.

## Known limit

The sections of a design whose edge lies within a few hertz of 0 Hz, or within a hundredth of a hertz of the Nyquist frequency, are as accurate as their rounded coefficients, no more (A-NB5). Measured on Butterworth low-passes at 48 kHz after fix cycle 1 of M4a (`IIRDesignTests.theSectionsOfADesignAtTheEdgesOfTheBandAreAsAccurateAsTheirCoefficients`, which holds each case to twice its figure): for an edge near 0 Hz the error is the level of the sections at 0 Hz minus 1; for an edge near the Nyquist frequency it is their level at the edge times √2, minus 1.

| Order | Edge | Error of the sections |
|---|---|---|
| 8 | 10⁻³ Hz | −4.22·10⁻³ |
| 8 | 10⁻² Hz | 2.06·10⁻⁵ |
| 8 | 0.1 Hz | 8.20·10⁻⁷ |
| 8 | 1 Hz | 1.63·10⁻⁹ |
| 2 | 10⁻³ Hz | 2.18·10⁻³ |
| 16 | 10⁻³ Hz | 1.76·10⁻² |
| 16 | 10⁻² Hz | 4.13·10⁻⁵ |
| 16 | 23 999.99 Hz | −2.44·10⁻⁸ |

The zero-pole form of the same designs is within 3.8·10⁻⁹ in every case, so near 0 Hz the cause is the rounding of the coefficients, not the evaluation. Near the Nyquist frequency the sections missed by −7.5·10⁻⁴ while their response was evaluated as polynomials in z⁻¹ (measured again with that evaluation restored); the factored evaluation of D6 leaves −2.44·10⁻⁸. The kernel runs these sections, so a filter run at such an edge has this error; the zero-pole form, `IIRDesign.zeroPoleGain`, describes the design without it.

## Stress test

`IIRDesignTests.stressTheFiltersAtTheEdgesOfTheBandKeepTheirPoles`: fails when any step of the chain is routed through coefficients (the companion measurement in `SectionPairingTests.stressSectionsKeepThePolesThatAnExpandedPolynomialLoses` shows the size of the loss: 1.7e-2 for 20 Hz at 96 kHz, order 8).
