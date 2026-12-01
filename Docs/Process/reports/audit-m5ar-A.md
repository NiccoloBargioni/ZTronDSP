# Audit of Verifier A — re-verification of milestone M5 after fix cycle 1

| Field | Value |
|---|---|
| Audited | Verifier A's re-verification of M5 after fix cycle 1: the reports `WP-<id>-A.md` of WP-501a … 501g, WP-502 … 512, WP-528, WP-534 … 538 and WP-540 (25 packages), and its probes, scripts and outputs in `VerifierA/` |
| Auditor | Auditor A (agent). Not the implementer, not Verifier A, not Verifier B, not the integrator. Nothing Verifier B wrote was read: no `WP-*-B.md` of these packages, no other `v-…` folder |
| Revision | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c") |
| Checkout | Verifier A's checkout, `/Users/admin/Documents/ZTronDSP-handoff/checkouts/v-m5ar-a/ZTronDSP` (ROOT below). The main tree was read and not written |
| Simulator | `ztdsp-27-vm5ara`, on every `Scripts/xc.sh` call |
| Date | 2026-12-01 |
| Result | **Of the 30 blocking findings, 29 stand as blocking and one (A-82) stands as non-blocking.** All 30 are confirmed and none is refuted. Each was reproduced by the auditor's own run; A-92 and A-93 rest on the code itself. **Three gaps**, the main one being STG-1 for the eleven step packages. **The three pass verdicts hold** (WP-501d, WP-504, WP-537): the auditor re-ran their acceptance checks |

## 1. Method

- **Sources pristine.** `diff -rq` of `Sources`, `Tests`, `Scripts`, `Docs/Numerics` and `Docs/Process/changes`, and `cmp` of
  `Package.swift` and the specification, against `/Users/admin/Documents/ZTronDSP`: identical before the first run.
  ROOT's HEAD is the fix-m5c checkpoint, and its tree is 5952e996802b. The verifier left no change in the sources. The ledger
  differs from HEAD but equals the main tree's.
- **Reproduction.**
  - The verifier's four probe files went into `Tests/ZTronDSPAnalysisTests/` unchanged (`cmp`-equal to `VerifierA/probes/`).
    The Debug build passed (`AuditA/runs/build-probes-1.out`: `** TEST BUILD SUCCEEDED **`).
  - The reproductions were run with `TEST_RUNNER_VA_OUT=ROOT/AuditA/out`, so the verifier's own evidence in
    `VerifierA/out` was not touched. The runs and their logs are in `AuditA/runs/`: `edges` (12 tests passed), `follow-1`,
    and `follow-2` (15 passed). `follow-1` fails only on the verifier's recheck of A-3 at frame 32 768 and position 0.9999,
    which is A-73.
  - The trap cases ran one process each, through `AuditA/scripts/traps.sh`. That is the verifier's `traps.sh`, with its
    outputs moved to `AuditA/`.
  - **Outputs.** Every one of the 39 output files written by the auditor's runs equals the verifier's counterpart byte for
    byte. The one exception, `wp501ef-frame-range.txt`, differs only in its timings. All 38 trap cases give the
    verifier's status, crash flag and last probe line (`AuditA/out/traps/summary.tsv`).
- **References of the auditor's own.**
  - `AuditA/python/kaiser_true.py`: the Kaiser window evaluated without overflow (`runs/python-kaiser-true.txt`).
  - `AuditA/python/jumps_emulation.py`: the window analysis's jump search, in two forms
    (`runs/python-jumps-emulation.txt`). One uses the package's stencil, which drops a candidate when a larger change lies
    within 2·order + 3 steps. The other uses neighbouring points only.
  - The verifier's `python/track_times.py`, which computes the true times exactly, run on the identical output
    (`runs/python-track-times.txt`).
- **Change requests.** Each finding was searched against `Docs/Process/changes/`. The ones that bear on them are CR-012,
  CR-015, CR-019, CR-039 and CR-040, all of them Proposed. Every cited line of code was read.
- **Severity.** Graded by §11.6, with the gradings of wave 4:
  - A-59: a trap through public API is blocking.
  - B-31: a value beyond the type returned as ±∞ is blocking.
  - B-34 and A-8: refusing a valid value is blocking.
  - audit-m4ar-A, "A-NB10, 11, 12 and 21": a typed error with a false reason, or a finite value, for invalid input is
    non-blocking.
  - B-15 of wave 2: an unannotated leaf loop is blocking under RT-7.

