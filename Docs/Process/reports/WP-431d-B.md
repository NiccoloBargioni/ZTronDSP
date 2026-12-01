# Verifier report — WP-431d, lens N

| Field | Value |
|---|---|
| Package | WP-431d — FIRSystem { }: Taps, Zero, LeastSquares, the FIR design values |
| Lens | N — numerics |
| Verifier | B, an agent; not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (B-5, B-10, B-11) |

## What was received (VER-2)

- [x] The brief (`53-verifier-b-m4br.md`), the fix record `fix-cycle-1-WP-418c-440.md`, my wave-2 report (read before it was replaced) and `audit-m4b-B.md`
- [x] §6.3.7, §6.3.8, NUM-1, VIS-2, §11.6, §12 row WP-431d; CR-038 items 3 and 8, CR-040
- [x] The revision, as a checkout that builds and runs (`ztdsp-27-vm4brb`)
- [x] Test, gate and coverage output of my own runs
- [x] Nothing of Verifier A's findings for this batch

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| Builder fixtures | Probe `VerifierBProbes` (p431d) and `python3 VerifierB/oracles/o431d.py`: `Taps`, `Zero` (by radius and frequency, on the unit circle, at a point), `Pole(at: 0)`, `LeastSquares`, the FIR response values, and two `Taps` of 3 000 (5 999 taps), against the convolution computed independently | 18 checks, 0 failed |
| A pole away from the origin is rejected | same oracle: `Pole(at: 0.5)`, an IIR design value and an equaliser as elements are refused, naming the element by its index | pass |
| NUM-1 grid | `VBGridArgumentTests`, `VBGridExtraTests/polarRootsAndFIRResponses()`, `leastSquaresAndEstimates()`: every numeric argument of every element at the grid's values, and the system's analysis members | B-5; refusals named: B-10 |

## Lens checklist (§11.5)

- **N — numerics.**
  - *Precision chosen:* taps in `Double`, convolved exactly as a polynomial product; refused when they convolve to a non-finite value or beyond `maximumLength`. Appropriate.
  - *Edge cases:* empty taps, NaN and ±∞ taps (refused by the element's index), taps that convolve beyond range (refused), zeros at radius 0, on the circle, at 1e±150; band edges and weights of `LeastSquares` at the grid's extremes.
  - *Independent computation:* `search_lens_n.py 431d` forms the factor 1 − 2r·cos θ·z⁻¹ + r²z⁻² in Decimal from the doubles given.
  - *First input that loses accuracy (own search):* `FIRSystem { Zero(radius: r, frequency: f) }` at 48 kHz, 2 448 cases, none refused: radius 0.9 at every frequency up to Nyquist, at most 1.62 ulps per tap; frequency 1 kHz, radius 1e-150 … 1e150, at most 3.05 ulps. No input in the search loses accuracy. The loss is elsewhere: B-5 (the analysis at extreme taps).

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| B-5 | NUM-1 (no NaN, no infinity); the convention of `LTISystem.swift:61–63` ("values that do not exist are stated, never NaN … reported as `Complex(.greatestFiniteMagnitude, 0)`"); wave-4 B-10 kind | `Systems/FIRSystem.swift:211–215` (`frequencyResponse(at:)` through `FIRMath.response`) | `FIRSystem { Taps([1.8e308, 1.8e308]) }.frequencyResponse(at: [0, 1, π])` returns 2 of its 6 parts infinite (the value at 0 rad/sample is 2·gfm, beyond the range of a double); `Taps([1.8e308, 0, 1.8e308])` the same. The zero-pole analysis of the same taps clamps to gfm; the FIR system's own response does not. Reproduction: `VerifierB/run-probes.sh "ZTronDSPDesignTests/VBGridExtraTests/polarRootsAndFIRResponses()"` → `extra.jsonl`, rows "FIRSystem { Taps([1.7976931348623157e+308, …]) }.frequencyResponse at 0, 1, π". Resolution: report a part beyond the range as ±gfm, as the zero-pole analysis does, or refuse taps whose response leaves the range. | blocking |
| B-10 | CR-038 item 8 (the change request misdescribes the code) | `Systems/SystemElements.swift` (`LeastSquares`, `Zero`) | `FIRSystem { LeastSquares(…) }` with a band edge of NaN is refused naming `frequency` (the argument is `bands`); `FIRSystem { Zero(onUnitCircleAt: .hertz(.nan)) }` naming `frequency` (the argument is `onUnitCircleAt`). Shared finding: WP-418c-B (VB-CR-1), 422, 431a, 431c, 432a, 432b, 432c. Reproduction: `VerifierB/run-probes.sh ZTronDSPDesignTests/VBGridExtraTests` → `extra.jsonl` | blocking |
| B-11 | VIS-2 | `Systems/SystemElements.swift:17`, `:30`, `:591`, `:607` (`dependsOnSampleRate`) | "Usable on any thread." with no allocation half; see WP-431c-B. | blocking |
| BL-4 | Typed errors, reason only | `FIR/LeastSquaresFIR.swift:93–95` | `LeastSquares` with a desired gain of ±1.8e308 is refused "Numerical failure in dposv (info 0)" instead of naming `desired`. Refused and typed. | non-blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| B-2 (wave 2): `Pole(at: 0)` a delay in an FIR system, the factor 1 in an IIR system | yes | fixed (D4; CR-038 item 3) | `SystemElements.swift:223` now returns `[1]`; the old `[0, 1]` put back (`mutate.py` `undo-B2-pole-taps`) fails `bothBuildersReadAPoleAtTheOriginAsTheSameFactor()`, `eachElementGivesTheTapsItStates()` and `theBuilderTakesControlFlow()` (20 issues). Restored; identical |
| B-7 (wave 2): COV-3, `FIRSystem.swift` at 91.94 % | yes | fixed | 100 % (125 of 125). The element guard broken (`FIRSystem.swift:125`, `undo-B7-element`) fails `anElementWithNoFiniteTapsIsRefusedByItsIndex()` (6 issues); the convolution guard broken (`:133`, `undo-B7-taps`) fails `tapsThatConvolveBeyondRangeAreRefused()` (2 issues) |
| GB-4 (refusals of the elements) | no | nothing broken | `theElementsOfASystemRefuseOrResolve` passes |
| Audit gaps (lens N) | — | closed | above |

## Change requests filed (FIX-4)

VB-CR-1 (WP-418c-B) for B-10.
