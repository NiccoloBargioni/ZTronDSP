# Verifier report — WP-431c, lens A

| Field | Value |
|---|---|
| Package | WP-431c — `IIRSystem { }`: `Pole`, `Zero`, `Section`, `DifferenceEquation`, the IIR design values |
| Lens | A (the first lens of "A, N") |
| Verifier | A, re-verification of M4b (agent, Opus 5.5); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (A-25, A-27; A-B8 of wave 2 is settled) |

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

The acceptance (§12): "Builder fixtures; conjugates completed; an element with a non-default `isActive` is rejected
(ACT-1)".

| Check | How it was run | Result |
|---|---|---|
| Builder fixtures | `compile-fixtures.sh` in the gates; the suite "IIRSystem (WP-431c)" in the runs above | 8 valid fixtures compile (`valid/DesignStagesOnSampledSequences.swift`: zeros, poles, a `HighPass` under `if`, a `for` loop, `if … else`, `if #available`, a system inside a system, `Filter(hum)`); the 142 invalid ones fail with their sentences, among them `DesignTapsInAnIIRSystem` and `DesignStageInAnIIRSystem` ("An IIRSystem holds poles, zeros, sections") |
| Conjugates completed | Probe `VerifierAProbes/p431()`; `python3 -I -B VerifierA/wp431_builders.py` | `Zero(at: 0.3 + 0.4j)`, `Pole(at: 0.5 − 0.2j)`, `Zero(at: −0.5)`: zeros 0.3 ± 0.4j and −0.5, poles 0.5 ∓ 0.2j and 0 (the pole that makes three zeros causal) |
| A non-default `isActive` is rejected (ACT-1) | The same probe | `LowPass(…, isActive: false)` and `BandBoost(…, isActive: <Binding>)` in a system: `invalidParameter(isActive)`, "element 0 of the system (LowPass) has an isActive of its own: a system is switched whole, through Filter(_:isActive:)"; `isActive: true` accepted |
| An element and a root finder written outside the package (kind 5), through the plan compiler | `VAExtProbes/ext()` (`VAOutsideElement`, `VAOutsideBothElement`); `VAProbes5/anOutsideRootFinderThroughADifferenceEquation()` (`VAQuadraticFinder`, closed forms for degrees 1 and 2, its roots scaled by 1 or 0.5) | The outside element's pair of poles 0.6 ± 0.5j and zero −1 lower to the section [0, 0.2, 0.2, −1.2, 0.61]; an element that returns a lone complex pole is kept by `zeroPoleGain` and refused when lowered, as `ZeroPoleGain` documents. The finder: with scale 1 the zeros, poles, analysis and lowered section equal the stock finder's ([0.05, 0.1, 0.05, −1.2, 0.61]); with 0.5 its own roots are what the system uses ([0.05, 0.05, 0.0125, −0.6, 0.1525]); equations compare equal with the same finder and unequal with another; a degree it does not solve gives its own typed error, "(at Filter[0])" when lowered |
| NUM-1 grid (kind 1) | `VAProbes6/g431c()`: each of `b[0…2]` and `a[0…2]` of `DifferenceEquation(b: [0.05, 0.1, 0.05], a: [1, −1.2, 0.61])` at the grid's 19 values, through `zeroPoleGain`, the analysis, the plan compiler and an `FIRSystem`; `Pole`, `Zero` radius and `Section` coefficients through the analysis (`VAGridProbes/g428b()`, WP-428b) | 399 calls: 282 results, 117 refused, 0 non-finite values. Every refusal of a finite value is true (a zero or a coefficient that is beyond the range, a pole outside the circle, a zero leading coefficient) except two: **A-27** |

`Int` traps: no entry of this package takes an `Int`.

## Lens checklist (§11.5): A — API, architecture, platform

