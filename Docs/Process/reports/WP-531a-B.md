# Verifier report — WP-531a, lens R

| Field | Value |
|---|---|
| Package | WP-531a — Streaming `HarmonicPercussive(select:)`: history ring, causal mode |
| Lens | R (real-time safety and performance): the second lens of the row's "N, R" in §12 (VER-1) |
| Verifier | B — Claude (agent). Not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of waves 4 and 5, the re-verifications of M1, M4a, M4b and M5a, are added) |
| Fix cycle | 1 |
| Verdict | `pass` |

## What was received (VER-2)

- [x] The brief (`briefs/57-verifier-b-m5br.md`)
- [x] The specification sections it cites (§5.3, §5.6 RT-1…RT-9, §5.11.1, §6.10, §7.2, §7.5, E-05, STG-1, REAL-5, ACT-3, ACT-4, ACT-10, GPU-1, SEL-3, NUM-1, §9.3, VIS-2, §12) and CR-040 (items 1, 2 and 5)
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m5br-b/ZTronDSP`, simulator `ztdsp-27-vm5brb`)
- [x] The test, lint and coverage output: produced by this verifier (`WP-513-B.md`, "Runs of this verification": 621 tests, Debug and Release, 0 failures; `-test-iterations 3`, 0 failures; every gate)
- [x] Nothing of the other verifier's findings, and nothing of the implementer's reasoning, before this report was filed: no `*-A.md` file was opened; the record of the fix cycle (`fix-cycle-1-WP-513-612.md`, D1, D6, D7, D8 and D12) was read for what it changed

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| ≡ offline on interior frames (§6.10) | `HarmonicPercussiveTests.theCausalStepEqualsTheOfflineMediansOnInteriorFrames(caseIndex:)`: the causal step on the music fixture (hop 512, kernels 31 and 31) and on the speech fixture (hop 256, kernels 17 and 17), every component, against the offline time medians shifted by (k − 1)/2 frames, with the frequency median and the mask of the frame itself; Debug and Release | pass: 56 (music) and 69 (speech) interior frames of 513 bins equal exactly, for each component (`VerifierB/measured-debug.txt:196–197`, the same in `measured-release.txt`) |
| The history ring, causal: no latency, a frame for every frame, at its own time | `theLookAheadIsLatencyAndFramesKeepTheirTimes()` | pass: causal latency 0, as many frames as the framing, the same times; the node a plan makes for kernel 17 declares latency 0 and settling 16 (`HarmonicPercussiveTests.swift:123–131`) |
| The step: the complex spectrum and its phase, the three components, magnitudes on any axis, the order rule, spellings and activation, GPU-1, refusals, cold start | `onAComplexSpectrumTheMaskIsAppliedAndThePhaseKept()`, `theThreeComponentsAddUpToTheSpectrum()`, `itFollowsMagnitudesOnAnyAxis()`, `theRuleOfTheDescriptionIsTheRuleOfTheTypes()`, `descriptionsSpellingsAndActivation()`, `aLiveFrameIsFilteredOnCPULanesWhateverTheStrategy()`, `nonsenseIsRefusedWhenThePipelineIsAttached()`, `marginsAndFloorsBeyondSinglePrecisionAreRefused(alignment:)`, `theMarginMultipliesTheRatio()`, `aLargeSignalIsSeparatedAsItsScaledCopy(scale:)`, `aColdStartRefillsTheHistoryOfTheMedian()` | pass, Debug and Release; noise × 3·10¹⁸, 10¹⁹ and 10²⁰ divided by the scale is the separation of the noise within 3.10·10⁻⁷ of its peak (`.build/log-debug-1.log`, "measured D6 (A-21)") |
| §7.5 stability | `RhythmSeparationStabilityTests.theSeparationOfEveryStressSignalStaysWithinTheSpectrumAndStartsCold` | pass: 261 frames of 513 bins; the three components add up within 8.0·10⁻⁸ of each bin, the harmonic part within 1.37·10⁻⁷ of the frame maximum of its definition (`log-debug-1.log`, "measured stability WP-531a") |
| Rule 6 and CR-040 item 2: the margins and the floor over the Double grid, the signal over the Float grid | `r531r532GridSeparation` (`VerifierB/probe-results/r531r532GridSeparation.log`) | 168 calls of the step (causal and centred): 144 refused, 24 finite, 0 with a value not finite, 0 other errors. Refusals name the argument with the true reason: `harmonicMargin`/`percussiveMargin` below 1, NaN or ±∞ ("a margin is a finite factor of at least 1, not …"), above gFM ("larger in magnitude than 3.4028235e+38, the largest value of single precision, in which the signal path uses it"); `floor` negative or not finite, between 0 and FLT_MIN exclusive ("not 0 and smaller in magnitude than 1.1754944e-38 …", 5·10⁻³²⁴, DBL_MIN, 10⁻³⁰⁰, 10⁻¹⁵⁰, FLT_TRUE_MIN, 0.99·FLT_MIN), above gFM. Accepted: margins 1, 2, gFM; floors ±0, FLT_MIN, 1, 2, gFM. The signal × ±0, ±10⁻⁴⁵, ±FLT_MIN, 1 … through the step on magnitudes, every component: 30 calls, all finite. The kernels: 0, 2, 30, 257 and −3 refused naming `timeKernel` or `frequencyKernel` (`nonsenseIsRefusedWhenThePipelineIsAttached()`); `Int.max` and `Int.min` fail the same guard (`HarmonicPercussive.swift:126`, read, not run) before any arithmetic on the kernel (`:179`, `:199`) |
| CR-040 item 2 at the values of the old finding | `marginsAndFloorsBeyondSinglePrecisionAreRefused(alignment:)` | pass: margins 3.5·10³⁸, 10³⁹ and gFM refused naming the margin; floors 10⁻⁴⁶, 7·10⁻⁴⁶, 5·10⁻³²⁴ and 10⁻⁴⁰ refused naming `floor`; the click of B-20 under a percussive margin of 3.4·10³⁸ gets the share 1 at its four frames, soft and hard; the isolated bin of B-20 under a floor of 1.2·10⁻³⁸ goes to the residual (harmonic 0, residual 32), causal and centred |

### STG-1

| Item | Where | Result |
|---|---|---|
| Fluent modifier | `Pipeline.harmonicPercussive(select:…)`, on the complex spectrum (`Steps/HarmonicPercussive.swift:230–238`) and on magnitudes on any axis (`:242–250`), with every parameter of the initialiser | present; `descriptionsSpellingsAndActivation()` holds each spelling equal to the builder's and every parameter significant |
| `isActive:` | the last parameter of the initialiser (`:86`) and of each modifier (`:233`, `:245`) | present and last; switched off for good the step leaves no node and no latency, the magnitudes pass unmasked (`HarmonicPercussiveTests.swift:306–313`) |
| Fixtures per order rule | invalid: `O-02-HarmonicPercussiveInsideIf`, `…AfterComplexConstantQ`, `…AfterDecibels`, `…AfterSamples`, `…AfterPower`, `…AfterPowerFluent`, `…BeginsABranch`; `O-06-InverseSTFTAfterSeparatedMagnitudes`. Valid: `OrderRulesOfConvolutionRhythmAndSeparation.swift:83–100`, `:135–141` | the compile-fixtures gate passes: 8 valid fixtures compile, 142 invalid fail with their sentences (`.build/gate-fixtures.out`) |
| Order matrix | the committed matrix | the gate passes: 57 stages on 21 domains, 142 cells accepted, the matrix current (`.build/gate-matrix.out`) |
| Latency and settling | declared: latency `lookAhead / featureRate` (`HarmonicPercussive.swift:196`), 0 causal; settling `timeKernel − 1 − lookAhead` (`:199`, the node `:124–126`); asserted for kernel 17 (causal 0 and 16, `HarmonicPercussiveTests.swift:123–131`) | measured (`rSTG1Memory`, `VerifierB/probe-results-witness-0/rSTG1Memory.log`): two runs that differ only before frame 47, kernels 5 and 5, causal, every component: 184 frames in and out; the outputs agree from frame 51, 4 frames after the inputs; declared settling 4. Mutants 5314 (no settling declared) and 5315 (no latency declared) are killed (`theLookAheadIsLatencyAndFramesKeepTheirTimes()`, with `HPSSTests` rows; `VerifierB/mutation-results/summary.tsv`) |
| Allocation audit | `theNodeRunsWithoutAllocating()` | passes, and fails with a plant (below) |

## Lens checklist (§11.5) — R

- **RT-2, read** (`Nodes/HarmonicPercussiveNode.swift:129–179`): on a complex spectrum `FloatScaling.magnitudes` into the ring (`:137`; `vDSP_zvabs`, and the magnitudes formed again in double precision only when their sum is not finite, `FloatRange.swift:111–137`) and two `memcpy` of its parts (`:138–139`), on magnitudes one `memcpy` (`:142`); the frame's time (`:144`); the time median of the arriving frame (`:147`); the slot by wrapping arithmetic (`:148–150`); the frequency median of the centre frame (`:166`); the masks of WP-530 (`:167`); `vDSP_vmul` of the frame by the mask (`:172–175`); `emit` (`:178`). No allocation, lock, Objective-C message, log or `await`. Dynamic dispatch: the two filters through `any MedianFilter` once per frame each, the mask function through `any MaskFunction` once per frame, twice for the residual (`:30`, `:35` via `:50–51`): B-NB17. Never per bin. CR-040 item 5 names this package.
- **RT-2, other threads** (measured, `VerifierB/chain-14.sh`, `probe-results-cpu530/r530CPUTime.log`): the live step selecting the residual under a soft mask of power 1.5 with margins of 2 (the `vvpowsf` path and both mask calls), after `STFT(frame: 2_048, hop: 512)` and `Magnitude()`, 2¹⁹ samples, 1 021 frames: 0.1162 s of processor time on the calling thread, 3.6·10⁻⁵ s on all other threads together (the run's own bookkeeping); `vDSP_zvabs` of 2²⁰ bins ×100: 0.0213 s against 4.7·10⁻⁵ s. Nothing is handed to other threads. Simulator only.
- **RT-3, RT-5:** the ring (`(lookAhead + 1) · bins` magnitudes, and as many real and imaginary parts on a complex spectrum), its times, and the buffers of the two medians and of the mask are `AlignedBuffer`s made in `init` (`:104–127`); `SeparationMasks` makes its function and its `other` buffer there too (`:19–26`). The plan's `create` closure runs that initialiser and makes the two filters when the plan is compiled (`Steps/HarmonicPercussive.swift:197–203`); `lower(_:)` makes both filters and the mask function once beforehand, so that a strategy that cannot is refused when the pipeline is attached (`:183–187`). Causal, the ring holds one frame.
- **RT-6:** no recursive state; the ring holds input frames. `reset()` (`:181–186`) resets both filters and the counters; centred, the ring is read only once `lookAhead + 1` frames have been written since (`:154`).
- **Hidden copies:** none. The copies into the ring (`:138–139`, `:142`) are the ring itself, written in place; causal, the one-frame ring could be skipped on magnitudes, a `memcpy` of `bins` values per hop: a design choice, not a defect. No array is formed on the analysis thread.
- **Complexity:** per frame the two medians of §7.2 row 16 (WP-529) and O(bins) for the masks and the product. SEL-3: the lane exchange is bound when the filter is made, and the node's key carries it (`HarmonicPercussive.swift:192`). GPU-1: a live frame is filtered on CPU lanes whatever the strategy; `.metal` is refused when the pipeline is attached (`aLiveFrameIsFilteredOnCPULanesWhateverTheStrategy()`). Benchmark (Release, `VerifierB/bench-vb.json`): `analysis.harmonic-percussive.17-17`, the STFT and the causal harmonic step over 184 frames of 2 048 every 512, median 7.72 ms (42 µs a frame against a hop of 10.7 ms); no baseline yet.
- **RT-7 layer 2 — inventory** (against `Scripts/ci/perf-annotated.txt`):

| Loop run by the node | Annotated and listed? |
|---|---|
| `HarmonicPercussiveNode.process` | not a leaf loop: vDSP, `memcpy`, `memset` and the filters through existentials (E-05) |
| `FloatScaling.recomputeInfiniteMagnitudes` (`FloatRange.swift:126–137`), run from `:137` on a complex frame whose magnitudes do not sum to a finite value | no: the attributes refuse `Double.squareRoot()`; its documentation says so (`:124–125`). Carried: B-NB2 of WP-534 (`WP-534-B.md`, M5a's re-verification). Layer 3 covers it: the audit runs the four taps on noise × 2¹⁰⁰ |
| the masks (`MaskStrategy.swift`) | WP-530's inventory (`WP-530-B.md`): `hardShares` annotated and listed; the soft loop is B-NB14 |
| the medians | WP-529's inventory (`WP-529-B.md`) |

- **Allocation audit:** `HarmonicPercussiveTests.theNodeRunsWithoutAllocating()` passes in Debug and Release. It runs, each in an audit (`HarmonicPercussiveTests.swift:495–532`): a causal harmonic step on the complex spectrum (kernels 31 and 31), a centred percussive step on magnitudes, a causal residual under a soft mask of power 1.5 with margins of 2, a centred hard percussive step on the complex spectrum; the `.accelerate` lane exchange forced for 500 blocks; the four taps again on noise × 2¹⁰⁰ (the double-precision magnitudes); subnormal medians under a floor of 0. An allocation planted at the top of `process` (mutant 5310) makes it fail, and `HPSSTests.theRecipeRunsWithoutAllocating()` with it (status 65, `VerifierB/mutation-results/summary.tsv`, row `r531-plant-node`); restored and compared equal.
- **Coverage, for the record:** `HarmonicPercussive.swift` 100 % (96 of 96 lines), `HarmonicPercussiveNode.swift` 100 % (112 of 112), `VerifierB/out-cov/per-file-cov-files.txt`.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| B-NB17 | RT-2's second sentence; CR-040 item 5 | `Sources/ZTronDSPAnalysis/Nodes/HarmonicPercussiveNode.swift:30`, `:35`, via `:50–51` | A node that selects `.residual` calls its one `MaskFunction` through the existential twice per frame, for the harmonic mask and for the percussive one; with a hop of 512 and blocks of 512, about two calls per block, never per bin. CR-040 item 5 allows dispatch "once per frame, for the node and for each strategy object it holds", which does not describe two calls of one function in one frame. Non-blocking: the calls are per frame, not per sample or per bin, which is what the sentence keeps out; per-frame dispatch was graded backlog where it was raised (BL-3). The amendment of item 5 ("a fixed number of times per frame … a mask for each component") is filed in `WP-515-B.md` | non-blocking |
| B-NB2 of WP-534 (carried) | RT-7 layer 2; E-05 | `Sources/ZTronDSPAnalysis/Nodes/FloatRange.swift:126–137` | The loop that forms the magnitudes again in double precision runs in this node (`HarmonicPercussiveNode.swift:137`) and carries no attributes, since they refuse the square root. Covered by layer 3 here (the audit's taps on noise × 2¹⁰⁰). Graded where it was first raised; listed so that the node's inventory is complete | non-blocking (carried) |

No blocking finding.

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| B-19 (VIS-2: the type, its initialiser, the builder overloads and the modifiers) | yes | fixed: the type states its context and what allocates (`HarmonicPercussive.swift:50–55`: "An immutable value, usable on any thread … creating one, and reading `mask` or `median`, allocate only for a strategy larger than three words, which no stock one is. `lower(_:)` runs on the control context and may allocate"), covering its stored members and its initialiser; `lower(_:)` states its own (`:166`), the two `buildPartialBlock` (`:211`, `:219`) and the two modifiers (`:229`, `:241`) theirs | `VerifierB/out-vis2/vis2-r.txt:377–440` (19 public symbols of WP-531a/531b, each with its own comment and its type's), read by hand |
| B-20 (a margin or a floor that single precision does not hold, narrowed without a check) | yes | fixed as CR-040 item 2 says: `check` returns the margins and the floor through `StageValidation.singlePrecision` (`HarmonicPercussive.swift:135`, `:145`), so a margin above gFM and a floor between 0 and FLT_MIN are refused naming the argument; the node and the key take the narrowed values (`:189–191`, `:202`) | mutant 5313 (the values narrowed unchecked, as before) is killed by `marginsAndFloorsBeyondSinglePrecisionAreRefused(alignment:)` and `OfflineSeparationTests.offlineMarginsAndFloorsBeyondSinglePrecisionAreRefused()` (`mutation-results/summary.tsv`, row `u-B20-5313`); the grid above |
| A-20 (the same values, Verifier A) | no | nothing broken in this lens's domain: the check runs in `lower(_:)` on the control context; the node takes `Float`s | the grid above; the audit |
| A-21 (bins past the squares of single precision) | no | nothing broken in this lens's domain: `FloatScaling.magnitudes` allocates nothing and runs inside the audit on noise × 2¹⁰⁰ | `aLargeSignalIsSeparatedAsItsScaledCopy(scale:)` (3.10·10⁻⁷ of the peak); the audit; B-NB2 of WP-534 above |
| BL-3 (RT-2's wording for frame nodes) | yes | taken up by CR-040 item 5, which names this package; the residual's two calls are B-NB17, with the amendment in `WP-515-B.md` | CR-040 item 5 |
| BL-5 (no benchmark) | yes | fixed: `analysis.harmonic-percussive.17-17` and `analysis.harmonic-percussive.offline.17-17`; no baseline yet | `VerifierB/bench-vb.json` |
| GB-6 (STG-1: the step's latency and settling) | yes (the audit's gap) | done: documented (`HarmonicPercussive.swift:27–33`), declared (`:196`, `:199`), asserted on the node a plan makes (`HarmonicPercussiveTests.swift:123–131`), and measured above | mutants 5314 and 5315 killed; `rSTG1Memory` |

## Change requests filed (FIX-4)

None with this report. The amendment of CR-040 item 5 that covers B-NB17 is filed in `WP-515-B.md`.
