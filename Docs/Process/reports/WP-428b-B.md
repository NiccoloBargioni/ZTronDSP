# Verifier report — WP-428b, lens A

| Field | Value |
|---|---|
| Package | WP-428b — Stability, minimum and linear phase; the numerical figures of §6.3.8 |
| Lens | A — API, architecture, platform |
| Verifier | B, an agent; not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (B-7, B-8, B-13) |

## What was received (VER-2)

- [x] The brief (`53-verifier-b-m4br.md`), the fix record `fix-cycle-1-WP-418c-440.md`, my wave-2 report (read before it was replaced) and `audit-m4b-B.md`
- [x] §6.3.8, §5.3, §5.11, §9.3, NUM-1, BG-2, §12 row WP-428b; CR-018 items 7, 9, 11, CR-033, CR-038, CR-040; the wave-4 reports of M4a (B-2, B-10, B-11)
- [x] The revision, as a checkout that builds and runs (`ztdsp-27-vm4brb`)
- [x] Test, gate and coverage output of my own runs
- [x] Nothing of Verifier A's findings for this batch

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| Figures for the stress fixtures (WP-016) equal recorded values | `SystemAnalysisFigureTests` pass in Debug, Release and three repetitions; the recorded values are the golden figures (`golden.sh --check`: 207 files match) | pass |
| Analog criteria use the half plane | the same suite (analog stability and minimum phase by the sign of the real part), and my probe p439/p440 analog fixture: an analog system with a pole at −1 is stable, at +1 unstable, a zero in the right half plane is not minimum phase | pass |
| NUM-1 grid and range (audit kind 1) | `VBGridExtraTests/analysesOfExtremeSystems()`; `VBLensNSearch/analysisOfLargeFiniteSystems()` and `followUps()`: zero-pole systems scaled by x from 5e-324 to gfm, FIR systems with extreme taps, analysed through `SystemAnalysis.analyse` and `analysis(sampleRate:)` | B-7, B-8, B-13 |

## Lens checklist (§11.5)