| Rule | Checked | Result |
|---|---|---|
| Names and shapes (§6.3.7) | The digest; `api-digest.sh --check --build` | `Pole(at:)`, `Pole(radius:frequency:)`; `Zero(at:)`, `Zero(onUnitCircleAt:)`, `Zero(radius:frequency:)`; `Section(b:a:)` with `a = [1]`; `DifferenceEquation(b:a:rootFinder:)` with `.companionQR`; `IIRSystem(@IIRSystemBuilder _:)` with the six build functions. `IIRSystem.secondOrderSections(sampleRate:)` and `elementCount` are now in CR-018 item 11 |
| Strategy (§5.3), row by row | `PolynomialRootFinder`; the IIR rows reached through the response values (WP-431a) | A `public protocol` with `.companionQR`, passed as `rootFinder:`; the outside finder works (above). `IIRSystemElement` is an extension point, a `public protocol`, and an outside element works |
| Decorator (§5.5.2) | Reading; the probes | A system is an immutable description, resolved against the rate when it is analysed or lowered |
| VIS-1, API-6 | The digest | Protocols for the extension points, structs with `let` content; no settings object |
| Typed throws, signatures | The digest | `DSPError` throughout; the fix cycles made no member of this package throwing (fix-m4a added `try` in `SystemElements.swift` where `SecondOrderSections.zeroPoleGain()` became throwing, WP-403's change) |
| Concurrency, platform | `grep` | `Sendable`, `Hashable`; no UIKit, Combine, `AnyView`, `@unchecked`; iOS 15; `if #available` works inside the block |
| VIS-2 | Every public member and protocol requirement read by hand (`VerifierA/py/vis2_scan.py`, `vis2_judge.py`); stored `let` constants not counted, as in WP-431a | **A-25**. The builder functions are covered by the builder's statement ("may allocate the content they return") |

**Precision.** Not this lens's.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-25 | VIS-2 (`ZTronDSP-SPEC.md:961`) | `Sources/ZTronDSPDesign/Systems/SystemElements.swift:17` (the requirement `dependsOnSampleRate`), `:30` (its default); `Pole` `:199`, `:205`, `:228`, `:233`; `Zero` `:254`, `:259`, `:265`, `:286`, `:290`; `Section` `:314`, `:374`; `DifferenceEquation` `:474`; `ZeroPoleGain` and `SecondOrderSections` as elements `:591`, `:607`; `Systems/IIRSystem.swift:104` (`elementCount`), `:237` (`dependsOnSampleRate`), `:268` (`domain`) | Each says "Usable on any thread" (or nothing, for the requirement) and nothing on allocation. The statements that could cover them are scoped: `SystemElement` covers `parameters` and resolving; the element types "resolving it at a sample rate allocates"; `IIRSystem` "Resolving it is design maths: it allocates". Making a value, reading these properties and `replacingParameters` are not covered | **Blocking** (graded as every VIS-2 omission of this batch) |
| A-27 | A refusal is false where a finite result exists (§11.6; wave 4's precedent A-8); the contract fix-m4a wrote beside the guard is not kept (kind 4) | `Sources/ZTronDSPDesign/Systems/SectionPairing.swift:75` (`zero.squaredMagnitude`), `:73` (the product of a real pair), `:83` (the gain applied afterwards), `:86`–`88` (the refusal, added by fix-m4a, documented as "when a coefficient of a section lies beyond the range of a double"); root in WP-404's pairing, reached here through `IIRSystem` lowered | `Filter(IIRSystem { DifferenceEquation(b: [0.05, 0.1, ±gfm], a: [1, −1.2, 0.61]) })` is refused when the plan is compiled: "system: a coefficient of section 0 lies beyond the range of a double: [0.05, 0.10000000000000045, inf, -1.2, 0.61]" (for −gfm: [0.05, 5.95·10¹³⁷, −inf, …]). The section that exists is the equation itself, every coefficient a double; the same element gives finite zeros (−1 ± 5.996·10¹⁵⁴j), gain 0.05 and a margin of 0.219 in the analysis, and the taps [0.05, 0.1, gfm] in an `FIRSystem`. The squared magnitude overflows before the gain scales it | **Blocking** |

What would resolve A-25: a clause on allocation in each comment, or statements on the types and the protocol that cover
their members. A-27: form a section's coefficients so that a finite product is not lost to an intermediate (scale
before squaring), or keep a difference equation's own coefficients; or a documented range refused with a true reason.

Backlog: none of this package's own.

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-B8 (wave 2, backlog; the audit read it as blocking by §11.6): `IIRSystem.secondOrderSections(sampleRate:)` and `elementCount` named nowhere | Yes | Settled: CR-018 item 11, amended 2026-11-29, names both | `Docs/Process/changes/CR-018.md:25`; the digest unchanged for them |
| B-6 (D6): elements kept as typed boxes, compared by type and value; every refusal of the builder tested | No | Nothing broken in this lens's domain | `IIRSystemTests`' three new tests pass; equality with the same and another root finder (above) |
| GA-1, GB-4 (7.8): `theElementsOfASystemRefuseOrResolve` | No | Nothing broken in this lens's domain; it does not reach A-27 | It passes |
| Other cycles' changes in this package's files | No | `SystemElements.swift`: m9-docs, fix-m4a (`try`), fix-m4b (D4, D6); `IIRSystem.swift`: m9-docs, fix-m4b (D6); `SectionPairing.swift`, which lowers the system: fix-m4a, whose guard is A-27 | The probes and the grid above |

## Change requests filed (FIX-4)

None.
