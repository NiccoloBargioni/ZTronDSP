# Fix cycle 1 of WP-401 … WP-430 (fix-m4a)

- **Brief:** `ZTronDSP-handoff/briefs/fix-designs/fix-cycle-1-m4a.md`, with the common rules of
  `briefs/60-common-rules-main-tree.md`.
- **Implementer:** fix-m4a (agent, Opus 5.5), alone, in the main tree.
- **Base:** `HEAD` 9c4b6f0 ("Checkpoint: fix-m1 — check passed (round 1)"). `git status --short` was empty at 07:13.
- **Dates:** 2026-11-29, 07:13 … 10:24 Europe/Rome.
- **Git:** nothing committed, staged, stashed or reset. No commit appeared during the work: `HEAD` is still 9c4b6f0.
- **Evidence:** the logs are under `.build/logs/fix-m4a/`. Every seen-failing result is copied into this report,
  so the report does not depend on `.build` (audit B, observation 4).
- **Rules cited:** every blocking grade below cites §11.6 ("Severity and fix cycles"), not §11.4.

## 1. Files

Added (A), changed (M). Nothing was deleted.

**Design sources** (`Sources/ZTronDSPDesign/`)

- A `Math/ScaledProduct.swift`: D2. The internal `ScaledComplex`.
- M `Math/PolynomialRootFinder.swift`: D1.
- M `Math/QuadraticRoots.swift`: D3.
- M `Transformations/Bilinear.swift`: D2, D10.4.
- M `Transformations/FrequencyTransformation.swift`: D2, D9.
- M `Prototypes/EllipticFunctions.swift`: D9, documentation only.
- M `IIR/IIRDesign.swift`: D2, D7 (documentation), D8, D9, D10.3 (documentation).
- M `Systems/SecondOrderSections.swift`: D4, D6, D10.3 (documentation).
- M `Systems/ZeroPoleGain.swift`: D4.
- M `Systems/TransferFunction.swift`: D4.
- M `Systems/LTISystem.swift`: D2, D4, D6.
- M `Systems/SectionPairing.swift`: D5.
- M `Systems/SystemAnalysis.swift`: D1 (documentation), D4 (line 338, formerly 321–324, and line 394, formerly 380), D9.
- M `Systems/SystemElements.swift`: D4, a `try` at lines 301 and 522 and nothing else.
- M `Systems/Realization.swift`: D4 only.
  - Lines 107–109 read `let margin = try stabilityMargin`, and the message uses `margin`.
  - Line 240, formerly 239, has its `try`.
- M `Equalizers/EqualizerDesign.swift`: D4 (the `try` at line 177, formerly 176) and D8.
- M `Stages/ResponseCore.swift`: D8.
- M `Stages/ResponseStages.swift`: D7 (documentation) and D8.
- M `Stages/EqualizerStages.swift`: D8.
- M `Stages/Fluent.swift`: D8.

**Core** (another target)

- M `Sources/ZTronDSPCore/Units/RollOff.swift`: D8. The enum `RollOffRounding` is replaced by the protocol, the three
  stock types, the static members, the internal `checkedOrders()` and `order(rounding: some RollOffRounding)`.
- M `Sources/ZTronDSPCore/ZTronDSPCore.docc/ZTronDSPCore.md`: D8, three lines (90–92).

**Design tests** (`Tests/ZTronDSPDesignTests/`)

- A `GainRangeTests.swift`: D2.
- A `RollOffRoundingTests.swift`: D8.
- A `ExtremeInputTests.swift`: D9.
- M `PolynomialRootFinderTests.swift`: D1.
- M `RepresentationTests.swift`: D3, D4 (the `try` lines and three tests), D6.
- M `LTISystemTests.swift`: D4 (the `try` lines; lines 130–132, formerly line 129, check the poles by value) and D6.
- M `SectionPairingTests.swift`: D4 (the `try` at 71–72, 101 and 129) and D5.
- M `EqualizerTests.swift`: D6.
- M `RollOffTests.swift`: D7, plus D8's spelling in its helper (line 28).
- M `BesselPolynomialTests.swift`: D10.2.
- M `IIRDesignTests.swift`: D10.3.
- M `FrequencyTransformationTests.swift`: D10.4.
- M `AnalogPrototypeTests.swift`: D10.5.
- M `ResponseValueTests.swift`: D11.5, two tests for COV-3.
- M `Support.swift`: D5 (`refusal(_:)`, moved from RepresentationTests) and D10.5 (`Golden.butterworth`).
- M `MatchedPeakTests.swift`: line 227, one `try` that D4 makes necessary.
- M `PrecisionTests.swift`: line 228, one `try` that D4 makes necessary.

**Core tests**

- M `Tests/ZTronDSPCoreTests/UnitsTests.swift`: D8.
  - Line 487 and lines 502–503 are changed as the brief words them.
  - Lines 534–619 hold four new tests and two private conformers.

**External package** (`ExternalParity/`)

- M `Sources/ExternalStages/Kernels/ExternalLowPass.swift:117`: D4, a `try`.
- A `Sources/ExtensionGuide/Designs/EvenOrderRounding.swift`: D8, region `even-order`.
- M `Tests/ExtensionGuideTests/DesignExampleTests.swift`, lines 76–94: D8, one test.

**Documentation**

- M `Docs/ExtensionGuide.template.md`: D8 (row 25, the §7 paragraph and the snippet marker).
- M `Docs/ExtensionGuide.md`: D8, written by `python3 Scripts/lib/extension_guide.py` only.
- M `Docs/API/ZTronDSPCore.txt` and `Docs/API/ZTronDSPDesign.txt`: written by `Scripts/api-digest.sh --update`
  (D11.1).
- M `Docs/API/spec-map.tsv`: D8's three lines, now at lines 357, 396 and 499.
- M `Docs/Numerics/polynomial-roots.md`: D1 (line 23) and D10.1 (line 26).
- M `Docs/Numerics/bilinear-transform.md`: D2 (lines 13 and 25).
- M `Docs/Numerics/iir-design-analog.md`: D2 and D9.
- M `Docs/Numerics/iir-design-digital.md`: D2, and D10.3 ("Known limit").
- M `Docs/Numerics/section-pairing.md`: D5 (line 27).
- M `Docs/Numerics/band-boost.md`: D6.
- M `Docs/Numerics/register-audit-2026-11.md`: D11.6.
  - Rows 4, 12 and 20.
  - The paragraphs at lines 175, 358 and 699.
- M `Docs/Process/changes/CR-029.md`: the G-1 row.
- M `Docs/Process/changes/CR-030.md`: the addition and the A-1 row.
- A `Docs/Process/reports/fix-cycle-1-WP-401-430.md`: this report.

## 2. Per item, in the order of the decisions

Grades are the reports'. "Blocking" cites §11.6 and the clause that applies. Every seen-failing result comes from
undoing the named line once, running the test, and restoring the line. The mutation runs restore the source.
`Scripts/xc.sh test` rebuilds after each one. The logs are `.build/logs/fix-m4a/seen-*.log`, each with a
`.summary.txt`.

### D1: a root's condition is a finite number

