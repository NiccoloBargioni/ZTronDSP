# Verifier report — WP-501c, lens A

| Field | Value |
|---|---|
| Package | WP-501c — `.custom { t in … }`: sampling, equality by probe values, the checks of WIN-3 |
| Lens | A (the first lens of the row: A, N) |
| Verifier | A (agent); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` |

## What was received (VER-2)

- [x] The brief (`briefs/54-verifier-a-m5ar.md`)
- [x] The specification sections it cites; CR-012, CR-019, CR-039 and CR-040 (all Proposed)
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m5ar-a`)
- [x] The records of the six fix cycles, my lens's wave-2 report of this package (read before it was replaced) and `audit-m5a-A.md`; the wave-4 reports and audits of M1
- [x] Of the other verifier, only what the record of fix cycle 1 names; no `WP-5xx-B.md` and no `audit-m5a-B.md` was opened

## Acceptance checks run by the verifier (VER-3)

Runs, probes and references as in `WP-501a-A.md`.

| Check | How it was run | Result |
|---|---|---|
| Equal closures give equal descriptions | `WindowTests.customWindowsCompareByTheirProbeValues` (both batches); my probe `VerifierAProbes.equalClosuresWrittenApartGiveEqualDescriptions`: two Hann closures written apart against a Hamming one, as windows, as `STFT` descriptions, symmetric and logged, and in a `Set`; closures that return 0, NaN, ∞, or NaN at t = 0.5 | passed; the probe passed (`runs/probes-1.log`): equal windows, equal hashes, equal descriptions, two distinct members in the set, and the four unusable closures refused in both precisions |
| A non-finite or all-zero window is a typed error | `WindowTests.aWindowThatCannotBeUsedIsATypedError`, `STFTTests.anUnusableWindowIsRefusedAtAttach`, `InverseSTFTTests.anUnusableWindowIsRefusedAtAttach` (both batches); my probe `recheckA2AWindowNotFiniteInSinglePrecisionIsRefusedEverywhere` at `samples`, `doubleSamples`, `STFT`, `InverseSTFT` and `WindowAnalysis`, with a `.hann` control that attaches | passed; the probe passed (`runs/followups-2.log`): `{ _ in 1e300 }` refused everywhere with "sample 0 of the window is inf in single precision"; `{ _ in 1e-50 }` with "the window is zero everywhere in single precision"; a symmetric window of 16 that is 4·10³⁸ at one sample with "sample 8 of the window is inf in single precision" |
| The same from outside the package (wave-4 item 5) | `VerifierAOutsideStages.anOutsideCustomWindowThroughTheTransform`: a custom window written with the public API only, through `STFT` and the plan compiler | passed (`runs/probes-1.log`) |

## Lens checklist (§11.5)

- **A — API, architecture, platform.** Names and shapes per §4–§8. Strategy and Decorator conformance. DEP, EXT and VIS rules. Immutability and no configuration objects (IMM, API-6). Sendable, concurrency and background rules (§9.2). Availability (PLAT-1). UIKit boundary (§8.6). Approval-gated API (§9.5). Typed errors. Public API documented with its threading contract.
  - Names and shapes: `Window.custom(_:)`, `.symmetric`, `.periodic`, `.half`, `.logged()`, `samples(count:)`, `doubleSamples(count:)` as §6.4.2 and §5.11.1 give them; `Scripts/api-digest.sh --check`: "10 digests equal the built modules", and `spec-map.tsv` "lists every public symbol of 10 digests in 723 lines".
  - §5.3, row by row for this package: the window is a `struct` with static members and a `.custom` closure case (§5.11.1), not a `public enum` of stock cases; `HannScaling` is a two-case enum that §6.4.2 specifies. Conforms.
  - Decorator: `.symmetric`, `.half` and `.logged()` return a `Window` and keep the shape; equality covers them (`Window.swift:131–146`). Conforms.
  - VIS-1: not applicable as a protocol; §5.11.1 makes the caller's extension a closure value, `@Sendable (Double) -> Double`.
  - API-6 and IMM: no options object; an immutable value.
  - Sendable and §9.2: `Window: Hashable, Sendable`; the closure is `@Sendable`; sampling is control-context work and says so (`:17–19`).
  - PLAT-1: no API above iOS 15. §8.6 and §9.5: no UIKit, no Combine, no `AnyView` (`Scripts/lint-bans.sh`: clean, 654 files).
  - Typed errors: `throws(DSPError)`; the refusals name the parameter and the precision (D1).
  - VIS-2, both halves on every member (`python/vis2_strict.py`, not `docs.sh` alone): `Window.swift` 23 public declarations, 0 without a context and an allocation statement in its own or its type's comment. `Scripts/docs.sh --audit` also passes.
  - Section 4 point 10 of the record (the custom window's comparison documented as allocating, `:18–19`, `:122`): the statement is conservative, not wrong in a way that harms a caller; not a finding.
  - §9.3 traps: count 0, −1 and `Int.min` refused by name; `Int.max` stops the process (A-71).
  - Changes by other cycles: none (`Window.swift`: fix cycle 1 of M5a only).

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-71 | §9.3: no stop through invalid input | `Sources/ZTronDSPCore/Toolkit/Window.swift:212–222` (`[Double](repeating: 0, count: length)` at :219) | `Window.custom { _ in 1 }.samples(count: .max)` ends the process (trap case `window-custom-samples-max`, exit 65, "started"); control at count 1 returns 1 value. As in WP-501a and 501b; graded as A-59 of wave 4. Reproduce: `VerifierA/scripts/traps.sh window-custom-samples-max window-custom-samples-control` | blocking |

What would resolve it: as in `WP-501a-A.md`, a count above a stated limit refused with `invalidParameter` before the
closure is sampled or anything allocated (`:212–222`), the limit documented, and a test of a custom window at the limit
and one past it.

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-2 (single-precision samples not checked) | yes | fixed | with `try Window.check(single, precision: "single")` replaced by `_ = single` (`mutations.py`, group UA): `aWindowThatCannotBeUsedIsATypedError` fails with 20 issues (`reason?.contains("in single precision")`); `STFTTests.anUnusableWindowIsRefusedAtAttach` fails ("1e39, .none: attached, and emitted 13 frames, 832 values not finite"); `InverseSTFTTests.anUnusableWindowIsRefusedAtAttach`, run alone, stops the process (`runs/undo-UA-b-2.out`). Restored and compared byte for byte; `git diff --stat -- Sources Tests` empty |
| A-7 (custom windows equal as numbers compared unequal) | yes | fixed (D2) | `customWindowsCompareByTheirProbeValues` passes in both batches; my probe of closures written apart passes |
| B-1 (the defect of A-2) | no (B) | fixed with A-2; nothing broken in lens A's domain | the refusal names the precision; no signature changed |
| B-2, B-9 (equality, ±0 at a probe point) | no (B) | nothing broken in lens A's domain | D2 changes `==` and `hash(into:)` of an internal type only; no public signature changed, no change request needed |

## Change requests filed (FIX-4)

None.
