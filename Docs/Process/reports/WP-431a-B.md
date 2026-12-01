# Verifier report — WP-431a, lens N

| Field | Value |
|---|---|
| Package | WP-431a — Response values LowPass, HighPass, BandPass, BandStop over an IIR family or an FIR method |
| Lens | N — numerics |
| Verifier | B, an agent; not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (B-10, B-14) |

## What was received (VER-2)

- [x] The brief (`53-verifier-b-m4br.md`), the fix record `fix-cycle-1-WP-418c-440.md`, my wave-2 report (read before it was replaced) and `audit-m4b-B.md`
- [x] §6.3.1–§6.3.4, §6.3.7, NUM-1, §9.3, §11.6, §12 row WP-431a; CR-038, CR-040; `Docs/Numerics/iir-design-digital.md`
- [x] The revision, as a checkout that builds and runs (`ztdsp-27-vm4brb`)
- [x] Test, gate and coverage output of my own runs
- [x] Nothing of Verifier A's findings for this batch

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| Each resolves to the design its arguments name | Probe `VerifierBProbes` (p431a) and `python3 VerifierB/oracles/o431a.py`: the four responses over each IIR family (by order, from a roll-off, from a scheme) and both FIR methods (by length, transition, scheme), each value's zero-pole form or taps against the direct `IIRDesign`/`FIRDesign` of the same arguments, and the schemes measured | 129 checks, 0 failed |
| Value semantics | same oracle: equality and hashing by value, `replacingParameters` leaves the original unchanged, a wrong count returns the value itself | pass |
| NUM-1 grid | `VBGridArgumentTests` (`theResponseValuesRefuseOrDesign` kind): cutoff, edges, order, length, transition, attenuation, sample rate at 0, −0, 5e-324, 2.2e-308, 1e±150, 1e±300, ±gfm, NaN, ±∞; 4 responses × families/methods | no non-finite value returned; refusals typed; names: B-10 |
| Lens N search: where accuracy is lost | Probe `VBLensNSearch` (vbn431a: `LowPass(.butterworth, cutoff: f, order: 4)` at 48 kHz, 1 247 cutoffs from 1 kHz down to 1e-300 Hz and up to 24 kHz) and `python3 VerifierB/oracles/search_lens_n.py 431a --folder .build/vb/probe-out-3`: exact Butterworth poles and gain (Decimal, 50 digits), and |H| evaluated exactly from the code's doubles | B-14 |

## Lens checklist (§11.5)

- **N — numerics.**
  - *Precision chosen:* the design is computed and held in `Double` (zero-pole form and sections); the kernel's precision is chosen by measurement (REAL-3, WP-433). Appropriate for the domain the documents state.
  - *Edge cases:* every argument at the grid's extremes (above); the band edges at 0 Hz and at Nyquist refused naming the edge; the four responses' edge ordering checked.
  - *Independent computation:* the exact design from the bilinear transform in Decimal (`search_lens_n.py`, `butterworth_exact`), not the code's formulas; every pole within 4 ulps of the exact one down to 1 Hz (the code's own arithmetic), the gain within 4 ulps down to 17.8 Hz; below, 1 − p is limited by storing p (inherent; relative error of 1 − p above 1e-6 from 3.16e-7 Hz).
  - *First input that loses accuracy (own search):* going down, |H| at the cutoff or at 0 Hz is off by more than 0.01 dB from 1e-9 Hz (−3.023392 dB at the cutoff), and a pole is no longer strictly inside the unit circle from 1.778e-12 Hz; going up, |H| is off by more than 0.01 dB from 23 999.999 999 997 6 Hz. Below 1.778e-12 Hz the designs are still returned, down to 3.16e-77 Hz (+18.7 dB at 0 Hz, poles on the circle), until the gain underflows and the design is refused naming `order` (B-10). B-14.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| B-14 | §11.6 "a result is wrong"; the row's acceptance "each resolves to the design its arguments name" | `IIR/` digital design (`IIRDesign`, M4a), reached through the response values' `design(sampleRate:)`; documented as accurate in `Docs/Numerics/iir-design-digital.md:44` ("the zero-pole form … describes the design without it") | `LowPass(.butterworth, cutoff: .hertz(f), order: 4).design(sampleRate: 48_000)`: the zero-pole form of the design returned is not the Butterworth low-pass its arguments name for f ≤ 1e-9 Hz (|H| at the cutoff −3.023 dB instead of −3.0103 dB) and for f ≥ 23 999.999 999 997 6 Hz; for f ≤ 1.778e-12 Hz a pole is on the unit circle (unstable), and at 3.16e-77 Hz the level at 0 Hz is +18.7 dB. 278 of the 351 designs returned in the search are off by more than 0.01 dB or unstable; no refusal is given until the gain underflows (B-10). The poles are within 0.5 ulp of the exact ones: the loss is the representation of a pole within 1e-16 of z = 1, so the code cannot return this design in this form and should say so. The known limit of the numerics document is measured only down to 10⁻³ Hz and states the opposite of what is seen below 10⁻⁹ Hz. The stage refuses the unstable ones ("Unstable design … (at LowPass[0])", WP-432a-B, BL-4); the value and its analysis do not. Reproduction: `VB_PROBE_OUT=$PWD/.build/vb/probe-out-3 ZTD_DEVICE=ztdsp-27-vm4brb VerifierB/run-probes.sh "ZTronDSPDesignTests/VBLensNSearch/butterworthOverCutoffs()"`, then `python3 VerifierB/oracles/search_lens_n.py 431a --folder .build/vb/probe-out-3`. Resolution: refuse, naming `cutoff`, an edge whose design cannot be represented within the tolerance (or whose poles round onto the circle); or a change request that states the lowest and highest edge of the digital designs and amends the known limit. | blocking |
