# Audit — Verifier B's re-verification of M5a (WP-501a … WP-512, WP-528, WP-534 … WP-538, WP-540) after fix cycle 1

| Field | Value |
|---|---|
| Audited | The 25 reports `WP-501a-B.md` … `WP-540-B.md` of Verifier B (fix cycle 1), and the probes, gates and scripts in `VerifierB/` |
| Brief of the audited work | `briefs/55-verifier-b-m5ar.md` |
| Auditor | Claude (agent). Not the implementer, not Verifier A or B, not the integrator. Nothing Verifier A wrote was read: no `WP-*-A.md` of these packages, no `audit-*-A.md`, no other `v-…` checkout. |
| Checkout | `checkouts/v-m5ar-b/ZTronDSP`, as the verifier left it: the untouched Debug build `.build/xcode`, the gated build `.build/xcode-mut` (every gate inert unless `VB_MUT` names it), the verifier's outputs in `.build/runs`, `.build/vbmut`, `.build/vbprobe` |
| Runs | Simulator `ztdsp-27-vm5arb`; every test run through `Scripts/xc.sh test-only` with `ZTD_DEVICE=ztdsp-27-vm5arb` and `TMPDIR="$PWD/.build/tmp"`, most of them through the verifier's `VerifierB/run-gates.sh`; long runs in the background |
| Date | 2026-12-01 |

## The revision

`Sources`, `Tests`, `Scripts`, `Package.swift`, `Docs/Specification` and `Docs/Numerics` of the checkout equal the
main tree (`diff -rq`, no difference), whose `HEAD` is the checkpoint "fix-m5c" with git tree 5952e996802b, the
revision all 25 reports name. `git status` of the checkout lists changes under `Docs/Process/` and `VerifierB/` only.
I changed no file of the package. My drivers (`.build/audit/batch1.sh`, `batch2.sh`, `spot.sh`), their logs, the
objects of the compile fixtures and my copy of the verifier's outputs are under `.build/audit/`, and go with `.build`
when it is removed at the end of this audit; the lines this audit rests on are quoted below.

## 1. The blocking findings

How. I first copied the verifier's outputs aside (`.build/vbmut`, `.build/vbprobe` to `.build/audit/`), removed the
files the findings cite, and ran everything again, one process each, through `bash VerifierB/run-gates.sh`:

- 34 trap probes, in sequence (`batch1.sh`): the 20 traps `trap:windowMax`, `windowHalfMax`, `windowFunctionMax`,
  `windowFunctionHalfMax`, `window:rectangular:symmetric:9223372036854775807`, `window:custom:periodic:…` and
  `…:half:9223372036854775807`, `window:custom:periodic:1152921504606846976`, `levelWindow`, `levelHop`,
  `levelWindowMax`, `waveform`, `waveformMax`, `pitch:1e-15:100`, `pitch:1e-16:1e-15`, `pitchDouble`, `melNyquist`,
  `melDense`, `stftReport:9223372036854775807:1`, `stftReport:1152921504606846976:1`, and the 14 controls the findings
  name (`windowControl`, the custom windows at 2²⁴, `levelWindowControl`, `levelHopControl`, `waveformControl`,
  `pitchControl`, `pitch:2e-14:100`, `pitch:1.05e-14:100`, `melNyquistControl`, `melDenseControl`,
  `stftReport:1024:256`, `:16777216:4194304`, `:33554432:8388608`). Every trap exited 65, its marker holding "started"
  only, its log "Restarting after unexpected exit, crash, or test timeout"; every control exited 0 with "finished".
- 15 probes and 4 gates (`batch2.sh`): `probe:vbMore`, `vbOneShotGrid`, `vbFollowUps`, `vbRangeGrid`,
  `vbCepstrumSmallFloor`, `vbParameterGrid`, `vbLoudFeatures`, `vbLoudRoundTrip`, `vbExportScripts`, `vbTailVerdicts`,
  `vbLifterAndInverse`, `vbInverseWindowScale`, `coreprobe:vbWindowNumericGrid`, `vbMedianNetwork`,
  `gprobe:m501d15:vbTailVerdicts`; the gates `m501d15`, `a504c`, `a505b`, `wide:a504c`.
- `python3 -I -B VerifierB/check_scripts.py` (GNU Octave on the ten scripts `vbExportScripts` wrote): each "exit 0,
  reached its end, 0 error or warning lines", and "10 scripts, 0 problems"; the values it reads back are quoted below.
