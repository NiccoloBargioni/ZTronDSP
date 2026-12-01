# Audit of Verifier A, M4 first half after fix cycle 1 (WP-401 … 421, 428a, 429, 430), lens N

| Field | Value |
|---|---|
| Audited | Verifier A's 25 reports `WP-<id>-A.md` of the re-verification, its evidence under `VerifierA/` and its logs under `.build/logs/` |
| Auditor | An independent auditor (agent). Not Verifier A, not Verifier B, not the implementer. Nothing that Verifier B wrote was read: no `WP-*-B.md`, no `audit-m4a-B.md`, nothing under another `v-…` folder |
| Revision | The tree Verifier A reviewed: main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (checkpoint "fix-m5c") |
| Simulator | `ztdsp-27-vm4ara` only; every run was a Debug build |
| Date | 2026-12-01 |
| Read | Brief `50-verifier-a-m4ar.md`; `ZTronDSP-SPEC.md` (§6.1, §6.3, §11.4–11.6, §12); `Docs/Process/changes/` (CR-001 … CR-041); `Docs/Numerics/`; `fix-cycle-1-WP-401-430.md`; the first audit `audit-m4a-A.md`; the 25 reports; `VerifierA/` |

## Outcome

- **The eight blocking findings stand.** I reproduced each one myself through the public API, on a tree whose
  `Sources`, `Tests`, `Scripts`, specification and change requests are identical to the main tree. I reran the
  verifier's reproductions and its 13 edge probes named in the findings, and I ran probes of my own. Every finding is
  blocking under §11.6. No change request describes any of them.
  - **Confirmed:** A-5, A-6, A-7, A-9, A-10, A-11, A-12.
  - **Confirmed in part:** A-8. Its NaN and ±∞ results, its inexact values and its false refusals stand. One
    sub-claim is not a defect: the negative Butterworth orders for a loss above the attenuation.
  - **Two corrections:**
    - A-9: the analysis does not go through the coefficient form, contrary to the report. The defect is in the
      public `TransferFunction` response, and it stands.
    - A-12: the error starts well below the threshold the report gives. The finding is understated, not overstated.
  - **A-11:** the change request text in the report is complete (FIX-4), and WP-430 is paused until the owner decides.
- **The verdicts stand.**
  - Blocking: WP-401, 402, 403, 415, 416, 417, 428a, 429, 430.
  - Pass: the other 16.
  - I spot-checked the five shortest pass reports (WP-405, 407, 410, 411, 413). Their acceptance suites pass, the
    measured figures equal the reports' figures, and the stability-note mutations fail the named tests as reported.
- **Gaps in the verification (section 2).** None changes a verdict:
  - WP-417: the independent check of the elliptic order rounded k² the way the code does.
  - WP-430: the time responses were not compared independently this cycle, and the report points to a section it
    does not have.
  - WP-408: an edge-case argument rests on a false premise.
  - WP-403, 428a, 414: two backlog items appear only in edge-case tables.
- **The first audit's gaps are all closed:**
  - FIX-4 for A-1 is CR-030.
  - A-NB3 is argued under NUM-1.
  - Non-finite input is shown for the ten packages.
  - WP-404 now shows its edge cases.
  - Every report states the precision choice.

## 1 The blocking findings (duty 1)

