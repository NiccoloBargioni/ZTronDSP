# Verifier report — WP-418c, lens A

| Field | Value |
|---|---|
| Package | WP-418c — Order from a tolerance scheme |
| Lens | A — API, architecture, platform |
| Verifier | B, an agent; not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (B-6, B-10, B-11) |

## What was received (VER-2)

- [x] The brief (`53-verifier-b-m4br.md`), the fix record `fix-cycle-1-WP-418c-440.md`, my wave-2 report (read before it was replaced) and `audit-m4b-B.md`
- [x] §6.3.3, §5.3, §5.11, §9.3, §11, §12 row WP-418c; CR-018, CR-029, CR-038, CR-040; the wave-4 reports of M4a
- [x] The revision, as a checkout that builds and runs (`ztdsp-27-vm4brb`)
- [x] Test, gate and coverage output of my own runs
- [x] Nothing of Verifier A's findings for this batch

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| Golden | `ZTronDSPDesignTests` in Debug (437 tests in 47 suites passed) and Release (WP-433-B); `FilterOrderTests` holds the `iir_order.py` vectors; `golden.sh --check`: 207 files match | pass |
| The resulting filter meets its scheme | `theDesignFromASchemeMeetsItsScheme` (A-B5) passes. Probe `VBLensATests/outsideComponentsKeepTheRowsAcceptance()`: an outside-written `FilterOrderStrategy` driven through `IIRDesign` and a `LowPass` stage in a running pipeline: order 8, −1.0000 dB at the pass-band edge (≥ −1), −42.60 dB at the stop-band edge (≤ −40), pipeline against analysis 6.0e-4 dB; its kernels equal the stock strategy's; past Nyquist behind `Decimate(by: 4)` it is refused naming `stopband` | pass inside the domain; fails for tiny losses (B-6) |
| NUM-1 grid (audit kind 1) | `VBGridArgumentTests/theSchemeInitialisersOfIIRDesignRefuseOrDesign()`, `VBGridExtraTests/orderStrategies()`: every numeric argument of the scheme initialisers and of `minimumOrder` at 0, −0, 5e-324, 2.2e-308, 1e±150, 1e±300, ±gfm, NaN, ±∞, as values and as factors; 4 families × 4 responses × 2 domains. No call returned a non-finite value | refusals as below |
| Traps (audit kind 3) | `VBTrapTests/customOrderStrategy()` in its own process: an outside strategy returning order `Int.max`, `Int.min`, 0, −1 and natural frequencies gfm, 5e-324, NaN; control order 8 | no trap; each refused or designed |

## Lens checklist (§11.5)