**A-4** (WP-402, Verifier A, lens N). Blocking under §11.6: a numbered rule, NUM-1, is violated.
**N-3** (WP-402, the designer's). A result is wrong.

- **What the code does now.** `Polynomial.rootCondition(at:)` returns 0 at the origin, and `Double.greatestFiniteMagnitude`
  in four cases:
  - a root that is not finite;
  - a multiple root (`p′(r) = 0`);
  - a sum or a slope that is not finite;
  - a quotient that overflows.

  Elsewhere it returns `weighted / (radius · slope)`, bit for bit as before wherever the denominator is a normal double.
  Where the denominator is not normal, the larger factor divides first. The condition is never NaN or infinite.
- **Cause.** The guards returned `.infinity`. A NaN radius failed `radius > 0`, so it took the origin's 0. When
  `radius · slope` overflowed, the quotient became 0: a well-conditioned root of a polynomial with large coefficients
  was reported as exact.
- **Changed.**
  - `Math/PolynomialRootFinder.swift`: `Polynomial.rootCondition(at:)`, and the documentation of `rootConditions(of:)`.
  - `Systems/SystemAnalysis.swift`: the documentation of `RootConditions.largest`.
  - `Docs/Numerics/polynomial-roots.md:23`.
- **Tests** (`PolynomialRootFinderTests`).
  - The one rename of the brief: `aMultipleRootHasAnInfiniteConditionAndARootAtTheOriginNone()` became
    `aMultipleRootHasTheLargestFiniteConditionAndARootAtTheOriginNone()`. Lines 291, 293 and 299 now expect the largest
    finite magnitude.
  - New: `everyConditionIsAFiniteNumber()`, with the brief's six rows and one more. The added row is
    `Polynomial([1, 0, 1e300]).rootCondition(at: 1e-10)`: its sum is finite and its quotient overflows, so it reaches
    the final guard.
- **Seen failing.** Yes, four times:
  - The slope guard returning `.infinity` again: the renamed test fails at 291, 293 and 299 ("→ inf"). The new test
    fails at 310 (a NaN coefficient), 314 (the finder's double root) and 315 (`poleConditions`).
  - The radius guard removed: "rootCondition(at: Complex(.nan, 0)) → 0.0" (line 307).
  - The old quotient restored: "value is 0.0 where 0.5 was expected" (line 320).
  - The final `isFinite` guard removed: "→ inf" (line 312).

### D2: gains formed once, with their exponent kept apart

The findings:

- **A-2** (WP-414 and WP-418b, A, N). Blocking: a result is wrong.
- **A-3** (WP-412, 413, 414, 418a and 418b, A, N). Blocking in part: a result is wrong. The subnormal sub-case is a
  note.
- **A-NB4** (WP-414, A, N). A note.
- **N-4** (WP-414, the designer's). NUM-1.

**What the code does now.**

- **One rounding.** A design's gain is carried as the internal `ScaledComplex` (`Math/ScaledProduct.swift`): a
  `Complex` significand normalised on its larger part, with the power of two kept apart. It goes from the frequency
  transformation through the bilinear transform into `IIRDesign` and is rounded to a double once.
  - A gain is refused only when its exact value lies outside the range of a double.
  - A subnormal gain is returned.
- **`ZeroPoleGain.transformed(by:)`** is `scaledTransformation(by:)` plus one rounding ("the gain of the result",
  parameter `transformation`). It checks, in this order:
  1. the domain and the degree;
  2. that the zeros, poles and gain are finite;
  3. that the frequencies are positive;
  4. the centre's range (D9);
  5. a root at the origin, for a high-pass or a band-stop;
  6. the roots of the result.
- **`ZeroPoleGain.bilinear(sampleRate:)`** is a domain check, then `scaledBilinear(zeros:poles:gain:sampleRate:)`,
  then one rounding (`system`). It checks, in this order: the sample rate, 2·fs, the degree, finiteness, a root at
  2·fs (its message is kept), a mapped root beyond the range, and the scaled ratio.
- **`IIRDesign`** chains the scaled values and rounds once. A refusal names `order` and says "no filter of order n
  with these edges can be written as zeros, poles and a gain".
- **Each refusal names what failed and the size of the gain** (A-NB4). For example: "the gain of the result, about
  10^379, lies beyond the range of a double".
- **The pre-warp** (N-4) forms `2 · (fs · tan(π·f/fs))`. At a sample rate of `greatestFiniteMagnitude`, 0 Hz gives 0
  and 1 Hz gives 2π. A result beyond the range is refused (`sampleRate`).

**Cause.** The gain ratio of the bilinear transform was a running product of doubles. It underflowed or overflowed
part-way through a long design, for example:

- Butterworth of order 395 at 10 kHz: gain 0 at 44.1 kHz, and |H(0)| = 0.99999976 at 48 kHz.
- Butterworth of order 512 at 0.3·fs: the analog gain is 10^379, and the digital one 10^-97.7.

An underflowed gain was then returned as a zero filter (A-3), under one message for every failure (A-NB4). The
pre-warp formed `2 · fs` first, which overflows for the largest sample rates (N-4).

**Changed.**

- `Math/ScaledProduct.swift`: new.
- `Systems/LTISystem.swift`: `LTIAnalysis.requireFinite(_:_:)` and `requireFinite(gain:)`, for a `Double` and for a
  `ScaledComplex`.
- `Transformations/FrequencyTransformation.swift`: `transformed(by:)` and `scaledTransformation(by:)`.
- `Transformations/Bilinear.swift`: the pre-warp, `bilinear(sampleRate:)` and `scaledBilinear`.
- `IIR/IIRDesign.swift`: `design(…)`, and the documentation of the initialiser by order.
- The notes:
  - `bilinear-transform.md`: hazard 3 and mitigation 2;
  - `iir-design-analog.md`: hazard 3 and mitigation 4;
  - `iir-design-digital.md`: the hazard paragraph, a measured bullet and a mitigation bullet.

**Tests.** A new file, `GainRangeTests.swift`, with ten tests:

- `aScaledProductKeepsItsExponentApart`, which pins the type;
- `aValueNoDoubleHoldsIsRefusedWithWhatItIs`;
- `aDigitalLowPassKeepsItsGainToOrder512`, measured at 5.48·10⁻¹³ relative to its reference (level 5.33·10⁻¹⁴);
- `aDigitalHighPassKeepsItsGainToOrder512`, measured at 9.57·10⁻¹³ (3.28·10⁻¹⁴);
- `aDigitalDesignIsNotRefusedForAnAnalogGainItNeverReturns`, measured at 5.15·10⁻¹³ (5.3·10⁻¹⁵);
- `aGainThatNoDoubleHoldsIsRefusedWithItsSize`;
- `aSubnormalGainIsReturned`;
- `eachRefusalOfATransformationSaysWhatFailed`;
- `theGainIsTheSameToTheBitWhereTheRunningProductStaysInRange`: 3 842 cases, every one equal;
- `thePrewarpedFrequencyIsFiniteAtTheLargestSampleRate`.

**Seen failing.** Yes, five times:

- **The plain running product restored** in `scaledBilinear`:
  - `aDigitalLowPassKeepsItsGainToOrder512`: 18 issues. Butterworth 395 has level 0.0 at 44.1 kHz and
    0.9999997610573249 at 48 kHz; orders 405 and 512 have level 0.
  - The high-pass test: 5 issues. A gain of −0.0 was designed where a refusal was expected, and the "10^-330" error
    was nil.
  - `aDigitalDesignIsNotRefusedForAnAnalogGainItNeverReturns`: 12 issues, level 0.0 for all six designs.
- **The analog gain rounded between the steps:** the same test, 5 issues: "refused (transformation: the gain of the
  result, about 10^379 … 10^359 … 10^718 … 10^436 … 10^564, lies beyond the range of a double) where the reference …
  is .normal".
- **The below-range refusal dropped:** `aGainThatNoDoubleHoldsIsRefusedWithItsSize`, 5 issues: "expected a refusal
  naming transformation/system/order, got nil".
- **One shared message restored:** `eachRefusalOfATransformationSaysWhatFailed`, 4 issues. Three reasons differ, and
  there are not 8 distinct messages.
- **The old pre-warp `2 * sampleRate * tan`, without its guard:** 3 issues:
  - 0 Hz did not give 0;
  - "1 Hz: element 0 is inf where 6.283185307179586 was expected";
  - gfm/4 was not refused as `sampleRate`.

**Looked at, no change.**

- The prototypes' own gains: log₁₀ lies in [−203.83, −0.05] for orders 64 … 512.
- `transferFunction()`: it already refuses coefficients beyond the range.
- The band-boost's scale: its order is at most 64.
- The pairing's head gain: D5 covers it.
- `spreadingGain()`: M4b.

No test in another target expected a gain of 0 or a throw at the transformation.

### D3: the quadratic formula scales a subnormal coefficient

**N-1, the NaN part** (WP-403 and WP-428a, the closed-form roots of a section; the designer's). NUM-1.

- **What the code does now.** `QuadraticRoots.roots` scales each coefficient with `scalbn(_, shift)`, which is exact
  and never forms 2¹⁰⁷⁴. `import Accelerate` carries the LA-1 comment: it is there for the C maths library only.
- **Cause.** `Double(sign: .plus, exponent: -Int(largest.exponent), significand: 1)` is ∞ when the largest coefficient
  is below 2⁻¹⁰²³. The scaled coefficients and the roots were then ∞ or NaN.
- **Changed.** `Math/QuadraticRoots.swift`.
- **Test.** `RepresentationTests.aSectionWithSubnormalCoefficientsHasFiniteRoots()`, with two cases:
  - a tiny section: its zeros are −1 and 1, exactly;
  - Chebyshev I (1 dB) of order 128 at 100 Hz and 48 kHz, whose head section is subnormal: all 128 zeros are finite
    and within 10⁻⁶ of −1.
- **Seen failing.** Yes. The old line 19 restored gives 3 issues: "tiny.zeros → [nan + 0.0j, nan + 0.0j]", and two
  zeros of the design with `zero.isFinite → false`. These are the brief's 2 of 128.

### D4: the three forms refuse what is not finite; the sections' members throw

The findings:

- **A-NB3** (WP-403 and WP-428a, A, N). A note that audit A regraded. It is graded blocking here under §11.6: a
  numbered rule, NUM-1, is violated.
- **N-1, the infinite part.** Finite coefficients whose zero lies beyond the range of a double.
- **N-5** (WP-403, the designer's). A result is wrong.
- **Audit B, observation 3.**

**What the code does now.**

- **`SecondOrderSections`.** Construction never fails, and the stored coefficients stay as given.
  - `zeros`, `poles`, `gain` and `stabilityMargin` are `get throws(DSPError)`, and `zeroPoleGain()` throws.
  - They refuse (`sections`) a coefficient that is not finite and a zero beyond the range of a double. They refuse a
    gain that no double holds.
  - The cascade's gain is a `ScaledComplex`, rounded once. A subnormal gain is returned (N-5).
  - `frequencyResponse` and `groupDelay` check the coefficients after the frequencies.
- **`LTISystem`'s default members validate their input:**
  - `stabilityMargin` the poles;
  - `isMinimumPhase` the zeros;
  - `frequencyResponse` and `groupDelay` the zeros, the poles and the gain (`LTIAnalysis.requireFinite(zeros:poles:gain:)`).
- **`ZeroPoleGain.frequencyResponse`** validates after the frequencies. The documentation says that the stored values
  are what the caller gave.
- **`TransferFunction`.** `gain` and `frequencyResponse` refuse a coefficient that is not finite, after
  `requireDenominator()`: `numerator` or `denominator`, "every coefficient must be finite".
  - `gain` is the ratio of the leading coefficients, formed as a scaled product. It is refused (`numerator`) when no
    double holds it.
  - `zeros`, `poles` and their conditions keep the root finder's refusal.
- **The call sites take a `try`:**
  - `EqualizerDesign.swift:177`, formerly 176;
  - `SystemElements.swift:301` and `:522`;
  - `Realization.swift:107–109` and `:240`;
  - `SystemAnalysis.swift:338` (`let system = try zeroPoleGain()`, in place of lines 321–324 and their guard) and
    `:394`, formerly 380;
  - `ExternalLowPass.swift:117`.

**Cause.**

- Nothing validated the stored values. A coefficient of ±∞ or NaN came back as NaN roots, or as a margin of
  0.5527864045000421 that called the system stable.
- The cascade's gain was a running product of doubles, which underflows to 0.
- Audit B, observation 3: the fixture checked the poles by count only.

**Changed.**

- `Systems/SecondOrderSections.swift`, `LTISystem.swift`, `ZeroPoleGain.swift` and `TransferFunction.swift`.
- The call sites above.
- The test lines that the compiler named. They take a `try`, or split an `&&` in two. The numbers are those of the
  files now, read from `git diff`:
  - `RepresentationTests` 62, 67–69, lines within 214–249, and 399–401;
  - `LTISystemTests` 24, 28, 30, 77–78, 80, 86, 88, 130–132, 134, 140–141, 178–182, 185 and 547;
  - `SectionPairingTests` 71–72, 101 and 129;
  - `PrecisionTests` 228;
  - `MatchedPeakTests` 227.

**Tests** (`RepresentationTests`):

- `everyFormRefusesValuesThatAreNotFinite`. It adds that a coefficient form's ratio of 10^600 is refused and a subnormal
  ratio is returned.
- `theGainOfALongCascadeIsRefusedWhenNoDoubleHoldsIt`. It adds that a subnormal gain of 10^-310 is returned.
- `aZeroBeyondTheRangeIsRefusedAndTheCascadeStillHasAMargin`. It adds a gain of 10⁻³¹⁰ with a finite response.
- Audit B's observation 3: `LTISystemTests.anAnalogSystemIsJudgedByTheHalfPlane` now checks the poles by value at
  lines 130–132, in three expectations: the poles exactly, the zeros, and the gain. Line 129 of D0 checked their count.

**Seen failing.** Yes, five times:

- **No coefficient check:** `everyFormRefusesValuesThatAreNotFinite`, 162 issues. For example:
  - a1 = ±∞: "poles [nan + nanj, nan + nanj], margin 0.5527864045000421, isStable true";
  - a1 = NaN: the poles and the margin are NaN;
  - b1 = NaN: the frequency response is [gfm, gfm], and the group delay [nil, nil].
- **No validation in the defaults:** 18 issues. The margin "returned nan" for a NaN pole and "returned -inf" for an
  infinite one; `isStable` and `isMinimumPhase` came back false.
- **The plain running product of the gains restored:** `theGainOfALongCascadeIsRefusedWhenNoDoubleHoldsIt`, 2 issues,
  "returned 0.0" and a `ZeroPoleGain` of gain 0.
- **The zeros check removed:** `aZeroBeyondTheRangeIsRefusedAndTheCascadeStillHasAMargin`, 3 issues:
  - the zeros "returned [-inf + 0.0j, -0.5 + 0.0j]";
  - `zeroPoleGain()` returned;
  - `isMinimumPhase` gave "zeros: every value must be finite".
- **The verifier's mutation** `QuadraticRoots.roots(1, -a1, a2)` in `Section.roots()`: the test now fails at its new
  exact-poles expectation, line 130: "Expectation failed: try cascade.poles == [Complex(-1, 2), Complex(-1, -2),
  Complex(-0.25), Complex(-0.25)]: in closed form, exactly". The mutation survived the old `count == 4`.

**External package and gallery.** Both passed after D4, at 08:16–08:18.

### D5: the pairing's edge cases, and coefficients beyond range

- **Audit A's gap for WP-404:** no edge case of the pairing was shown anywhere.
- **N-2** (WP-404, the designer's): NUM-1.

**What the code does now.** `SectionPairing` checks the coefficients of every section it forms. One beyond the range
of a double is refused (`system`): "a coefficient of section i lies beyond the range of a double: [b0, b1, b2, a1,
a2]".

**Cause.** Finite roots and a finite gain can still give a coefficient beyond the range of a double, and nothing
checked it.

**Changed.**

- `Systems/SectionPairing.swift`: the check after the pairing, and the Throws documentation.
- `section-pairing.md:27`: the mitigation line, in the brief's words.
- `Support.swift`: `refusal(_:)`, moved there so that RepresentationTests and SectionPairingTests share it.

**Tests** (`SectionPairingTests`):

- `theEdgeCasesOfThePairing`: the 15 rows of the brief's table. The roots and the gain come back within 10⁻¹² of the
  padded and cancelled system, and the response within 10⁻¹² of its peak at 16 frequencies. It passed the first time:
  the edge cases found nothing to fix, so it pins properties and no line is claimed.
- `aCoefficientBeyondTheRangeIsRefused`: the exact reasons, with the coefficients.
- `seededSystemsSurviveTheRoundTrip`: seed 0x404D5, 200 systems, orders 1 … 12, from no zeros up to as many zeros as
  the order. The roots are within 1.724·10⁻¹⁴ (bound 10⁻¹²). The response was within 1.108·10⁻¹⁴ of the peak at D5 and
  is within 1.068·10⁻¹⁴ after D6 (bound 10⁻¹⁰).

**Seen failing.** Yes. With the check removed there are 3 issues, each "returned SecondOrderSections(… b2: inf …)",
"(… b1: inf …)" and "(… a2: inf …)".

**Decisions.**

- The repeated real pole is 0.5, so its section is exact.
- The seeded roots keep a pair at least 0.05 rad from the real axis, and real roots at least 0.01 apart. A double root
  comes back from rounded coefficients only to √ε, which measures the conditioning, not the pairing.

### D6: the sections' response in factored form; responses without overflow

The findings:

- **A-NB7** (WP-429, A, N). A note, graded blocking here under §11.6: a result is wrong.
- **A-NB6** (WP-421, A, N). A note.
- **N-6** (WP-429, the designer's). A result is wrong.

**What the code does now.**

- **`LTIAnalysis.response`** keeps its running product as a `ScaledComplex`, over the factors in the same order. The
  product is rounded once and reported by `reported(_:)`:
  - a value beyond the range of a double is reported as the largest finite magnitude, with phase 0;
  - a value below the range is reported as 0.
- **`SecondOrderSections.frequencyResponse`** evaluates each section in factored form (`Section.factors()`).
  - The zeros and poles are in closed form, and a zero and a pole at the origin cancel.
  - A section whose zeros are unbounded keeps an expanded numerator. A trailing zero coefficient cancels a pole at the
    origin, which is my addition: without it an analog section with b2 = 0 = a2 is 0/0 at s = 0.
  - The cascade is one scaled product, rounded once.
- **The group delay** is measured and left as it is. Its conditioning next to a pole on the unit circle is documented:
  −118 at a distance of 10⁻⁹, and 4·10⁻⁵ at 10⁻⁶ (the brief's figures).

**Cause.**

- A-NB7: the sections' response was evaluated from expanded section polynomials. Beside a pole on the unit circle the
  cancellation in `1 + a1·z⁻¹ + a2·z⁻²` lost every digit. The same coefficients in factored form give the right value.
- N-6: the response's running product was one double, so a finite response could be reported as the largest finite
  magnitude.

**Changed.**

- `Systems/LTISystem.swift`: `LTIAnalysis.response`, with a `Double` overload over a scaled-gain overload, and
  `reported(_:)`.
- `Systems/SecondOrderSections.swift`: `Section.factors()`, `frequencyResponse`, and the documentation of
  `frequencyResponse` and `groupDelay`.
- `Docs/Numerics/band-boost.md`:
  - a table, "Evaluated from the sections that run";
  - the figure of the expanded evaluation (164 bands, 1.13·10⁻⁸ dB);
  - the paired biquads of the stress fixture, measured again at 1.994·10⁻⁹ dB (they were 7.261·10⁻⁹).

**Tests.**

- `LTISystemTests`:
  - `theResponseBesideAPoleOnTheUnitCircleIsRight`: 1.0·10⁻⁹ relative in both forms (bound 10⁻⁸);
  - `aLongCascadeIsEvaluatedWithoutOverflow`: 800 sections of gain 10 and 0.1, within 2.065·10⁻¹⁴ (bound 10⁻¹²);
  - `anAnalogResponseWhoseFactorsLeaveTheRangeIsRight`: 0.0 relative. Above the range it gives the largest finite
    magnitude, below it 0.
- `EqualizerTests`, which settle A-NB6:
  - `property1HoldsOnTheSections`: 5.22·10⁻⁹ dB;
  - `property2HoldsOnTheSections`: 1.05·10⁻¹⁰, and 1.36·10⁻¹⁰ at the upper edge;
  - `property3HoldsOnTheSections`: 1.24·10⁻⁹ dB;
  - `property4HoldsOnTheSections`: 1.73·10⁻¹⁰ dB.
- `RepresentationTests.aZeroBeyondTheRangeIsRefusedAndTheCascadeStillHasAMargin` adds the analog section
  [1e-310, 1, 0, 2, 0], which gives 0.5 at s = 0, and a value at 2j.

**Seen failing.** Yes, twice:

- **The expanded section product restored:**
  - beside the pole, at 10⁻⁹: "1.7976931348623157e+308 + 0.0j, where -9.999999999999999e+17 - 999999999.9999999j is
    right";
  - at 10⁻⁶: 8.889·10⁻⁵ off;
  - the long cascade: the largest finite magnitude;
  - `property4HoldsOnTheSections`: 1 274 issues in 164 bands, the worst 1.132·10⁻⁸ dB. That is the brief's 1.13·10⁻⁸ dB
    against 10⁻⁹.
- **The running product kept in one double:** the analog test, "value is 1.7976931348623157e+308 where 1e+290 was
  expected".

**After D6.** `golden.sh --check` passed: "207 files of 29 generators match the manifest". Every target passed in
Debug (2 192 tests).

### D7: the roll-off bound of CR-030, over the grid

- **A-1** (WP-419, A, N). Blocking on CR-030's proposed reading, under §11.6: an acceptance statement of §6.3.4 is
  violated.
- **Audit A's gap:** FIX-4 was not carried out, and the constant 7 was the integrator's estimate.

**What the code does now.** The documentation states the bound as CR-030 words it, in the roll-off initialiser of
`IIRDesign` and in those of `LowPass` and `BandPass`. `BandBoost` refers to the band-pass. The bound covers n zeros,
2.17·n·(π·f/fs)² dB, and an octave ending at fs/32 up to order 23 and at fs/(7·√n) above it. No code changes.

**Changed.**

- `IIR/IIRDesign.swift` and `Stages/ResponseStages.swift`: documentation.
- `Docs/Process/changes/CR-030.md`: the addition and the A-1 row, quoted in part 5.

**Tests** (`RollOffTests`):

- `aDigitalSkirtFallsByTheSlopeOverTheGridOfCR030`, over 297 designs. The falls are sums of logarithms over the zeros
  and poles. It asserts:
  - the bound;
  - the identity with the excess formula, to 10⁻⁹ dB;
  - the refused set, exactly;
  - Bessel above order 25 unsupported, at each rate and response.

  My additions to it:
  - the excess is above 0;
  - every case is designed at all three rates;
  - the spread between the rates is at most 10⁻⁹.
- `aDigitalHighPassFallsByExactlyTheSlopeUpToOrder512`, over the grid's orders 16 … 512.

**Measured.**

- The largest excess of each family and response, in dB, all at order 23:

  | Family | Low-pass | Band-pass |
  |---|---|---|
  | Butterworth | 0.48273 | 0.48730 |
  | Chebyshev I | 0.49188 | 0.48787 |
  | Bessel, phase | 0.47975 | 0.48726 |
  | Bessel, delay | 0.47930 | 0.47351 |
  | Bessel, magnitude | 0.47562 | 0.48686 |

- Above order 23 the largest is 0.44835 dB (Chebyshev I, order 25, low-pass). The smallest is 0.017809 dB
  (Butterworth, order 1, low-pass).
- The identity holds to 1.408·10⁻¹² dB.
- The three rates agree to 2.84·10⁻¹³ dB.
- The high-pass is within 0.000832 dB.

**Seen failing.** Yes, twice:

- **An octave ending at fs/32 for every order:** 81 issues, none below order 24. There are 24 at order 24, 30 at 25,
  12 at 32, 12 at 64 and 3 at 128 (Butterworth, low-pass). The first is Butterworth 24, low-pass, 44.1 kHz:
  +0.50372 dB, which is 24 × 0.020988.
- **D2's below-range refusal undone in `IIRDesign`:** 2 issues: the refused set is [], and 330 cases are designed.

**The frontier, probed.** The probe ran over orders 20 … 259, with the cut-off placed as in the test; the three rates
gave the same orders.

| Design | Normal gain up to | Subnormal gain up to | Refused from |
|---|---|---|---|
| Butterworth low-pass | 150 (10^-306.086) | 157 (10^-321.91) | 158 |
| Butterworth band-pass | 71 | 75 | 76 |
| Chebyshev I low-pass | 77 | 80 | 81 |
| Chebyshev I band-pass | 67 | 70 | 71 |

No order above the first refusal designs.

**The constant.** Computed with the exact tangent formula:

- the excess at fs/(c·√n) is largest at n = 24;
- the smallest c that leaves 0.01 dB for the prototype is 6.6225;
- with 7, order 24 has 0.43845 dB, which leaves 0.0615 dB.

**Decision.** The high-pass test takes the grid's orders from 16 on (16, 23, 24, 25, 32, 64, 128, 256 and 512). I read
"orders 16 … 512" as the grid's range.

### D8: `RollOffRounding` as a protocol

**G-1** (audit B, a gap). It concerns WP-103's type and WP-419's use of it, CR-029 item 2 and its last row.

**What the code does now.**

- **Core, `Units/RollOff.swift`.**
  - The protocol: `public protocol RollOffRounding: Hashable, Sendable`, whose requirement is
    `func order(for rollOff: RollOff) throws(DSPError) -> Int`.
  - `ExactRollOffRounding`. Its `relativeTolerance` defaults to 0.02. A tolerance that is not finite, or is negative,
    is refused (`relativeTolerance`). It then calls `checkedOrders()`. Today's message is kept word for word.
  - `NearestRollOffRounding`: `checkedOrders()`, then "less than half an order".
  - `UpwardRollOffRounding`: `checkedOrders()`, with a slack of 10⁻⁶.
  - The static members `.exact(relativeTolerance:)`, `.nearest` and `.up`, which return the concrete types.
  - The internal `RollOff.checkedOrders()`: the value must be finite and above 0. It returns
    `max(fractionalOrder, .leastNonzeroMagnitude)`, below 4 096.
  - `RollOff.order(rounding: some RollOffRounding = .exact())`: `checkedOrders()`, then the rule, then the range
    1 … 4 096, else `rounding`.
- **Design.** Twelve signatures take `some RollOffRounding = .exact()`: the init of `IIRDesign`,
  `EqualizerDesign.bandBoost`, the init of `BandBoost`, four stage inits and five fluent modifiers.
  - A stage stores the resolved order, as `ResponseCore.Size.rollOff(RollOff, order: Result<Int, DSPError>)`, and
    `BandBoost.Shape` the same way. It is resolved when the stage is made.
  - The design reads it with `try order.get()`, so a refusal surfaces with the stage's path.
- **External package.** `EvenOrderRounding` asks the stock `.up` for the order and adds one to an odd order. A slope
  that `.up` refuses is refused with it (`rollOff`), and 24.0824 dB (exactly 4 orders, within 10⁻⁶) stays at 4.
- **The guide** (written by `extension_guide.py`): row 25, the §7 paragraph, and the snippet marker.
- **Docs.** The three docc lines; three `spec-map.tsv` lines in byte order (357, 396 and 499); the G-1 row of CR-029.

**Tests.**

- Core, `UnitsTests`:
  - `theStockRulesAnswerWhenCalledDirectly`;
  - `aToleranceThatIsNotFiniteOrIsNegativeIsRefused`;
  - `aSubnormalSlopeIsPositive`;
  - `aRuleOfTheCallersIsCalledWithTheSlope`;
  - lines 487 and 502–503, changed as the brief words them.
- Design, `RollOffRoundingTests`:
  - `aRuleWrittenOutsideThePackageIsAcceptedEverywhere`, over the twelve entries. It includes the lowered section
    counts N/2 and N.
  - `aRuleThatGivesNoOrderIsRefusedWithThePath`;
  - `aRuleThatThrowsSurfacesWithThePath`;
  - `stagesAreEqualWhenTheirOrdersAre`.
- External: `DesignExampleTests.aRoundingRuleOfItsOwnGivesTheNextEvenOrder`.

**Seen failing.** Yes, five times:

1. **`NearestRollOffRounding` without `checkedOrders()`**, run alone (a trap): "Fatal error: Double value cannot be
   converted to Int because it is either infinite or NaN". It traps at +∞. The brief said NaN, but NaN fails the
   guard `nearest >= 1` first.
2. **No range check:** Core returned 0 and 5000. Design named `order` instead of `rounding` ("a filter order must lie
   in 1 … 512, not 0"): 3 issues.
3. **No tolerance check:** 6 issues. NaN and −0.5 gave `rollOff`, "not a whole number"; ∞ returned 4, twice.
4. **No `max(…, .leastNonzeroMagnitude)`:** "Caught error: Invalid parameter rounding: the rounding
   UpwardRollOffRounding() gave order 0 for 5e-324 dB per octave".
5. **The stages resolving `.exact()` in place of their rule:** `aRuleWrittenOutsideThePackageIsAcceptedEverywhere`
   gave "Caught error … 25.0 dB per octave is not a whole number", and the equality test 2 issues.

**Decision.** The brief wanted "a conformer that records its argument". I used `SlopeAnsweringRounding` instead: a value
that holds the slope it expects, answering 3 for it and 1 for anything else. A conformer that records needs a reference
type, and that needs `@unchecked Sendable`, which the brief rules out (`Mutex` is iOS 18; the package is iOS 15).

**After D8.** The external package and the gallery passed (08:58–09:00).

**For WP-103.** D8 changed `Units/RollOff.swift` after fix-m1's D3. The re-verification of WP-103 (M1) reads the file
as D8 left it.

### D9: non-finite and extreme input at every entry

- **Audit A's gap:** the lens-N edge case "non-finite input" was not shown for WP-404, 408, 409, 412, 413, 418a, 418b,
  419, 421 and 430. WP-404 is in D5.
- **WP-430's trap.**

**What the code does now.**

- `SystemAnalysis.impulseResponse(count:)` and `stepResponse(count:)` refuse a count above 2²⁴ before anything is
  allocated (`count`): "a response has at most 16 777 216 samples (2²⁴), not N". A negative count keeps its own
  refusal. No public symbol is added: the check is a private helper.
- `FrequencyTransformation`'s band-pass and band-stop refuse a centre whose square is not a normal double (`center`).
  The centre must lie between about 1.5·10⁻¹⁵⁴ and 1.3·10¹⁵⁴ rad/s. Both cases and the Throws list say so.
- `IIRDesign` refuses band edges whose product is not a normal double (`response`): "the product of the band's edges,
  L and U rad/s, leaves the range of a double". The centre is `product.squareRoot()`, the same bits as before.
- `EllipticFunctions` gains a paragraph, **Domain.**, and a phrase on `degreeEquation`. There is no guard: its
  callers validate first.
- `iir-design-analog.md` gains a mitigation bullet on the range of the centre.

**Tests.** A new file, `ExtremeInputTests.swift`, with nine tests:

- `theEllipticEntriesRefuseOrDesign`;
- `theEllipticPrototypeRefusesOrDesigns`;
- `theLowPassAndHighPassTransformationsRefuseOrDesign`;
- `theBandTransformationsRefuseOrDesign`;
- `anAnalogDesignRefusesOrDesigns`;
- `aDigitalDesignRefusesOrDesigns`;
- `aRollOffInEveryUnitRefusesOrNamesAnOrder`;
- `aBandBoostRefusesOrDesigns`;
- `aResponseOfAnyCountIsATypedErrorOrSamples`.

They try NaN, ±∞, ±`greatestFiniteMagnitude`, ±`leastNonzeroMagnitude`, ±`leastNormalMagnitude` and ±0, and the
counts and orders `Int.max`, `Int.min`, 0 and −1. A non-finite value must be refused, naming its parameter. Any other
input must give a `DSPError` or values that are all finite.

Existing tests already cover the rest of the gap, so they are cited here:

- `invalidRipplesAndAttenuationsAreTypedErrors` (WP-409);
- `invalidTransformationsAreTypedErrors` (WP-412, 413);
- the failure cases of `IIRDesignTests` (WP-418a/b) and of `EqualizerTests` (WP-421).

**Seen failing.** Yes, three ways:

- **WP-430's trap,** run alone before the guard (09:12:57): "Crash: xctest". The crash log shows EXC_BAD_ACCESS
  (SIGSEGV) in `Array.init(repeating:count:)`, called from `SystemAnalysis.impulseResponse(count:)`. After the guard
  the same test passed alone, in a process of its own.
- **Before the band guards:**
  - centre 1e-200 "returned ZeroPoleGain(zeros: [… 0.0 + 0.0j, -0.0 + 0.0j, 0.0 + 0.0j], poles: [… -0.0 - 0.0j,
    -0.0 - 0.0j, 0.0 - 0.0j] …)": the images were 0;
  - centre 1e-155 returned inexact images, because its square is subnormal;
  - centres 1e200 and 1.4e154 gave "transformation: a zero or a pole of the result … beyond the range";
  - `IIRDesign` with (1e-200, 2e-200) gave "center: an angular frequency must be positive and finite, not 0.0", and
    with (1e200, 2e200) "… not inf".
- **The other eight tests before the guards:** six passed. `theBandTransformationsRefuseOrDesign` gave 16 issues, and
  `anAnalogDesignRefusesOrDesigns` 8.

**Decisions.**

- The `BandBoost` stage refuses a non-finite centre as `frequency`. That is Core's `Frequency.hertz(sampleRate:)`, the
  name every stage gives a `Frequency`, and the test expects it. Looked at, no change.
- `IIRDesign` passes `transformation` through for edges whose images overflow, as its documentation says. No change.
- **A toolchain trap**, new: a typed-throws function type stored in a generic container (an array of tuples) needs the
  iOS 18 runtime ("runtime support for typed throws function types is only available in iOS 18.0.0 or newer"). The
  test uses a static helper function instead.

### D10: the backlog

**A-NB1** (WP-402, A, N).

- `polynomial-roots.md:26` now says "(five of them outside the unit circle: |z| = 1.0325 twice, 1.0543 twice and
  1.0603)".
- **Checked without `mpmath`**, which no Python on this machine has. I install nothing, so I used the standard library
  (`.build/logs/fix-m4a/check_anb1.py`, with its output in `d10-anb1-check.txt` beside it):
  - an exact Schur–Cohn test in fractions: "11 roots inside the unit circle, 5 outside, none on it";
  - Aberth iteration in 130-digit decimals, from its own start circle. It converged after 12 iterations, with the
    largest |p(root)| at 2.1·10⁻¹²⁶. The moduli are 1.032510 twice, 1.054313 twice and 1.060285.

  The verifier's figures are confirmed. The check differs from the brief, which named `mpmath`.

**A-NB2** (WP-410, A, N). In `BesselPolynomialTests.stressTheRootsAreFarMoreAccurateThanTheirConditioningAllowsInDoublePrecision()`
(the name is kept):

- The line that multiplied both sides by κ now checks the forward error instead. Each root is compared with the golden
  `bessel-n25-delay` poles, matched by the best assignment, to 10⁻¹² relative. **Measured: 5.31·10⁻¹⁶.** The brief
  quoted WP-411's 1.3·10⁻¹⁴.
- The message is "a residual above 4ε: the root is not converged to working precision".
- **Seen failing.** Yes. With each root multiplied by 1 + 10⁻¹¹ there is 1 issue: "…leaves a relative deviation of
  1.0000550441339688e-11, which exceeds 1e-12". The 4ε residual line did not fail: a residual moves by δ/κ, which is
  the finding's point.

**A-NB5** (WP-418b, A, N). Documented, not refused.

- The new test `IIRDesignTests.theSectionsOfADesignAtTheEdgesOfTheBandAreAsAccurateAsTheirCoefficients()` holds each
  case of the table to twice its figure, and the zero-pole form to 10⁻⁸. It pins a documented limit, so no line is
  claimed.
- The figures, measured after D6:

  | Order | Edge | Error (brief) | Error (measured) |
  |---|---|---|---|
  | 8 | 10⁻³ Hz | −4.2·10⁻³ | −4.2206·10⁻³ |
  | 8 | 10⁻² Hz | 2.1·10⁻⁵ | 2.0648·10⁻⁵ |
  | 8 | 0.1 Hz | 8.2·10⁻⁷ | 8.1976·10⁻⁷ |
  | 8 | 1 Hz | 1.6·10⁻⁹ | 1.6288·10⁻⁹ |
  | 2 | 10⁻³ Hz | 2.18·10⁻³ | 2.1812·10⁻³ |
  | 16 | 10⁻³ Hz | 1.76·10⁻² | 1.7584·10⁻² |
  | 16 | 10⁻² Hz | 4.1·10⁻⁵ | 4.1330·10⁻⁵ |
  | 16 | 23 999.99 Hz | −7.5·10⁻⁴ | **−2.4382·10⁻⁸** |

  The zero-pole form is within 3.78·10⁻⁹ in every case.
- **A figure differs from the brief.** Near the Nyquist frequency the error is −2.44·10⁻⁸, not −7.5·10⁻⁴.
  - With D6's expanded section evaluation restored for this one test, that case gives −7.538073452084681·10⁻⁴, the
    brief's figure. The other cases do not move (`seen-d10-anb5-with-expanded-sections`).
  - So the brief's figure was the evaluation's, and D6 removed it. The brief's sentence "the cause is the rounding of
    the coefficients, not the evaluation" holds near 0 Hz only.
  - The documentation says this, in three places:
    - the "Known limit" of `IIRDesign.secondOrderSections`;
    - a paragraph in the documentation of `SecondOrderSections`;
    - a section, "## Known limit", in `iir-design-digital.md`, with the measured table and the −7.5·10⁻⁴ of the
      expanded evaluation.

**B-BL-3** (WP-414, Verifier B, lens T).

- The sentence of `TransferFunction.bilinear` is replaced by the brief's text. It stood at `Bilinear.swift:69–70` and,
  after D2's additions, now lies at 102–105.
- The new test `FrequencyTransformationTests.aNumeratorThatVanishesAtTwiceTheSampleRateComesBackOneCoefficientShorter`
  takes (s − 2)/(s + 1) at fs = 1. The denominator is [1, −1/3] and the numerator [−4/3]. The response against the
  analog zero-pole form, under the warping, is within 2.48·10⁻¹⁶ of the peak.
- It pins documented behaviour. The code did not change, so no line is claimed.

**B-BL-5** (WP-405, B, T).

- `Support.swift` gains `Golden.butterworth` (`buttap.json`).
- The new test `AnalogPrototypeTests.theButterworthPrototypeMatchesButtap()` covers the 20 cases. The poles are within
  2.48·10⁻¹⁶ and the gain within 0, against a bound of 10⁻⁹.
- **Seen failing.** Yes. With `poles[0] × (1 + 10⁻⁸)` there are 20 issues, for example "order-1 poles: … relative
  deviation of 9.99999993922529e-09, which exceeds 1e-09".

**Runs after D10.** The four suites passed, 54 tests. `ZTronDSPDesignTests` passed, 382 tests in 44 suites.

### Already fixed before this cycle: the evidence I saw today

- **B-1** (WP-402 and WP-410, B, T; blocking under §11.6, coverage below COV-3). `DoubleDouble.swift` was measured at
  100 % (76 of 76 lines), both by D0's coverage run (07:43) and by D11's (10:11). m9-coverage's test is still there:
  `CoverageDoubleDoubleTests.swift`, which covers `+ (DoubleDouble, Double)`. The file is unchanged since 5296abf, and
  I did not change it.
- **B-BL-1** (about `SystemKind`, WP-428b). `Scripts/docs.sh --audit` ends "docs: every public symbol is documented with
  its threading contract (VIS-2)", at 07:21 (D0) and at 09:39 (D11).
- **B-BL-2 and observation 1.** `Docs/API/spec-map.tsv:590` is now line 593, because D8 added three lines above it. It
  reads "ZTronDSPDesign · extension DSP.prewarpedAngularFrequency(hertz:sampleRate:) · CR-018 item 11 · an addition to
  the public surface that the change request names". CR-018 item 11 names the function, and says "Added 2026-11-18, after
  the second lens of WP-403, WP-414, WP-420 and WP-421 found the list incomplete (B-BL-2, B-BL-4)".
- **B-BL-4.** `spec-map.tsv:519` is now line 522: "ZTronDSPDesign · Bandwidth · CR-018 item 11 · …". CR-018 item 11
  lists `SecondOrderSections.Section` (as "a member of a type the specification names and leaves open") and `Bandwidth`.
- **A-NB8.** Line 3 of each of the nine notes refers to the currency rows and ends "(the supplement of 2026-11-18)":
  - rows 4 and 4a: `butterworth-prototype.md`, `chebyshev1-prototype.md`, `chebyshev2-prototype.md`;
  - rows 4 and 4b: `elliptic-functions.md`, `elliptic-prototype.md`;
  - rows 4 and 4c: `bessel-roots.md`, `bessel-prototype.md`;
  - rows 4 and 4a to 4c: `iir-design-analog.md`;
  - rows 3 and 3a: `section-pairing.md`.

  The register audit's line 175 says "A-NB8 (the currency coverage of this row) is resolved by the supplement of
  2026-11-18". D11.6 kept that sentence.

### The table

| Finding | Decision | Regression tests | Seen failing |
|---|---|---|---|
| A-1 | D7, the CR-030 addition | `RollOffTests.aDigitalSkirtFallsByTheSlopeOverTheGridOfCR030`, `aDigitalHighPassFallsByExactlyTheSlopeUpToOrder512` | Yes. fs/32 at every order: 81 issues, from order 24 on ("Butterworth 24 LP 44.1 kHz +0.50372 dB") |
| A-2 | D2 | `GainRangeTests.aDigitalLowPassKeepsItsGainToOrder512`, `aDigitalHighPassKeepsItsGainToOrder512`, `theGainIsTheSameToTheBitWhereTheRunningProductStaysInRange` | Yes. The plain running product: level 0.0 and 0.9999997610573249 |
| A-3 | D2 | `aGainThatNoDoubleHoldsIsRefusedWithItsSize`, `aSubnormalGainIsReturned`, `aValueNoDoubleHoldsIsRefusedWithWhatItIs`, `aDigitalDesignIsNotRefusedForAnAnalogGainItNeverReturns` | Yes. "expected a refusal naming transformation/system/order, got nil"; "refused (… about 10^379 …) where the reference … is .normal" |
| A-4 | D1 | `aMultipleRootHasTheLargestFiniteConditionAndARootAtTheOriginNone` (renamed), `everyConditionIsAFiniteNumber` | Yes. "→ inf" at 291, 293, 299, 312 |
| A-NB1 | D10.1 | none: a documentation line, checked by exact Schur–Cohn and by 130-digit Aberth | Not applicable: no code |
| A-NB2 | D10.2 | `BesselPolynomialTests.stressTheRootsAreFarMoreAccurateThanTheirConditioningAllowsInDoublePrecision` | Yes. "relative deviation of 1.0000550441339688e-11, which exceeds 1e-12" |
| A-NB3 | D4, graded blocking (NUM-1) | `RepresentationTests.everyFormRefusesValuesThatAreNotFinite`, `aZeroBeyondTheRangeIsRefusedAndTheCascadeStillHasAMargin` | Yes. 162 issues ("margin 0.5527864045000421, isStable true") and 18 issues |
| A-NB4 | D2 | `eachRefusalOfATransformationSaysWhatFailed` | Yes. One shared message: 4 issues |
| A-NB5 | D10.3, documented | `IIRDesignTests.theSectionsOfADesignAtTheEdgesOfTheBandAreAsAccurateAsTheirCoefficients` | It pins a limit, so no line is claimed. With D6's evaluation undone, the case near the Nyquist frequency gives −7.538·10⁻⁴, against a bound of 4.88·10⁻⁸ |
| A-NB6 | D6 | `EqualizerTests.property1HoldsOnTheSections` … `property4HoldsOnTheSections` | Yes. property 4: 1 274 issues, worst 1.132·10⁻⁸ dB |
| A-NB7 | D6, graded blocking (a result is wrong) | `LTISystemTests.theResponseBesideAPoleOnTheUnitCircleIsRight`, `aLongCascadeIsEvaluatedWithoutOverflow` | Yes. "1.7976931348623157e+308 + 0.0j, where -9.999999999999999e+17 - 999999999.9999999j is right" |
| A-NB8 | already fixed | none | The nine notes' line 3, and the register audit's line 175 |
| B-1 | already fixed (m9-coverage) | `CoverageDoubleDoubleTests` | `DoubleDouble.swift` at 100 % (76 of 76 lines), in D0 and in D11 |
| B-BL-1 | already fixed (m9-docs) | none | The line of `docs.sh --audit` |
| B-BL-2 | already fixed (CR-018 item 11) | none | `spec-map.tsv:593` (formerly :590) |
| B-BL-3 | D10.4 | `FrequencyTransformationTests.aNumeratorThatVanishesAtTwiceTheSampleRateComesBackOneCoefficientShorter` | A documentation fix: the test pins the behaviour, so no line is claimed |
| B-BL-4 | already fixed (CR-018 item 11) | none | `spec-map.tsv:522` (formerly :519) |
| B-BL-5 | D10.5 | `AnalogPrototypeTests.theButterworthPrototypeMatchesButtap` | Yes. 20 issues, "9.99999993922529e-09, which exceeds 1e-09" |
| Gap: FIX-4 for A-1 | D7 and the CR-030 addition | as A-1 | Yes, as A-1 |
| Gap: A-NB3's rating not argued | D4, graded blocking (NUM-1) | as A-NB3 | Yes, as A-NB3 |
| Gap: non-finite input not shown | D9, with WP-404 in D5 | `ExtremeInputTests`, nine tests | Yes. The trap crashed; before the guards, 16 and 8 issues |
| Gap: no edge case of the pairing | D5 | `SectionPairingTests.theEdgeCasesOfThePairing`, `aCoefficientBeyondTheRangeIsRefused`, `seededSystemsSurviveTheRoundTrip` | Yes, for the range check: 3 issues ("b2: inf"). The edge cases passed the first time |
| Gap: the precision choice not stated | D10.6 | none | Recorded below |
| Remark: the reports cite §11.4 | D10.6 | none | This report cites §11.6 |
| G-1 | D8 | Core: four tests. Design: `RollOffRoundingTests`, four tests. External: `aRoundingRuleOfItsOwnGivesTheNextEvenOrder` | Yes. Five mutations, including the trap at +∞ |
| G-2 | D10.6: checked, vacuous | none | Not applicable |
| Observation 1 | with B-BL-2 | none | Not applicable |
| Observation 2 | D0.2 and D11.5 | none | The coverage table in part 3 |
| Observation 3 | D4 | `LTISystemTests.anAnalogSystemIsJudgedByTheHalfPlane`, lines 130–132 (D0's line 129) | Yes. The verifier's mutation now fails at line 130 |
| Observation 4 | this report | none | The seen-failing lines are copied here and into the notes |
| N-1 | D3 (NaN), D4 (beyond range) | `RepresentationTests.aSectionWithSubnormalCoefficientsHasFiniteRoots`, `aZeroBeyondTheRangeIsRefusedAndTheCascadeStillHasAMargin` | Yes. "[nan + 0.0j, nan + 0.0j]"; "returned [-inf + 0.0j, -0.5 + 0.0j]" |
| N-2 | D5 | `SectionPairingTests.aCoefficientBeyondTheRangeIsRefused` | Yes. "returned SecondOrderSections(… b2: inf …)" |
| N-3 | D1 | `everyConditionIsAFiniteNumber` | Yes. "→ 0.0"; "0.0 where 0.5 was expected" |
| N-4 | D2 | `GainRangeTests.thePrewarpedFrequencyIsFiniteAtTheLargestSampleRate` | Yes. "1 Hz: element 0 is inf where 6.283185307179586 was expected" |
| N-5 | D4 | `RepresentationTests.theGainOfALongCascadeIsRefusedWhenNoDoubleHoldsIt` | Yes. "returned 0.0" |
| N-6 | D6 | `LTISystemTests.anAnalogResponseWhoseFactorsLeaveTheRangeIsRight` | Yes. "value is 1.7976931348623157e+308 where 1e+290 was expected" |
| WP-430's trap | D9 | `ExtremeInputTests.aResponseOfAnyCountIsATypedErrorOrSamples` | Yes. "Crash: xctest" (SIGSEGV in `Array.init(repeating:count:)`) before the guard; passed alone after it |

### The records of D10.6

**The precision choice of each of the 25 packages.** Design maths is `Double` (§6.1). WP-410's Bessel values are in
double-double, as mutation M8 of its report shows. Nothing is in `Float` before the realisation, which is M4b. A grep of
`Math/`, `Prototypes/`, `IIR/`, `Transformations/`, `Equalizers/` and `Systems/` finds `Float` only in
`Realization.swift`, `SystemAnalysis.swift` and `SystemAnalysis+MATLAB.swift`.

| Package | Precision |
|---|---|
| WP-401 | `Polynomial`: `Double` coefficients; evaluation by Horner's rule in `Double` or in `Complex` of `Double` |
| WP-402 | `Double` companion matrix (`dgebal`, `dhseqr`); the Newton polish evaluates p and p′ in double-double (`ExtendedHorner`); the conditions in `Double` |
| WP-403 | `Double` for every form. The sections' roots are in closed form in `Double`, scaled by powers of two (D3). The cascade's gain and a coefficient form's ratio are a scaled product, rounded once (D4) |
| WP-404 | `Double`: the pairing, and the coefficients of each section, checked against the range of a double (D5) |
| WP-405 | `Double` (Butterworth poles) |
| WP-406 | `Double` (Chebyshev I) |
| WP-407 | `Double` (Chebyshev II) |
| WP-408 | `Double` (complete integral, degree equation, inverse `sn` and `sc` by Landen) |
| WP-409 | `Double` (elliptic prototype) |
| WP-410 | Aberth steps in `Double`; the values of the polynomial in double-double (mutation M8 of WP-410-A); the acceptance residual evaluated in extended precision |
| WP-411 | `Double`, from WP-410's roots (the three normalisations) |
| WP-412 | `Double` roots; the gain a scaled product, rounded once (D2) |
| WP-413 | `Double` roots; the smaller image formed as `center² / larger`; the gain a scaled product (D2) |
| WP-414 | `Double`: the pre-warp as `2·(fs·tan(π·f/fs))`; the bilinear gain ratio a scaled product, rounded once (D2) |
| WP-415 | `Double` (Butterworth order estimate) |
| WP-416 | `Double` (Chebyshev I and II order estimate) |
| WP-417 | `Double` (elliptic order estimate, through WP-408) |
| WP-418a | `Double`; the analog gain carried as a scaled product from the transformation, rounded once (D2) |
| WP-418b | `Double` through the bilinear transform and the pairing. The sections' coefficients are `Double`. What the kernel runs is the realisation's choice (M4b) |
| WP-419 | `Double` (the roll-off value and its order rules) |
| WP-420 | `Double` (Cookbook peaking section and shelves) |
| WP-421 | `Double` ZPK, paired in `Double` (`SectionPairing`) |
| WP-428a | `Double` (zeros, poles and gain of every form; the cascade's gain a scaled product) |
| WP-429 | `Double`; each response a scaled running product, rounded once; the sections in factored form (D6) |
| WP-430 | The group delay in `Double`. The impulse and step responses are run by the realised kernels, so their samples are `Float`. That is by design (analysis and execution cannot disagree), and the realisation is M4b's |

**The rule of each blocking finding is §11.6, not §11.4.** §11.6 defines blocking. §11.4 only describes the two
verifiers.

| Finding | The §11.6 clause |
|---|---|
| A-1 | An acceptance statement of §4–§10 is violated: the digital skirt's row of §6.3.4, on CR-030's proposed reading |
| A-2 | A result is wrong: a gain of 0, or a level of 0.99999976 |
| A-3 (in part) | A result is wrong: an underflowed gain returned as a zero filter |
| A-4 | A numbered rule is violated: NUM-1, an infinite value returned |
| B-1 | Coverage is below COV-3 (92.11 % at the verification) |
| A-NB3 (regraded) | A numbered rule is violated: NUM-1 |
| A-NB7 (regraded) | A result is wrong |
| N-1, N-2, N-4 | A numbered rule is violated: NUM-1 |
| N-3, N-5, N-6 | A result is wrong |

**G-2** (audit B) was checked and is vacuous. The lens-A items it names belong to the five packages themselves (WP-403,
418a, 418b, 419, 428a), and nothing is missing:

- These packages add design values, not stages, so no decorator conformance applies (§5.5.2).
- WP-418b's strategy is the `FilterFamily` that WP-418a checked.
- WP-428a's `LTISystem` takes no options (API-6).

This cycle adds no options object. The new public types of D8 are strategy values, one per decision.

**Observation 2** (audit B): the coverage of the lens-A files, from D0 and D11.

| File | D0 | D11 |
|---|---|---|
| `ZeroPoleGain.swift` | 100 % (42/42) | 100 % (43/43) |
| `TransferFunction.swift` | 98.61 % (71/72; line 74) | 98.82 % (84/85; line 75) |
| `SecondOrderSections.swift` | 100 % (130/130) | 100 % (168/168) |
| `LTISystem.swift` | 100 % (115/115) | 100 % (160/160) |
| `IIRDesign.swift` | 100 % (70/70) | 100 % (84/84) |
| `RollOff.swift` (Core) | 100 % (69/69) | 100 % (94/94) |

## 3. Gates and totals

### The gates, with their exact final lines

Each gate of the table passed, with exit status 0, in D0 (07:21–07:34) and in D11 (09:39–09:51). The logs are
`.build/logs/fix-m4a/d0-<gate>.log` and `d11-<gate>.log`.

| Gate | D0 | D11 |
|---|---|---|
| `Scripts/docs.sh --audit` | docs: every public symbol is documented with its threading contract (VIS-2) | docs: every public symbol is documented with its threading contract (VIS-2) |
| `Scripts/lint-bans.sh` | lint-bans: clean (parts 1, 2, 3, 4; 612 files) | lint-bans: clean (parts 1, 2, 3, 4; 617 files) |
| `Scripts/check-dependency-graph.sh` | check-dependency-graph: the graph equals §4.2 (10 targets, 3 products, sources scanned) | the same |
| `Scripts/api-digest.sh --check` | api-digest: ZTronDSPUI references public symbols only | the same |
| `TMPDIR="$PWD/.build/tmp" Scripts/compile-fixtures.sh --build` | compile-fixtures: 8 valid fixtures compile, 141 invalid fixtures fail with their sentences | the same |
| `TMPDIR="$PWD/.build/tmp" Scripts/order-matrix.sh --check` | order-matrix: 57 stages on 21 domains, 142 cells accepted; the committed matrix is current | the same |
| `TMPDIR="$PWD/.build/tmp" Scripts/golden.sh --check` | golden: 11 golden MATLAB scripts pass the static check (Scripts/lib/matlab_check.py, MAT-2) | the same |
| `Scripts/check-function-effects.sh` | function effects: all checks passed | the same |
| `Scripts/check-registers.sh` | registers: 24 rows, 53 ALG packages, 52 notes (0 supplementary), 213 tests and 139 files checked: OK | the same, after D11.6 |
| `Scripts/ledger.sh --check` | ledger: 293 rows, consistent with §12 and §11 | the same. The ledger is untouched |
| `Scripts/tests/run-all.sh` | run-all: every self-test passed (1347 checks in 20 suites, 2 skipped: see above) | the same |
| `python3 Scripts/lib/extension_guide.py --check` | extension-guide: ExtensionGuide.md is what its template makes (39 blocks of compiled code) | … (40 blocks of compiled code) |
| `Scripts/external-parity.sh` | external-parity: passed | external-parity: passed |
| `Examples/ZTronDSPGallery/gallery.sh build` | `** TEST BUILD SUCCEEDED **` | `** TEST BUILD SUCCEEDED **` |

Notes on the gates:

- **`docs.sh --audit`.** Every module has 0 symbols without a comment of their own and 0 without a contract.
  `ZTronDSPCore` grew from 1 171 public symbols to 1 182, and the sources from 2 679 public declarations to 2 692.
- **`api-digest.sh --check`.** Its check 3 reads, in D11: "Docs/API/spec-map.tsv lists every public symbol of 10
  digests in 715 lines (558 at the specification, 157 at 12 change requests)". In D0 it was 712 lines, 555 of them at
  the specification.
- **`golden.sh --check`.** Its other line, "207 files of 29 generators match the manifest", is the same in D0 and D11.
  No golden value changed.
- **The external package.** Its test step ran 117 tests in D11, against 116 in D0; D8 added one. It has the same three
  known issues as in D0: twice `theProbeCountsWhatAnAllocatingStageDoes()`, and once `theGainAgainstTheStockGain()`.
- **Not run.** `check-perf-annotations.sh` and `check-disassembly.sh` are fix-m1's and concern real-time leaf loops. No
  decision of this brief touches one. The two `try` that D4 added to `Realization.swift` sit outside any such loop:
  - line 107 is in `singleVersusDoubleDeviation(accelerated:channelCount:blockFrames:)`, which runs on the control or
    background context;
  - line 240 is in `FilterLowering.emit`, which runs on the control context (REAL-3).

### The tests, D0 and D11

These are the "Test run with" lines of `Scripts/xc.sh test` (Debug) and `ZTD_CONFIG=Release Scripts/xc.sh test`. All
four runs ended `** TEST EXECUTE SUCCEEDED **`.

| Target | D0 Debug | D0 Release | D11 Debug | D11 Release |
|---|---|---|---|---|
| ZTronDSPUITests | 278 tests / 19 suites | 278 / 19 | 278 / 19 | 278 / 19 |
| ZTronDSPTests | 20 / 5 | 20 / 5 | 20 / 5 | 20 / 5 |
| ZTronDSPTestingTests | 55 / 8, 3 known issues | 55 / 8, 3 known issues | 55 / 8, 3 known issues | 55 / 8, 3 known issues |
| ZTronDSPMetalTests | 119 / 12 | 119 / 12 | 119 / 12 | 119 / 12 |
| ZTronDSPIOTests | 134 / 13 | 134 / 13 | 134 / 13 | 134 / 13 |
| ZTronDSPDesignTests | 339 / 41 | 339 / 41 | **384 / 44** | **384 / 44** |
| ZTronDSPCoreTests | 557 / 62 | 557 / 62 | **561 / 62** | **561 / 62** |
| ZTronDSPAnalysisTests | 433 / 41 | 433 / 41 | 433 / 41 | 433 / 41 |
| CZTronDSPTests | 232 / 31 | 232 / 31 | 232 / 31 | 232 / 31 |
| **Total** | 2 167 | 2 167 | **2 216** | **2 216** |

The D11 runs took 09:50:52–09:54:13 (Debug) and 09:54:13–09:56:28 (Release).

**Every test of D0 still runs.** The diff removes one `@Test` line: the rename of D1. The other targets' counts are
unchanged, and the added tests account for the whole difference.

| Decision | Tests added | Where |
|---|---|---|
| D1 | 1 | Design (and the one rename) |
| D2 | 10 | Design |
| D3 | 1 | Design |
| D4 | 3 | Design |
| D5 | 3 | Design |
| D6 | 7 | Design: 3 in LTISystemTests, 4 in EqualizerTests |
| D7 | 2 | Design |
| D8 | 4 + 4 + 1 | Design, Core, and the external package |
| D9 | 9 | Design |
| D10 | 3 | Design |
| D11.5 | 2 | Design |

That is 45 in Design, 4 in Core and 1 in the external package.

**Three runs in a row of each target,** each in its own process. D0 asks for no such runs, so these figures are D11's
alone. The commands were `Scripts/xc.sh test <Target>`, then
`Scripts/xc.sh test-only <Target>` twice. All twelve runs ended `** TEST EXECUTE SUCCEEDED **`.

| Run | Design, Debug | Core, Debug | Design, Release | Core, Release |
|---|---|---|---|---|
| 1 | 384 / 44 passed (57.9 s) | 561 / 62 passed (9.2 s) | 384 / 44 passed (1.97 s) | 561 / 62 passed (4.70 s) |
| 2 | 384 / 44 passed (60.9 s) | 561 / 62 passed (9.4 s) | 384 / 44 passed (1.75 s) | 561 / 62 passed (4.81 s) |
| 3 | 384 / 44 passed (60.7 s) | 561 / 62 passed (9.4 s) | 384 / 44 passed (1.68 s) | 561 / 62 passed (5.07 s) |

**Flaky tests:** none seen. No test failed in any run of D0, of the decisions, or of D11, except under the mutations
recorded in part 2.

### Coverage (COV-3), D0 and D11

Measured by `ZTD_CI_CHANGED_FILES=.build/logs/fix-m4a/touched.txt Scripts/ci.sh --gate 5 --gate 6`. D11 added
`ScaledProduct.swift` to the list.

- **D0** (07:34–07:43): "ci: FAILED". Gate 6 failed on two files that were already below 97.5 % before any change:
  `ResponseCore.swift` and `ResponseStages.swift`.
- **D11** (10:03–10:11): "ci: no gate failed".
  - Gate 5 passed: the tests in Debug, the gallery's hosted suites with no known issue, and the allocation-audit tests
    in Release (7 filters).
  - Gate 6 passed: "coverage-gate: pass (changed-files)".
- **Aggregate:**
  - all: 99.55 % (25 825 of 25 941) in D0, 99.60 % (26 113 of 26 217) in D11;
  - `ZTronDSPDesign`: 98.70 % (4 703 of 4 765) in D0, 98.98 % (4 965 of 5 016) in D11;
  - `ZTronDSPCore`: 99.70 % (8 535 of 8 561) in D0, 99.70 % (8 560 of 8 586) in D11.

| File | D0 | D11 | Lines not run in D11 |
|---|---|---|---|
| `Math/PolynomialRootFinder.swift` | 100 % (114/114) | 100 % (121/121) | |
| `Math/QuadraticRoots.swift` | 100 % (31/31) | 100 % (33/33) | |
| `Math/DoubleDouble.swift` (B-1) | 100 % (76/76) | 100 % (76/76) | |
| `Math/ScaledProduct.swift` (new) | none | 100 % (83/83) | |
| `Transformations/Bilinear.swift` | 98.92 % (92/93) | 99.06 % (105/106) | 166 |
| `Transformations/FrequencyTransformation.swift` | 100 % (74/74) | 100 % (92/92) | |
| `Prototypes/AnalogPrototype.swift` | 98.94 % (187/189) | 100 % (189/189) | |
| `Prototypes/BesselPolynomial.swift` | 100 % (86/86) | 100 % (86/86) | |
| `Prototypes/EllipticFunctions.swift` | 100 % (110/110) | 100 % (110/110) | |
| `IIR/IIRDesign.swift` | 100 % (70/70) | 100 % (84/84) | |
| `Systems/SecondOrderSections.swift` | 100 % (130/130) | 100 % (168/168) | |
| `Systems/ZeroPoleGain.swift` | 100 % (42/42) | 100 % (43/43) | |
| `Systems/TransferFunction.swift` | 98.61 % (71/72) | 98.82 % (84/85) | 75 |
| `Systems/LTISystem.swift` | 100 % (115/115) | 100 % (160/160) | |
| `Systems/SectionPairing.swift` | 98.80 % (82/83) | 98.88 % (88/89) | 127 |
| `Systems/SystemAnalysis.swift` | 98.29 % (230/234) | 98.74 % (235/238) | 323, 340, 489 |
| `Systems/SystemElements.swift` | 97.70 % (212/217) | 97.70 % (212/217) | 34, 358, 393, 510, 526 |
| `Systems/Realization.swift` | 98.18 % (162/165) | 98.19 % (163/166) | 192, 246, 272 |
| `Equalizers/EqualizerDesign.swift` | 99.32 % (147/148) | 100 % (148/148) | |
| `Stages/ResponseCore.swift` | **97.33 % (146/150), FAIL** | 98.69 % (151/153) | 110, 115 |
| `Stages/ResponseStages.swift` | **97.25 % (177/182), FAIL** | 100 % (182/182) | |
| `Stages/EqualizerStages.swift` | 100 % (150/150) | 100 % (153/153) | |
| `Stages/Fluent.swift` | 100 % (117/117) | 100 % (117/117) | |
| `ZTronDSPCore/Units/RollOff.swift` | 100 % (69/69) | 100 % (94/94) | |

The paths are under `Sources/ZTronDSPDesign/` unless named. Every file is at 97.5 % or more. The lines still not run:

- **`ResponseCore.swift:110` and `:115`**, formerly 104 and 109 ("the stage has no FIR design method", "the stage has no
  filter family"). They cannot be reached:
  - the internal initialisers box a method with `isFIR = true` and a family with `isFIR = false`;
  - the private initialiser copies both from an existing core.

  They guard that invariant.
- **D0's other uncovered lines are reached now.**
  - `ResponseCore.swift`: D0's lines 125 and 141, now 131 and 147 ("a length is not a way to size an IIR filter", "an
    order is not a way to size an FIR filter"). `ResponseValueTests.aCoreSizedForTheOtherKindOfFilterIsRefused`
    reaches them.
  - `ResponseStages.swift`: D0's lines 410, 821–823 and 836.
    `ResponseValueTests.theHighPassAndTheBandStopAreElementsOfASystemAsTheOthersAre` reaches them.
- **The others were not run in D0 either.** They are the same guards, moved by the edits:
  - `Bilinear.swift:166` and `TransferFunction.swift:75`: "the transfer function has no root finder";
  - `SectionPairing.swift:127`;
  - `SystemAnalysis.swift:323`, `:340` and `:489`, formerly 306, 326 and 475;
  - `SystemElements.swift`: D4 added only two `try` there;
  - `Realization.swift:192`, `:246` and `:272`: the brief forbids changing the realisation beyond its named lines.

  D4 removed one of D0's uncovered lines: D0's `SystemAnalysis.swift:323` ("every coefficient of a cascade must be
  finite"). `SecondOrderSections.zeroPoleGain()` now throws in its place.

### The digest (D11.1)

`Scripts/xc.sh build`, then `Scripts/api-digest.sh --update` ("10 digests written to Docs/API"), then
`git diff Docs/API`. The diff holds exactly the lines the brief expects, plus two that D8's own design gives: the
`public init()` of `NearestRollOffRounding` and of `UpwardRollOffRounding` (brief, lines 1151–1152), which D11.1's list
does not name. The fifteen `conformance` lines follow from the brief's declarations
`public struct …: RollOffRounding`: the protocol refines `Hashable` and `Sendable`, which bring `Equatable` and
`SendableMetatype`. Nothing else changed, and the eight other digests did not change at all.

- **Removed** (ZTronDSPCore):
  - `enum RollOffRounding`;
  - its cases `exact(relativeTolerance:)`, `nearest` and `up`.
- **Added** (ZTronDSPCore):
  - `protocol RollOffRounding : Hashable, Sendable`, with `order(for:)`;
  - `struct ExactRollOffRounding`, with `init(relativeTolerance:)`, `relativeTolerance` and `order(for:)`;
  - `struct NearestRollOffRounding`, with `init()` and `order(for:)`;
  - `struct UpwardRollOffRounding`, with `init()` and `order(for:)`;
  - the static members `RollOffRounding.exact(relativeTolerance:)`, `.nearest` and `.up`;
  - each struct's conformances: `RollOffRounding`, `Equatable`, `Hashable`, `Sendable`, `SendableMetatype`.
- **Changed** (ZTronDSPCore): `RollOff.order(rounding:)` now takes `some RollOffRounding = .exact()`.
- **Changed** (ZTronDSPDesign):
  - the twelve signatures of D8 now take `rounding: some RollOffRounding = .exact()`:
    - the initialisers `IIRDesign.init(_:_:rollOff:rounding:domain:)`, `LowPass`, `HighPass`, `BandPass`, `BandStop` and
      `BandBoost`;
    - `EqualizerDesign.bandBoost(center:gain:bandwidth:rollOff:rounding:sampleRate:)`;
    - the `Pipeline` modifiers `lowPass`, `highPass`, `bandPass`, `bandStop` and `bandBoost`;
  - `SecondOrderSections.zeros`, `.poles`, `.gain` and `.stabilityMargin` are now `{ get throws(DSPError) }`;
  - `SecondOrderSections.zeroPoleGain()` now `throws(DSPError)`.
- **`spec-map.tsv`:** D8's three lines.

`Scripts/api-digest.sh --check` then passed, check 3 included.

`git diff -U0 Docs/API/ZTronDSPCore.txt`, changed lines:

```diff
+conformance            ExactRollOffRounding : RollOffRounding
+conformance            ExactRollOffRounding : Swift.Equatable
+conformance            ExactRollOffRounding : Swift.Hashable
+conformance            ExactRollOffRounding : Swift.Sendable
+conformance            ExactRollOffRounding : Swift.SendableMetatype
+conformance            NearestRollOffRounding : RollOffRounding
+conformance            NearestRollOffRounding : Swift.Equatable
+conformance            NearestRollOffRounding : Swift.Hashable
+conformance            NearestRollOffRounding : Swift.Sendable
+conformance            NearestRollOffRounding : Swift.SendableMetatype
+conformance            UpwardRollOffRounding : RollOffRounding
+conformance            UpwardRollOffRounding : Swift.Equatable
+conformance            UpwardRollOffRounding : Swift.Hashable
+conformance            UpwardRollOffRounding : Swift.Sendable
+conformance            UpwardRollOffRounding : Swift.SendableMetatype
-swift.enum             RollOffRounding : enum RollOffRounding
-swift.enum.case        RollOffRounding.exact(relativeTolerance:) : case exact(relativeTolerance: Double = 0.02)
-swift.enum.case        RollOffRounding.nearest : case nearest
-swift.enum.case        RollOffRounding.up : case up
+swift.init             ExactRollOffRounding.init(relativeTolerance:) : init(relativeTolerance: Double = 0.02)
+swift.init             NearestRollOffRounding.init() : init()
+swift.init             UpwardRollOffRounding.init() : init()
+swift.method           ExactRollOffRounding.order(for:) : func order(for rollOff: RollOff) throws(DSPError) -> Int
+swift.method           NearestRollOffRounding.order(for:) : func order(for rollOff: RollOff) throws(DSPError) -> Int
-swift.method           RollOff.order(rounding:) : func order(rounding: RollOffRounding = .exact()) throws(DSPError) -> Int
+swift.method           RollOff.order(rounding:) : func order(rounding: some RollOffRounding = .exact()) throws(DSPError) -> Int
+swift.method           RollOffRounding.order(for:) : func order(for rollOff: RollOff) throws(DSPError) -> Int
+swift.method           UpwardRollOffRounding.order(for:) : func order(for rollOff: RollOff) throws(DSPError) -> Int
+swift.property         ExactRollOffRounding.relativeTolerance : let relativeTolerance: Double
+swift.protocol         RollOffRounding : protocol RollOffRounding : Hashable, Sendable
+swift.struct           ExactRollOffRounding : struct ExactRollOffRounding
+swift.struct           NearestRollOffRounding : struct NearestRollOffRounding
+swift.struct           UpwardRollOffRounding : struct UpwardRollOffRounding
+swift.type.method      RollOffRounding.exact(relativeTolerance:) : static func exact(relativeTolerance: Double = 0.02) -> ExactRollOffRounding
+swift.type.property    RollOffRounding.nearest : static var nearest: NearestRollOffRounding { get }
+swift.type.property    RollOffRounding.up : static var up: UpwardRollOffRounding { get }
```

`git diff -U0 Docs/API/ZTronDSPDesign.txt`, changed lines:

```diff
-swift.init             BandBoost.init(center:gain:bandwidth:rollOff:rounding:isActive:) : init(center: Frequency, gain: Amplification, bandwidth: Bandwidth, rollOff: RollOff, rounding: RollOffRounding = .exact(), isActive: some ActivationSource = .active)
+swift.init             BandBoost.init(center:gain:bandwidth:rollOff:rounding:isActive:) : init(center: Frequency, gain: Amplification, bandwidth: Bandwidth, rollOff: RollOff, rounding: some RollOffRounding = .exact(), isActive: some ActivationSource = .active)
-swift.init             BandPass.init(_:from:to:rollOff:rounding:isActive:) : init(_ family: some FilterFamily, from: Frequency, to: Frequency, rollOff: RollOff, rounding: RollOffRounding = .exact(), isActive: some ActivationSource = .active)
+swift.init             BandPass.init(_:from:to:rollOff:rounding:isActive:) : init(_ family: some FilterFamily, from: Frequency, to: Frequency, rollOff: RollOff, rounding: some RollOffRounding = .exact(), isActive: some ActivationSource = .active)
-swift.init             BandStop.init(_:from:to:rollOff:rounding:isActive:) : init(_ family: some FilterFamily, from: Frequency, to: Frequency, rollOff: RollOff, rounding: RollOffRounding = .exact(), isActive: some ActivationSource = .active)
+swift.init             BandStop.init(_:from:to:rollOff:rounding:isActive:) : init(_ family: some FilterFamily, from: Frequency, to: Frequency, rollOff: RollOff, rounding: some RollOffRounding = .exact(), isActive: some ActivationSource = .active)
-swift.init             HighPass.init(_:cutoff:rollOff:rounding:isActive:) : init(_ family: some FilterFamily, cutoff: Frequency, rollOff: RollOff, rounding: RollOffRounding = .exact(), isActive: some ActivationSource = .active)
+swift.init             HighPass.init(_:cutoff:rollOff:rounding:isActive:) : init(_ family: some FilterFamily, cutoff: Frequency, rollOff: RollOff, rounding: some RollOffRounding = .exact(), isActive: some ActivationSource = .active)
-swift.init             IIRDesign.init(_:_:rollOff:rounding:domain:) : init(_ family: some FilterFamily, _ response: FilterResponse, rollOff: RollOff, rounding: RollOffRounding = .exact(), domain: IIRDesign.Domain) throws(DSPError)
+swift.init             IIRDesign.init(_:_:rollOff:rounding:domain:) : init(_ family: some FilterFamily, _ response: FilterResponse, rollOff: RollOff, rounding: some RollOffRounding = .exact(), domain: IIRDesign.Domain) throws(DSPError)
-swift.init             LowPass.init(_:cutoff:rollOff:rounding:isActive:) : init(_ family: some FilterFamily, cutoff: Frequency, rollOff: RollOff, rounding: RollOffRounding = .exact(), isActive: some ActivationSource = .active)
+swift.init             LowPass.init(_:cutoff:rollOff:rounding:isActive:) : init(_ family: some FilterFamily, cutoff: Frequency, rollOff: RollOff, rounding: some RollOffRounding = .exact(), isActive: some ActivationSource = .active)
-swift.method           Pipeline.bandBoost(center:gain:bandwidth:rollOff:rounding:isActive:) : func bandBoost(center: Frequency, gain: Amplification, bandwidth: Bandwidth, rollOff: RollOff, rounding: RollOffRounding = .exact(), isActive: some ActivationSource = .active) -> Pipeline<Input, Output>   [extends ZTronDSPCore]
+swift.method           Pipeline.bandBoost(center:gain:bandwidth:rollOff:rounding:isActive:) : func bandBoost(center: Frequency, gain: Amplification, bandwidth: Bandwidth, rollOff: RollOff, rounding: some RollOffRounding = .exact(), isActive: some ActivationSource = .active) -> Pipeline<Input, Output>   [extends ZTronDSPCore]
-swift.method           Pipeline.bandPass(_:from:to:rollOff:rounding:isActive:) : func bandPass(_ family: some FilterFamily, from: Frequency, to: Frequency, rollOff: RollOff, rounding: RollOffRounding = .exact(), isActive: some ActivationSource = .active) -> Pipeline<Input, Output>   [extends ZTronDSPCore]
+swift.method           Pipeline.bandPass(_:from:to:rollOff:rounding:isActive:) : func bandPass(_ family: some FilterFamily, from: Frequency, to: Frequency, rollOff: RollOff, rounding: some RollOffRounding = .exact(), isActive: some ActivationSource = .active) -> Pipeline<Input, Output>   [extends ZTronDSPCore]
-swift.method           Pipeline.bandStop(_:from:to:rollOff:rounding:isActive:) : func bandStop(_ family: some FilterFamily, from: Frequency, to: Frequency, rollOff: RollOff, rounding: RollOffRounding = .exact(), isActive: some ActivationSource = .active) -> Pipeline<Input, Output>   [extends ZTronDSPCore]
+swift.method           Pipeline.bandStop(_:from:to:rollOff:rounding:isActive:) : func bandStop(_ family: some FilterFamily, from: Frequency, to: Frequency, rollOff: RollOff, rounding: some RollOffRounding = .exact(), isActive: some ActivationSource = .active) -> Pipeline<Input, Output>   [extends ZTronDSPCore]
-swift.method           Pipeline.highPass(_:cutoff:rollOff:rounding:isActive:) : func highPass(_ family: some FilterFamily, cutoff: Frequency, rollOff: RollOff, rounding: RollOffRounding = .exact(), isActive: some ActivationSource = .active) -> Pipeline<Input, Output>   [extends ZTronDSPCore]
+swift.method           Pipeline.highPass(_:cutoff:rollOff:rounding:isActive:) : func highPass(_ family: some FilterFamily, cutoff: Frequency, rollOff: RollOff, rounding: some RollOffRounding = .exact(), isActive: some ActivationSource = .active) -> Pipeline<Input, Output>   [extends ZTronDSPCore]
-swift.method           Pipeline.lowPass(_:cutoff:rollOff:rounding:isActive:) : func lowPass(_ family: some FilterFamily, cutoff: Frequency, rollOff: RollOff, rounding: RollOffRounding = .exact(), isActive: some ActivationSource = .active) -> Pipeline<Input, Output>   [extends ZTronDSPCore]
+swift.method           Pipeline.lowPass(_:cutoff:rollOff:rounding:isActive:) : func lowPass(_ family: some FilterFamily, cutoff: Frequency, rollOff: RollOff, rounding: some RollOffRounding = .exact(), isActive: some ActivationSource = .active) -> Pipeline<Input, Output>   [extends ZTronDSPCore]
-swift.method           SecondOrderSections.zeroPoleGain() : func zeroPoleGain() -> ZeroPoleGain
+swift.method           SecondOrderSections.zeroPoleGain() : func zeroPoleGain() throws(DSPError) -> ZeroPoleGain
-swift.property         SecondOrderSections.gain : var gain: Double { get }
-swift.property         SecondOrderSections.poles : var poles: [Complex] { get }
+swift.property         SecondOrderSections.gain : var gain: Double { get throws(DSPError) }
+swift.property         SecondOrderSections.poles : var poles: [Complex] { get throws(DSPError) }
-swift.property         SecondOrderSections.stabilityMargin : var stabilityMargin: Double { get }
-swift.property         SecondOrderSections.zeros : var zeros: [Complex] { get }
+swift.property         SecondOrderSections.stabilityMargin : var stabilityMargin: Double { get throws(DSPError) }
+swift.property         SecondOrderSections.zeros : var zeros: [Complex] { get throws(DSPError) }
-swift.type.method      EqualizerDesign.bandBoost(center:gain:bandwidth:rollOff:rounding:sampleRate:) : static func bandBoost(center: Double, gain: Amplification, bandwidth: Bandwidth, rollOff: RollOff, rounding: RollOffRounding = .exact(), sampleRate: Double) throws(DSPError) -> EqualizerDesign
+swift.type.method      EqualizerDesign.bandBoost(center:gain:bandwidth:rollOff:rounding:sampleRate:) : static func bandBoost(center: Double, gain: Amplification, bandwidth: Bandwidth, rollOff: RollOff, rounding: some RollOffRounding = .exact(), sampleRate: Double) throws(DSPError) -> EqualizerDesign
```

`git diff -U0 Docs/API/spec-map.tsv`, changed lines:

```diff
+ZTronDSPCore	ExactRollOffRounding	§5.3	the type of a stock `RollOffRounding` value
+ZTronDSPCore	NearestRollOffRounding	§5.3	the type of a stock `RollOffRounding` value
+ZTronDSPCore	UpwardRollOffRounding	§5.3	the type of a stock `RollOffRounding` value
```

### After the report was placed: the quick gates again, and the clean-up (D11.7)

- **The quick gates.** At 10:19, with the report in the tree, four gates were run again. Each exited 0, and the logs are
  `.build/logs/fix-m4a/final-*.log`:

  | Gate | Final line |
  |---|---|
  | `Scripts/lint-bans.sh` | lint-bans: clean (parts 1, 2, 3, 4; 617 files) |
  | `Scripts/docs.sh --audit` | docs: every public symbol is documented with its threading contract (VIS-2) |
  | `Scripts/ledger.sh --check` | ledger: 293 rows, consistent with §12 and §11 |
  | `Scripts/check-registers.sh` | registers: 24 rows, 53 ALG packages, 52 notes (0 supplementary), 213 tests and 139 files checked: OK |

- **The simulator.** My runs booted `ztdsp-27` (36C3875A-8282-49E1-A35A-79475BF8FA22), and it is shut down
  (`xcrun simctl shutdown`, exit 0).
  - `ztdsp-27-fixm4a` was neither used nor deleted.
  - No other simulator was touched.
- **Deleted.** Everything below was born today after 07:13, from my runs:
  - `.build/ci` and `.build/ci-gallery` (`ci.sh`);
  - `.build/gallery` (`gallery.sh build`);
  - `.build/xcode-effects` (`check-function-effects.sh`);
  - `.build/tmp/fix-m4a`;
  - 2 445 `TemporaryDirectory.*` folders and 8 lock files in `.build/tmp`.

  The disk went from 87 GiB free to 91 GiB.
- **Kept:**
  - `.build/xcode`, which the next agent reuses;
  - `.build/ci-results`, which holds D11's coverage bundle;
  - `.build/external-parity`, which is older than this cycle;
  - the 6 663 older `TemporaryDirectory.*` folders, which are not mine;
  - `.build/logs/fix-m4a`, the evidence. `check_anb1.py` and the crash log of D9's trap (`d9-crash/`) were copied there
    first.
- **Git.**
  - `git status --short` shows the 58 paths of part 1: 57 of the work, and this report.
  - Nothing is staged or stashed.
  - `HEAD` is 9c4b6f0.

## 4. What is open

### Not done, and why

- **COV-3 of the two external-package files is not measured.** These are `ExternalLowPass.swift`, whose only change
  is one `try`, and the new `EvenOrderRounding.swift`.
  - `Scripts/external-parity.sh` builds with coverage off (line 156, `-enableCodeCoverage NO`).
  - D0.2's measurement covers this package's targets only, and I change no script.
  - The external package's own tests exercise both files: the stock-twin tests for the low-pass, and
    `DesignExampleTests.aRoundingRuleOfItsOwnGivesTheNextEvenOrder` for the rounding. Both passed in D11
    ("external-parity: passed").
- **No COV-3 item is open.** Every touched file is at 97.5 % or more. The lines still not run are guards
  that no test reaches, and part 3 names each one with its reason. Two of them, `ResponseCore.swift:110` and
  `:115`, cannot be reached at all. The others were not run in D0 either.
- **A-NB1 was checked with the standard library, not with `mpmath`**, which is not installed. See D10.1.
- **CR-038 was not filed.** Some figures of the brief differ from mine. None is a statement about the specification
  that proved wrong, and each difference is reported where it occurs:
  - D7: the identity, the constant and the frontier;
  - D8: the trap at +∞;
  - D10: A-NB2 and A-NB5.

### Differences from the brief

1. **D7, CR-030.**
   - The identity holds to 1.4·10⁻¹² dB, where the brief says 5.7·10⁻¹³.
   - The formula gives about 21.43/c² (2.1715·π²), where the brief says 21.42/c².
   - The smallest constant that holds is 6.62, from the exact formula; the brief's 6.61 comes from the approximation.
   - The band-pass frontier is refined to 71/75 (Butterworth) and 67/70 (Chebyshev I).
   - The worst figure above order 23 is named: Chebyshev I, order 25, low-pass.
   - The three rates agree to 2.8·10⁻¹³ dB.

   The CR-030 addition carries my figures.
2. **D8.** `NearestRollOffRounding` without `checkedOrders()` traps at +∞, not at NaN. NaN fails `nearest >= 1`
   first.
3. **D8.** The brief's "conformer that records its argument" is `SlopeAnsweringRounding`, a value. The reason is in
   D8.
4. **D10.2.** The forward error of the Bessel roots is 5.31·10⁻¹⁶. The brief quoted WP-411's 1.3·10⁻¹⁴.
5. **D10.3.** The A-NB5 figure near the Nyquist frequency is −2.44·10⁻⁸ after D6, not −7.5·10⁻⁴. The brief's figure
   is that of the expanded evaluation, reproduced as −7.538·10⁻⁴ with it restored. So the brief's "the cause is the
   rounding of the coefficients" holds near 0 Hz only. The documentation says so.
6. **D10.4.** The sentence that the brief places at `Bilinear.swift:69–70` lies at 102–105, after D2's additions.
7. **D9.** A new toolchain trap: a typed-throws function type stored in a generic container needs the iOS 18 runtime.
8. **D6.** A trailing zero coefficient now cancels a pole at the origin, in an analog section with b2 = 0 = a2.
9. **D5.** The response figure of the seeded round trip is 1.108·10⁻¹⁴ at D5 and 1.068·10⁻¹⁴ after D6's factored
   evaluation.

### Behaviour that changes beyond its finding

These are the brief's:

- Gains that were 0 are refused or come right.
- The sections' members throw.
- The sections' response changes in its last bits.
- A group delay of NaN coefficients is a typed error.
- An impulse response has a limit.
- A centre's range is stated.

And these I found:

- **An analog band with an edge of 5·10⁻³²⁴ rad/s used to design.** The product of its edges is subnormal, so it is
  now refused (`response`).
- **The digital bands at a sample rate of `greatestFiniteMagnitude`, or with an edge of 5·10⁻³²⁴ Hz,** used to be
  refused as `center` ("an angular frequency must be positive and finite, not 0.0"). They are now refused as
  `response`, for example "the product of the band's edges, 3.4951378437904596e-305 and 1.3980551375161838e-304 rad/s,
  leaves the range of a double".
- **A band transformation with a centre whose square is subnormal** (1e-155) used to return inexact images. It is now
  refused (`center`).
- **The roll-off.**
  - A stage that asks for a slope stores the order; two such stages are equal when their orders are.
  - `.exact` refuses a tolerance that is not finite or is negative.
  - An order outside 1 … 4 096 is refused as `rounding`.
  - `.nearest` called directly no longer traps.

No test of another target expected the old behaviour. Every target passed after D2, D4, D6 and D11.

### Seen, not in this cycle

- **`RollOff`'s conversions overflow.** `.decibelsPerDecade(1e308).decibelsPerOctave` is ∞ (WP-103, M1).
- **`roundOffNoiseGain` and `singleVersusDoubleDeviation` can return `.infinity`.** They are at
  `SystemAnalysis.swift:258` and `:504`, formerly :241 and :490 (M4b).
- **The lowering narrows a subnormal spread gain to `Float`** (`FilterLowering.emit`, M4b).
- **`spreadingGain()` forms its own products of the section gains** (M4b).
- **`TransferFunction.frequencyResponse` evaluates by Horner's rule.** Where the response is finite but a partial
  value overflows, it reports the largest finite magnitude (*measured*, probe 2). It is left: the designs are made,
  paired and run in the zero-pole form and as sections, not as coefficient lists.
- **The group delay next to a pole on the unit circle is ill-conditioned in every form** (D6). It is documented.
- **D8 changed `Units/RollOff.swift` after fix-m1,** for the re-verification of WP-103.
- **The scheme path's refusal of an extreme edge** (found in D9; WP-415 and WP-418c, no decision of this brief).
  - The case: a pass-band edge of 5·10⁻³²⁴ rad/s (analog), or of 5·10⁻³²⁴ or 2.2·10⁻³⁰⁸ Hz (digital), with the stop
    band at 1.5 times the edge.
  - What it gives: "selectivity: the stop band must begin beyond the pass band: the selectivity is inf, not above 1".
  - What is wrong: it is a typed error, so D9's rule holds. But the reason is false, and the parameter is not one the
    initialiser has.
  - The cause: the generic mapping `FilterOrderStrategy.minimumOrder` → `FilterOrderMapping.requireSelectivity`. A fix
    needs a decision for all four responses, the band-stop minimiser included.

## 5. Change requests and decisions

No new change request was filed, so CR-038 stays free. Two existing ones were changed. Their status is still
`Proposed` (CR-029: `| Status | Proposed |`; CR-030: `| Status | Proposed |`), and the rest of their text is untouched.

### CR-030: the addition, word for word (after "Evidence")

```markdown
## Addition of fix cycle 1 of M4a (2026-11-29): the constant 7 confirmed

Measured by `RollOffTests.aDigitalSkirtFallsByTheSlopeOverTheGridOfCR030` over Butterworth, Chebyshev I
(1 dB) and the three Bessel normalisations; orders 1, 2, 3, 4, 8, 16, 23, 24, 25, 32, 64, 128, 256 and
512 (Bessel up to 25, its largest order); 44.1, 48 and 96 kHz; the low-pass and the upper skirt of a
band-pass [f_c/2, f_c]. The octave is the one that ends where the proposed row allows: f_s/32 for
n ≤ 23, f_s/(7·√n) above. The cut-off lies far enough below it that the prototype's own skirt is within
0.01 dB of its asymptote there. Falls are sums of logarithms over the zeros and poles, so a stop band
below the smallest double is still measured.

- 297 designs. Every fall lies within +0.0178 … +0.49188 dB of n·6.0206 dB. The worst: Chebyshev I
  +0.49188 dB (order 23, low-pass); Butterworth +0.48730 dB (order 23, band-pass); Bessel +0.4873 dB
  (band-pass) and +0.4798 dB (low-pass). Above order 23 the worst is +0.44835 dB (Chebyshev I, order 25,
  low-pass). The three rates give the same figures, to 2.8·10⁻¹³ dB.
- The excess over n·6.0206 dB is the formula of "What" plus the analog design's own distance from its
  asymptote, to 1.4·10⁻¹² dB.
- At f_s/(c·√n) the formula gives about 21.43/c² dB whatever the order (2.1715·π² = 21.43); computed
  exactly, it is largest at order 24. With 0.01 dB left for the prototype, the smallest constant that
  holds is 6.62 (6.61 from the approximation); 7 leaves 0.06 dB (0.4385 dB at order 24).
- For part of the grid no design exists: its gain lies below the smallest positive double, whatever the
  implementation, and `IIRDesign` refuses it. These are the Butterworth low-pass of order 256 and 512,
  its band-pass of 128, 256 and 512, and the Chebyshev I low-pass and band-pass of 128, 256 and 512.
  With the cut-off placed as above, the largest order with a normal gain is 150 for a Butterworth
  low-pass (157 with a subnormal one) and 77 for a Chebyshev I low-pass (80); for a band-pass it is 71
  for Butterworth (75) and 67 for Chebyshev I (70), so either family has one at order 64 and none at
  77. Every higher order is refused. (A probe over the orders 20 … 259 at the three rates, through
  `IIRDesign`; the rates give the same orders.) The row's bound holds for every design the package
  returns.
- The digital high-pass row ("exact") holds up to order 512: within 0.000832 dB of n·6.0206 dB in the
  octave that ends ten octaves below the cut-off.

Proposed addition to the wording of the row, at its end: "The octave lies where the prototype's skirt
has reached its asymptote."
```

### CR-030: the A-1 row of "Open blocking findings carried", word for word

```markdown
| Finding | Carried into |
|---|---|
| A-1 (WP-419) | Carried out in fix cycle 1 of WP-401…WP-430 (fix-m4a, 2026-11-29): the documentation states the bound as worded here, and `RollOffTests.aDigitalSkirtFallsByTheSlopeOverTheGridOfCR030` holds the measured slope to it over orders 1…512. The constant 7 is confirmed; see the addition above |
```

### CR-029: the G-1 row, word for word

```markdown
| Finding | Carried into |
|---|---|
| G-1 (`RollOffRounding` is not a protocol) | Carried out in fix cycle 1 of WP-401…WP-430 (fix-m4a, 2026-11-29), as addendum 70 assigned it. `RollOffRounding` is a public protocol (`order(for:)`) with the stock values `.exact(relativeTolerance:)`, `.nearest` and `.up` (`ExactRollOffRounding`, `NearestRollOffRounding`, `UpwardRollOffRounding`). Every API that takes a rounding takes `some RollOffRounding`, and the stages store the resolved order |
```

CR-029 item 2 still says "in the fix cycle of WP-103": that is the owner's text, left as it is. The item was carried out
here, in D8 of fix cycle 1 of WP-401 … WP-430, as addendum 70 assigned it.

### The questions of "For the owner", with what I did

The brief proceeds on the assumption given with each question. So did I.

1. **The CR-030 addition.** Written as above, with my measured figures. Where they differ from the brief's, part 4
   says so. The clause "The octave lies where the prototype's skirt has reached its asymptote" is proposed as the brief
   words it.
2. **CR-029 item 2.** The G-1 row says the item was carried out in this cycle, as addendum 70 assigned it. Item 2's
   own sentence is unchanged.
3. **A subnormal gain is returned, not refused** (D2, D4). Tested by:
   - `aSubnormalGainIsReturned`;
   - the subnormal 10^-310 in `theGainOfALongCascadeIsRefusedWhenNoDoubleHoldsIt`;
   - the subnormal ratio in `everyFormRefusesValuesThatAreNotFinite`.
4. **`SecondOrderSections`' `zeros`, `poles`, `gain`, `stabilityMargin` and `zeroPoleGain()` throw** (D4).
   - The external package needed one `try`, at `ExternalLowPass.swift:117`.
   - The call sites in this package are listed in D4.
5. **The parameter names of the new refusals are the ones listed:** `order`, `transformation`, `system`, `sampleRate`,
   `sections`, `numerator` (and `denominator`, as D4 specifies, for a coefficient that is not finite), `center`,
   `response`, `count`, `relativeTolerance` and `rounding`. No other new name was introduced.
6. **The stock types are named** `ExactRollOffRounding`, `NearestRollOffRounding` and `UpwardRollOffRounding`. The
   digest shows them, with the `public init()` of the last two that D8's design gives them.
7. **A stage stores the resolved order.** It is held as `Result<Int, DSPError>`, and `stagesAreEqualWhenTheirOrdersAre`
   tests it.
8. **The protocol's requirement is `order(for: RollOff)`.**
9. **`.exact` refuses a tolerance that is not finite or is negative** (`relativeTolerance`), as
   `aToleranceThatIsNotFiniteOrIsNegativeIsRefused` tests. A tolerance of −0 behaves as 0.
   - A large finite tolerance accepts the nearest order, by the existing guard
     `|orders − nearest| ≤ tolerance · nearest`.
   - That case is neither documented as "nearest" nor tested separately.
10. **A-NB3 and A-NB7 are graded blocking** under §11.6, and both are fixed (D4, D6).
11. **The sections' response changes in its last bits** (factored form, D6).
    - The golden tolerances are unchanged, and `golden.sh --check` passes.
    - The band-boost note records the measured figures of the sections.
12. **A-NB5 is documented, not refused.** The figure near the Nyquist frequency is corrected to the one measured after
    D6.
13. **The coefficient form's Horner evaluation** is left as it is. It is listed under "Seen, not in this cycle".
14. **No guard inside the internal elliptic helpers.** Their domain is documented in `EllipticFunctions.swift`, and the
    public entries are tested in `ExtremeInputTests`.
15. **An impulse or step response has at most 2²⁴ samples.** The count is checked before anything is allocated, and no
    public symbol was added.
16. **The two figures of M4b that can be `.infinity`** are left to M4b, under "Seen, not in this cycle".
17. **The lowering's subnormal spread gain** is recorded for M4b.
18. **The group delay next to a pole on the unit circle** is documented as ill-conditioned and not changed.
19. **`RollOff`'s conversions that overflow** are left to M1's re-verification.
20. **Band ranges.** A band transformation refuses a centre whose square leaves the range of a double (`center`), and
    `IIRDesign` refuses band edges whose product does (`response`). Both are documented, and
    `iir-design-analog.md` gains a mitigation bullet.
21. **A response value beyond the range of a double** is reported as the largest finite magnitude, with phase 0
    (`LTIAnalysis.reported`). A value below the range is reported as 0.