| Finding | Packages | Rule | CR | Verdict | Severity (§11.6) | Reproduced | Evidence (my runs; details below) |
|---|---|---|---|---|---|---|---|
| A-5 | WP-401 | NUM-1 (`SPEC:1005`) | none | confirmed | blocking | yes | `repro-audit1`: the two a5 tests fail with 8 and 5 issues, as in the verifier's run 4. `audit-m4ar-2`: [1, 0, 0] at 10¹⁵⁵(1 + j) (true 2·10³¹⁰j) → [NaN, ∞]; `Polynomial(realRoots: [10²⁰⁰, −10²⁰⁰])` → [1, 0, −∞]; [1, −1] at NaN → NaN; [∞, 1]′ → [∞] |
| A-6 | WP-402, 403, 428a | NUM-1 | none | confirmed | blocking | yes | `repro-audit1`: 5 + 5 issues. `audit-m4ar-2`: `roots(of: [10⁻³¹⁰, 1])` → −∞; `[10⁻³¹⁰, 2, 1]` → [−∞, −0.5]; `TransferFunction([1] / [10⁻³¹⁰, 1]).poles` → −∞; its `analysis(sampleRate:)` zeros → [−∞]. The same system as `DifferenceEquation` and as sections is refused (control passes) |
| A-7 | WP-402 | §11.6 "a result is wrong"; κ of `SPEC:1140` | none | confirmed | blocking | yes | `repro-audit1`: 3 issues. `audit-m4ar-2`: κ of [1, −10³⁰⁸] and of [2, gfm] → gfm, where the definition gives 2 (decimal arithmetic); control [1, −10³⁰⁰] → 2.0 |
| A-8 | WP-415, 416 | NUM-1; §11.6 "a result is wrong" | none | confirmed in part | blocking | yes | `repro-audit1`: 7 + 1 issues. `audit-m4ar-2`: NaN, +∞ and a value 0.46 % off. A Chebyshev I scheme that order 22 meets is refused with "no finite order meets this scheme". Not a defect: the negative Butterworth orders for a loss above the attenuation are the documented formula's values |
| A-9 | WP-429 | §11.6 "a result is wrong"; `SPEC:1136` | none | confirmed (reach narrower) | blocking | yes | `repro-audit1`: 4 issues. `audit-m4ar-2`: the coefficient form returns gfm where H = 1, at DC for [1.5·10³⁰⁸, 10³⁰⁸] / the same and at ω = 10¹⁶⁰ for s²/(s² + s + 1). `analysis(sampleRate:)` and `IIRSystem { DifferenceEquation }` give 1.0: they work from the roots |
| A-10 | WP-430 | §11.6 "a result is wrong"; `SPEC:1137` | none | confirmed | blocking | yes | `repro-audit1`: 7 issues. `audit-m4ar-2`: the analog sections' delay at ω = 0 → `nil` and at 10⁻²⁰⁰ → −0.8. Their own zero-pole form gives −0.30000000000000004 at both, and ‖H‖ = 6 there |
| A-11 | WP-430 | acceptance `SPEC:2050`; `SPEC:1137` ambiguous | proposed in the report (FIX-4), complete | confirmed | blocking; WP-430 paused (FIX-4) | yes | `repro-audit1`: 4 issues. `audit-m4ar-2`: the analysis of the section [1, 0, 1, 0, 0.81] at π/2 asked alone → 10.526315789473687, and with 1 and 2 rad → `nil` |
| A-12 | WP-417 | §11.6 "a result is wrong" (degree equation, `FilterOrderStrategy.swift:328–331`) | none | confirmed (extent larger than stated) | blocking | yes | `repro-audit1`: 4 issues. `audit-m4ar-2`: 7·10¹⁶¹ → 3.7·10⁻³⁰⁸ (exact 0.017824); 10¹⁷⁰ at 0.5/60 dB → 5.2·10⁻³⁰⁸ (exact 0.023791); 5·10¹⁶¹ → 2.8·10⁻⁴ relative error; 10¹⁶⁰ → 1.5·10⁻⁸ |

**Pristine sources.**

- Before my runs, `Sources`, `Tests`, `Scripts`, `ExternalParity`, `Examples`, `Docs/Specification`, `Docs/Numerics`,
  `Docs/API`, `Docs/Process/changes` and `Package.swift` were identical to the main tree. `.build/pristine` was
  identical to the main tree as well.
- I took SHA-256 sums of those 1 730 files. All 1 730 match after the audit, and no file was added or removed.
- After every run, `Tests` and `Sources` were identical to the main tree (each script checks this and logs it).
- The verifier's 58 files under `VerifierA/` match their sums.
- `.build/logs/edge/` and four mutation logs, which my reruns overwrote, were restored from copies and compared byte
  for byte.

**Change requests.** No change request describes A-5 … A-12. I read CR-001 … CR-041 and found the following:

- CR-040 items 1 and 6 are proposed readings of NUM-1 for M5b's analysis target. They ask for finite results for
  finite input, and for refusals of non-finite caller values. They exempt nothing here.
- CR-014 items 1 and 4 concern the oracles and analog sections.
- The fix record's "Seen, not in this cycle" (`fix-cycle-1-WP-401-430.md:1265–1267`) names A-9's behaviour. It is not
  a change request.