- The compile fixtures of B-22 and B-23 by the `xcrun swiftc -frontend -c … -swift-version 6 -module-name PerfFixture`
  line of `VerifierB/README.md`, at `-O` and `-Onone`, into `.build/audit/perf/`.

All 70 probe files I regenerated equal the verifier's copies byte for byte (60 outputs and the 10 Octave read-backs
under `vbprobe/octave/`). The probes exist only in the gated build; its gates are inert without `VB_MUT`: its control
run with no gate passed (24 tests in 4 suites, section 3), and the mechanism of each finding was read in the untouched
sources, which equal the main tree. I searched `Docs/Process/changes/` for each deviation: no change request covers
any of the 26. CR-040 items 1 (a result beyond the range of single precision: ±`greatestFiniteMagnitude`), 3 (the
longest transform, 2²⁴), 8 (the numbers of a report) and 9 (what a prediction bounds), and CR-039 items 1–7, are
`Proposed`, the owner's decision empty; none admits what the findings show. Every finding meets §11.6's first clause
(a numbered rule violated) or its third (a result is wrong); B-37 meets its second (an acceptance check that does not
exercise the code).

| Finding | Package, lens | Verdict | Severity (§11.6) | Evidence |
|---|---|---|---|---|
| B-18 | WP-501a T, WP-501b T, WP-501c N | Confirmed | Blocking | Seven trap probes at `count: .max` (Hann full and half, Kaiser(β 8) full and half, rectangular symmetric, custom periodic and half) stop the process (exit 65); at 2⁶⁰: "Fatal error: failed to allocate 9223372036854775840 bytes of memory with alignment 8". Controls (`windowControl`): "2^24: 16777216 samples; half 2^24: 8388608; kaiser half 2^22 double: 2097152", and 0, −1, `Int.min` refused "a window has at least one sample, not …"; the custom windows at 2²⁴ return 16 777 216 and 8 388 608 samples. The documentation (`Window.swift:177`–`:195`) states no upper count; §9.3. One correction of location: the half forms stop before any allocation, on the overflow of `count + 1` (`Window.swift:218` for the shapes the package computes and custom ones, `:251` for the vDSP set, Hann among them); the full forms stop at the allocations (`:219`; `:253`, `:259`) |
| B-19 | WP-501b T | Confirmed | Blocking | `window-grid.txt` (identical): `kaiser(beta: 714.0).periodic` of 64 refused "sample 32 of the window is nan in double precision" (line 160), though its true value is 1; `.symmetric` of 64 refused "the window is zero everywhere in double precision" (line 164), where β 713.0 gives the finite window, largest 0.91414714 (line 140). `Window.swift:280` (I₀(β) overflows) and `:283` (∞/∞, x/∞). By a log-sum-exp power series of my own, I₀ leaves `Double` at β ≈ 713.99 (the report: "≈ 713.9"). The guard at `:279` admits every finite β ≥ 0: a usable window refused with a false reason is a wrong result. (At count 1 the refusal is due, the sample 1/I₀(714) ≈ 5.5·10⁻³⁰⁹ being 0 in single precision, but it names double precision, line 158) |
| B-20 | WP-502 R | Confirmed | Blocking | `more.txt` line 1: `realDFT` of 8 × gFM: real `[inf, 0.0, 0.0, 0.0, nan]`; line 2: 8 × gFM/4: DC `inf`; control line 3: 8 × gFM/8: DC = gFM exactly. `one-shot-grid.txt` lines 104–105: ±gFM give DC ±∞, 2 bins not finite, the inverse NaN in 8 of 8. The Nyquist bin's true value is 0, so NaN is a wrong result; the DC bin, 8·gFM, lies beyond `Double`, and +∞ there is what NUM-1 forbids (the precedent WP-102 B-33). `DFT.swift:14`–`:27`, `TransformPlans.swift:128`–`:140` |
| B-21 | WP-504 R | Confirmed | Blocking | `one-shot-grid.txt`: `.power` of `[1e-160]` and `[1e-155]` with a transform of 1 is `inf` (lines 68, 69), though √(2/10⁻³²⁰) ≈ 1.41·10¹⁶⁰ is a `Double` (`FrameAlignment.swift:66` forms `2 / (M·energy)` before the root); `.amplitude` of `[5e-324]`, `[1e-310]` and 5e-324·hann(64) is `inf` (lines 28, 29, 2), factors beyond `Double`; `.power` of 1e-300·hann(64) refused "the window has an energy of 0.0" (line 44), of 1e300·hann(64) "an energy of inf" (line 62), whose factors √(2/(64·Σw²)) are about 3.6·10²⁹⁸ and 3.6·10⁻³⁰²; `[1, 1]` with a transform of 0, −1, `Int.min` refused "the window has an energy of 2.0" (lines 73–75), the one guard of `:63` naming the window for a bad length; `.amplitude` of gFM·hann(64) "the window sums to inf" (line 26) |
| B-22 | WP-503 T, WP-504 R | Confirmed | Blocking | `Framer.swift:117`–`:121`: a pure-Swift per-sample loop (the reflection of a centred frame), run on the analysis thread by `append` at the first centred frame and after every `reset()` (`:175`), without `@_noAllocation @_noLocks`; `grep -c -E 'Framer\|OverlapAdder' Scripts/ci/perf-annotated.txt` gives 0, and the fix record's lens-R table says of WP-504's layer 2 "does not apply: vDSP only (the loops walk blocks and frames)". `VerifierB/perf/ReflectLeaf.swift`, the loop as a leaf under the attributes, compiles at `-O` and `-Onone` (objects written, logs empty); the control `AllocatingLeaf.swift` is refused ("this code performs reference counting operations which can cause locking"). Gate `a504c` (64 bytes allocated in the loop): `STFTTests.theNodeRunsWithoutAllocating` passes, exit 0; `wide:a504c` fails only at `FramerTests.swift:152` (542 tests, exit 65, 191 s). RT-7 is a numbered rule (§5.6) and no change request touches it. On grading: Verifier B's own earlier report of WP-510 (committed, finding 2, which the fix record calls B-15) graded the like defect of the cepstrum's loops non-blocking, and the cycle fixed it all the same (D7); under §11.6's first clause it is blocking, so blocking stands |
| B-23 | WP-505 R | Confirmed | Blocking | `OverlapAdder.swift:88`–`:93`: the normalising loop, run every hop by `InverseSTFTNode.swift:74`, carries no attributes and is not listed (above). `VerifierB/perf/OverlapAddLeaf.swift` compiles under the attributes at `-O` and `-Onone` (logs empty). Gate `a505b` fails at `InverseSTFTTests.swift:239` and `:248`: layer 3 alone covers the loop. `fix-cycle-1-WP-501-540.md`, part 4 ("What is open"), leaves this cell open: "Left for the integrator to give to a package", with no change request. Graded as B-22 |
| B-24 | WP-506 R | Confirmed | Blocking | `trap:levelWindow` (`window: 1e15`) and `trap:levelHop` (`hop: 1e15`): "Fatal error: Double value cannot be converted to Int because the result would be greater than Int.max"; `trap:levelWindowMax`: "… because it is either infinite or NaN". Controls at 10¹⁴ s refused by name: "a window of 100000000000000.0 s is 4800000000000000000 samples here: too long to hold", "a hop of 100000000000000.0 s is longer than the window of 0.05 s". `Level.swift:67` converts before the check at `:68`; no documentation states the stop; §9.3 |
| B-25 | WP-507 R | Confirmed | Blocking | `follow-ups.txt` lines 39–47: the centroid of magnitudes of noise × 10²⁸ … 10³¹ reads 11 439 … 12 021 Hz, confidence 0 in 0 of 7 frames; × 10³² … 10³⁶: `[0]`, confidence 0 in 7 of 7; of powers (lines 48–55) × 10¹⁵ fine, × 10¹⁶ … 10¹⁹ 0 in 7 of 7. §6.5 gives confidence 0 only "When Σ m_k is below a floor"; the single-precision sum and dot product overflow (`SpectralCentroidNode.swift:35`–`:46`), and `ColdStartTests.swift:205` pins value 0 and confidence 0 for one bin of 10³⁵ at the Nyquist frequency, whose centroid is 24 kHz. One detail: the probe frames with hop 512 (`VerifierBProbes.swift:389`), not 256 as the finding says |
| B-26 | WP-507 R | Confirmed | Blocking | `range-grid.txt`: `.hertz(5e-324 ... 2.2250738585072014e-308)`, `… 1e-300`, `… 1e-150`, `… 1e-12`, `… 1.0` accepted, centroid 0.0 Hz (lines 36, 38, 40, 42, 44); `.hertz(2.2250738585072014e-308 ... 1e-300)` and `(… 1.0)` refused "no bin lies between" (lines 66, 72); `.hertz(5e-324 ... 100.0)` reads 64.93 … 82.22 Hz, the values of `0.0 ... 100.0` (lines 46, 16), where `2.2250738585072014e-308 ... 100.0` reads 79.62 … 83.31 Hz (line 74). `SpectralCentroid.swift:69`: `low / width` underflows to 0, and bin 0 (0 Hz) counts below a positive lower bound, against §6.5 ("inside an optional `[fmin, fmax]`") |
| B-27 | WP-508 T | Confirmed | Blocking | `trap:melNyquist` (`MelFilterBank(bands: 8, binCount: 513, nyquist: 5e-324)`, a positive finite Nyquist frequency): "Fatal error: Double value cannot be converted to Int because it is either infinite or NaN", in the initialiser (`MelFilterBank.swift:115`); control 1.3e-321: "8 bands, first empty Optional(7), width 5e-324". `trap:melDense` (`binCount: .max`, then `denseWeights()`, `:161`) stops; control 2²⁰ bins: "2097152 weights". `one-shot-grid.txt` lines 108–115: 460, 904, 506 and 910 weights or edges not finite at Nyquist frequencies 1.3e-321, 1e-320, 1.18e-38 and 1e-300; `applied(to:)` 513 × `Float.greatestFiniteMagnitude` gives 7 or 8 bands not finite up to 1.0 Hz, 0 at 24 kHz. §9.3; NUM-1 |
| B-28 | WP-509 R, WP-510 R | Confirmed | Blocking | `follow-ups.txt` lines 15–38: `.real` at floor 1.3·10¹⁵⁴ 0 NaN; at 1.35·10¹⁵⁴ … 10³⁰⁰ 2 064 NaN of 2 064 (`.complex` 4 096 of 4 128); `.power` finite throughout. `cepstrum-small-floor.txt`: silence at floors 5e-324 … 1.5e-162 gives 2 064 NaN of 2 064 for `.real` and 4 096 of 4 128 for `.complex`; 1e-160 gives −368.41364. `CepstrumNodes.swift:55` squares the floor; `Cepstrum.swift:144` accepts every positive finite floor; no stated limit |
| B-29 | WP-511 R | Confirmed | Blocking | `trap:pitch:1e-15:100` and `trap:pitch:1e-16:1e-15`: "Fatal error: Double value cannot be converted to Int because the result would be greater than Int.max" (`Cepstrum.swift:327`, `last`; `:326`, `first`); `trap:pitchDouble` (6e-15 … 100 Hz) stops with no message, on `2 * (last + 2)` (`:329`). Controls refused by name, each naming a length beyond the longest transform 2²⁴ (CR-040 item 3): 1e-13 Hz "a transform of 1080863910568919040 points", 2e-14 Hz "5764607523034234880 points", 1.05e-14 Hz "9223372036854775807 points" (`Int.max`). §9.3 |
| B-30 | WP-511 R | Confirmed | Blocking | `range-grid.txt` on the 220 Hz fixture: `.hertz(100.0 ... 24000.0)` reads 32 000 Hz in 7 of 7 frames, confidences about 0.96 (line 340), above the range and the Nyquist frequency; `100.0 ... 16000.0` 19 200 Hz (342); `100.0 ... 12000.0` 13 714.286 Hz (343); `23999.0 ... 24000.0` 32 000 Hz (261). The parabola's shift is clamped to ±0.5 sample, not to the range (`CepstrumNodes.swift:262`), against §6.6 ("the peak quefrency inside [1/f_max, 1/f_min]") |
| B-31 | WP-528 T | Confirmed | Blocking | `median-network.txt` line 13: "median of 2 values on a network of 3: Optional(nan)". `MedianNetwork.swift:99` returns `.nan` for a count that differs; the documentation (`:95`–`:97`) says `values` holds `count` elements and speaks of NaN only among the values given; no test calls it so. NUM-1 ("No NaN, no infinity") is violated; M5b's D2.2 changed the same kind of NaN (the oracle's median of nothing) to 0. The mildest of the set: the caller breaks a stated condition, but neither NUM-1 nor §9.3 lets the answer be NaN |
| B-32 | WP-534 R | Confirmed | Blocking | `follow-ups.txt` line 1: `Decibels(reference: 1.1754943508222875e-38)` of 2 064 magnitudes: 315 off by more than 0.01 dB, worst 3.4028234663852886e+38 dB; magnitude 4.2215395 reads 3.4028235e+38 dB where the exact value is 771.1050062123225 dB. `parameter-grid.txt` line 88: back through `InverseDecibels(.magnitude)`, 315 of 2 064 not finite. Controls 1e-37 … 3.4028234663852886e38 (lines 2–9): 0 off (worst 0.00014 dB), 0 not finite. That reference is the documented least (`SpectralValues.swift:97`–`:98`), admitted by `:142`–`:153`; `vDSP_vdbcon` forms m / reference in single precision (`Amplification.swift:188`), and the clip at `:190` turns its +∞ into gFM dB |
| WP-102 B-33 | WP-534 R (carried) | Confirmed | Blocking | `follow-ups.txt` lines 10–14: `Decibels()` then `InverseDecibels(.power, reference:)`: 1e30 and 1e36 0 of 2 064 not finite; 1e37 29; 1e38 1 352; 3.4028234663852886e38 1 824, in each case exactly the values whose exact p · reference lies beyond `Float.greatestFiniteMagnitude`. `exponentiate` (`Amplification.swift:209`–`:223`) does not clamp. Unchanged since the M1 audit confirmed it blocking |
| B-33 | WP-535 R | Confirmed | Blocking | `follow-ups.txt` lines 56–67: `MelScale(bands: 40, normalization: .none)` after `Magnitude()` of noise × 10³⁷: 135 of 280 not finite; × 10³⁸: 280 of 280; × 10³³ … 10³⁶: 0; `.slaney` 0 at every scale. `loud-features.txt` lines 10, 18, 19: noise × 10³⁸ 598 of 600, tone × 10³⁶ 15, × 10³⁸ 135. The magnitudes going in are finite; the banded sums (`MelNodes.swift:88`–`:103`) are emitted without a clamp. The dense node (`:128`) was not run, by the verifier or by me |
| B-34 | WP-536 R | Confirmed | Blocking | `trap:waveform` (`resolution: 1e15`): "Fatal error: Double value cannot be converted to Int because the result would be greater than Int.max"; `trap:waveformMax`: "… because it is either infinite or NaN"; control 1e14: refused "100000000000000.0 s is 4800000000000000000 samples here: too long for one pair"; `more.txt` line 34: 2²⁸ + 1 samples refused. `Waveform.swift:54` converts before the bound at `:55`; the documentation (`:33`–`:34`) promises a refusal, not a stop |
| B-35 | WP-538 T | Confirmed | Blocking | `loud-round-trip.txt`: `STFT(frame: 256, hop: 64).inversionReport` of noise × 10³⁸: predicted 1.5258789062500007e-05, measured 0.28668269767347476; × 2·10³⁸: 0.6890976217291166; × 3.4·10³⁸: 0.8641159475691778; × 10³⁷: 2.536551710143163e-07, under the bound. The round trip `STFT(frame: 1_024, hop: 256); InverseSTFT()` gives 7.48 dB at × 10³⁸, 0 of 11 520 values not finite, 24 593 STFT bins saturated. `predictedError` documents itself as an upper bound on the relative error, +∞ only where no relative bound speaks (`InversionReport.swift:162`–`:167`); none of the conditions (`StageInversions.swift:26`–`:49`, `InversionReport.swift:351`–`:383`) looks at the spectrum |
| B-36 | WP-540 N | Confirmed | Blocking | `script-track-slow.m:2`: `times = [0 Inf];` for `ScalarTrack(…, rate: 5e-324, start: 0)`; Octave: exit 0, "times: 2 values, 1 not finite: 0.0 inf", both panels `xlim [-1 1]`. `FrameExports.swift:140` (`start + Double($0) / rate`). The true time 2·10³²³ lies beyond `Double`: the beyond-the-range case of NUM-1, blocking by the precedent WP-102 B-33; the documentation (`:136`–`:137`) does not mention it |
| B-37 | WP-501d T | Confirmed | Blocking | Gate `m501d15` (the settle check of `WindowAnalysis.swift:366` removed): exit 0, "Test run with 19 tests in 1 suite passed". `gprobe:m501d15:vbTailVerdicts`: `cos(3(t − ½))` reads `.value(-0.807…)`, `1 + cos(3(t − ½))/2` `.value(0.596…)`, `cos((t − ½)²)` `.value(-0.536…)`, `cos(t − ½) + 2` `.value(2.67…)`; untouched (`probe:vbTailVerdicts`) all four `.undefined`. The test's closure (`WindowAnalysisTests.swift:141`–`:142`) is not symmetric, so its two sides still combine to `.undefined` under the gate. An acceptance check that passes with the implementation broken |
| B-38 | WP-510 R | Confirmed | Blocking | `lifter-and-inverse.txt`: noise × 10³⁸: STFT 0 of 15 390 not finite (largest 3.4028235e+38), then `Cepstrum(.complex); InverseCepstrum()` 2 839 of 15 390 not finite; tone × 10³⁷ 81, × 10³⁸ 247; × 10³⁶ and below 0 (lines 37–42, 79–84). `Lifter(.sinusoidal(22))` before the inverse: 164 of 15 390 on the tone (line 48). `CepstrumNodes.swift:177`–`:183`: `vvexp` and the products, then `vDSP_vdpsp`, with no clamp |
| B-42 | WP-538 T | Confirmed | Blocking | `trap:stftReport:9223372036854775807:1`: "started" only, exit 65; `…:1152921504606846976:1`: "Fatal error: failed to allocate 9223372036854775840 bytes of memory with alignment 8". Controls: 1 024/256 and 2²⁴/2²² "2 conditions, holds [true, true]"; 2²⁵/2²³ "holds [true, true], predicted 4.768371582031254e-05" while the pipeline refuses "a transform takes at most 16 777 216 points (2²⁴), not 33554432 (at STFT[0])". `StageInversions.swift:27`–`:30` samples the window after checking only `frame >= 1, hop >= 1`. The §9.3 stop makes it blocking by itself; that the report at 2²⁵ must refuse rests on the verifier's reading of INV-3 and O-17, which I share but which is a reading |
| WP-111 B-37 | WP-540 N (carried) | Confirmed | Blocking | `script-heatmap-loud.m:3`: `row_values = [0 8.9884656743115785e+307 Inf];` for a linear axis of 3 rows up to a Nyquist frequency of `Double.greatestFiniteMagnitude`; Octave: "row_values: 3 values, 1 not finite". The last row is the Nyquist frequency, a `Double`; `FeedAxis.swift:78` multiplies before it divides, against its documentation (`:6`–`:11`), which gives values that are not finite only for a figure that is not finite or a row beyond the range of `Double` |
| WP-118 B-39 | WP-505 R (carried) | Confirmed | Blocking | `inverse-window-scale.txt` lines 25–27: c = 10³⁸ (c·hann as analysis and synthesis window): SNR −∞, 11 520 of 11 520 steady-state samples not finite; as the synthesis window alone, 11 520 not finite; the report's own round trip shows it (conditions `[true, true, false, true]`, predicted `inf`). `OverlapAdder.swift:69`–`:70`: the head-room for a cover of about 2·10³⁸ is 2¹²⁹, +∞ in `Float`, and `:91` multiplies by it |
| WP-118 B-40 | WP-505 R, WP-538 T (carried) | Confirmed | Blocking | `inverse-window-scale.txt` lines 10–24: c = 1.8·10¹⁹, 1.9·10¹⁹, 2·10¹⁹, 10²⁰, 10³⁰: SNR 0 dB, 11 520 of 11 520 steady-state samples 0; as the synthesis window alone, 11 520 zeros where the output is the signal / c, 10⁻²⁰ … 10⁻³⁰, normal `Float`s; the STFT's report: every condition holds, predicted 1.53·10⁻⁵, measured relative 1.0. Controls c = 1, 10¹⁰, 10¹⁸ (lines 1–9): 138.7–139.1 dB. The squares of the window (`OverlapAdder.swift:73`) and their sum over the frames (`:86`) overflow, and the quotient at `:91` is 0 |