| B-10 | CR-038 item 8: "A refusal names the argument that holds the value" (the change request misdescribes the code) | `ResponseCore.swift` resolution and the `IIRDesign`/`FIRDesign` initialisers | `LowPass(.butterworth, cutoff: .hertz(.nan), order: 4)` is refused naming `frequency` (the argument is `cutoff`); `BandPass(.butterworth, from: .hertz(1.8e308), to: .hertz(2000), order: 4)` naming `response` (the argument is `from`); `LowPass(.butterworth, cutoff: .hertz(2.2e-308), order: 4)` naming `order` ("the gain of the design, about 10^-624, lies below the smallest positive double"; the order 4 is valid, the value is the cutoff). Shared finding: WP-418c-B (with the proposal VB-CR-1), 422, 431c, 431d, 432a, 432b, 432c. Reproduction: `VerifierB/run-probes.sh ZTronDSPDesignTests/VBGridArgumentTests` → `grid.jsonl` | blocking |
| BL-1 | known limit of the sections (A-NB5) | sections of the design near 0 Hz | Butterworth order 4: for cutoffs ≤ 5.62e-5 Hz (orders 2 and 8: ≤ 1e-5 Hz) a rounded section has a pole at z = 1 (section 2 = 1, 2, 1, −1.999999994366111, 0.9999999943661111), and the stage refuses it; at 1e-4 Hz the sections' level at 0 Hz is +7.54 dB. Documented generically ("as accurate as their rounded coefficients, no more"), with the table stopping at 10⁻³ Hz. Also WP-432a's. | non-blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| B-5 (wave 2): COV-3, `ResponseCore.swift` 97.33 %, `ResponseStages.swift` 97.25 % | yes | fixed | my instrumented run of `ZTronDSPDesignTests`, gate per file: 98.69 % (151 of 153; lines 110, 115 not reached) and 100 % (182 of 182) |
| GB-4 (F-A … F-E: refusals of the response values) | no | nothing broken in this lens's domain | `theResponseValuesRefuseOrDesign` passes; my grid finds no non-finite value |
| Audit gaps (lens N: every edge case, the precision choice, an independent computation, an own search) | — | closed | above |

## Change requests filed (FIX-4)

- VB-CR-1 (WP-418c-B) for B-10.
- **VB-CR-2 — The range of a digital edge (for B-14).** *Status:* proposed by Verifier B, for the owner, as one of B-14's two resolutions. *Problem:* a digital IIR design is returned for any edge strictly between 0 Hz and the Nyquist frequency, but below about 2·10⁻¹⁴ of the sample rate (10⁻⁹ Hz at 48 kHz) and within about 5·10⁻¹⁴ of it below Nyquist its zero-pole form is no longer the design its arguments name, and below about 4·10⁻¹⁷ of the sample rate it is unstable. *Proposal:* add to the digital designs of §6.3: "An edge of a digital design lies at least 10⁻¹³ of the sample rate above 0 Hz and below the Nyquist frequency; an edge closer is refused naming the argument that holds it." *Note:* the figures are those of my search (Butterworth, order 4, 48 kHz) and must be measured for every family and order before they are adopted. The defect holds until the code refuses or the owner adopts the limit.