### A-5: `Polynomial` returns NaN and ∞

- **Reruns.**
  - The verifier's reproduction gives every value it reports: [1, 0, 0] at 10²⁰⁰(1 + j) → [NaN, ∞]; [1, 0, −1] at
    10¹⁶⁰(1 + j) → [NaN, ∞]; [1, −3, 2] at gfm → ∞; real roots [2, 3] with leading gfm → [gfm, −∞, ∞]; roots ±j·gfm →
    [1, 0, ∞]; [gfm, 0, 0]′ → [∞, 0]; [gfm]·[2] → [∞]; [10²⁰⁰, 1]² → [∞, 2·10²⁰⁰, 1]; [1, NaN] at 1 → NaN; [1, ∞] at j
    → [∞, 1]; [NaN, 1, 1]′ → [NaN, 1]; [1, 1]·[NaN] → [NaN, NaN]; real roots [NaN] → [1, NaN].
  - The three edge records `wp401Polynomial…` came back byte-identical: 62 of 171 calls are non-finite.
- **My cases.** Each gives a NaN or an ∞ where the true value has a finite part, or is NaN-free:
  - (10¹⁵⁵(1 + j))² → [NaN, ∞], where the real part is exactly 0;
  - `realRoots [10²⁰⁰, −10²⁰⁰]` → [1, 0, −∞];
  - `evaluate(at: .nan)` → NaN;
  - `[∞, 1].derivative` → [∞].
- **Severity.**
  - Part 1 (finite input) follows the precedent of N-2, an out-of-range section coefficient returned as ∞, which was
    graded blocking.
  - Part 2 (a NaN or ∞ coefficient carried through `evaluate`, `derivative` and `*`) follows the precedent of A-NB3,
    which was regraded blocking under NUM-1.
  - The backlog item A-NB16 (the ZPK form returns its stored NaN) is not an inconsistency. `ZeroPoleGain` documents
    that it stores what the caller gave. Its computations refuse non-finite values, as `Polynomial(roots:)` does.
    `Polynomial.evaluate` and its siblings compute from such values and pass NaN on.

### A-6: closed-form roots of degree 1 and 2 are ±∞

- **Reruns.** The verifier's values reproduce:
  - `roots(of: [5e-324, 1])` → −∞; `[10⁻³⁰⁰, 10¹⁰]` → −∞; `[10⁻²⁰⁰, −10²⁰⁰]` → +∞; `[5e-324, 1, 1]` → [−∞, −1];
    `[10⁻³⁰⁰, 10¹⁰, 1]` → [−∞, −10⁻¹⁰];
  - `TransferFunction([5e-324, 1] / [1, 0.5]).zeroPoleGain()` → zeros [−∞], gain 5e-324;
  - the analog `[1, 1] / [5e-324, 1]` `.poles` → [−∞];
  - the analysis zeros [−∞, −1].
- **My control.** The same zero refused by the other forms, which shows that the forms disagree:
  - `DifferenceEquation(b: [10⁻³¹⁰, 1]).zeroPoleGain` → "b: a zero of the difference equation lies beyond the range of
    a double";
  - the section [10⁻³¹⁰, 1, 0 | 0.5, 0] → "a zero of section 0 lies beyond the range of a double".
- **Severity.** Blocking: NUM-1, the same class as N-1, which the record grades blocking.

### A-7: κ is gfm for well-conditioned roots of large coefficients

- **Reruns.** The verifier's values reproduce: [1, gfm] → gfm; [1, 0, gfm] → gfm twice; [gfm, gfm, gfm] → gfm twice. The
  control [1, 1, 1] gives 1.7320508075688776.
- **My cases, against decimal arithmetic.**
  - [1, −10³⁰⁸] and [2, gfm]: κ = 2 exactly, returned gfm.
  - [1, −10³⁰⁰]: 2.0, right.
- **The edge rerun.** [5e-324, 5e-324, 5e-324] → 1.5000000000000002 twice, where √3 is right.
- **The project's own test pins a wrong value.** `PolynomialRootFinderTests.swift:299` expects gfm for
  [10³⁰⁰, 10³⁰⁰, 10³⁰⁰] at 10¹⁰, where the definition gives 0.500000000025 (decimal arithmetic).