- **A — API, architecture, platform.** Names and shapes per §6.3.3; the digest is unchanged by fix-m4b and `api-digest.sh --check` passes. §5.3 row "IIR order from a tolerance scheme": `FilterOrderStrategy` is a protocol (Strategy), one stock conformer per family except Bessel (FilterOrderStrategy.swift:363–379); an outside conformer runs through the plan compiler with the row's acceptance holding; no public enum of stock cases. No member made `throws` by any cycle (digest diff since wave 2 touches only `SecondOrderSections`, M4a). Immutable values, no options object (API-6). PLAT-1: `Package.swift` declares iOS 15; no `@available` in the file and the build for the deployment target succeeds. Typed errors: B-10. VIS-2 read member by member (`VerifierB/vis2_alloc.py` as a reading aid, then each comment read): B-11. The line changed: none (lens A).

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| B-6 (wave-4 B-3, inherited) | a result is wrong; the row's acceptance | `IIR/FilterOrderStrategy.swift` (`minimumOrder`), reached through the scheme initialisers of `IIRDesign` and `LowPass` | Digital low-pass, 1 kHz / 2 kHz, 40 dB, 48 kHz. Orders computed independently (`VerifierB/oracles/o418c_orders.py`: Decimal, elliptic integrals by the AGM) against the code: loss 1e-46 dB needs Butterworth 84, Chebyshev I/II 45 — refused "stopband: no finite order meets this scheme"; 1.18e-38 dB: 71 / 38; 1e-150 dB: 256 / 136; 1e-300 dB: 503 / 266; 2.2e-308 dB: Chebyshev 273; 5e-324 dB: Chebyshev 287 and elliptic 189, the elliptic refused "minimumAttenuation: the minimum attenuation must exceed the maximum loss". All ≤ 512: each refusal is false. Butterworth at 2.2e-308 and 5e-324 dB needs 516 and 542 (> 512): the refusal is right, its reason is not. Same for analog and the other responses. This package adds the path: the scheme initialisers and the stage pass the refusal on under `stopband`. | blocking |
| B-10 | CR-038 item 8, "A refusal names the argument that holds the value" (the CR misdescribes the code) | scheme path of `FilterOrderStrategy.swift` | Analog band-stop scheme, pass-band edge 1e150 Hz → named `response`; 1e300 Hz (Chebyshev, elliptic) → `transformation`; minimum attenuation scaled by 1.4e-45 → `order` ("the gain of the design, about 10^450, lies beyond the range of a double"). None is an argument of the entry; the values are held by `passband` and `minimumAttenuation`. Shared finding: WP-422-B, 431a-B, 431c-B, 431d-B, 432a-B, 432b-B, 432c-B. Reproduction: `VerifierB/run-probes.sh ZTronDSPDesignTests/VBGridArgumentTests` → `extra.jsonl`/`grid.jsonl` | blocking |
| B-11 | VIS-2 (§5.11); wave-4 B-6/B-8 precedent | `IIR/FilterOrderStrategy.swift:363–379` | `static var butterworth`, `chebyshev1`, `chebyshev2`, `elliptic`: "The Butterworth estimate. Usable on any thread." — no allocation half. The protocol's statement (:29–31) covers its conformers ("the stock ones do not allocate") and `minimumOrder`, not these members of the protocol extension. | blocking |
| BL-4 | Typed errors, reason only | scheme path | A negative tiny loss (−5e-324 … −1e-46 dB) is refused "stopband: no finite order meets this scheme" instead of as a loss that is not positive; an outside strategy returning a natural frequency of gfm or 5e-324 is refused naming `cutoff`, a derived value. Refused and typed; wave-4 A-NB21 precedent. | non-blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-B5 (the scheme met) | no (A) | nothing broken | `theDesignFromASchemeMeetsItsScheme` passes; outside-strategy probe holds |
| Audit gap: PLAT-1 not named | — | closed | stated above |
| fix-m4a D8 (`RollOffRounding` a protocol, CR-029) | no | nothing broken here | outside rounding probes pass (WP-432a-B) |

## Change requests filed (FIX-4)

**VB-CR-1 — What a refusal names (amends CR-038 item 8).** *Status:* proposed by Verifier B, for the owner. *Problem:* CR-038 item 8 says "A refusal names the argument that holds the value". The code names the type or a derived quantity: `frequency` for a `Frequency` given as `cutoff:`, `onUnitCircleAt:`, `transition:` or inside `bands:`; `response` for an edge given as `from:` or `passband:`; `order` for a cutoff or an attenuation whose design leaves the range of a double; `transformation` for an edge of 1e300 Hz; `sections` for a system given to `Filter(_:)`; `bandwidth` for the centre or the gain of a matched peak (`MatchedPeakDesign`, the `MatchedPeak` stage) and for the centre of a band boost, whose band they make unrealisable; and no name at all ("Unstable design") for a shelf's `slope` that the item says names `slope` (finding B-10 of WP-418c, 422, 431a, 431c, 431d, 432a, 432b and 432c). *Proposal:* either (a) every entry re-names a refusal of a value one of its arguments holds with that argument's label, as `DSP.rateChangeTaps` already does for `rejection` (`RateStages.swift:57–60`), and the shelves name `slope` as the item says; or (b) item 8 is amended to read: "A refusal names the argument that holds the value. A `Frequency` that is not finite or not positive is refused as `frequency`; a quantity the design derives from its arguments (an order, the gain of the design, an edge of the transformed response, the band of an equaliser, a coefficient of the realised cascade) is refused under the name of that quantity: `order`, `response`, `transformation`, `bandwidth`, `sections`; a design whose realised cascade is not stable is refused as `unstableDesign`, naming no argument." *Packages paused:* none until the owner decides; the finding stays blocking while the CR misdescribes the code.
