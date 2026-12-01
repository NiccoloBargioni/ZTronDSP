# Verifier report — WP-431b, lens N

| Field | Value |
|---|---|
| Package | WP-431b — Equaliser values BandBoost, LowShelf, HighShelf |
| Lens | N — numerics |
| Verifier | B, an agent; not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (B-9) |

## What was received (VER-2)

- [x] The brief (`53-verifier-b-m4br.md`), the fix record `fix-cycle-1-WP-418c-440.md`, my wave-2 report (read before it was replaced) and `audit-m4b-B.md`
- [x] §6.3.5 (the bandwidth forms; properties 1–6), NUM-1, §11.6, §12 row WP-431b; CR-038 item 4; `Docs/Numerics/band-boost.md`; wave-4 WP-420 (A-NB14)
- [x] The revision, as a checkout that builds and runs (`ztdsp-27-vm4brb`)
- [x] Test, gate and coverage output of my own runs
- [x] Nothing of Verifier A's findings for this batch

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| Each resolves to its design | Probe `VerifierBProbes` (p431b) and `python3 VerifierB/oracles/o431b.py`: `BandBoost`, `LowShelf`, `HighShelf` over gains, centres, widths and orders against the direct `EqualizerDesign`/`MatchedPeakDesign` of the same arguments | 124 checks, 0 failed |
| The bandwidth forms of §6.3.5 | same oracle, and `search_lens_n.py 431b`: `.octaves(b)` is the width f₀(2^(b/2) − 2^(−b/2)) met on the digital axis, `.hertz(W)` met exactly, `.q(Q)` the Cookbook's α = sin ω₀/2Q; the half-gain width evaluated exactly from the code's doubles | pass in the domain the tests use; fails for narrow bands (B-9) |
| A band past the limit is rejected | o431b: upper half-gain frequency at 0.49·fs, both sides of it (e.g. f₀ 23 400 Hz, W 100 Hz: 23 447.9 Hz accepted) | pass |
| NUM-1 grid | `VBGridArgumentTests`: centre, gain, every bandwidth form, order, sample rate at the grid's values | no non-finite value returned; refusals typed and named |

## Lens checklist (§11.5)

- **N — numerics.**
  - *Precision chosen:* the designs are computed in `Double` (zero-pole form); the stage's kernel precision follows REAL-3. Appropriate.
  - *Edge cases:* zero, negative and non-finite widths, Q and gains refused naming `bandwidth`/`gain`; the limit at 0.49·fs; the centre at the edges of the band; gains far beyond ±24 dB are WP-420's A-NB14 (out of the domain §6.3.5 states).
  - *Independent computation:* the exact section from the bilinear transform with α = tan(πW/fs) (Orfanidis; the half-gain points W apart), in Decimal (`search_lens_n.py`, `cookbook_exact`), and the properties evaluated exactly from the code's doubles. Every root lies within 1.5 ulps of the exact one at 1 kHz (8.3 ulps at Q = 0.5, centre 21 600 Hz, 1.3e-15 relative); `.octaves(b)` and `.hertz(W)` of the same width give different doubles at 3 of 65 widths (2.58e-14 against 2.54e-14 relative width error: immaterial).
  - *First input that loses accuracy (own search):* B-9. Centre 1 kHz, +6 dB, order 1, 48 kHz: the width is off by more than 1e-6 relative from W = 7.8e-7 Hz; property 2 (0.5 %) fails from W = 2.47e-10 Hz (`.octaves`) and 4.38e-10 Hz (`.hertz`); property 1 (0.01 dB) from W = 7.8e-10 Hz. `.q(Q)` at a centre of 20 Hz: property 2 fails from Q = 5·10¹⁰ (W = 4e-10 Hz), property 1 from Q = 8.9·10⁹ (W = 2.25e-9 Hz), property 5 from Q = 8.9·10¹² (W = 2.25e-12 Hz: a pole on the circle). The roots stay within 1.5 ulps: the loss is the representation of a pole within 10⁻¹⁶ of the unit circle.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| B-9 | §6.3.5 properties 1, 2 and 5 (acceptance statements: "the bandwidth forms of §6.3.5"); §11.6 "a result is wrong" | `Equalizers/EqualizerDesign.swift` (M4a, WP-420), reached through `BandBoost`/`LowShelf`/`HighShelf` and their stages; no lower bound on a band in §6.3.5 or in `Docs/Numerics/band-boost.md` | Narrow bands are designed and returned, but their designs no longer have the properties §6.3.5 states (figures above). `BandBoost(center: .hertz(1_000), gain: .decibels(6), bandwidth: .hertz(1e-11))`: the analysis gives 5.456 dB at the centre (property 1: 6 ± 0.01 dB). `.hertz(1e-12)` and `.hertz(1e-13)`: the analysis reports `isStable == false`, and the stage is refused "Unstable design: the largest pole radius is 1.0, which is not below 1 (at BandBoost[0])" — refused, but under a reason that names no argument. A-NB14 of WP-420 covers gains outside the domain, not narrow bands inside it. Reproduction: `VB_PROBE_OUT=$PWD/.build/vb/probe-out-3 ZTD_DEVICE=ztdsp-27-vm4brb VerifierB/run-probes.sh "ZTronDSPDesignTests/VBLensNSearch/bandBoostBandwidthForms()" "ZTronDSPDesignTests/VBLensNSearch/followUps()"`, then `python3 VerifierB/oracles/search_lens_n.py 431b --folder .build/vb/probe-out-3` and `vbnFollowUps.json` ("bands"). Resolution: refuse a band narrower than the designs can represent, naming `bandwidth`; or VB-CR-3. | blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| Wave 2: none raised by this lens for WP-431b | — | — | — |
| A-B3 (CR-038 item 4: `.q` near Nyquist is the analog prototype's Q) | no | nothing broken in this lens's domain | `aBandGivenAsQIsWiderThanTheCookbooksNearNyquist` passes (6 813.8 and 3 276.8 Hz); o431b 124/0 |
| F-A … F-E, GB-4 (refusals of the equaliser values and stages) | no | nothing broken | the grid finds no non-finite value; `theResponseAndEqualiserStagesRefuseOrLower` passes |
| Audit gaps (lens N: edge cases, precision, independent computation, own search) | — | closed | above |

## Change requests filed (FIX-4)

**VB-CR-3 — The narrowest band of an equaliser (for B-9).** *Status:* proposed by Verifier B, for the owner, as one of B-9's two resolutions. *Problem:* §6.3.5 gives no lower bound on a band; below about 10⁻¹⁴ of the sample rate (about 5·10⁻¹⁰ Hz at 48 kHz) the designs fail properties 1 and 2, and below about 5·10⁻¹⁷ of it they are unstable, while being returned as designs of the arguments given. *Proposal:* add to §6.3.5: "A band is at least 10⁻¹² of the sample rate wide, in whichever form it is given (for `.q(Q)`, f₀/Q); a narrower band is refused naming `bandwidth`." *Note:* the figures are those of my search (order 1, +6 dB, centres 20 Hz, 1 kHz and 21.6 kHz at 48 kHz); the owner fixes the bound. B-9 holds until the code refuses or the owner adopts a bound.