- **Severity.** NUM-1 holds, since gfm is finite and documented. But the documentation calls gfm "larger than can be
  stated", and that is false for 2, 1 and √3. So a result is wrong, the counterpart of N-3, which D1 fixed. Blocking.

### A-8: Butterworth and Chebyshev order estimates

- **Stands: NaN and ±∞ results (NUM-1).**
  - Reruns: Butterworth at a loss of 10⁻¹⁷ dB → +∞ in the order and in the natural frequency; at an attenuation of
    10⁻¹⁷ dB → −∞. Chebyshev I with loss and attenuation swapped → NaN; at 10⁻¹⁷ dB → +∞. Chebyshev II natural
    frequency (4, 3 dB, 1 dB) → NaN; at 10⁻¹⁷ dB → +∞.
  - My cases: Butterworth `naturalFrequency(order: 10, 4·10⁻¹⁶ dB, 60 dB)` → +∞, where 6.3356 is right; Chebyshev I
    `fractionalOrder(2, 3 dB, 2 dB)` → NaN; Chebyshev II `fractionalOrder(3, 10⁻¹⁸ dB, 60 dB)` → +∞, where 16.485 is
    right.
  - The three edge records came back byte-identical: 12, 13 and 23 non-finite results.
- **Stands: inexact values.**
  - `naturalFrequency(order: 4, 10⁻¹⁵ dB, 40 dB)` → 90.50966799187809, where 90.0996365119074 is right.
  - That wrong value is exactly what `pow(10, 10⁻¹⁶) − 1` = 2.220446·10⁻¹⁶ gives (2.302585·10⁻¹⁶ is right).
- **Stands: false refusals.**
  - The verifier's case: `minimumOrder`, analog low-pass at 10⁻¹⁷ dB.
  - Mine: Chebyshev I, digital 1 000 → 2 000 Hz at 48 kHz, 10⁻¹⁸ dB, 50 dB → "stopband: no finite order meets this
    scheme". The true order is n = 21.11, so order 22 meets the scheme.
- **Not a defect: "a loss above the attenuation, not refused".**
  - Butterworth `fractionalOrder(2, 1 000 dB, 40 dB)` → −159.4526206929524 and `naturalFrequency(4, 1 000 dB, 40 dB)`
    → 3.162277660168379·10⁻¹³. Both are the documented formula's values: decimal arithmetic gives −159.45262069295242
    and 3.162277660168379·10⁻¹³.
  - Every order meets a scheme whose loss exceeds its attenuation. So the protocol's "Throws … when no order can meet
    the three values" (`FilterOrderStrategy.swift:42`) asks for no throw, and a negative fractional order is the
    formula's answer.
  - The difference from the elliptic strategy and from `minimumOrder`, which refuse such a scheme, is a consistency
    remark for the backlog.
  - For Chebyshev the same inputs give NaN, which the first point already covers.
- **Severity.** Blocking (NUM-1; "a result is wrong").

### A-9: the coefficient form's response by Horner's rule

- **Reruns.** The verifier's four cases reproduce:
  - [10³⁰⁸, 10³⁰⁸] / [10³⁰⁸, 10³⁰⁸] at DC → gfm;
  - s³/(s³ + s² + s + 1) at 10¹⁰³ → gfm;
  - the analog fixture at 10³⁰⁰ → gfm, where its zero-pole and section forms give 3.0;
  - Butterworth high-pass of order 40 at 10⁸ → gfm.
- **My cases.** Each returns gfm, against the zero-pole form's value:
  - [1.5·10³⁰⁸, 10³⁰⁸] / the same at DC: gfm against 1.0;
  - s²/(s² + s + 1) at 10¹⁶⁰: gfm against 1 + 10⁻¹⁶⁰j.
