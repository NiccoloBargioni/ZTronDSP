# Verifier report — WP-110a, lens A

| Field | Value |
|---|---|
| Package | WP-110a — Signal domains, `SampledSequence`, the sink-capability protocols, run-time `DomainTag` |
| Lens | A |
| Verifier | A (agent); not the implementer, not the other verifier, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; in the ledger the 74 fixed packages are set back to Verifying) |
| Fix cycle | 1 |
| Verdict | `pass` |

## What was received (VER-2)

- [x] The brief (`briefs/48-verifier-a-m1r.md`), the fix record `Docs/Process/reports/fix-cycle-1-WP-101-121.md`, `audit-m1-A.md`, and this lens's report of cycle 0, which this one replaces
- [x] The specification sections it cites (§5.2, ORD-2, EXT-1, O-11, VIS-1, VIS-2, the row of §12) and CR-036 (Proposed)
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m1r-a`); before and after every run the tree was compared byte for byte with a SHA-256 baseline of 1 381 files (`VerifierA/tree-check.sh`)
- [ ] The test, lint and coverage output: not handed over; the verifier ran tests and gates itself; coverage was not measured (lens T)
- [x] Nothing of the other verifier's findings beyond the B-numbers and subjects in the fix record's table; no report of Verifier B read. The fix record is the implementer's account: none of its claims is taken as evidence

## Acceptance checks run by the verifier (VER-3)

Runs (simulator `ztdsp-27-vm1ra`; logs in `.build/logs/` of the verifier's checkout; scripts and probes in `VerifierA/`, see its README):

- **[D]** `VerifierA/run-m1.sh r1-debug-1 test`: the 28 M1 suites, 204 tests, Debug: all pass. **[X3]** `VerifierA/final.sh` (`r1-debug-x3`), from the clean tree: 204 tests × 3 repetitions, 0 issues.
- **[R]** `VerifierA/release.sh r1-release`: the 28 suites in Release, serially: all pass.
- **[G]** `VerifierA/gates.sh g1`: compile fixtures (8 valid compile, 142 invalid fail with their sentences, the O-11 fixtures among them), order matrix, api-digest, docs audit, `doc-coverage.sh`, lint-bans: every gate exit 0.
- **[U]** `VerifierA/undo-fixes.sh u1` (`undo-A-21-default-tag`) and `undo-gates.sh u3` (`undo-A-22-contract`): a fix undone, the tests or the docs audit run on the changed tree; restored, tree identical.

| Check | How it was run | Result |
|---|---|---|
| Tags are distinct | [D][X3][R] `SignalDomainTests/tagsAreDistinct()` | pass |
| Conformances equal the tables of §5.2 | [D][X3][R] `sampledSequencesAreSamplesNoveltyAndScalar()`, `sinkCapabilitiesFollowTheTable()`, `framesAreDeliveredAsTheTableSays()`, `everyStockDomainHasTheCapabilitiesOfSection52()`, `valueKindsFollowTheirProtocols()`; [G] the O-11 must-not-compile fixtures and the order matrix | pass |
| A domain of the app's own has what its type says (EXT-1, ORD-2, CR-036) | [D][X3][R] `CustomDomainTests` (2 tests); [U] u1 | pass; with the fix undone both fail ("Emit cannot follow a signal of the domain ZTronDSPCoreTests.AppLoudness"; the tag's capabilities `(false, true, false)` not reported). pass |

## Lens checklist (§11.5)

- **A — API, architecture, platform.** Names and shapes per §4–§8. Strategy and Decorator conformance. DEP, EXT and VIS rules. Immutability and no configuration objects (IMM, API-6). Sendable, concurrency and background rules (§9.2). Availability (PLAT-1). UIKit boundary (§8.6). Approval-gated API (§9.5). Typed errors. Public API documented with its threading contract.

- Names and shapes (§5.2): `SignalDomain` with `SampledSequence`, `RealVectorDomain`, `ScalarValuedDomain`; `Spectrum<Axis, Values>` over `SpectralAxis` and `SpectralValues`; the stock domains `Samples`, `Quefrency`, `MelCepstrum`, `Chroma`, `Lags`, `TempoSpectrum`, `Envelope`, `Novelty`, `Scalar`; `DomainTag` with `.custom(_:sampledSequence:realVector:scalarValued:)` as CR-036 (Proposed) words it.
- Strategy (§5.3): not applicable; domains are types, not algorithms. Decorator (§5.5.2): not applicable here; the tags are what the plan compiler checks the description against (ORD-2).
- VIS-1 and EXT-1: the extension point, a domain of the app's own, is the `public protocol` `SignalDomain` with its capability protocols; `CustomDomainTests` runs a pipeline over one. API-6: no options object. IMM and Sendable: the domains are caseless enums; `DomainTag` is an immutable `Sendable` value. Availability: none needed. UIKit, Combine, `AnyView`: none ([G] lint-bans). Typed errors: an order violation is `invalidStageOrder`.
- VIS-2: [G] docs audit; doc-coverage `Domains/SignalDomain.swift` 79 public symbols, 0 undocumented; read: each declaration states its threading contract.

## Findings (VER-4)

None.

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-21 | yes | Fixed on the reading of CR-036 (Proposed) | [U] u1 with `undo-A-21-default-tag`: `theTagOfADomainOfTheAppsOwnSaysWhatItsTypeSays()` fails (`CustomDomainTests.swift:77`, `:82`) and `aPipelineOverADomainOfTheAppsOwnRunsAsItCompiles()` fails (`:94`); restored, tree identical. The `.custom` tag's shape rests on CR-036 until it is accepted (A-66) |
| A-22 | yes | Fix confirmed | [U] u3 with `undo-A-22-contract`: the docs audit reports "SignalDomain.swift:44: [no contract] protocol SpectralAxis" (exit 1); restored; on the tree the audit is clean [G] |
| B-30 | no | nothing broken in this lens's domain | `everyStockDomainHasTheCapabilitiesOfSection52()` passes; the O-11 fixtures fail with their sentences [G] |
| audit A, point 4 (Strategy, Decorator, VIS-1, API-6) | yes | closed in this report | the lens block |

## Change requests filed (FIX-4)

None new. A-21 rests on CR-036, already filed (Proposed).
