# Verifier report — WP-432c, lens A

| Field | Value |
|---|---|
| Package | WP-432c — `Filter(_:)` for `IIRSystem` and `FIRSystem`; the FIR response stages; FIR lowering |
| Lens | A — API, architecture, platform |
| Verifier | B, an agent; not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (B-2, B-7, B-10) |

## What was received (VER-2)

- [x] The brief (`53-verifier-b-m4br.md`), the fix record `fix-cycle-1-WP-418c-440.md`, my wave-2 report (read before it was replaced) and `audit-m4b-B.md`
- [x] §6.3.3, §6.3.7, §6.3.9, REAL-4, REAL-5, ACT-8, §5.3, §5.5.2, NUM-1, VIS-1, VIS-2, API-6, PLAT-1, §12 row WP-432c; CR-018 items 2 and 11, CR-038 items 2, 5 and 8, CR-040 (its note on the kernels of M2)
- [x] The revision, as a checkout that builds and runs (`ztdsp-27-vm4brb`)
- [x] Test, gate and coverage output of my own runs
- [x] Nothing of Verifier A's findings for this batch

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| Measured response within 0.1 dB | `SystemStageTests` ("Filter and the FIR response stages (WP-432c)", 13 tests: `theMeasuredResponseOfAnIIRSystemIsItsAnalysis`, `theMeasuredResponseOfAnFIRFilterIsItsAnalysis`, …) pass in Debug, in Release and in three repetitions. With elements written outside the package, through the plan compiler (`VBLensATests`, `lensA.jsonl`): an outside IIR element (`VBOnePole(pole: 0.5)`) 3.55e-15 dB; an outside FIR element of four even taps 1.29e-7 dB (bound 0.1) | pass |
| Direct and partitioned paths agree within −100 dB | `theDirectAndThePartitionedPathAgree`, `anFIRRunsDirectlyBelowTheCrossoverAndPartitionedFromIt` pass; my probe: a 1 024-tap outside element on 16 384 samples of seeded noise, `.native` against `.accelerate`: −124.64 dB | pass |
| Latency reported | `theLatencyOfALinearPhaseFilterIsReported`, `aSwitchedFilterWithLatencyKeepsTheSignalAligned`, `aSwitchedEvenFilterIsBypassedThroughItsWholeSamples` pass. The environment's latency in frames, my probe (`pLensAAttach`, `lensA.jsonl`): windowed sinc of 101 taps 50.0; of 100 taps 49.49999999999999 (due 49.5, the design's own delay 49.5); `Filter(FIRSystem { Taps(100 × 0.01) })` 49.49999999999999; the outside even element 1.5 (due 1.5); the 1 024-tap element 511.50000000000006 (due 511.5) | pass |
| NUM-1 grid (audit kind 1) | `VBGridArgumentTests`, `VBGridExtraTests`: the FIR response stages (the `windowed-sinc` entries, 120 calls, and the FIR rows among the 654 calls of the four response stages) and `Filter(_:)` over the systems of the grid; no lowering returned a value that is not finite | refusals: B-7, B-10 |
| Range of the stage's output (signals) | `VBRangeKernels` (probe-out-5) with `o_range_kernels.py`: `Filter(FIRSystem { Taps(…) })` with taps of one sign (`[0.6, 0.6]`) and of both signs (the Savitzky–Golay weights of window 7, order 4, as Floats) | B-2 |

## Lens checklist (§11.5)