- **A correction.** The report says that "the analysis of a system built from a difference equation goes through"
  the coefficient form. It does not. My control `controlA9TheAnalysisWorksFromTheRoots` passes, on these values:
  - `TransferFunction.differenceEquation(b: [1.5·10³⁰⁸, 10³⁰⁸], a: the same).frequencyResponse(at: [0])` → gfm.
  - The same system's `analysis(sampleRate: 48 000).frequencyResponse` → 1.0.
  - `IIRSystem { DifferenceEquation(…) }.frequencyResponse` → 1.0.
  - Analog s³/(s³ + s² + s + 1) at 10¹⁰³: gfm directly, 1.0 + 10⁻¹⁰³j through the analysis.
  - The analysis subject of a `TransferFunction` is built from its roots (`SystemAnalysis.swift:350–375`). An
    `IIRSystem` takes `LTISystem`'s default response, which also works from the roots.
- **Why it stays blocking.** The reach is narrower than the report says, but the defect is unchanged.
  - `TransferFunction` is a public `LTISystem`.
  - Its `frequencyResponse(at:)`, and the magnitude and phase built on it, report gfm where the response is finite.
  - This also holds for the system `TransferFunction.differenceEquation(b:a:)` returns.
  - "A result is wrong", and no change request limits the response.

### A-10: the group delay from expanded polynomials

- **Reruns.** The verifier's values reproduce:
  - from coefficients at 10²⁰⁰ and at gfm → `nil`, where 0.0 is right;
  - from the sections at gfm → `nil`, and from one section at gfm → `nil`;
  - from the sections at 0 → `nil`, and at 10⁻²⁰⁰ and 5e-324 → −0.8;
  - the control at 10⁻¹⁰⁰ → −0.3.
- **The edge rerun.** `wp430GroupDelay` came back byte-identical: the analog sections at ±0 → `nil`, at ±5e-324 →
  −0.8, at ±gfm → `nil`.
- **My cases.**
  - I took the same two analog sections, [3, 0, 12 | 0.2, 1] and [1, 1, 0 | 2, 0], and compared them with their own
    `zeroPoleGain()`. It has zeros ±2j and −1, poles −0.1 ± 0.99498743710662j and −2, and gain 3: the cascade itself
    cancels the origin pair.
  - That form gives −0.30000000000000004 at ω = 0 and at 10⁻²⁰⁰. The sections give `nil` and −0.8.
  - Their response there is 6.0, far from any zero. Decimal arithmetic gives −0.3 at 0, 10⁻²⁰⁰ and 10⁻¹⁰⁰.
  - One section, (3s² + 12)/(s² + 0.2s + 1), at 10¹⁶⁰ gives 0.0 (right; the zero-pole value is 2·10⁻³²¹). So for one
    section the overflow starts above 10¹⁶⁰. The verifier claims it only at gfm, and that case stands.
- **Severity.** §6.3.8 makes the delay undefined only where ‖H‖ is below 10⁻¹² of its maximum, or at a pole on the
  axis. Here ‖H‖ is 3 or 6, so a result is wrong. Blocking.

### A-11: a lone point on a unit-circle zero gets a number

- **Reruns.** The verifier's values reproduce:
  - the section [1, 0, 1, 0, 0.81] at π/2 alone → 10.526315789473687 from the sections, 9.026315789473687 from the
    zero-pole form, 8.526315789473687 from coefficients;
  - zeros ±j without poles → −1.5;
  - each of them `nil` when asked together with 1 and 2 rad.
- **The edge rerun.** The line "zero on the circle at π/2" → −1.5.
- **My cases.**
  - `analysis(sampleRate:)` of the same section: 10.526315789473687 alone, `nil` with neighbours.
  - Zeros at e^{±j} asked at exactly ω = 1: ‖H‖ = 0.0, and the delay is `nil` even alone, because the zero's term
    divides by 0.
  - So the failure needs a point that lies on the zero only up to rounding. That is the normal case: no unit-circle
    zero other than z = ±1 can be hit exactly.
- **Severity.** Blocking either way:
  - Under the implementation's reading of "its maximum" (the largest ‖H‖ among the asked frequencies), the acceptance
    statement `SPEC:2050` fails for a lone point.
  - Under the other reading (the largest over the axis), §6.3.8 is violated.
- **The change request.** The FIX-4 text in `WP-430-A.md` has every part the brief asks for: what, why, evidence,
  proposed wording, sections affected. No change request in `changes/` covers it yet; the integrator files it. WP-430
  is paused until the owner decides, and A-10 does not depend on it.

### A-12: the elliptic order of a very wide transition band

