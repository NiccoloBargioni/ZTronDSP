# Verifier report — WP-531b, lens R

| Field | Value |
|---|---|
| Package | WP-531b — Centred mode with look-ahead; latency |
| Lens | R (real-time safety and performance): the second lens of the row's "N, R" in §12 (VER-1) |
| Verifier | B — Claude (agent). Not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of waves 4 and 5, the re-verifications of M1, M4a, M4b and M5a, are added) |
| Fix cycle | 1 |
| Verdict | `pass` |

## What was received (VER-2)

- [x] The brief (`briefs/57-verifier-b-m5br.md`)
- [x] The specification sections it cites (§5.6 RT-1…RT-9, §6.10, §7.2, REAL-5, STG-1, ACT-3, ACT-4, ACT-10, GPU-1, NUM-1, §9.3, VIS-2, §12), CR-023 items 5 and 6, and CR-040 (items 1, 2, 5 and 6)
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m5br-b/ZTronDSP`, simulator `ztdsp-27-vm5brb`)
- [x] The test, lint and coverage output: produced by this verifier (`WP-513-B.md`, "Runs of this verification": 621 tests, Debug and Release, 0 failures; `-test-iterations 3`, 0 failures; every gate)
- [x] Nothing of the other verifier's findings, and nothing of the implementer's reasoning, before this report was filed: no `*-A.md` file was opened; the record of the fix cycle (`fix-cycle-1-WP-513-612.md`, D1, D6 and D12) was read for what it changed

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| ≡ offline | `HarmonicPercussiveTests.theCentredStepEqualsTheOfflineSeparation(caseIndex:)`: the centred step on music (hop 512, kernels 31 and 31), music (5 and 3) and speech (hop 256, 17 and 31), every component, frame by frame against the offline separation of the whole spectrogram; Debug and Release | pass: 71, 84 and 77 frames of 513 bins equal the offline separation exactly, the left edge included (`VerifierB/measured-debug.txt:198–200`, the same in `measured-release.txt`) |
| Latency equals the look-ahead (REAL-5) | `theLookAheadIsLatencyAndFramesKeepTheirTimes()` | pass: a time kernel of 17, centred, at a hop of 256 and 48 kHz declares 8 · 256 / 48 000 s and gives 8 frames fewer, each with the time of the frame it describes, to the bit; `lookAhead(timeKernel: 31, alignment: .centered)` is 15; the node a plan makes declares latency 8 and settling 8 (`HarmonicPercussiveTests.swift:123–131`) |
| The latency through `HPSS`, the lead-in, the cold start, the GPU side | `HPSSTests.theLatencyIsOneFrameLessAHopPlusTheLookAhead()` (centred: `frame − hop + lookAhead · hop`, and an impulse at sample 5 000 comes out at 5 000 + 768 + 8 · 256 with value 1 within 10⁻⁵ and nothing elsewhere above 10⁻⁵, `HPSSTests.swift:116–133`), `aColdStartRefillsTheHistoryOfTheMedian()` (centred, the second pass waits for its look-ahead again: 2 × (frames − 8) frames), `OfflineSeparationTests.theOfflineSeparationOnTheGPUEqualsTheCentredStream()` | pass, Debug and Release |
| Rule 6 and CR-040 item 2, centred | `r531r532GridSeparation` (`VerifierB/probe-results/r531r532GridSeparation.log`), the centred rows | 84 calls: 72 refused naming the margin or the floor with the true reason (as in `WP-531a-B.md`), 12 finite; none with a value not finite. `marginsAndFloorsBeyondSinglePrecisionAreRefused(alignment: .centered)` passes |

### STG-1

The package adds no step of its own: `alignment: .centered` is a parameter of `HarmonicPercussive` (WP-531a), whose fluent modifiers, `isActive:`, fixtures per order rule and order matrix are in `WP-531a-B.md`.

| Item | Where | Result |
|---|---|---|
| Fluent modifier, `isActive:` | `alignment:` on both modifiers (`Steps/HarmonicPercussive.swift:232`, `:244`) and on the initialiser (`:85`); `isActive:` last | `descriptionsSpellingsAndActivation()`: the centred spelling equals the builder's; switched off for good, a centred step leaves no node and no latency (`HarmonicPercussiveTests.swift:308–313`) |
| Fixtures per order rule, order matrix | those of the step (`WP-531a-B.md`) | the gates pass |
| Latency and settling | declared: latency `lookAhead / featureRate` (`:196`), settling `timeKernel − 1 − lookAhead` (`:199`); kernel 17: 8 and 8 (asserted) | measured (`rSTG1Memory`, `VerifierB/probe-results-witness-0/rSTG1Memory.log`), kernels 5 and 5, centred, every component: 184 frames in, 182 out; two runs that differ only before frame 47 agree from output frame 49: 2 frames of memory against a declared settling of 2, behind a declared latency of 2 frames. Through the recipe (HPSS 256/64, 5 and 5, centred): bit for bit from sample 3 648, 648 samples of memory against a declared 320 + 640 = 960; harmonic + percussive + residual against the signal delayed by 320: 2.98·10⁻⁷. Mutants 5314 (no settling) and 5315 (no latency) are killed (`VerifierB/mutation-results/summary.tsv`) |
| Allocation audit | `theNodeRunsWithoutAllocating()`, `HPSSTests.theRecipeRunsWithoutAllocating()` | pass, and fail with a plant on the centred path alone (below) |

## Lens checklist (§11.5) — R

- **RT-2, read** (the centred path of `Nodes/HarmonicPercussiveNode.swift:129–179`): the arriving frame into the ring, its time median, the slot by wrapping arithmetic (`:137–150`), as in WP-531a; while a frame waits for its look-ahead after a start, on a complex spectrum two `memset` and an `emit` stamped `input.time − leadIn`, on magnitudes nothing (`:154–161`); then the frequency median, the masks and the product of the centre slot, the oldest of the ring (`:164–176`), emitted with that frame's own time (`:178`). No allocation, lock, Objective-C message, log or `await`; dispatch as in `WP-531a-B.md` (once per frame per filter and per mask, twice for the residual's mask: B-NB17 there).
- **RT-2, other threads:** the centred path calls the same routines as the causal one (vDSP, `memcpy`, `memset`, the filters, the mask function); measured for that set in `WP-531a-B.md` (0.1162 s on the calling thread against 3.6·10⁻⁵ s elsewhere). Simulator only.
- **RT-3, RT-5:** the ring holds `lookAhead + 1` frames (`:116–119`; 128 frames of the bins for the largest time kernel, 255) and their times (`:120`), made in `init` when the plan is compiled; `leadIn` is computed there (`:112`). **RT-6:** no recursive state; `reset()` sets `seen` to 0, so that a centred node waits for its look-ahead again and reads no slot written before the reset (`aColdStartRefillsTheHistoryOfTheMedian()`).
- **Hidden copies:** none beyond the ring, which is the look-ahead itself; the lead-in writes zeros into the output in place.
- **Complexity:** that of WP-531a per frame, plus O(bins) of lead-in for each of the first `lookAhead` frames after a start. The look-ahead costs memory, `(lookAhead + 1) · bins` values (three times that on a complex spectrum), not time. Benchmarks (Release, `VerifierB/bench-vb.json`): the live step is benchmarked causal (`analysis.harmonic-percussive.17-17`, 7.72 ms over 184 frames), which runs the same calls per frame; the separation the centred step computes is benchmarked offline (`analysis.harmonic-percussive.offline.17-17`, 6.87 ms over the same 184 frames of 1 025 bins).
- **RT-7 layer 2:** nothing to annotate in the node (vDSP, `memcpy`, `memset`, existentials; E-05); the inventory of the loops it reaches is in `WP-531a-B.md`.
- **Allocation audit:** `theNodeRunsWithoutAllocating()` audits a centred percussive step on magnitudes (17 and 17) and a centred hard percussive step on the complex spectrum (5 and 5), also on noise × 2¹⁰⁰; `HPSSTests.theRecipeRunsWithoutAllocating()` a centred hard residual recipe and a centred recipe with a bound switch through six rounds. Both pass in Debug and Release. An allocation planted on the centred path alone, after the lead-in (mutant 5312: `if lookAhead > 0 …` before `HarmonicPercussiveNode.swift:164`; a causal node never takes it), makes both fail (`VerifierB/chain-17.sh`, `mutation-results-5312/summary.tsv`, status 65): "1997 allocation(s) of 31952 byte(s)" at `HarmonicPercussiveTests.swift:497` and again at `:514`, "997 allocation(s)" at `HPSSTests.swift:328`, and 1 to 193 in each of the six rounds of the switch at `:338`; the audits of causal steps (`:507`, `:524`) do not see it, as they should not. The control passes (29 tests); restored, `Sources` and `Tests` compared equal (`.build/restore-5312.out`), the tree built again (`.build/build-final-13.out`).
- **Coverage, for the record:** `HarmonicPercussiveNode.swift` 100 % (112 of 112 lines).

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| — | — | — | No finding of this package's own. The residual's two mask calls per frame (B-NB17) and the carried B-NB2 of WP-534 apply to the centred path as to the causal one; they are filed in `WP-531a-B.md` | — |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| B-20 (the narrowing of the margins and the floor, inherited from WP-531a through the shared lowering) | yes (filed in `WP-531a-B.md`) | fixed for the centred step: the same `check` (`HarmonicPercussive.swift:122–146`) | `marginsAndFloorsBeyondSinglePrecisionAreRefused(alignment: .centered)`; mutant 5313 killed; the grid's centred rows |
| A-20, A-21, CR-VA-1 (CR-040 items 1 and 2) | no | nothing broken in this lens's domain: the checks run on the control context; the magnitudes formed again in double precision allocate nothing and run inside the audit (noise × 2¹⁰⁰, centred taps included) | the audit and its plant above; `aLargeSignalIsSeparatedAsItsScaledCopy(scale:)` runs centred too |
| CR-040 item 6, which names this package | no | nothing broken in this lens's domain: the check of the offline data runs before any work, in background work, never on the analysis thread | `OfflineSeparationTests.magnitudesThatAreNotFiniteOrAreNegativeAreRefusedOnEverySide(median:)` passes; `WP-612-B.md` |
| BL-5 (no benchmark) | yes | settled: the rows above; no row runs the live step centred, and none is needed for its cost per frame, which is the causal one's by the code read above; no baseline yet | `VerifierB/bench-vb.json` |

## Change requests filed (FIX-4)

None.
