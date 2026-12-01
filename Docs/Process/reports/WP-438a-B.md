# Verifier report — WP-438a, lens A

| Field | Value |
|---|---|
| Package | WP-438a — `Subsample(by:phase:)` and `Upsample(by:)` stages |
| Lens | A — API, architecture, platform |
| Verifier | B, an agent; not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `pass` |

## What was received (VER-2)

- [x] The brief (`53-verifier-b-m4br.md`), the fix record `fix-cycle-1-WP-418c-440.md`, my wave-2 report (read before it was replaced) and `audit-m4b-B.md`
- [x] §6.12, ENV-1, ACT-3, NUM-1, §5.3, §5.5.2, VIS-1, VIS-2, API-6, PLAT-1, §12 row WP-438a; CR-018 item 11, CR-032 item 2
- [x] The revision, as a checkout that builds and runs (`ztdsp-27-vm4brb`)
- [x] Test, gate and coverage output of my own runs
- [x] Nothing of Verifier A's findings for this batch

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| ≡ the toolkit functions | `RateStageTests.subsampleAndUpsampleAreTheToolkitFunctions` passes in Debug, in Release and in three repetitions. Read: it compares the stages' output with `subsampled(_:by:phase:)` and `upsampled(_:by:)` bit for bit over the factors 1, 2, 3 and 7, the block sizes 1, 64, 100 and 512 and the phases 0, 1, factor − 1, factor + 1 and −1, and `Upsample` then `Subsample` by the same factor with the input, bit for bit. On my signal grid (`VBGridExtraTests/rateChangersGainAndFiltersOnExtremeSignals`) both stages pass every value through unchanged at every amplitude, 1e-25 and ±3.4028235e38 included (largest magnitude equal to the input's; 0 of 56 calls with a value that is not finite) | pass |
| Rates in the environment follow | The same test checks 16, 192 and 72 kHz downstream and no latency. Through the plan compiler with a stage written outside the package (`VBRateWitness`, a gain equal to its rate over 48 kHz): after `Subsample(by: 2)` it lowers to `gain(factor: 0.5)`, after `Upsample(by: 5)` to `gain(factor: 5.0)`; the stages lower to `subsample(factor: 2, phase: 0)` and `zeroStuff(factor: 5)` (`lensA.jsonl`) | pass |
| NUM-1 grid (audit kind 1) | `VBGridArgumentTests/theRateChangersRefuseOrChangeTheRate`: `Subsample` 9 calls and `Upsample` 5 over the extreme integers; factors 0, −1, 4 097, `Int.max`, `Int.min` are refused naming `factor` ("between 1 and 4096"); phases `Int.max`, `Int.min`, 0 and −1 are taken modulo the factor as documented (`RateStages.swift:161`, `:187`) | pass |

## Lens checklist (§11.5)

- **A — API, architecture, platform.**
  - *§5.3 catalogue.* No row belongs to these stages: §6.12 fixes them as the toolkit's `subsampled` and `upsampled`; the kernels run under the environment's `Implementation`.
  - *Decorator (§5.5.2).* `SequenceStage` values; switched off they suspend the rest of the branch (ACT-3): `aRateChangerThatIsSwitchedOffSuspendsWhatFollows` passes.
  - *VIS-1/VIS-2.* `RateStages.swift`: 29 public members, each with its statement (the type comments of `Subsample` and `Upsample` say "An immutable value, usable on any thread; `lower(_:)` runs on the control context and may allocate"); the fluent twins (`Fluent.swift:331`, `:337`) carry theirs.
  - *API-6, PLAT-1, throws.* No options object; iOS 15, no `@available`; `lower` throws `DSPError` as before; no member was changed by fix cycle 1.
  - *The line changed:* none (lens A).

## Findings (VER-4)

None.

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| Wave 2: none raised for WP-438a | — | — | — |
| BL-2 (wave 2, WP-436 and 438b): the rate changers' public additions | no | nothing broken in this lens's domain | `DSP.maximumRateChangeFactor`, the bound these stages check, is named by CR-032 item 2 |
| Audit gaps: PLAT-1, §5.3, Decorator, VIS-2 member by member, an outside stage through the plan compiler | — | closed | above |

## Change requests filed (FIX-4)

None.