## 2. The reports against §12 and the lenses

Every package has its report; each states a verdict, runs each acceptance check of its §12 row personally (how, with
what result), and goes through its lens's checklist. The lens-T reports give, per acceptance expectation, the line
changed and the test that then failed ("failing lines" below), and the line coverage of each file they cover. The
lens-R reports go through RT-1 … RT-9, the allocation audit, copies, complexity and SEL-3; the benchmarks they lack
are carried as B-NB8 (non-blocking). The only `ALG` row under lens N here is WP-537, and its report checks the currency
record and the stability note against the code (B-NB9). In the table, "all" means every acceptance check of the row,
followed by what the report adds.

| Package | Lens | Verdict | Acceptance checks shown run | Lens duties | Gap |
|---|---|---|---|---|---|
| WP-501a | T | blocking | All (bit for bit with vDSP, full and half), the symmetric forms; traps | Failing lines; COV-3 `Window.swift` 100 % (160 of 160); negative paths; determinism | — |
| WP-501b | T | blocking | All (the SciPy golden), and its own SciPy run; the NUM-1 grid; traps | As WP-501a | — |
| WP-501c | N | blocking | All (equal closures, the typed error), sampling against WIN-2's definition; traps | Definition, edge cases, precision, tolerances; not `ALG` | — |
| WP-501d | T | blocking | All (the reference values, the tail verdicts); traps | Failing lines but one (B-37); COV-3 `WindowAnalysis.swift` 100 % (472 of 472) | — |
| WP-501e | T | pass | All (smoothness, the interior jump) | Complete; COV-3 as WP-501d | — |
| WP-501f | T | pass | All (the reference figures), and the overlap-add tests of the title | Complete; COV-3 as WP-501d | — |
| WP-501g | T | pass | All (the logging, the golden script) | Failing lines; COV-3 of its files and of those D6 changed; determinism; negative paths not addressed | **Gap 2** |
| WP-502 | R | blocking | All (parity and golden, the illegal length); NUM-1 at the ends | Complete | — |
| WP-503 | T | blocking | All (≡ offline slicing, no copy); traps | Failing lines; COV-3 `Framer.swift` and `FramingSupport.swift` 100 %; a `coverage:ignore` line not reviewed | **Gap 1** |
| WP-504 | R | blocking | All (golden, allocation-free); STG-1; traps; NUM-1 | Complete | — |
| WP-505 | R | blocking | All (the SNR, the overlap-add check, allocation-free); STG-1; NUM-1 through the synthesis window | Complete | — |
| WP-506 | R | blocking | All (analytic signals, the block size); the measuring spelling; allocation; STG-1; traps | Complete | — |
| WP-507 | R | blocking | §6.5's statements; allocation; the measuring spelling, STG-1; NUM-1; the range at its ends | Complete | — |
| WP-508 | T | blocking | All (conversions, weights); the brief's carried items; NUM-1 and traps of the filter bank | Failing lines; COV-3 of three files (`Frequency.swift` 99.30 %) | — |
| WP-509 | R | blocking | All (golden, the echo); allocation; STG-1; NUM-1 of the floor | Complete | — |
| WP-510 | R | blocking | All (the round trip, the complex cepstrum); allocation; RT-7 layer 2; STG-1; NUM-1 | Complete | — |
| WP-511 | R | blocking | All (f₀, the confidence), the lifter; the measuring spelling; allocation; STG-1; traps; NUM-1 and the range | Complete | — |
| WP-512 | R | pass | All (golden, the exact inverse), the recipe; allocation; NUM-1; STG-1 | Complete but for RT-2 of `cblas_sgemv`, stated "not verified" | **Gap 3** |
| WP-528 | T | blocking | All (exhaustive 0–1, randomised); the NUM-1 grid and the counts | Failing lines; COV-3 `MedianNetwork.swift` 100 % | — |
| WP-534 | R | blocking | All (analytic values), the ends of the parameters; the O-3 and O-4 fixtures; allocation; STG-1 | Complete | — |
| WP-535 | R | blocking | §6.11's statements; allocation; NUM-1 for loud input; STG-1 | Complete but for RT-2 of `cblas_sgemv` | **Gap 3** |
| WP-536 | R | blocking | All (≡ naive reduction), the resolution at its ends; allocation; STG-1 | Complete | — |
| WP-537 | N | pass | All (the exact pair), every factor and edge value, `BackgroundWork`, the measurement against its definition | Definition, edge cases, precision, tolerances; currency record and stability note (B-NB9) | — |
| WP-538 | T | blocking | All (the bound on the fixtures, the failing window reported) | Failing lines; COV-3 `StageInversions.swift` 98.56 %, `InversionReport.swift` 100 % | — |
| WP-540 | N | blocking | All (the golden scripts, Octave) | Definition (Octave's read-back bit for bit), edge cases; exact comparisons; not `ALG` | — |

**Gap 1 — WP-503 (T): a line marked `coverage:ignore` is not reviewed.** The report counts
`Steps/FramingSupport.swift` at 100 % (48 of 48 lines) by the coverage gate, which leaves out the lines marked
`coverage:ignore` (`.build/runs/cov-files.out`: "15 lines marked coverage:ignore"). The file holds one,
`FramingSupport.swift:22` (a guard against a `Window` that returns another count than it was asked for), there since
the initial commit. COV-4(b) says each marked line is reviewed under lens T; the report does not mention it (no
occurrence of `coverage:ignore`), nor does its committed version (git `HEAD`). The other marked lines of the package
lie in files this batch reviews under lens R (`TransformPlans.swift`, `CepstralCoefficientNodes.swift`,
`LevelAndWaveformNodes.swift`) or outside the batch.

**Gap 2 — WP-501g (T): the duty "negative paths are covered" is not addressed.** The other nine lens-T reports of
this batch speak to it; this one states determinism and coverage only. In substance part of it is there: the logging's
"never otherwise" (`WindowAnalysisTests.swift:319`) is in the report's table with a failing gate (`m501g`, which I did
not run). The export's negative path, the undefined figure written as NaN (`ExportTests.swift:139`), appears only as
"Outside the acceptance and failed by no gate".