- **Reruns.** The verifier's values reproduce:
  - 10¹⁶², 10²⁰⁰, 10³⁰⁰ and gfm → 3.7086505830830727·10⁻³⁰⁸;
  - 2 and 10¹⁰⁰ … 10¹⁶⁰ are within its 10⁻⁶;
  - `minimumOrder` 1 throughout.
- **My cases.** References from the degree equation by AGM in 60-digit decimal arithmetic (`audit_numbers.py`):

  | Selectivity | Returned | Exact | Relative error |
  |---|---|---|---|
  | 10¹⁶⁰ | 0.01802871073212171 | 0.018028711003500158 | 1.5·10⁻⁸ |
  | 5·10¹⁶¹ | 0.017845028715302653 | 0.0178399861432044 | 2.8·10⁻⁴ |
  | 7·10¹⁶¹ | 3.7086505830830727·10⁻³⁰⁸ | 0.01782393832702081 | 1 |
  | 10¹⁷⁰ (0.5 dB, 60 dB) | 5.198796401240052·10⁻³⁰⁸ | 0.023791312962798246 | 1 |

- **A correction: the extent is larger than the report says.**
  - k² is a subnormal double from a selectivity of about 6.7·10¹⁵³ on (k below 1.49·10⁻¹⁵⁴). The relative error grows
    from there: 4·10⁻¹⁸ at 10¹⁵⁵, 2.2·10⁻¹¹ at 10¹⁵⁸, 1.5·10⁻⁸ at 10¹⁶⁰, 2.8·10⁻⁴ at 5·10¹⁶¹.
  - The order fails completely once k² rounds to 0, above about 6.4·10¹⁶¹ (k below 1.57·10⁻¹⁶²).
  - The report's "right" value at 10¹⁶⁰, 0.018028710732121696, is the equation evaluated with the rounded k². This is
    why its table shows no error there (see gap G1).
- **Severity.** The finding as stated is reproduced in full. A result is wrong, so it is blocking.

## 2 Gaps in the verification (duty 2)