- **A — API, architecture, platform.** `SystemAnalysis` is an immutable `Sendable` value (BG-2), computed in the background; its type statement covers its members ("An immutable value, usable on any thread (BG-2). It is computed in the background, which allocates, and its responses allocate what they return", `SystemAnalysis.swift:55–60`; CR-033's reading, Proposed). VIS-2 read member by member over the file: no member without a statement. No §5.3 catalogue row belongs to this package (the root finder is WP-402's). No member made `throws` by fix cycle 1 (the API digest changed only in `SecondOrderSections`, M4a). No options object (API-6). PLAT-1: iOS 15, no `@available`, builds. Public additions are named in CR-018 item 11 (amended). Typed errors (§9.3): B-7. The line changed: none (lens A).

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| B-7 | §9.3 (the error is typed and documented, and names what is wrong); §11.6 "a result is wrong" | `Systems/Realization.swift:25–59` (`spreadingGain()` returns a cascade with a non-finite coefficient for a finite one) and `:186–188` (the measurement's refusal), reached from `SystemAnalysis.analyse`/`analysis(sampleRate:)` | `ZeroPoleGain(zeros: [−x, x/3 ± jx/7], poles: [0.5, −1/3], gain: x)`, a finite, stable digital system, for x = 1e80, 1e90, 1e100: the analysis throws "Invalid parameter sections: a cascade to measure has at least one section and finite coefficients". The documented throws (`SystemAnalysis.swift:461–464`) are a sample rate and "a system whose values make no system at this rate"; this system's values make one, and `sections` is no argument. x = 1e70 and 1e110 are analysed. Also WP-432c (the stage refuses "sections: a coefficient of the cascade is not a finite number (at Filter[0])" at 1e80), WP-439 (the asynchronous entry throws the same) and WP-440 (nothing exported). Reproduction: `VB_PROBE_OUT=$PWD/.build/vb/probe-out-3 ZTD_DEVICE=ztdsp-27-vm4brb VerifierB/run-probes.sh "ZTronDSPDesignTests/VBLensNSearch/analysisOfLargeFiniteSystems()" "ZTronDSPDesignTests/VBLensNSearch/followUps()"` → `vbn428bLarge.json` (`analysisError` at 1e+80 … 1e+100), `vbnFollowUps.json` ("large"). Resolution: keep the spread scales within range (or leave such a cascade unspread, as `spreadingGain` does when a peak is not finite), so a finite system is analysed. | blocking |
| B-8 (wave-4 B-11 kind) | §6.3.8 (the group delay is undefined only where \|H\| < 10⁻¹² of its largest value); the doc of `groupDelay` (`SystemAnalysis.swift:146–149`); NUM-1's convention that values that exist are stated | `Systems/LTISystem.swift:332–341` (`masked`: `magnitude < .greatestFiniteMagnitude`), used at `SystemAnalysis.swift:150–156`; `ZeroPoleGain.groupDelay` (`ZeroPoleGain.swift:99–103`, M4a) has the same condition | For x = 1e110 and 1e200 the analysis's `groupDelay` is nil at every one of 0, 0.5, 1, 2, 3 rad/sample. The group delay does not depend on x; computed in Decimal over the realised poles (0.5, −1/3, 0) it is 3.75, 3.26896342616146, 2.83046741580761, 2.75818183030796, 3.1526220251722, the analysis's own values at x = 1e70. The magnitude there is clamped to gfm (6 165.09 dB), and the mask then reads the clamp as "undefined". WP-440 writes these as NaN (MAT-3). Reproduction: as B-7 (`vbn428bLarge.json`, rows 1e+110 …; `scriptNaN` 512). Resolution: decide definedness on the scaled magnitude. | blocking |
| B-13 (wave-4 B-2, inherited) | NUM-1 | the zeros of an FIR system's analysis (WP-402's root finding, M4a) | `FIRSystem { Taps([±5e-324, 0.5, 0.25]) }`: one zero at ∓∞, 1 of the 159 values non-finite. What this package adds: the analysis reports it, and the stability and minimum-phase figures are computed from it. Also WP-439: the asynchronous entry returns the same report (`p439Inherited.json`). Reproduction: `VerifierB/run-probes.sh "ZTronDSPDesignTests/VBGridExtraTests/analysesOfExtremeSystems()"` → `extra-analysis.jsonl` | blocking |
| BL-2 | NUM-1; CR-040's note | `SystemAnalysis.impulseResponse`/`stepResponse` (`[Float]`) | x = 1e20 … 1e70: 392 … 512 samples ±∞, where the true samples lie beyond the range of a Float; IIRSystem of `Section(b: [1e150, …])`: 128 of 156 values non-finite. The kernels of M2 are left to the owner by CR-040. | non-blocking |
| BL-4 | Typed errors, reason only | `SystemAnalysis.swift:197`, `:211` | x ≥ 1e110: impulse and step responses refused "its roots are not closed under conjugation"; they are; the reason is a gain beyond the range. Refused and typed. | non-blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| BL-1 (wave 2): `SystemKind` without a threading contract | yes | fixed | "A value, usable on any thread; it does not allocate." (`SystemAnalysis.swift`); `docs.sh --audit` passes, and my reading of the file finds no member without a statement |
| BL-2 (wave 2): `sampleRate`, `taps`, the `[Double]` overloads unnamed | yes | fixed | CR-018 item 11 (amended 2026-11-29) names them, with `exportedFrequencyCount` and `exportedSampleCount` |
| A-B8 (the additions) | no | nothing broken | as above; `api-digest.sh --check` passes |
| CR-018 item 7 (round-off figure gfm, not ∞) | — | holds | `aCascadeBeyondSinglePrecisionIsMeasuredAsSuchAndRunsInDouble` and the I-1/I-2 tests pass; the stale note in `Docs/Numerics/biquad-precision.md:53` is named by the record |
| Audit gaps: §5.3, VIS-2 member by member, PLAT-1, API-6 | — | closed | above |

## Change requests filed (FIX-4)

None: B-7, B-8 and B-13 are defects of the code.