**Gap 3 — WP-512 (R), WP-535 (R): RT-2 is not shown for `cblas_sgemv`.** Both reports say that whether
`cblas_sgemv` hands work to other threads "is not visible to the audit, which counts the calling thread (not
verified …)". RT-2 asks that the analysis thread take no lock, and a call that waits on helper threads would take one.
No other check was made (for example the thread count around the node's runs). WP-512's pass rests in part on this
unchecked point; WP-535 is blocking for B-33 regardless.

## 3. Spot checks of pass verdicts

All five `pass` verdicts (WP-501e, WP-501f, WP-501g, WP-512, WP-537), by running their acceptance checks myself
(`.build/audit/spot.sh`): the tests on the untouched Debug build `.build/xcode`, then, on the gated build, its control
with no gate and one gate per check. Untouched build: `WindowAnalysisTests` "19 tests in 1 suite passed";
`ExportTests` 12 passed; `CepstralCoefficientTests` 11 passed; `InversionTests` `theReportOfAnExactPairIsExact`,
`upsampleIsUndoneBySubsample`, `subsamplingByOneLosesNothing`, `aReportCanBeCancelledAndRefusesNonsense`,
`aMeasurementIsWhatItsNameSays`, `aMeasurementOfValuesThatAreNotNumbersIsFinite` 6 passed. Gated build, no gate:
"24 tests in 4 suites passed".

| Package (lens) | What I ran besides the suites | Result |
|---|---|---|
| WP-501e (T) | The test's printed placements; gate `m501e3` (D5's refinement skipped) | Jumps placed off by 0.0047 sample at 64; 0.075 and 0.086 at 1 024; 0.176 at 4 096; 0.480 at 8 192; 0.100 and 0.460 at 16 384; 0.180 at 65 536, all within one sample. `m501e3` fails `:208` at 16 384 (position 0.59985595703125), as the report says, and also at 65 536 (0.2441455078125). Agrees |
| WP-501f (T) | The printed widths; gate `m501f5` (the width + 0.06 bin) | Blackman 6 bins at 98, 100, 162, 206, 330, 999, 1 000 and 1 001 samples, largest deviation 3.2·10⁻¹⁰ (at 98); Hann exactly 4 at 64, 4 within 1.5·10⁻¹⁰ at 100 and 1 000: the report's figures. `m501f5` fails `:50` in 88 of 88 golden cases and `theFirstNullIsWhereTheTransformItselfIsZero` at `:81`, `:87`, `:89`. Agrees |
| WP-501g (T) | Gates `m501g10` (not logged although asked) and `m501g2` (the x label) | `m501g10` fails `:322`, `:323` and `:363`, the lines the report's table gives it; `m501g2` fails `ExportTests.swift:134`. Agrees; Gap 2 stands |
| WP-512 (R) | Gate `a512` (64 bytes allocated in `CosineTransformNode.process`) | The golden, the exact inverse and the audit pass untouched; `a512` fails at `CepstralCoefficientTests.swift:156`, as the report says. Agrees; Gap 3 stands |
| WP-537 (N) | Gate `m537` (the reconstruction one ulp off) on the three exact-pair tests | Untouched, all pass. `m537` fails `:28`, `:29` and `:541`; `subsamplingByOneLosesNothing` passes under it. The report's sentence says the three tests "fail at `InversionTests.swift:28`, `:541`, `:382` and `:407`": `:382` and `:407` belong to two other tests of the suite (`theUpsamplingReportChecksItsRate`, `aStretchNoBufferHoldsIsRefused`), and the subsampling test is not held by that gate. Lens N asks for no failing line, so the pass stands; the sentence is loose |

The verifier's own runs agree with the reports: Debug ×2 and Release ×2 each "65 tests in 7 suites passed" and
"247 tests in 17 suites passed" (`.build/runs/debug-1.out` … `release-2.out`); the coverage run "542 tests in 44
suites passed" and "578 tests in 65 suites passed" (`.build/xcode-cov/last-test-without-building.log`).

## 4. Clean-up

As the audit's brief orders, after this report: the reports and `VerifierB/` are copied to
`worktrees/v-m5ar-b/` by the rsync it names, the simulator `ztdsp-27-vm5arb` is shut down, and the checkout's `.build`
is removed. Nothing else is deleted.
