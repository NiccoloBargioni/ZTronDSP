# Verifier report — WP-431b, lens A

| Field | Value |
|---|---|
| Package | WP-431b — Equaliser values `BandBoost`, `LowShelf`, `HighShelf` |
| Lens | A (the first lens of "A, N") |
| Verifier | A, re-verification of M4b (agent, Opus 5.5); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (A-24) |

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

The acceptance (§12): "Each resolves to its design; the bandwidth forms of §6.3.5; a band past the limit is rejected".

| Check | How it was run | Result |
|---|---|---|
| Each resolves to its design | The suite "Equaliser values (WP-431b)" in the runs above. Probes `VerifierAProbes/p431()` and `p431b()` at 48 kHz, each value resolved through an `IIRSystem` and compared with `EqualizerDesign` called directly; `python3 -I -B VerifierA/wp431_builders.py` | `BandBoost(1 kHz, +6 dB, 1 octave, order 3)`: the design's sections exactly (`boost-equal`). The 96 band boosts below: zeros, poles and gain equal to the design's (difference 0). Shelves (200 Hz −4 dB, 3 kHz +6 dB, and four more, low and high): zeros, poles and gain equal in 6 of 6; the system pairs the roots itself, and the two cascades' responses differ by at most 1.31·10⁻¹³ of the peak |
| The bandwidth forms of §6.3.5 | `p431b`: 96 designs (centres 100 Hz, 1, 10 and 18 kHz; `.hertz(0.3·f₀)`, `.octaves(0.7)`, `.q(1.8)`; orders 1, 2, 3, 6; +9 and −14 dB); the half-gain frequencies found on each response here and compared with the definitions (the Cookbook's α = sin ω₀/2Q for `.q`) | Relative error of the width at worst: hertz 1.87·10⁻¹², octaves 4.46·10⁻¹², Q 1.38·10⁻¹³; centre gain within 2.31·10⁻¹² dB |
| A band past the limit is rejected | `p431b`: 13 bands near 0.49·f_s = 23 520 Hz, orders 1 and 4, through the system and through the plan compiler (`PlanCompiler.lower`, as `attach` does); `p431`: four more | Rejected by both paths, `invalidParameter(bandwidth)`: 21 kHz with 1 octave and 22 kHz with 0.5 octave, whose upper half-gain frequencies would be 23 609.7 and 23 549.2 Hz. The other 11 are accepted by both, and their measured upper half-gain frequency equals the relation's and lies below the limit (23 519.8 Hz at 23 kHz with 0.1 octave). The four of `p431` (20 kHz, 1 octave; 23 kHz, 100 Hz; 23 400 Hz, 20 Hz; 16 kHz, Q 2) lie within the limit and are accepted |
| A rounding rule written outside the package (kind 5) | `VAExtProbes/ext()`: `BandBoost(center: 1 kHz, gain: 6 dB, bandwidth: 1 octave, rollOff: 30 dB/oct, rounding: VAOutsideRounding())`, the rule always order 7, lowered by the plan compiler | 7 sections: the rule's order reaches the design |

## Lens checklist (§11.5): A — API, architecture, platform

| Rule | Checked | Result |
|---|---|---|
| Names and shapes (§6.3.5) | The digest; `api-digest.sh --check --build`; `compile-fixtures.sh` | `BandBoost(center:gain:bandwidth:order:isActive:)` with `order = 1`, and `(center:gain:bandwidth:rollOff:rounding:isActive:)`; `LowShelf`/`HighShelf(midpoint:gain:slope:isActive:)` with `slope = .slope(1)`; `Bandwidth` `.hertz`, `.octaves`, `.q`. IIR elements and stages, not FIR elements (`DesignEqualizerInAnFIRSystem` fails with "An FIRSystem holds FIR elements") |
| Strategy (§5.3), row by row | `RollOffRounding` | A `public protocol` (CR-029 item 2), passed as `rounding:`; the outside rule works (above). `Bandwidth` and `ShelfSlope` are forms of a quantity, not strategies, and are named in CR-018 item 11 |
| Decorator (§5.5.2) | Reading; the probes | Immutable descriptions, designed when resolved or lowered |
| VIS-1, API-6 | The digest | Structs with `let` properties; no settings object |
| Typed throws, signatures | The digest | `DSPError` throughout; no member made throwing by the fix cycles |
| Concurrency, platform | `grep` | `Sendable`, `Hashable`; no UIKit, Combine, `AnyView`, `@unchecked`; iOS 15 floor |
| VIS-2 | Every public member read by hand (`VerifierA/py/vis2_scan.py`, `vis2_judge.py`); stored `let` constants not counted, as in WP-431a | **A-24** |

**Precision.** Not this lens's.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-24 | VIS-2 (`ZTronDSP-SPEC.md:961`) | `Sources/ZTronDSPDesign/Stages/EqualizerStages.swift:129`, `:140` (the two `BandBoost` initialisers), `:190` (`BandBoost.dependsOnSampleRate`), `:234`, `:271` (`LowShelf.init`, `dependsOnSampleRate`), `:314`, `:351` (`HighShelf`, the same) | Each says "Usable on any thread" and nothing on allocation. The types' statement covers designing only ("Designing, which allocates, happens when the stage is resolved or lowered"), not making a value or reading the property; the roll-off initialiser turns the slope into an order when it is called. `MatchedPeak`'s two members (`:401`, `:439`) are WP-422's A-15, graded alike | **Blocking** |

What would resolve A-24: a clause on allocation in each comment, or a statement on each type that covers its members.

Backlog: none.

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| — (no finding of wave 2 against this package; the audit named no gap) | — | — | — |
| GA-1, GB-4 (7.8): `theResponseAndEqualiserStagesRefuseOrLower` | No | Nothing broken in this lens's domain: the refusals are typed and named | It passes |
| Other cycles' changes in this package's files | No | `EqualizerStages.swift` was changed by m9-docs (documentation), fix-m4a (D8: `BandBoost`'s rounding rule applied when the stage is made) and fix-m4b (documentation of `MatchedPeak`'s `.q`, CR-038 item 4). Nothing broken in this lens's domain; the outside rule reaches the design | The probes above |

## Change requests filed (FIX-4)

None.