| # | Package | Gap |
|---|---|---|
| G1 | WP-417 | **The independent check of the fractional order was not independent where it mattered.** The "Right" column of A-12 at 10¹⁶⁰ is SciPy's `ellipk` and `ellipkm1` evaluated on k² formed as a double (10⁻³²⁰, subnormal), which is the code's own rounding. It equals the returned value to 16 digits, where the exact order differs by 1.5·10⁻⁸. No selectivity between about 6.7·10¹⁵³ and 6·10¹⁶¹ was checked against an independent value: the only selectivities the edge record answers with a value are 1 + ulp, 2, 10³⁰⁰ and gfm. So the report gives the onset as "above about 6·10¹⁶¹", while the order loses accuracy from about 6.7·10¹⁵³ on (2.2·10⁻¹¹ at 10¹⁵⁸, 1.5·10⁻⁸ at 10¹⁶⁰, 2.8·10⁻⁴ at 5·10¹⁶¹). The verdict is unchanged, since the package is blocking on A-12 already. The finding's extent should be corrected. |
| G2 | WP-430 | **The time responses: an announced omission without its section.** The acceptance row says that the comparison of the impulse and step responses with SciPy "was not repeated in this cycle (see 'not verified')", but the report has no such section. Wave 1 had compared them with `sosfilt`. The verdict is unaffected: STG-2's golden for WP-430 is the group delay, `theImpulseResponseIsWhatThePipelineRuns` holds the definition of `SPEC:1138` and passes, and the package is blocking anyway. |
| G3 | WP-408 | **An edge-case argument rests on a false premise.** The report says the helpers' "only caller is the elliptic prototype (`AnalogPrototype.swift:150–158`)". `EllipticOrderStrategy.fractionalOrder` (`FilterOrderStrategy.swift:348–351`, WP-417) also calls `completeIntegral(m:complement:)`, `completeIntegral(m:)` and `complementaryIntegral(m:)`. Through A-12 it passes a complement rounded to 0, which the helpers' "Domain" paragraph excludes. The backlog grading of A-NB18 still holds, since that caller does not use `jacobi` or `inverseSc`, the two functions that return NaN. A-12 is rightly placed at WP-417, so the pass stands; the sentence needs correcting. |
| G4 | WP-403, 428a, 414 | **Two backlog items have no VER-4 entry.** A-NB16 (the ZPK form's identity accessor returns stored NaN or ∞) and A-NB19 (the coefficient-form bilinear transform gives a false reason for NaN) appear only inside edge-case tables. Neither has a location or a severity argument, though VER-4 asks for both per finding. Their grading is defensible (section 1, A-5; a typed error, NUM-1 holds). Record of form only. |

**Checked and not gaps.**

- **The reports exist.** All 25 are present, each in the template's shape: received items, acceptance checks with how
  and result, the lens block, findings, FIX-1 and FIX-4.
- **Every acceptance check of a pass row carries its run and its result,** most with measured figures (brief item 7).
- **Edge cases (brief items 2 and 6).**
  - Every report has an edge-case table: NaN, ±∞, ±gfm, subnormal and ±0 for each `Double` entry; `Int.max`,
    `Int.min`, 0 and −1 for each `Int`.
  - Where a case does not apply, the report says why in one line: a prototype takes only an order, and a design has
    no signal.
  - The 13 records the findings cite came back byte-identical when I reran them.
- **Precision.** Every report states it.
- **ALG rows (402, 404–411, 414, 418a, 418b, 421).**
  - Each cites its currency record: the note's first lines and `currency-2026-11.md`. I checked that rows 3a, 4a, 4b
    and 4c are at lines 38–41 as cited.
  - Each checks its stability note with a mutation: M1–M11.
- **Tolerances.** None loosened: each report says so, and my spot checks ran under the same bounds.
- **The first audit's gaps.**
  - WP-419: FIX-4 for A-1 is now CR-030.
  - WP-403 and 428a: A-NB3 is argued under NUM-1.
  - WP-404, 408, 409, 412, 413, 418a, 418b, 419, 421 and 430: non-finite input is shown.
  - WP-404: the edge cases are shown.
  - Every report states the precision choice.
- **Severity is uniform (brief item 1).** I compared the blocking findings with the backlog items of the same kinds:
  - A-NB10, 11, 12 and 21: typed errors with a false reason, or a finite value for invalid input. Non-blocking
    alike, and consistent with A-8, where the refusal itself is wrong.
  - A-NB14, a shelf pole outside the circle at +1 000 dB, is argued: STG-2 defines WP-420's oracle as the Cookbook
    formulas in double precision; it lies outside STG-2's grid and §6.3.5's ±1 … ±24 dB; REAL-2 refuses to compile it.
  - A-NB16 against A-5, part 2: see section 1.
- **A-11's FIX-4 text is complete,** and WP-430's verdict line says that the package is paused.

## 3 Spot checks

I chose the five shortest pass reports: WP-411 (753 words), 405 (843), 413 (854), 407 (868) and 410 (887). Four of
them (WP-405, 407, 410, 411) belong to rows tagged `ALG`.

I ran their acceptance suites on the pristine tree with `VerifierA/audit-m4ar/run-spot.sh`:

- the suites `AnalogPrototypeTests`, `BesselPolynomialTests`, `FrequencyTransformationTests` and `GainRangeTests`, and
  the test `ExtremeInputTests/theBandTransformationsRefuseOrDesign()`. Result: **52 tests in 5 suites passed.**
- `Scripts/golden.sh --check`: "207 files of 29 generators match the manifest".
- the verifier's own mutation script for the stability notes these rows cite: M4, M5, M8 and M10.

| Package | Acceptance, as I ran it | Measured (bound) | Equals the report | Stability note (mutation) | Pass holds |
|---|---|---|---|---|---|
| WP-405 | `butterworthMatchesTheOracleForOrdersOneToTwenty`, `theButterworthPrototypeMatchesButtap`, 4 more | poles 2.48·10⁻¹⁶, zeros and gain 0 (10⁻⁹); hazard 4.80·10⁻⁹ | yes | M4: `stressButterworthPolesAreClosedFormNotRootsOfAPolynomial` fails, 1 049 issues; restored byte-identical | yes |
| WP-407 | `chebyshev2MatchesTheOracleOverTheGrid` and 5 more | poles 1.73·10⁻¹⁵, gain 3.82·10⁻¹⁵, zeros 0 (10⁻⁹); δ 2.29·10⁻¹⁶ (10⁻¹²) | yes | M5: `stressASmallRippleKeepsItsDigits` fails, 4 issues; restored | yes |
| WP-410 | `BesselPolynomialTests`, 6 tests | residual 7.76·10⁻¹⁸ (10⁻¹²); forward error 5.31·10⁻¹⁶ (10⁻¹²); κ 7.82·10¹² | yes | M8: the four named tests fail, "Numerical failure in besselRoots" (info 5 and 25); restored | yes |
| WP-411 | `besselMatchesTheOracleForOrdersOneToTwentyFiveInThreeNormalisations` and 3 more | poles 1.32·10⁻¹⁴, gain 2.60·10⁻¹³, zeros 0 (10⁻⁹); hazard 1.09·10⁻⁵ | yes | M8, as above | yes |
| WP-413 | `bandPassAndBandStopMatchTheOracle`, `stressAWideBandKeepsItsAccuracy`, 3 more; `GainRangeTests`; `theBandTransformationsRefuseOrDesign` | gain 4.98·10⁻¹⁶, poles 2.46·10⁻¹⁴, zeros 1.46·10⁻¹³ (10⁻⁹) | yes | M10: `stressAWideBandKeepsItsAccuracy` fails, 8 issues; restored | yes |

All five pass verdicts hold.

## 4 How this was run

Everything runs from ROOT on `ztdsp-27-vm4ara`, in Debug. Each Swift file of mine is copied into the test target for
one run and then removed, and the script compares `Tests` and `Sources` with the main tree afterwards.

| What | Command | Output |
|---|---|---|
| The verifier's reproductions, rerun | `VerifierA/scripts/run-repro.sh audit1`, then `python3 -I VerifierA/scripts/check_repro.py .build/logs/repro-audit1.full.log` | 12 tests: 11 fail with 53 issues, the same tests and counts as its run 4; the control `c1TheZeroPoleFormsAreRight` passes; pristine afterwards |
| The verifier's edge probes of the findings | `VerifierA/scripts/run-edge.sh` with the 13 tests `wp401Polynomial{Construction,Evaluation,DerivativeAndProduct}`, `wp402Roots`, `wp402RootConditions`, `wp403TransferFunction`, `wp428aAnalysisReport`, `wp415Butterworth`, `wp416Chebyshev1`, `wp416Chebyshev2`, `wp417Elliptic`, `wp429Responses`, `wp430GroupDelay`; then `python3 -I VerifierA/scripts/check_edge.py --all` | Each test in a process of its own; every process ended normally. The regenerated `VerifierA/out/edge/*.txt` are byte-identical to the verifier's; its logs were restored afterwards |
| My probes of A-5 … A-12 | `VerifierA/audit-m4ar/run-audit.sh 1` and `2` (copies `AuditM4arATests.swift`, suite `AuditM4arA`) | Run 1: 10 tests, 8 fail (22 issues), the 2 controls pass. Run 2 adds `controlA9TheAnalysisWorksFromTheRoots`: 11 tests, the same 22 issues, 3 controls pass |
| Reference values | `python3 -I VerifierA/audit-m4ar/audit_numbers.py` (standard library only, 60-digit decimal arithmetic) | `out/audit_numbers.txt` |
| Spot checks | `VerifierA/audit-m4ar/run-spot.sh` | 52 passed; golden check passes; M4, M5, M8 and M10 fail as stated, each file restored byte-identical |

The key lines of each run are kept in `VerifierA/audit-m4ar/out/`, because `.build/` is deleted at the end of this
audit:

- `repro-audit1.lines.txt` and `repro-audit1.summary.txt`
- `audit-m4ar-1.lines.txt` and `audit-m4ar-2.lines.txt`
- `edge-rerun-summary.txt`
- `spot.lines.txt`, `golden-check.txt` and `mutations.lines.txt`
- `audit_numbers.txt`

**Remarks.**

- One of my commands wrote a list of this checkout's file names to `/tmp/.none`, outside ROOT, by mistake. I deleted
  it at once. Nothing else was written outside ROOT, apart from the rsync this audit ends with.
- My reruns overwrote `.build/logs/edge/` and the logs `mutation-M4`, `M5`, `M8` and `M10`. Each was restored from a
  copy taken before the run and compared byte for byte.
