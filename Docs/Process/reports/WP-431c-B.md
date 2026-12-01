# Verifier report — WP-431c, lens N

| Field | Value |
|---|---|
| Package | WP-431c — IIRSystem { }: Pole, Zero, Section, DifferenceEquation, the IIR design values |
| Lens | N — numerics |
| Verifier | B, an agent; not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (B-10, B-11) |

## What was received (VER-2)

- [x] The brief (`53-verifier-b-m4br.md`), the fix record `fix-cycle-1-WP-418c-440.md`, my wave-2 report (read before it was replaced) and `audit-m4b-B.md`
- [x] §6.3.7, ACT-1, NUM-1, VIS-2, §11.6, §12 row WP-431c; CR-038 items 3 and 8
- [x] The revision, as a checkout that builds and runs (`ztdsp-27-vm4brb`)
- [x] Test, gate and coverage output of my own runs
- [x] Nothing of Verifier A's findings for this batch

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| Builder fixtures | Probe `VerifierBProbes` (p431c) and `python3 VerifierB/oracles/o431c.py`: systems of poles, zeros (by radius and frequency, on the unit circle), sections, difference equations and IIR design values, against their factors multiplied out independently; control flow in the builder | 32 checks, 0 failed |
| Conjugates completed | same oracle: a complex pole or zero given once gives its conjugate; a real one does not | pass |
| An element with a non-default `isActive` is rejected (ACT-1) | same oracle: `BandBoost(…, isActive: false)` and a bypassed shelf as elements are refused naming `isActive`; an explicit `isActive: true` equals the default (ACT-12) | pass |
| NUM-1 grid | `VBGridArgumentTests` (`theElementsOfASystemRefuseOrResolve` kind): every numeric argument of every element at the grid's values; gains that multiply beyond the range; Int extremes for orders | no non-finite value returned; refusals typed; names: B-10 |

## Lens checklist (§11.5)

- **N — numerics.**
  - *Precision chosen:* elements resolve to a `ZeroPoleGain` in `Double`; the system's gain is the product of the elements' gains, refused when it is not finite. Appropriate.
  - *Edge cases:* radius 0, 1 and above; frequencies at 0, Nyquist and above it (refused naming `frequency`); an empty `Section`, a section of length 1; non-finite coefficients and gains (refused by the element's index); `Pole(at: 0)` (CR-038 item 3, the factor 1).
  - *Independent computation:* `search_lens_n.py 431c` computes r·e^{±j2πf/fs} in Decimal from the doubles given and compares with the code's roots.
  - *First input that loses accuracy (own search):* `IIRSystem { Pole(radius: 0.9, frequency: f) }` at 48 kHz, 1 287 cases, none refused. Going down from 1 kHz to 1e-300 Hz: at most 0.87 ulps (real) and 1.97 ulps (imaginary). Going up: the imaginary part is off by more than 4 ulps from 21 600 Hz (4.96 ulps), by more than 1 000 ulps from 23 992.41 Hz (4.8e-13 relative) and by 2.15e-7 relative at 23 999.999 976 Hz. That is within twice the conditioning of sin(2πf/fs) in f at that point (|θ·cot θ|·2⁻⁵³ ≈ 1.1e-7): the loss is the input's, not the method's. Radius 1 − 10^(−k/2) up to 1 − 1e-20 at 1 kHz: at most 1.32 ulps. No finding.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| B-10 | CR-038 item 8 (the change request misdescribes the code) | the elements' initialisers in `Systems/SystemElements.swift` | `Zero(onUnitCircleAt: .hertz(.nan))` is refused naming `frequency`, the type's own name; the argument that holds the value is `onUnitCircleAt`. Shared finding: WP-418c-B (VB-CR-1), 422, 431a, 431d, 432a, 432b, 432c. Reproduction: `VerifierB/run-probes.sh ZTronDSPDesignTests/VBGridArgumentTests` → `grid.jsonl` | blocking |
| B-11 | VIS-2 ("documented with its threading contract: which context may call it, and whether it may allocate"); wave-4 B-6 … B-9 precedent | `Systems/SystemElements.swift:17` (requirement `dependsOnSampleRate`), `:30` (its default), `:591` (`ZeroPoleGain`), `:607` (`SecondOrderSections`) | Each says "Usable on any thread." and nothing on allocation. The protocol's statement (`:9–10`) covers `parameters` and resolving, not this member. Shared with WP-431d. | blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| B-6 (wave 2): COV-3, `IIRSystem.swift` at 96.88 % | yes | fixed | 100 % (163 of 163) in my instrumented run. The fix (D6: typed boxes, every refusal tested) was checked line by line: the element guard broken (`IIRSystem.swift:144`, `mutate.py` `undo-B6-element`) fails `anElementThatIsNoFiniteDigitalSystemIsRefusedByItsIndex()` (2 issues); the gain guard broken (`:158`, `undo-B6-gain`) fails `gainsThatMultiplyBeyondRangeAreRefused()` (2 issues). Restored; identical |
| B-2 (WP-431d, the pole at the origin) | yes (this lens, WP-431d) | fixed; nothing broken here | `bothBuildersReadAPoleAtTheOriginAsTheSameFactor()` passes; with the FIR reading put back (`undo-B2-pole-taps`) it fails with 2 other tests (20 issues) |
| GB-4 (refusals of the elements) | no | nothing broken | `theElementsOfASystemRefuseOrResolve` passes; my grid finds no non-finite value |
| Audit gaps (lens N) | — | closed | above |

## Change requests filed (FIX-4)

VB-CR-1 (WP-418c-B) for B-10. None for B-11, a defect of the comments.