- **A — API, architecture, platform.**
  - *§5.3 catalogue.* `FIRDesignMethod` (`.windowedSinc`, `.leastSquares`): a protocol (Strategy); an outside method lowers to the stock kernels (WP-424-B). The elements of the builders, `IIRSystemElement` and `FIRSystemElement`: protocols; outside elements run through `Filter(_:)` with the row's acceptance holding (above). `BiquadPrecision` (closed enum, CR-029) for the IIR path.
  - *Decorator (§5.5.2).* `Filter` wraps a system value; activation and bypass wrap the stage (`aSwitchedFilterWithLatencyKeepsTheSignalAligned`).
  - *VIS-1/VIS-2.* `Filter.swift` (7 members), `Convolve.swift` (8), `FIRSystem.swift` (25), `IIRSystem.swift` (22), `Realization.swift` (5): every public member read with its statement. `Realization.swift:72` (`singleVersusDoubleDeviation()`) says "Creates two kernels and runs them", read as its allocation statement. `SystemElements.swift` is WP-431c/d's (B-11 there).
  - *API-6, PLAT-1, throws.* No options object; iOS 15; the two `if #available(iOS 15, *)` are in tests; no member made `throws` by fix cycle 1 (the core digest gains `LoweringContext.addLatency(_:)`, which is `throws(DSPError)` from its birth, CR-038 item 2).
  - *The line changed:* none (lens A).

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| B-2 (with WP-434; the defect lies in M2's direct-FIR kernel) | NUM-1; CR-040's note misdescribes the code (±∞ only "where their true output exceeds the range") | the direct-FIR kernel the stage lowers to (`.fir(taps:latency:)`, single-precision accumulation) | `Filter(FIRSystem { Taps(w) })`, `w` the Savitzky–Golay weights of window 7, order 4 as Floats, on 512 samples of ±3.4028235e38 with the signs of the weights (period 7): 146 ∞ of 512. The exact output of the realised kernel (Fraction arithmetic) lies beyond the range at 73 of them; the other 73 are ∞ where the exact output is 0.610·gfm. `o434_sg_overflow.py`: of the seven alignments, one is beyond the range (5.17e38), and a single-precision running sum overflows on the way at two others (2.08e38 exact), forward at one, backward at the other. Reproduction: `VB_PROBE_OUT=$PWD/.build/vb/probe-out-5 ZTD_DEVICE=ztdsp-27-vm4brb VerifierB/run-probes.sh "ZTronDSPDesignTests/VBRangeKernels"`, `python3 -W ignore VerifierB/oracles/o_range_kernels.py .build/vb/probe-out-5` (row "the weights' signs"), `python3 VerifierB/oracles/o434_sg_overflow.py`; rebuild afterwards | blocking |
| B-7 (with WP-428b, 440) | §9.3 (the error is documented and names what is wrong); a result is wrong | `Systems/Realization.swift:25–59` (`spreadingGain()`), `:250–257` (the stage's refusal) | `Filter(IIRSystem { ZeroPoleGain(zeros: [−x, x/3 ± jx/7], poles: [0.5, −1/3], gain: x) })`, x = 1e80: refused "Invalid parameter sections: a coefficient of the cascade is not a finite number (at Filter[0])". The system's coefficients are finite; the spreading of the gain makes one infinite. `sections` is no argument of `Filter(_:)`. Reproduction: `VB_PROBE_OUT=$PWD/.build/vb/probe-out-3 ZTD_DEVICE=ztdsp-27-vm4brb VerifierB/run-probes.sh "ZTronDSPDesignTests/VBLensNSearch/followUps()"` → `vbnFollowUps.json`, "large", x = 1e+80 | blocking |
| B-10 (shared; VB-CR-1 in WP-418c-B) | CR-038 item 8, "A refusal names the argument that holds the value" | `Stages/ResponseCore.swift` (the FIR response values), `Systems/Realization.swift` | `LowPass(.windowedSinc(), cutoff: 1 kHz, transition: .hertz(.nan))` (and ±∞) is refused naming `frequency`; the argument is `transition`. `Filter(_:)` names `sections` (B-7, above), which is no argument of it; its one argument is the system. The fix record names the first ("Mine: the name 'frequency'", Part 4) and pins it in tests. Reproduction: `VerifierB/run-probes.sh ZTronDSPDesignTests/VBGridArgumentTests` → `grid.jsonl` | blocking |
| BL-2 | NUM-1; CR-040's note | the direct-FIR kernel | `Filter(FIRSystem { Taps([0.6, 0.6]) })` on a constant 3.4028235e38: 511 ∞ of 512, each where the exact output (1.2·gfm) lies beyond the range; `Filter(IIRSystem { … x = 1e70 })` on the probe's signal: ∞. Left to the owner by CR-040. | non-blocking |
| BL-5 (shared; see WP-434-B) | RT-6 against the output the system names | `Sources/CZTronDSP/ztd_history.c:45` (`ztd_flush_state` on the input as it enters the direct FIR's history) | `Filter(FIRSystem { Taps([0.6, 0.6]) })` on constant, alternating, impulse and step signals of 1e-25, a normal Float, puts out 0.0 throughout (`extra-signals.jsonl`), where the system's output is up to 1.2e-25. RT-6 asks every kernel to set state below 10⁻²⁰ to zero at the end of each block; the history flushes the input as it is copied in, before the block's output is computed. Severity argument: confined to signals 400 dB below full scale, which RT-6 already discards from state after one block | non-blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| B-3 (wave 2): an even-length linear-phase FIR reports its latency half a sample short (REAL-5) | yes | fixed (D1; CR-038 item 2 describes it, Proposed) | 49.49999999999999 frames for 100 taps, 1.5 for 4, 511.50000000000006 for 1 024 (above). The fix undone (`Realization.swift:306`, `mutate.py undo-B3-fraction`) fails `theLatencyOfALinearPhaseFilterIsReported()` and `aSwitchedEvenFilterIsBypassedThroughItsWholeSamples()`. Restored; identical |
| B-7 (wave 2): COV-3, `FIRSystem.swift` at 91.94 % | yes | fixed | 100 % (125 of 125); `undo-B7-element` (:125) fails `anElementWithNoFiniteTapsIsRefusedByItsIndex()` (6 issues), `undo-B7-taps` (:133) fails `tapsThatConvolveBeyondRangeAreRefused()` (2 issues) |
| B-5 (wave 2): COV-3, `ResponseCore.swift`, `ResponseStages.swift` | yes | fixed | 98.69 % and 100 % in my instrumented run |
| A-2 (the same defect as B-3) | no | as B-3 | — |
| A-B4 / CR-038 item 5 (REAL-4's crossover) | no | the pin passes | `anFIRRunsDirectlyBelowTheCrossoverAndPartitionedFromIt`; where the crossover lies was not measured by me |
| Audit gaps: §5.3, Decorator, VIS-2 member by member, outside elements through the plan compiler | — | closed | above |

## Change requests filed (FIX-4)

VB-CR-1 (WP-418c-B) for B-10. None for B-2 and B-7 (defects of the code); if the owner keeps the direct-FIR kernel as it is, CR-040's note must say that it returns ±∞ where its true output lies inside the range.