## 2. The blocking findings (Duty 1)

"Repro." says whether the auditor ran the reproduction and saw what the finding states. Figures are from the auditor's
runs. "No CR" means that no change request under `Docs/Process/changes/` describes the deviation.

| Finding | Package | Verdict | Severity | Repro. | Evidence |
|---|---|---|---|---|---|
| A-71 | 501a, 501b, 501c | confirmed | blocking | yes | Trap cases `window-hann-samples-max`, `-hann-doubles-max`, `-hann-symmetric-half-max`, `-kaiser-samples-max` and `-custom-samples-max` each exit 65 with a crash, and the probe file still reads "started". The controls at count 1 return one value or a typed refusal. Cause: `Window.swift:251–253` (`kept`, then `[Value](repeating: 0, count: count)`). §9.3; no CR; graded as A-59. One detail is wrong but does not matter: the Kaiser case uses β 8, not the 8.6 the finding names |
| A-72 | 501b | confirmed | blocking | yes | Refused: `kaiser(beta: 714).samples(count: 64)` ("sample 32 … is nan in double precision"), and 720, 800, 1 000, 1e150, 1e300 alike; 713 is finite. At count 65, β 714 is refused as "zero everywhere", also false: the true peak is 0.919 (`kaiser_true.py`). The true window is finite and non-zero for β 713 … 1 000 at counts 64 and 65, and at count 64 for 1e150 and 1e300 (1 at the centre). Only at count 65 and β ≥ 1e150 does it underflow to 0 in double precision; there a "zero everywhere" refusal would be true, and "nan" is still false. Cause: `besselI0` (`:300–311`) is +∞ from x = 714, and the ratio at `:278–284` is ∞/∞. The documentation (`:105–106`) bounds β only from below. A valid value is refused (B-34/A-8); no CR |
| A-73 | 501e | confirmed | blocking | yes | At 32 768, a staircase whose steps are 30 samples apart gets smoothness 1 and no jump. At 60 apart, 1 jump of 4 is reported. A step of 0.25 followed 30–60 samples later by one of 0.5: the interior step is not reported. A jump at 32 764.7 or 32 760.5 of 32 768, 8 190.5 of 8 192, or 65 530.3 of 65 536: "interior jump not reported". The verifier's recheck of A-3 fails at 32 768/0.9999. The auditor's emulation matches the package with its stencil (`WindowAnalysis.swift:472–476`). With neighbouring points only, the reading CR-039 item 1 proposes, it finds all four staircase steps. Near an edge part of the loss is WIN-6's grid step, but CR-039 item 1 and `window-smoothness.md` claim "within one sample at every frame length". Hazard 5 of the note covers jumps that merge, not jumps that vanish. The row's acceptance fails |
| A-90 | 501f | confirmed | blocking | yes | Rectangular, Hann and Hamming `.analysis(frame: 1_048_577, hop: 262_144)` are refused with "Invalid parameter length: … at most 16 777 216 points (2²⁴), not 20971520". At frame 4 194 304 the message ends "not 67108864", and 2²⁰ is answered. The guard (`:213–214`) and its message admit 1 … 2²² samples, but `nextFastLength(16·count)` passes `DoubleDFT`'s 2²⁴. Documented-valid frames are refused under a parameter the caller did not give (B-34); no CR |
| A-91 | 501g | confirmed | blocking | yes | `STFT(frame: 1_572_864 / 2_097_152 / 8_388_608, hop: frame/4, window: .hann.logged()); InverseSTFT()` attaches, runs, and logs 0 reports; at 1 048 576 it logs 1. `WindowDiagnostics.swift:19–21`: `try?` drops the analysis's error. The row's acceptance ("logged once per attachment when asked") fails. CR-039 item 6 does not describe a silent omission |
| A-74 | 502 | confirmed | blocking | yes | The plan is first not finite forward at 2^72.04 for N 1 024 (largest true bin 2.14e23), 2^73.80 for 64 and 2^73.62 for 384. The inverse is first not finite at 2^70 for N 1 024. `TransformPlans.swift:52–79` runs `vDSP_DFT_Execute` unscaled, and the plan's documentation states no range. CR-040's evidence table records this onset only to justify scaling in the steps. Its item 1 proposes finite results for "a function, a step or a kernel of the analysis target", and it names as uncovered only M2's time-domain kernels; WP-502 is not among its packages. NUM-1, wave 4 kind 1 |
| A-92 | 503 | confirmed | blocking | code | `Framer.swift:117–121` is a pure-Swift per-sample loop on the analysis thread. It has no `@_noAllocation @_noLocks` and is not in `Scripts/ci/perf-annotated.txt`. RT-7 layer 2; same kind and grade as B-15 (wave 2). Layer 3 passes today |
| A-61 | 505 | confirmed | blocking | yes | With w = peak · Hann on both sides, 512/128 (constant overlap-add): 1e18 is unchanged (2.4e-7). At 1.7e19, 7 051 exact zeros and a difference of 0.4999. From 1e20 to 1e37, all 7 168 compared samples are zero. The analysis alone is right (within 2.2e-6). Cause: `OverlapAdder.swift:69–73`, `:91` (WP-118). The row's acceptance, SNR ≥ 100 dB, fails. Recorded under WP-505 with the earlier id, as the brief asks |
| B-39 | 505 | confirmed | blocking | yes | w = 1e38 · Hann: 7 168 of 7 168 compared samples are not finite. NUM-1 (wave 4's open WP-118 finding, through InverseSTFT) |
| B-40 | 505 | confirmed | blocking | yes | w from 1.7e19 to 1e37 · Hann: 7 051 to 7 168 exact zeros where the peak-1 output is not. A wrong result |
| A-93 | 505 | confirmed | blocking | code | `OverlapAdder.swift:88–93` is a pure-Swift per-sample loop that `InverseSTFTNode` runs on the analysis thread. It is neither annotated nor listed. RT-7 layer 2; the record of fix cycle 1 leaves it open. The fix belongs to WP-118's file. Layer 3 passes today |
| A-75 | 506 | confirmed | blocking | yes | `level-window-e150`, `-e300`, `-gfm`, `level-hop-e150`, `-e300`, `-gfm` and `level-samplerate-huge` exit 65, "started". The controls return 33 values (window and hop) and 0 values (rate 1e9). `Level.swift:67` converts to `Int` before the guard at `:68`. §9.3, wave 4 item 3 |
| A-77 | 507 | confirmed | blocking | yes | One bin at 3 000 Hz gives a centroid up to 1.1342744e35 and none (0 Hz, confidence 0) from 1.1342745e35, which is gFM/3 000. At 24 kHz the centroid is lost from 1.4178432e34. For a 1 kHz sine it is lost from amplitude 9.30e14 via `Power` and from 3.15e32 via `Magnitude`. Cause: the single-precision dot product at `SpectralCentroidNode.swift:35`, `:42–46`. The true centroid lies between the first and the last bin. Wave 4 kind 1 |
| A-78 | 507 | confirmed | blocking | yes | `floor: 1` with weights summing to 1 gives 0 Hz, confidence 0, and `floor: 0.5` with a sum of 0.5 does the same; a sum of 1 + ulp gives 3 000 Hz. The guard is `total > floor` (`:38`). §6.5 says "below a floor", and the documentation says "less than `floor`". A limit checked at the limit itself: wave 4 item 2, graded blocking there |
| A-79 | 507 | confirmed | blocking | yes | `.hertz(5e-324 ... 1e-300)` on a flat spectrum gives 0 Hz with confidence 1, while `1e-322 ... 1e-300` is refused by name. `.hertz(5e-324 ... 23.4375)` gives 11.71875 Hz where the range holds bin 1 alone (23.4375 Hz). Cause: `SpectralCentroid.swift:69`, where `low / width` rounds up from 0. Wave 4 item 2; a wrong result |
| A-94 | 508 | confirmed | blocking | yes | 20 calls of the grid are not finite. Slaney `hertz(fromMel:)` of 1e150, 1e300 and gFM is +∞, and of −gFM −∞. HTK `hertz(fromMel:)` of the same three is +∞. HTK `mel(fromHertz:)` is −∞ at −700 and NaN at −1 000 … −gFM. The array forms give 4, 3 and 3 of 16. `Frequency.mel` refuses the same values by name. `MelFormula.swift:43`, `:60`, `:66`. B-31 (wave 4, assigned to WP-508); no CR |
| A-80 | 508, 535 | confirmed | blocking | yes | Bank weights are not finite up to a Nyquist frequency of 3.2262958705515413e-38 Hz and finite from 3.226295870551542e-38. Bands under `.none` are +∞ where the true sum passes gFM, both `applied(to:)` and `MelScale`. The Slaney gain is ±∞ for a band of zero width. Cause: `MelFilterBank.swift:122`, `:176`, not saturated. B-31. CR-040 item 1 proposes saturation, but it does not name these packages and the code does not saturate |
| A-81 | 508, 535 | confirmed | blocking | yes | `melbank-nyquist-tiny` (5e-324 Hz), `melbank-bincount-dense` (`denseWeights()` of `Int.max` bins) and `melscale-samplerate-tiny` (1e-323 Hz) exit 65, "started". `melbank-bincount-max` is accepted ("bins 9223372036854775807"). The controls return: 513 bins, 2 097 152 weights, and 150 values at 1e-300 Hz (those values are not finite, which is A-80). §9.3, wave 4 item 3 |
| A-82 | 508 | confirmed | **non-blocking** | yes | 24 calls are refused under the wrong name: "Invalid parameter binCount: a spectrum of 513 bins up to … Hz has no bins to weigh" (`MelFilterBank.swift:98–99`). They are a Nyquist frequency of 0, −0, a negative value, NaN or ±∞, each with 513 bins. Every refused value is invalid, so the refusal is right; only the parameter named, and so the reason, is wrong. The documentation (`:88–90`) does not name the Nyquist frequency. No numbered rule of §4–§10 is broken, and no result is wrong. Wave 4 graded this kind non-blocking (audit-m4ar-A: "typed errors with a false reason … Non-blocking alike, and consistent with A-8, where the refusal itself is wrong"). B-34, which the finding cites, refused a valid value. Backlog |
| A-83 | 509, 510 | confirmed | blocking | yes | `Cepstrum(.real/.complex, floor: f)` of noise is finite up to f = 1e150 and not finite from 1e300 (√gFM = 1.34e154). On silence it is finite at 2e-162 and gives 3 591 of 3 591 values not finite from 1.5e-162 down to 5e-324. Cause: `CepstrumNodes.swift:55` squares the floor. The step accepts these floors. NUM-1 ("every logarithm has a floor"); CR-039 item 2 does not cover it |
| A-84 | 510 | confirmed | blocking | yes | `STFT(1 024, 256); Cepstrum(.complex); InverseCepstrum()`. At noise × 1e38 the STFT has 0 of 29 754 not finite and the inverse 9 131, and `InverseSTFT` after it 7 168 of 8 192. At × 3e38: 14 941 and 7 422. At × gFM: 13 769 and 6 912. At × 1e37: 0. `CepstrumNodes.swift:182–183` narrows to single precision without saturating, and the spectrum it undoes is finite. Wave 4 kind 1 |
| A-85 | 511 | confirmed | blocking | yes | `pitch-lower-e-14`, `-e-150`, `-e-300`, `-leastnormal` and `-tiny` exit 65, "started". The control (80 Hz) is refused by name. `Cepstrum.swift:327`, `:329`. §9.3, wave 4 item 3 |
| A-86 | 511 | confirmed | blocking | yes | `Lifter(.sinusoidal(22))` of quefrencies at ±3.4028235e38 gives 7 448 of 8 192 values ±∞. At ±1e37 every value is finite (up to 1.2e38), and `.lowTime` is finite. `CepstrumNodes.swift:220` multiplies without saturating. The frames come from a stage written outside the package with the public `AnalysisStep`, `AnalysisNode` and `emit`. B-31. CR-040 item 1 does not name WP-511 |
| A-87 | 512 | confirmed | blocking | yes | Three parts, each reproduced. (a) vDSP path, 64 bands, sin(1.7n + 0.3) × 1.78e22: NaN at coefficients 4, 12, …, 60, true largest 8.5e22; `vDSP_DCT_Execute` alone gives the same NaN; 1e20 gives 0 of 64. A seeded uniform frame fails from 7.55e21, and 32, 128 and 256 bands from 5.6e21 to 3.2e22. (b) 64 bands, constant 1e37: c₀ is not finite where it is 8e37. Across counts the vDSP path is not finite from 4.47e35 (true largest 0.019 of gFM) to 5.84e37 (0.258 of gFM). (c) Basis path at ±gFM: 32 of 208 (26 bands) and 32 of 320 (40 bands) coefficients are not finite although their true values lie within Float. The inverse after any of these is not finite in every value. Locations: `CepstralCoefficientNodes.swift:44–47`, `:80`; `CepstralCoefficients.swift:58`. Wrong results far inside the range. CR-039 item 3 covers the choice of DCT, not its range |
| A-88 | 528 | confirmed | blocking | yes | `MedianNetwork(count: 7).median(of:)` with 0, 6 or 8 values returns NaN (`wp528-median.txt` lines 36–38). Cause: `MedianNetwork.swift:98–99`. The documentation (`:95–97`) states the count, not the result. NUM-1 ("No NaN") on product API, public by CR-015 item 11. A-NB5 (wave 2, non-blocking) was the test oracle `MedianOracle`, the only thing CR-040 item 6 exempts. A throwing remedy needs a change request (wave 4 item 5). None is filed under `changes/`; the verifier's proposal is in `WP-528-A.md` |
| A-52 | 534 | confirmed | blocking | yes | `Power(); Decibels(reference: r); InverseDecibels(.power, reference: r)`. At r = 1e-30, all 4 104 values are +∞ from bins 1e5(1 + i) (a power of 2e10). At r = 1e-37 the same holds from a power of 200, and at r = 1e-10 from 2e30. On the magnitude path at 1e-30, from 1.41e9. Each reference below 1 gives 20 520 to 155 952 such values, and r ≥ 1 gives none. `Amplification.swift:209–222` forms 10^(dB/d) with `vvexpf` before the product with the reference. Wave 4 kind 1; no CR |
| A-95 | 534 | confirmed | blocking | yes | Bins of 2e19(1 + i) and above saturate at gFM in `Power`, and `Decibels` gives 385.31842041015625 dB. `InverseDecibels(.power)` then returns +∞ for 4 104 of 4 104 values, and magnitudes of ±gFM do the same. A sine through `STFT(1 024, 512); Power; Decibels; InverseDecibels(.power)` gives 30, 60, 105 and 7 660 of 7 695 values not finite at amplitudes 1e17, 1e18, 1e19 and 1e30. One correction to the wording: 385.31842 dB is one ulp above the correctly rounded 10·log₁₀ gFM (385.31839, which stands for 0.999999 gFM). The value the package hands on stands for 1.000006 gFM, so its true inverse lies beyond Float. B-31; CR-040 item 1 does not name WP-534 |
| A-76 | 536 | confirmed | blocking | yes | `waveform-resolution-e150`, `-e300` and `-gfm` exit 65, "started". The control (0.001 s) returns 340 values. `Waveform.swift:54` converts before the guard at `:55`, and the documentation (`:33–34`) promises a refusal. §9.3, wave 4 item 3 |
| A-96 | 538 | confirmed | blocking | yes | `STFT(512, 128)` on noise of peak 1e38: predicted 1.7166e-5, measured 0.7807 (4.97 dB), exactly invertible, no condition failed. At gFM: measured 0.9464 (1.30 dB). `STFT(1 024, 700)`: predicted 1.8453e-4 against 1.1174 and 1.0074. Up to 1e37, and with `.amplitude` at every level, the measured error is at most 7.0e-7. The contract is broken: `InversionReport.swift:162–167` promises an upper bound, and +∞ where no bound speaks. The STFT's conditions ignore the signal (`StageInversions.swift:22–49`), and the value conditions read only the two ends (`:353–381`). CR-040 items 8–9 propose the same contract, so they do not describe this. A wrong result. The row's check "on the fixtures" passes: `thePredictedBoundOfAnSTFTIsAtOrAboveTheMeasuredErrorOnTheFixtures`, 7 cases, in the auditor's run |
| A-89 | 540 | confirmed | blocking | yes | `ScalarTrack(1 000 frames, rate: 1e-306, start: -1e308)`: frames 180–279 are +∞ where the true times are finite (frame 180: 8.0e307). With 3 frames at 1e-308 from −1.7e308, frame 2 is +∞ (true time 3.0e307). From start 0, the counts of +∞ times are 820, 982, 996 and 999 of 1 000 at rates 1e-306, 1e-307, the least normal and 5e-324. The script holds `times = [-1.6999999999999999e+308 -6.9999999999999993e+307 Inf]`. `track_times.py` (exact fractions) on the auditor's identical output: 101 frames not finite with finite true times (1 + 100), and every finite time within 0.487 ulp of the larger of `start` and k / rate. `FrameExports.swift:140`. Wave 4 kind 1 (part 1), B-31 (part 2); no CR |

## 3. Gaps in the verification (Duty 2)

**What holds:**
- **Reports.** All 25 reports exist, each with the header, its acceptance checks (how and with what result), its lens
  block, its findings and its re-verification.
- **Cited evidence.** All 103 paths the reports cite under `VerifierA/` exist. Two of them are patterns,
  `out/follow/wp501e-*.txt` and `runs/python-*.txt`, and both match files.
- **Batch runs.** `debug-1`, `debug-2` and `release-1` each show 259 tests in 20 suites and 45 in 5 suites passed, and
  `gates.out` passes.
- **Trap summary.** It holds 300 lines for 299 cases, of which 25 stop the process. The 23 behind A-71, A-75, A-76, A-81
  and A-85 were reproduced.
- **Lens N on `ALG` rows** (501d, 501e, 501f, 502, 507, 508, 509, 510, 528, 535): each records the currency check and a
  mutation that makes the named stress test fail.
- **Lens R** (WP-503): the allocation audit with a mutation, layers 1–4 of RT-7, and a benchmark.
- **Lens A** (501c, 501g, 537, 540): the digests, VIS-2 by a strict script, wave-4 items 4 and 5, and stages written
  outside the package (501c, 537). 501g and 540 state why none was written.
- **No signature change.** The API digests show no change across fix cycle 1 of M5a (fix-m4b → fix-m5a), and no `Window`
  line changed from metal-offline to fix-m5c.
- **The brief's three carried items.** The mel lines (A-94) and the header's round trip below 1 mHz (WP-508) were done.
  So was OverlapAdder under WP-505 (A-61, B-39, B-40, A-93).

**The gaps:**

1. **STG-1, for the step packages WP-504, 505, 506, 507, 509, 510, 511, 512, 534, 535 and 536.** STG-1 (spec line 1836;
   "the rows do not repeat this") and the brief ("check it for each step") ask for six deliverables per step:
   - the fluent modifier;
   - the trailing `isActive:`;
   - for a context-dependent step, its family with one must-compile and one must-not-compile fixture per order rule that
     names it;
   - the regenerated order matrix;
   - latency and settling time;
   - the allocation audit.

   The eleven reports show only the allocation audit, and WP-534 its O-3/O-4 fixtures. The order matrix and the compile
   fixtures passed as gates in `gates.out`, but no report ties them to its step. Nothing shows the modifier, `isActive:`,
   or latency and settling time for any step.
2. **WP-511: the confidence clause's own check stops short of the quantity.** The verifier's search
   (`VerifierA/out/pitch_search.txt`) records each fixture's range of frame confidences, not its mean. On the sparsest
   fixtures (8 partials, 82.4 to 98 Hz) the lowest frame, 0.7363, lies below the highest noise mean, 0.7405. The report
   says "I did not compute those fixtures' means", so the pass of "mean confidence higher on the harmonic fixture than on
   white noise" rests on the package's single fixture (196 Hz, 24 partials). WP-511's verdict is blocking on other
   findings.
3. **WP-538: lens N's edge cases "empty" and "length 1" are not probed.** The report says "Empty and a signal shorter
   than a frame: not probed", with no argument for leaving them out (contrast WP-509 and WP-535, which argue it). It is
   disclosed, not silent.

## 4. Spot checks

There were three pass verdicts, and all three were spot-checked: WP-501d (N), WP-504 (N) and WP-537 (A).

**The run.** The auditor ran their acceptance checks on the build with:
- `WindowAnalysisTests`, `STFTTests` and `InversionTests`;
- `StabilityTests/theGainsOfEveryStressWindowAreNumbersOrNothing()`;
- the probes `dumpWindowAnalysis`, `dumpSTFT` and `dumpInversionReports`.

The result: `✔ Test run with 72 tests in 5 suites passed after 48.315 seconds` (`AuditA/runs/spot-1.out`, `-1.log`). The
three dumps equal the verifier's byte for byte, so the auditor then ran the verifier's checks on them
(`AuditA/runs/python-spot.txt`). `Scripts/golden.sh --check` gave "207 files of 29 generators match the manifest; 11
golden MATLAB scripts pass the static check" (`AuditA/runs/golden-check.out`).

| Package | Acceptance of the row | What the auditor ran | Result |
|---|---|---|---|
| WP-501d | Reference values for the stock windows; the right verdict for closures that do not decay, diverge or return NaN far out | All 19 tests of `WindowAnalysisTests`, including `theFiguresOfTheStockWindowsEqualTheReference(name:)` (88 cases) and the tail tests; the stress gains test; `check_window_analysis.py` on the identical dump | **Holds.** All passed. The script found 50 cases and 0 failures: gains and ENBW within 10⁻⁹, spectral figures within the row's 0.1 dB and 0.05 bin |
| WP-504 | Golden; allocation-free | All 18 tests of `STFTTests`, including `theFramesEqualTheGoldenVectors(name:)` (15 cases) and `theNodeRunsWithoutAllocating`; `golden.sh --check`; `check_stft.py` on the identical dump | **Holds.** All passed. Four STFTs gave 26, 32, 1 796 and 9 frames, every frame present, worst 1.6e-7 of the frame maximum, times within 2.78e-17 s |
| WP-537 | A report for an exact pair (`Upsample`, `Subsample` as functions) is exact; it runs on `BackgroundWork` | All 31 tests of `InversionTests`. Among them, `theReportOfAnExactPairIsExact` asserts the exact report of `ofUpsampling` by 3 and the public `Negate`'s requirements running on the background executor (`onBackground.lengths == [1, 1]`). Also `upsampleIsUndoneBySubsample`, `subsamplingByOneLosesNothing` and `aReportCanBeCancelledAndRefusesNonsense`; `check_inversion.py` | **Holds.** All passed. Upsampling by 1, 2, 3 and 7 is exactly invertible, with predicted 0, measured 0 and SNR ∞. Ten STFT pairs give predicted ≥ measured, below full scale; full scale is A-96 |

## 5. Restoration and clean-up

- The four probe copies were removed from `Tests/ZTronDSPAnalysisTests/`. Each was first checked `cmp`-equal to
  `VerifierA/probes/`.
- `diff -rq` of `Tests`, `Sources`, `Scripts`, `Docs/Numerics` and `Docs/Process/changes`, and `cmp` of `Package.swift`
  and the specification, against the main tree: identical. The verifier's `VerifierA/out` and `VerifierA/runs` were not
  written.
- The auditor's working files stay in the checkout under `ROOT/AuditA/` (`out/`, `runs/`, `python/`, `scripts/`). They are
  not part of the hand-over copy. Every output there except the auditor's two Python results equals the verifier's file of
  the same name, which the hand-over carries.
- Hand-over copy with the brief's rsync, then the simulator shut down and `ROOT/.build` removed.

## 6. Commands

```
cd /Users/admin/Documents/ZTronDSP-handoff/checkouts/v-m5ar-a/ZTronDSP
cp VerifierA/probes/*.swift Tests/ZTronDSPAnalysisTests/
TMPDIR="$PWD/.build/tmp" ZTD_DEVICE=ztdsp-27-vm5ara Scripts/xc.sh build                       # AuditA/runs/build-probes-1.out
AuditA/scripts/batch-repro.sh                                                                  # edges, follow-1, follow-2 (TEST_RUNNER_VA_OUT=AuditA/out)
AuditA/scripts/traps.sh <the 38 cases of A-71, A-75, A-76, A-81, A-85 and their controls>      # AuditA/out/traps/summary.tsv
(cd VerifierA/python && python3 -B track_times.py)                                             # AuditA/runs/python-track-times.txt
(cd AuditA/python && python3 -B kaiser_true.py && python3 -B jumps_emulation.py)
PYTHONDONTWRITEBYTECODE=1 Scripts/golden.sh --check
TMPDIR="$PWD/.build/tmp" TEST_RUNNER_VA_OUT="$PWD/AuditA/out" ZTD_DEVICE=ztdsp-27-vm5ara Scripts/xc.sh test-only \
  ZTronDSPAnalysisTests/WindowAnalysisTests ZTronDSPAnalysisTests/STFTTests ZTronDSPAnalysisTests/InversionTests \
  "ZTronDSPAnalysisTests/StabilityTests/theGainsOfEveryStressWindowAreNumbersOrNothing()" \
  "ZTronDSPAnalysisTests/VerifierAProbes/dumpWindowAnalysis()" "ZTronDSPAnalysisTests/VerifierAProbes/dumpSTFT()" \
  "ZTronDSPAnalysisTests/VerifierAProbes/dumpInversionReports()"                               # AuditA/runs/spot-1.*
(cd VerifierA/python && python3 -B check_window_analysis.py; python3 -B check_stft.py; python3 -B check_inversion.py)
rm Tests/ZTronDSPAnalysisTests/VerifierA*.swift
```
