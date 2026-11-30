# Fix cycle 1 of M5b (WP-513 … 516, 525 … 527, 529 … 532, 539, 541, 612) — report

Two implementers carried out the brief `fix-cycle-1-m5b.md` (the fix design of 2026-11-30): the first on 2026-11-30
from 06:21 to 12:56, when it was stopped from outside because the run was aborted, and the second from 13:02. Both
worked in the main tree, on branch `handover-chain`, from HEAD 70e1fb6 ("Checkpoint: fix-m5a — check passed (round 0)").

- **The first implementer**, in its time:
  - made D0's measurements;
  - wrote D1 … D13 and the documents of D14.1 … D14.3, and saw each fix fail without it;
  - had begun the final job (`d14-tests.sh`).
- **The second implementer** (this report's author):
  - confirmed the state it inherited;
  - checked D1 … D13 against the brief's "Coverage", row by row, and made two small edits (part 1);
  - ran every seen-failing mutation and every trap again itself (except the 2⁴⁰ allocation of A-24's trap);
  - ran D14.4's probes, the benchmarks, the final job from its beginning, every gate of D14.4 and the clean-up.

What this report says passes or fails, the second implementer saw in its own runs today. Where a figure is the first
implementer's alone (D0, and the runs between the decisions), the report says so. Both records are in
`ZTronDSP-handoff/agent-states/fix-m5b-notes.md` (the second from its heading "Second implementer, 2026-11-30 13:02"), and
the logs are in `.build/logs/fix-m5b/` (the first implementer's mutation logs were copied to `first-implementer/`). Nothing
is committed.

## 1. Files

`git status --short` shows 90 entries: 85 modified and 5 untracked (marked "new"), this report included. Line ranges are
those of the file as it is now.

**Changed by the second implementer** (both before any of its jobs ran):

- `Sources/ZTronDSPAnalysis/Inversion/RateInversions.swift`, `Subsample.inversionRoundTrip`. D9's rewrite had the offset
  of the phase as `((phase % factor) + factor) % factor`. It is now D2.4 step 2's form, as `subsampled` writes it:
  `let remainder = phase % factor; let offset = remainder < 0 ? remainder + factor : remainder`. The values are the
  same; the factor is bounded to 1 … 4 096 there, so the old form could not trap either. It is the shape A-27 named.
- `Sources/ZTronDSPAnalysis/Steps/Autocorrelation.swift`: the documentation of `lower` reflowed. Two lines were over long
  (one of 132 bytes); the words are unchanged.

**Analysis** (`Sources/ZTronDSPAnalysis/`):

- `Correlation/Convolution.swift`: D2.3, D3, D4, BL-7.
- `Correlation/Correlation.swift`: D2.3, D3, D4, D6.
- `Inversion/DecimateInversion.swift`: D2.4, D9.
- `Inversion/InversionReport.swift`: D3, D9.
- `Inversion/RateInversions.swift`: D2.4, D3, D9, D11.
- `Inversion/StageInversions.swift`: D1, D2.5, D9.
- `Nodes/AutocorrelationNode.swift`, `Nodes/InverseSTFTNode.swift`, `Nodes/STFTNode.swift`,
  `Nodes/SpectralValueNode.swift`, `Nodes/WienerKhinchin.swift`: D6.
- `Nodes/FloatRange.swift` (new): `FiniteValues` (D3) and `FloatScaling` (D4, D6).
- `Nodes/HarmonicPercussiveNode.swift`: D6, D7.
- `Nodes/OnsetStrengthNode.swift`: D6.
- `Nodes/TempogramNodes.swift`: D1, D6, BL-12.
- `Recipes/HPSS.swift`: D12 (documentation).
- `Separation/MaskStrategy.swift`: D1, D7, D8.
- `Separation/MedianStrategy.swift`: D3, D11.
- `Separation/OfflineSeparation.swift`: D1, D3.
- `Steps/Autocorrelation.swift`: D1, D2.3, D12.
- `Steps/HarmonicPercussive.swift`: D1, D7, D12.
- `Steps/InverseSTFT.swift`: D6 (documentation).
- `Steps/OnsetStrength.swift`: D1, D12.
- `Steps/SpectralCentroid.swift`, `Steps/SpectralValues.swift`: D1.
- `Steps/Tempogram.swift`: D6, D12 (documentation).
- `Transform/FFTBackend.swift`: D2.3.
- `ZTronDSPAnalysis.docc/ZTronDSPAnalysis.md`: D7 (`MaskFunction`).

**Other targets:**

- `Sources/ZTronDSPCore/Toolkit/StageValidation.swift` (D1, D2.3): lines 14–16, 70–71, 74–76 and 116–145.
- `Sources/ZTronDSPCore/Toolkit/Padding.swift` (D2.3, D11): lines 20–24.
- `Sources/ZTronDSPCore/Toolkit/OverlapAdder.swift` (D6): lines 15–18, 32–34, 56–72, 91 and 112–113.
- `Sources/ZTronDSPDesign/Stages/Convolve.swift` (D2.1, D4 documentation, D12): lines 20–25, 52–54, 119–124, 132–135 and
  139–144.
- `Sources/ZTronDSPMetal/Compute/MetalMedianFilter.swift` (D3): lines 55–56, 63–66 and 70–74.
- `Sources/ZTronDSPTesting/MedianOracle.swift` (D2.2): lines 1–2, 27–29, 32–35, 39–40, 42, 53–54, 57–58, 60, 88–90 and
  92.
- `Sources/CZTronDSP/ztd_partitioned.c` (D5), +256 −37 lines:
  - the header comment (lines 1–3 and 35–77);
  - the scaling helpers (103–171);
  - `ztd_partitioned_transform`, `_convolve` and `_process` (172–359);
  - `_reset` and `_destroy`;
  - `ztd_partitioned_reported` (418–422);
  - `ztd_partitioned_create`, where the taps are entered times 2⁻ᵗ (484–485);
  - the spectrum accessor (514–525).

  D12 only mutated its existing line 501 (`.settling_frames = count - 1`).

**Tests:**

- `Tests/ZTronDSPAnalysisTests/`:
  - changed: `AutocorrelationStepTests.swift`, `ConvolutionTests.swift`, `ConvolveStageTests.swift`,
    `CorrelationTests.swift`, `DecimateInversionTests.swift`, `FullAnalysisAuditTests.swift`, `HPSSTests.swift`,
    `HarmonicPercussiveTests.swift`, `InverseSTFTTests.swift`, `InversionTests.swift`, `OfflineSeparationTests.swift`,
    `OnsetStrengthTests.swift`, `RhythmSeparationStabilityTests.swift`, `STFTTests.swift`, `SeparationMaskTests.swift`,
    `SpectralCentroidTests.swift`, `Support.swift`, `TempogramTests.swift`, `TransformTests.swift` and
    `ValueStepTests.swift`;
  - new: `FullAnalysisRetirementTests.swift` and `RhythmSeparationBenchmarkTests.swift`.
- `Tests/CZTronDSPTests/PartitionedKernelTests.swift` (D5): lines 126–147, 265–372, 376–380, 385–388 and 392–393.
- `Tests/ZTronDSPCoreTests/ToolkitTests.swift` (D1, D2.3): lines 831–931.
- `Tests/ZTronDSPCoreTests/StatefulToolkitTests.swift` (D6): lines 219–265.
- `Tests/ZTronDSPMetalTests/MetalMedianFilterTests.swift` (D3): lines 195–212.
- `Tests/ZTronDSPTestingTests/MedianOracleTests.swift` (D2.2): line 48 (`median([]).isNaN` became `median([]) == 0`) and
  lines 89–133.
- `Tests/CompileFixtures/valid/OrderRulesOfConvolutionRhythmAndSeparation.swift` (D7): lines 172–176. `EqualShares` now
  makes an `EqualShareFunction`.

**Probes, added and deleted** (none is in the tree now):

- `Tests/ZTronDSPAnalysisTests/TransformOnsetProbe.swift`: D0.6. The first implementer deleted it at 09:53, after D6.
- `Tests/CZTronDSPTests/PartitionedHashProbe.swift` and `Tests/ZTronDSPAnalysisTests/OrdinaryPathHashProbe.swift`: D0.7.
  The first implementer deleted them at 11:13. The second implementer put them back from the scratchpad for D14.4's last
  run (13:26:57–13:29:07) and deleted them again.

**External package, scripts and documents:**

- `ExternalParity/Tests/ExtensionGuideTests/DesignExampleTests.swift`:
  - line 197 is now `try #require(report.conditions.count == 3) // its own, then the two of every round trip (INV-5)`
    (was `== 1`);
  - line 210 is now `#expect(bare.conditions == [condition] && …)` (was `bare.conditions == report.conditions`).
  - Part 4 gives the reason.
- `Docs/ExtensionGuide.md`: regenerated by `Scripts/lib/extension_guide.py`. It changes line 946 (D7's row) and line 1166
  (the snippet's line 197).
- `Docs/ExtensionGuide.template.md`: line 309 (D7's row, §7).
- `Scripts/tests/test-check-perf-annotations.sh`: line 41, "25 functions annotated as listed" became "27 …". This is the
  one-line adaptation the list's two new lines make necessary (part 4).
- `Scripts/ci/perf-annotated.txt`: lines 25–26, `OnsetStrengthNode.swift | meanOfRises` (D6) and
  `MaskStrategy.swift | hardShares` (D7).
- `Scripts/ci/benchmark-filters.txt`: line 18, `ZTronDSPAnalysisTests/RhythmSeparationBenchmarkTests` (BL-5).
- `Docs/API/ZTronDSPCore.txt`, `Docs/API/ZTronDSPAnalysis.txt` and `Docs/API/spec-map.tsv`: by `api-digest.sh --update`
  and spec-map's seven lines (part 3).
- `Docs/Numerics/`, the fourteen stability notes of D14.2: `one-shot-convolution.md`, `autocorrelation.md`,
  `partitioned-processing.md`, `partitioned-structure.md`, `real-fft.md`, `onset-strength.md`, `tempogram.md`,
  `median-lanes.md`, `median-metal.md`, `separation-masks.md`, `harmonic-percussive.md`, `decimator.md`,
  `interpolator.md` and `inversion-analysis.md`.
- `Docs/Numerics/register-audit-2026-11.md` (D14.3):
  - rows 1, 8, 9, 10, 11, 14, 15, 16 and 22, the "Open" cells;
  - nine "Open." paragraphs.
- `Docs/Process/changes/CR-040.md` (new) and `Docs/Process/changes/CR-023.md` (four notes, under items 10, 11, 12 and
  16).
- `Docs/Process/reports/fix-cycle-1-WP-513-612.md` (new): this report.

**Other packages' files** ("For the owner" 11; the ledger is the integrator's):

- WP-502: `FFTBackend.swift`.
- WP-504, 505, 534: `STFTNode.swift`, `InverseSTFTNode.swift`, `SpectralValueNode.swift`.
- WP-507, 534: `SpectralCentroid.swift`, `SpectralValues.swift`.
- WP-537, 538: `InversionReport.swift`.
- WP-116: `Padding.swift`.
- WP-118: `OverlapAdder.swift`.
- WP-214, 215: `ztd_partitioned.c`.
- WP-342: `StageValidation.swift`.
- WP-610: `MetalMedianFilter.swift`.

The items of other packages settled here are:

- A-NB12, the function form of WP-537 (D2.4, D9.1);
- A-NB19 (WP-504/534, D6);
- A-NB20 (WP-502, D2.3);
- A-NB21 (WP-534/537, D1);
- A-NB22 (WP-342, D2.3).

## 2. Per item, in the order of the decisions

**How to read this part:**

- "Probe" names the verifier's test the regression test was written from: Verifier A's are `VA…/e…`, `t…` and `r…`;
  Verifier B's are `t5…` and `vb…`.
- "Seen failing" is the second implementer's run of each mutation spec, `.build/logs/fix-m5b/specs*/`, applied with
  `mutate.py` and restored byte for byte. The runs were 13:11:47–13:26:54, logged in `s2m-mutations.txt`,
  `s2t-mutations.txt` and `seen-*.log`, plus `d14m-mutations.txt` for D8's audit. The counts are the issues the run
  recorded.
- The table after D13 gives every id.

### D1 — A `Double` parameter is refused where single precision cannot hold it

**Findings:** A-10 (the floor), A-18 (the power), A-20, A-32, A-35, B-20, B-28 and A-NB21; CR-040 item 2.

**What the code does now.** `StageValidation` has two new functions. `singlePrecision(_:named:in:)` is the lowering
form; `singlePrecision(_:named:)` is the form for a check outside a lowering. Each returns the `Float` of a finite
`Double` whose magnitude is 0, or lies between `Float.leastNormalMagnitude` and `Float.greatestFiniteMagnitude`. Every
other value is refused with `invalidParameter`, naming the parameter, before anything is made. Every site that
narrowed a `Double` parameter now goes through it:

- `OnsetStrength.lower` (floor);
- `HarmonicPercussive.check` (margins and floor). It returns them as `Float`s, through a private `checkedMargin`; `lower`'s
  key and `OfflineSeparation.init` take that tuple;
- `SoftMask.validate` (power);
- `Autocorrelation.lower` (floor);
- `AutocorrelationTempogramTransform.init` (floor). It is assigned right after its guard, before any buffer is made;
- `SpectralCentroid.lower` (floor);
- `Decibels.checked(reference:floor:isPower:)`, used by `Decibels.lower` and first by `DecibelsInversion`'s conditions;
- `InverseDecibels.lower` (reference).

Each parameter's documentation says "representable in single precision".

**Cause.** `Float(x)` gives ±∞ above the range and a subnormal or 0 below it, and the stage then computed with that. A
margin of 3.5·10³⁸ became +∞, a power of 5·10⁻³²⁴ became 0, and a decibel floor of 10³⁹ became +∞.

**Tests and probes:**

- `StageValidationRangeTests.aDoubleIsUsedInSinglePrecisionOnlyWhereItFits(value:accepted:)` (18 cases).
- `OnsetStrengthTests.aFloorBeyondSinglePrecisionIsRefusedAndOneInsideItWorks()`, for A-10 (`t15OnsetStrengthExtremes`,
  `e06OnsetStrength`).
- `SeparationMaskTests.aPowerBeyondSinglePrecisionIsRefused()`, for A-18 (`e09Masks`).
- `HarmonicPercussiveTests.marginsAndFloorsBeyondSinglePrecisionAreRefused(alignment:)`:
  - A-20: `e10SeparationParameters`, `e18HPSSMarginsAtExactZeros`;
  - B-20: `vb531aLiveMarginAboveTheFloatRange`, `vb531aLiveFloorBelowTheFloatRange`.
- `OfflineSeparationTests.offlineMarginsAndFloorsBeyondSinglePrecisionAreRefused()`:
  - A-32: `e10SeparationParameters`;
  - B-28: `vb612TrapHarmonicMargin`, `vb612TrapFloor`.
- `ValueStepTests.decibelParametersBeyondSinglePrecisionAreRefused()` and
  `InversionTests.aDecibelReportIsRefusedWhereTheStageIs()`, for A-35 and A-NB21
  (`e19DecibelsReportParametersAndANonFiniteValue`).
- `AutocorrelationStepTests`, `TempogramTests` and `SpectralCentroidTests`: each has `aFloorBeyondSinglePrecisionIsRefused()`.

**Seen failing:**

| Spec | Mutation | Issues | What it printed |
|---|---|---|---|
| d1-stagevalidation | the check without its two `if`s | 18 | "-1.7976931348623157e+308 is refused in a lowering with invalidParameter, not nothing" |
| d1-sites | the six sites back to `Float(x)` | 3, 5, 2, 4, 2, 1 | one count per test: onset, mask, autocorrelation, tempogram, centroid, decibels |
| d1-hp-check | the shared check back to `Float(x)` | 20 + 14 | step and offline |
| d1-decibels-checked | | 9 | |
| d1-decibels-report | | 2 | |

The brief says the offline test "fails without the tuple's use in `OfflineSeparation.init`". It cannot: for every value
the check accepts, the tuple equals `Float(x)`. What fails it is the narrowing in the shared check the tuple comes from
(d1-hp-check).

### D2 — No public call traps

**D2.1 (A-7).**

- **Now.** `Convolve.fadeFrames(at:)` returns `UInt32?` and is `nil` where the fade's frames exceed `UInt32.max`. Where
  the direct kernel is chosen, `lower` refuses the rate (`sampleRate`) after the partitioned guard. The closure converts
  with `?? UInt32.max`.
- **Cause.** `UInt32(rate · fade)` trapped at 10¹² Hz.
- **File:** `ZTronDSPDesign/Stages/Convolve.swift`.
- **Test:** `ConvolveStageTests.aRateNoKernelCanCountIsRefusedOnEveryPath()`, from `t13ConvolveDirectAtHugeRate`.
- **Seen.**
  - Trap before: d2-trap-convolve, in its own process: "Fatal error: Double value cannot be converted to UInt32 because
    the result would be greater than UInt32.max", then "Crash: xctest".
  - After: the test alone passes ("✔ Test run with 1 test in 1 suite passed", `s2-after-convolve.log`).
  - d2-convolve-check: 1 issue, "300 taps forced to the direct kernel attach at 10¹² Hz".

**D2.2 (A-16, B-13, A-NB5, BL-11).**

- **Now.** `MedianOracle` reflects an index in `UInt` arithmetic, and `filter` and `running` give `[]` for a kernel
  above `MedianNetwork.maximumCount`. `median([])` is 0, and its documentation says so.
- **Cause.**
  - The reflection's `Int` arithmetic overflowed at the ends of `Int`.
  - A kernel of `Int.max` allocated its window.
  - The median of nothing was NaN.
- **File:** `ZTronDSPTesting/MedianOracle.swift`.
- **Tests:**
  - `MedianOracleTests.theReflectionHoldsAtTheEndsOfInt()` and `aKernelTheLanesDoNotTakeGivesNothing()`. They come from
    `t01OracleReflectedCountMax`, `t03OracleFilterKernelMax`, `t05OracleRunningKernelMax`, `t529OracleReflected…` and
    `t529Oracle…LargestKernel`.
  - `theMedianOfNothingIsZero()`.
  - The existing assertion `MedianOracleTests.swift:48` changed from `median([]).isNaN` to `median([]) == 0`. This is
    the new contract; the message names D2.2.
- **Seen.**
  - Trap before: d2-trap-oracle, "Exceeded max restart count of 2. (Underlying Error: Crash: xctest)".
  - After: the tests alone pass.
  - d2-oracle-bound: 2 issues ("filter(…, kernel: 257 …).isEmpty"), then "Crash: xctest" at `Int.max`, the allocation
    the bound prevents.
  - d2-oracle-median: 1 issue.

**D2.3 (A-24, A-NB20, A-NB22, BL-14; CR-040 item 3).**

- **Now.** `DSP.longestTransformLength` is 2²⁴. Every path refuses a longer transform before any buffer:
  - `StageValidation.transformLength`;
  - `TransformLength.admit`;
  - `VDSPFFTBackend.supports(length:)`;
  - `OneShotConvolution.admitTransform(of:longest:)`, where `.fft` is chosen (`strategy`).

  `OneShotCorrelation.transformLags` takes the partitioned correlation past the bound and refuses `.fft` forced.
- **Cause.** A frame of 2⁴⁰ (HPSS) allocated its window before anything checked it.
- **Files:** `Padding.swift`, `StageValidation.swift`, `FFTBackend.swift`, `Convolution.swift`, `Correlation.swift` and
  `Steps/Autocorrelation.swift` (its documentation: `window + maxLag` at most 2²⁴).
- **Tests:**
  - `StageValidationRangeTests.theLongestTransformIsTwoToTheTwentyFour()` (A-NB22, BL-14);
  - `TransformTests.theBackendAndThePlansTakeAtMostTwoToTheTwentyFour()` (A-NB20);
  - `HPSSTests.aFrameLongerThanATransformIsRefusedWhenAttached()`, from A's `t20HPSSExtremes` (A-24);
  - `ConvolutionTests.theFFTMethodRefusesALongerTransformThanItTakes()`;
  - `CorrelationTests.pastTheLongestTransformTheLagsComeFromThePartitionedCorrelation()`.
- **Seen.**
  - A-24's trap before: the first implementer's run only (07:39). The old code allocated the 2⁴⁰ window (xctest RSS
    8.8 GB); it stopped that run after 49 s to protect the machine. It was not repeated.
  - After: the test alone passes (the second implementer's run).
  - d2-stagevalidation-bound: 8 issues ("16777217: … the nearest are 16777216 and 20971520").
  - d2-backend-bound: 3.
  - d2-fft-refusal: 2.
  - d2-third-branch-now (the partitioned branch removed as now written): 2 issues, "64 of 64 elements out of tolerance".

**D2.4 (A-27, B-23, B-24, A-NB12, A-NB13).**

- **Now.** `RateReport.check(factor:sampleRate:)` holds a factor of 1 … 4 096, and a finite positive rate whose Nyquist
  frequency after the change is above 0. It is the first call of both function forms and of the stages' own members.
- `RateReport.stretchedCount(of:by:)` bounds an upsampled signal to 2²⁸ values, before any buffer.
- The phase is reduced by the remainder.
- **Cause.** `2 * factor` and `count * factor` trapped at `Int.max`, and an upsampling report took any rate.
- **Files:** `RateInversions.swift`, `DecimateInversion.swift`.
- **Tests:**
  - `InversionTests.theRateReportsRefuseWhatNoStageTakes(factor:phase:)`, from `t22…`, `t23…`, `t24SubsamplingFactorHuge`,
    `t30StageReportsSampleRates`, `t539SubsamplingFactorLargest`, `t539SubsamplingPhaseWithLargestFactor` and
    `t539UpsamplingFactorLargest`;
  - `theUpsamplingReportChecksItsRate()`, for B-24 (`t539UpsamplingSampleRate`, `t539SubsamplingSampleRate`);
  - `aStretchNoBufferHoldsIsRefused()`.
- **Seen.**
  - Trap before: d2-trap-rates-now, the factor bound back to `factor >= 1`: "Crash: xctest".
  - After: the test alone passes ("with 12 test cases").
  - d2-upsampling-rate-now: 1 issue, "the upsampling report at 5e-324 Hz by 4 is refused …, not made". The report's own
    rate guard still refuses NaN, ±∞, ±0 and negative rates; the case of a Nyquist frequency of 0 is
    `RateReport.check`'s alone.
  - d2-stretch-bound: 1 issue.
- **Deviation.** The brief's "65 536 by 4 096 (2²⁸) is computed" needs 1 GiB, and its Rules forbid a test of more than a
  few hundred megabytes. So:
  - `stretchedCount(65 536, 4 096) == 2²⁸` is checked by arithmetic;
  - 65 537 × 4 096 is refused before any allocation;
  - a report of 16 × 4 096 is computed.

**D2.5 (A-34, A-27's last part).**

- **Now.** `CepstralCoefficients.inversionConditions` and `inversionRoundTrip` begin with
  `_ = try context.probeFrames(after: stageDescriptions)`: a report is refused where the stage is, before any
  arithmetic. `fullRank` is `count == bands`.
- **Cause.** `Double(count - bands)` trapped at `Int.min`.
- **File:** `StageInversions.swift`.
- **Test:** `InversionTests.aCoefficientReportIsRefusedWhereTheStageIs()`, from `e17CepstralCoefficientsData` and
  `t30StageReportsSampleRates`.
- **Seen.**
  - Trap before: d2-trap-coefficients, "Crash: xctest". After: the test alone passes.
  - d2-coefficients-first-line: "Crash: xctest". The streamed issues are lost with the process.
  - d2-coefficients-first-lines-c (both first lines removed, the subtraction made non-trapping): 9 issues, "the report of
    CepstralCoefficients(count: 41), samples true, is refused, not made".
  - d2-coefficients-first-line-b passed. The round trip's own first line refuses: the brief asks both members to begin
    so.

### D3 — A non-finite value from the caller is refused, and the GPU and the CPU refuse the same inputs

**Findings:** B-27, B-29 (BL-6 with it), A-NB1, A-NB4, A-NB9, A-NB14, A-NB15, A-NB18 and BL-10.

**What the code does now.** `FiniteValues.check`, in the new `Nodes/FloatRange.swift`, refuses the first value that is
not finite by its index: "`name[i]` is v, not a finite number". `checkMagnitudes` also refuses a negative magnitude, and
−0 counts as 0. The callers:

- `OneShotConvolution.run` checks x and h after the length guard, before any method.
- `DSP.autocorrelate` checks x.
- `OfflineSeparation.init` checks, in order: `binCount` 1 … 2²⁴ (`binCount`), the frames, `HarmonicPercussive.check`,
  then the magnitudes.
- `MedianOffline.check` is called first by `MedianOffline.filter` and by `MetalMedian.filter`, before `willRun(.metal)`.
  So every side refuses the same inputs with the same parameter and the same reason: a `rowCount` of 1 … 2²⁴, values
  that fill the columns, a kernel the lanes take, and finite values.
- `MetalMedianFilter.filter`'s first guard is `rowCount` 1 … 2²⁴.
- `InvertibleStage.report` checks `samples` after the rate guard.
- Both function forms check `signal` after `RateReport.check`.

**Cause.**

- NaN and ±∞ went into the transforms and the medians. `.partitioned` refused for a wrong cause ("Could not allocate a
  partitioned kernel", A-NB1).
- The GPU gave NaN the masks +∞ gives, and the CPU gave others.
- The two sides bounded the bins differently.

**Files:**

- Analysis: `Convolution.swift`, `Correlation.swift`, `OfflineSeparation.swift`, `MedianStrategy.swift`,
  `InversionReport.swift` and `RateInversions.swift`;
- Metal: `MetalMedianFilter.swift`.

**Tests:**

- `ConvolutionTests.aNonFiniteValueIsRefusedBeforeAnyWork(strategy:)`, for A-NB1 (24 refusals).
- `CorrelationTests.aNonFiniteValueIsRefusedByEveryNormalisation(normalization:)`, for A-NB4 (148 refusals; A-NB4's
  [1, NaN, 1]).
- `OfflineSeparationTests.magnitudesThatAreNotFiniteOrAreNegativeAreRefusedOnEverySide(median:)`, for B-27
  (`vb612NonFiniteData`), A-NB14 (`e12OfflineData`) and BL-10 (−1).
- `theBinsAreBoundedAlikeOnEverySide(median:)`, for B-29 (`vb612LargestBinCount`, `vb612TrapBinCount`,
  `vb612TrapStrategyFilter`).
- `everyOfflineMedianRefusesTheSameInputs(median:)`, for A-NB15 and A-NB18.
- `MetalMedianFilterTests.aColumnLongerThanALaneIsRefused()`.
- `InversionTests.aReportOfValuesThatAreNotFiniteIsRefused()`, for A-NB9.
- One changed line: `OfflineSeparationTests.whatMakesNoSeparationIsRefused`, `"Invalid parameter magnitudes"` became
  `"Invalid parameter binCount"` (D3 step 3.1).

**Seen failing:**

| Spec | Issues |
|---|---|
| d3-run-checks | 97 (convolution) + 404 (correlation) |
| d3-autocorrelate-check | 196 |
| d3-magnitudes-check | 60 |
| d3-bins-check | 24 |
| d3-metal-check | 66 |
| d3-metal-guard | 4 |
| d3-report-checks-now | 16 |

d3-report-checks-now removes the samples check and both function forms' signal checks.

`theBinsAreBoundedAlikeOnEverySide` uses kernels of 1. So the CPU filters made for a spectrogram with no frame hold
2 × 64 MiB, not 31 times that.

### D4 — The one-shot functions work on operands scaled by a power of two

**Findings:** A-1, A-3, A-5, B-2, B-4 and B-6 (in part); CR-040 item 1.

**What the code does now.** `DSP.convolve`, `DSP.correlate` and `DSP.autocorrelate` compute on x·2^−eₓ and h·2^−eₕ, so
that the largest magnitude of each lies in [1, 2) (`FloatScaling.exponent`). They scale back by 2^(eₓ+eₕ), or 2^(2eₓ)
for an autocorrelation. A value beyond the range is ±`Float.greatestFiniteMagnitude` (`narrowed`, the clamp). By
normalisation:

- `.unbiased` divides by its count after the power of two, value by value;
- `.coefficient` takes its denominator from the operands as given;
- an autocorrelation's energy 2^(2eₓ)·r′[0] is held against the floor.

An operand that is 0 everywhere gives +0 zeros, and no transform is made. The partitioned branch of `transformLags`
scales its lags back.

**Cause.** The products and the transforms' sums of full-scale operands left the range: ±∞, then NaN (the transform
fails from 2⁶⁵ on, D0.6). So the methods disagreed: `.fft` gave NaN where `.direct` gave ±∞.

**Files:**

- `Convolution.swift`: `OneShotConvolution.Scaled`, `run`.
- `Correlation.swift`: `scale(_:by:timesPowerOfTwo:)`, `narrowed`, `autocorrelate`, `transformLags`.
- `FloatRange.swift`: `FloatScaling.exponent`.
- `ZTronDSPDesign/Stages/Convolve.swift`: `ConvolutionStrategy`'s documentation.

**Tests and probes:**

- `ConvolutionTests.fullScaleOperandsGiveTheSameFiniteResultByEveryMethod(strategy:)`,
  `aResultBeyondSinglePrecisionIsTheLargestFloat()` and `theResultFollowsAPowerOfTwoOfTheInputExactly(j:)`:
  - A-1: `e01Convolve`, `e14AutomaticAtLargeValues`;
  - B-2: `t513ConvolveLargeKernel`, `t513ConvolveSingleValues`.
- `anOperandThatIsZeroEverywhereGivesZerosAndNoTransform(strategy:)`, added for step 3's "computes nothing".
- `CorrelationTests.fullScaleOperandsGiveFiniteCorrelations(normalization:strategy:)`:
  - A-3: `e02Correlate`;
  - B-4: `t514CorrelateFullRange`.
- `CorrelationTests.fullScaleSignalsGiveFiniteAutocorrelations(normalization:strategy:)`:
  - A-5: `e03Autocorrelate`, `e04AutocorrelationStep`;
  - B-6: `t515AutocorrelateFullRange`.
- `CorrelationTests.theCoefficientIsTheSameForEveryPowerOfTwo(j:)`.

**Seen failing:**

| Spec | Issues | Note |
|---|---|---|
| d4-operand-scaling | 121 | the first implementer's run: 172 |
| d4-clamp | 189 | |
| d4-autocorrelate-scaling | 80 | the first implementer's run: 159 |
| d4-lags-scale-back | 2 | "element 0 is 6719.27 where 419.95 was expected", a factor of 16 = 2⁻⁴ |
| d4-zero-operand | 14 | |

The lower counts are D5's and D6's doing: the partitioned kernel and `WienerKhinchin` now hold part of the range
themselves. Every test still fails.

**Deviation.** `theCoefficientIsTheSameForEveryPowerOfTwo` runs its autocorrelation case at a floor of 0. The signal
x·2⁻⁶⁰ has an energy of about 7.5·10⁻³⁵, below the default floor of 10⁻²⁰, which gives zeros by design. The brief's
property, as written, fails there.

### D5 — The partitioned kernel keeps every transform within the range it computes in

**Findings:** A-8 and B-8; CR-040 item 1.

**What the code does now.** All of this is in `ztd_partitioned.c`; its header, signatures and allow-list are
unchanged.

- **Taps.** The taps are entered times 2⁻ᵗ, where t comes from ‖h‖₁, computed in double.
- **Input windows.** Each window is transformed times 2^−σ: σ is its largest binary exponent less
  `ZTD_PARTITIONED_INPUT` (30), stored per slot.
- **Products.** A product of a slot of another exponent is scaled by 2^d, and skipped below d = −126.
- **The sum.** It is flushed in its own unit (`ztd_flush_scaled`), then scaled back by 2^(σ_ref + t), saturating to
  ±`FLT_MAX` (`ztd_scale_up_saturating`).
- **The head path.** A block shorter than the partition has its own exponent.
- **The accessor.** It reports the spectrum ×2ᵗ in double, clamped.

The constants 30 and `ZTD_PARTITIONED_TAPS` 20 stand, because D0.6 measured q = 65 ≥ 60.

**Cause.** The transforms of full-scale windows and taps left the range of the vDSP transform. 512 taps of gFM/1 024
(B-8) gave NaN; noise × gFM (A-8) gave non-finite values.

**Tests and probes:**

- `PartitionedKernelTests.fullScaleInputIsConvolvedWithoutOverflow(partition:block:)`, for A-8 (`e05ConvolveStage`).
  The rising and falling envelopes are added; the brief's 2²⁰ case is read as 16 taps and 2²¹ samples.
- `fullScaleTapsAreConvolvedWithoutOverflow()` and `ConvolveStageTests.aFullScaleStreamEqualsTheOneShotConvolution(strategy:)`,
  for B-8 (`t516ConvolveLargeKernel`, `t516ConvolveKernelTaps`).
- `aResultBeyondTheRangeIsTheLargestFloat()`.
- `PartitionedStructureTests.theSpectraOfLargeTapsAreReportedAsTheyAre()`.
- `TransformTests.theTransformHoldsInputsOfTwoToTheSixtyAtEveryLength()`, over 63 lengths.
- Changed lines of `PartitionedKernelTests.processingIsAllocationFree()`:
  - rigs "loud" (a 2 001-tap sinc, an arena of 2⁷⁰) and "top" ([gFM]) were added;
  - `call.run(round % 4 == 0 ? 512 : …)` became `let frames: UInt32 = …` and `call.run(frames)`.

**Seen failing:**

| Spec | Issues | Note |
|---|---|---|
| d5-old-code | 12 (stage) + 93 (kernel) | B-8 reproduced: "element 0 is nan where 0.0 was expected" |
| d5-window-scaling | 74 | |
| d5-head-scaling | 6 | `aResultBeyond…`, blocks of 441 only |
| d5-taps-scaling | 12 + 23 | |
| d5-saturation | 16 | |
| d5-accessor | 4 | |
| d5-slot-units | 8 | |
| d5-head-units | 1 | the added falling envelope |
| d5-transform-ceiling | 1 | the property test at 2⁶⁶ fails at 12 lengths: it is not vacuous |
| d5-flush-scaled | passed | not observable at the output, as predicted |

**Deviations:**

- The brief says the test fails "for the blocks of 441, without step 7's head scaling". That holds for
  `aResultBeyond…`, not for `fullScaleInput…`: no case of the brief's takes the head's sums past the range.
- The guards d < −126 and k_h − k < −126 are unreachable for finite input. They are kept, as the brief writes them.
- `ztd_vdsp.h`'s comment on `vDSP_vsmul` names only the gain kernel's audit. The header is not editable.

### D6 — The frame nodes keep a frame above their band inside the range they compute in

**Findings:** A-10 (the rise), A-12, A-14, A-21, A-25, B-6 (the step) and A-NB19; CR-040 item 1.

**What the code does now.** A frame at or below its band runs today's instructions. A frame above its band is computed
as its copy times 2^−e, scaled back and saturating (`FloatScaling.scale`, with `vDSP_vclip`). The band is
`FloatScaling.band` = 40: the transform's input stays below 2⁴², 23 octaves under D0.6's 2⁶⁵.

- **`STFTNode` and `InverseSTFTNode`** (the latter through a new `parts` buffer).
- **`OverlapAdder`** (Core): the window is held divided by its head-room `restore`, and the sum is scaled back and
  clamped.
- **Magnitudes** (`SpectralValueNode`'s `.magnitude` and `HarmonicPercussiveNode`) come from `FloatScaling.magnitudes`:
  - `vDSP_zvabs` first;
  - where `vDSP_sve`'s sum of the magnitudes is not finite, every magnitude that is not finite is recomputed: NaN parts
    stay NaN, and an infinite part or a root beyond the range gives gFM.
- **`.power`** is clipped to 0 … gFM.
- **`WienerKhinchin.autocorrelate`** returns its shift. Its three callers scale back by 2·shift:
  - `AutocorrelationNode`, including `.coefficient`'s energy against the floor;
  - the autocorrelation tempogram;
  - `DSP.autocorrelate` through `transformLags`.
- **`TempogramNode.process`** computes the segment's mean on a scaled copy past `meanBand`.
- **`FourierTempogramTransform`** scales its segment and its column back.
- **`OnsetStrengthNode`**: where `vDSP_meanv`'s mean is not finite, it takes `meanOfRises`, the double-precision mean of
  the bands' rises, clamped, with confidence 1. `meanOfRises` is annotated.

**Cause.** Each node computed on the frame as it arrived:

- the forward and inverse transforms return NaN past about 2⁶⁵;
- the squares inside `vDSP_zvabs` overflow from about 1.3·10¹⁹;
- the Wiener–Khinchin squares, the overlap-add sums and the means overflow.

**Files:**

- Analysis: `FloatRange.swift`, `STFTNode`, `InverseSTFTNode`, `SpectralValueNode`, `HarmonicPercussiveNode`,
  `WienerKhinchin`, `AutocorrelationNode`, `TempogramNodes`, `OnsetStrengthNode` and `Correlation.swift`;
- Core: `OverlapAdder.swift`;
- documentation: `Steps/Tempogram.swift` (`TempogramTransform`) and `Steps/InverseSTFT.swift`;
- `perf-annotated.txt`: `meanOfRises`.

**Tests and probes:**

- `STFTTests.theBinsFollowAPowerOfTwoOfTheSignalExactly(j:)` and `aFullScaleSignalGivesFiniteBins()`.
- `InverseSTFTTests.aRoundTripOfALargeSignalIsTheScaledRoundTrip(scale:)` and `aSpectrumBeyondTheRangeGivesFiniteSamples()`,
  for A-25 (`e11HPSS`, `e15SeparationAtLargeValues`).
- `StatefulToolkitTests.fullScaleFramesAreOverlapAddedWithoutOverflow()` and `anOutputBeyondTheRangeIsTheLargestFloat()`.
- `ValueStepTests.theMagnitudeOfABinPastTheSquaresIsItsMagnitude()` and `aLargeSpectrumHasFiniteMagnitudesAndPowers()`,
  for A-NB19 and A-25.
- `HarmonicPercussiveTests.aLargeSignalIsSeparatedAsItsScaledCopy(scale:)`, for A-21
  (`e16SeparationAboveTheSquareRootOfTheRange`).
- `HPSSTests.aLargeSignalComesBackAsItsScaledCopy(alignment:)`, for A-25.
- `AutocorrelationStepTests.largeFramesGiveTheirLagsByEveryNormalisation(normalization:)` and
  `theCoefficientsAreTheSameForEveryPowerOfTwo(j:)`, for B-6 (`t515StepFullRange`).
- `TempogramTests.aTempogramDoesNotDependOnTheScaleOfItsCurve(method:alignment:)`, for A-12 and A-14 (`e07Tempogram`).
- `OnsetStrengthTests.aRiseBeyondTheRangeOfASumIsStillAValue()`, for A-10 (`t15OnsetStrengthExtremes`).
- `RhythmSeparationStabilityTests.theFrameNodesHoldTheStressSignalsAtTheTopOfTheRange()`.
- Eight allocation audits run the same taps again behind a `Gain` of 2¹⁰⁰, above the band: the
  `theNodeRunsWithoutAllocating`/`theNodesRunWithoutAllocating` tests of STFT, InverseSTFT, ValueStep,
  HarmonicPercussive, Autocorrelation, Tempogram and OnsetStrength, and `HPSSTests.theRecipeRunsWithoutAllocating`.
  The Tempogram audit takes blocks of 4 096: a repeated block of 512 gives identical frames and a curve of 0.

**Seen failing:**

| Spec | Issues |
|---|---|
| d6-stft-scaling | 140 |
| d6-scale-clip | 33 |
| d6-inverse-scaling | 12 |
| d6-overlap-headroom | Core 1; Analysis passed, since the clamp alone keeps those frames finite |
| d6-overlap-clamp | 2 + 6 |
| d6-power-clip | 1 |
| d6-magnitudes-recompute | 154 |
| d6-magnitudes-detection | 154 |
| d6-hp-magnitudes | 14 |
| d6-wk-shift | 94 |
| d6-tempogram-mean | 12 |
| d6-fourier-shift | 20 |
| d6-onset-fallback | 8 |
| d6-autocorrelation-scaleback | 24 |
| d6-node-energy-floor | 1 |
| d6-tempogram-energy-floor | 2 |
| d6-transformlags-shift | passed: not observable, since `DSP.autocorrelate` hands the transform operands that D4 already scaled |

d6-magnitudes-detection is the brief's own detection, the largest magnitude == +∞; it fails as badly as no recompute
at all. d6-headroom-hash (head-room 0, the pipeline hash probe) was the first implementer's alone. It confirmed that
the head-room alone moves the probe's `stft-inverse-denormal` line; its filter names the probe, which is deleted.

**Deviations:**

- **`vDSP_zvabs` gives NaN, not +∞,** where r² + i² overflows on the simulator, and 5.0000005 for (3, 4). The brief's
  "+∞" and "5 exactly" are both wrong there; the designer's `vdsp_probe.log` was measured on the host. So the
  detection is `vDSP_sve`'s sum, not the largest == +∞, and `ValueStepTests` compares elements 0 and 5 with
  `vDSP_zvabs`'s own values.
- **`recomputeInfiniteMagnitudes` is not annotated.** `check-perf-annotations.sh` refused `Double.squareRoot()` under
  `@_noAllocation @_noLocks` ("called function is not available in this module and can have unpredictable
  performance"). The brief's fallback was applied: no annotation, the documentation says why, and the function's line
  is not in `perf-annotated.txt`.
- **An existing assertion changed:** `OnsetStrengthTests.aLevelThatIsNotFiniteNeverGivesAValueThatIsNot`, lines
  122–128. The frames that held NaN or +∞ now have the double-precision mean, with confidence 1. That is the step's
  contract (`OnsetStrength.swift:27–28`), which A-10's second path settles; their old expectation was value 0,
  confidence 0.
- **The InverseSTFT documentation sentence** goes in `Steps/InverseSTFT.swift`, a file the Analysis edit list does not
  name.
- **`CorrelationTests.swift:201–202`:** `WienerKhinchin.autocorrelate` returns its shift, and the test asserts it is 0.
- **`FloatScaling.band`'s documentation** says 2⁶⁵, D0.6's figure. The brief says 2⁶⁷ and 25 octaves.

### D7 — `MaskStrategy` makes its mask function on the control context

**Findings:** B-15, B-16, BL-3 and A-NB6's bound; CR-040 items 4 and 5.

**What the code does now.**

- `MaskStrategy`'s requirement is `makeMask(binCount:) throws(DSPError) -> any MaskFunction`. It is made on the control
  context; the analysis thread calls the public protocol `MaskFunction`'s
  `mask(_:against:margin:floor:into:count:)`.
- `SoftMask` and `HardMask` make `SoftMaskFunction` and `HardMaskFunction`, internal classes, for 1 … 2²⁴ bins
  (`maskBinCount`). The hard function calls the annotated `static hardShares`.
- `HarmonicPercussiveNode`'s `SeparationMasks` holds the function, not the strategy.
- `HarmonicPercussive.lower` calls `_ = try mask.makeMask(binCount: bins)`, so a strategy that cannot make its mask is
  refused when the plan is lowered.
- The compile fixture's `EqualShares` makes an `EqualShareFunction`.

**Cause.**

- A strategy's member ran on the analysis thread, where nothing held a conformer to RT-2 (B-16, BL-3).
- The hard mask's loop was not annotated (B-15).

**Files:**

- Analysis: `MaskStrategy.swift`, `HarmonicPercussiveNode.swift`, `Steps/HarmonicPercussive.swift` and the DocC page;
- the compile fixture;
- `ExtensionGuide.template.md` (§7) and the regenerated `ExtensionGuide.md`;
- `perf-annotated.txt` (`hardShares`);
- `spec-map.tsv` (`MaskFunction`).

**Tests:**

- `SeparationMaskTests.aStrategyThatCannotMakeAMaskIsRefusedWhenAttached()` and `aStrategyMayAllocateWhenItMakesItsMask()`
  (B-16 and BL-3; B's finding has no probe).
- `makingAMaskRefusesASpectrumItCannotHold()`.
- The `shares` helper (lines 7–19), its 15 callers and four signatures made `throws`.
- B-15 is held by `check-perf-annotations.sh`.

**Seen failing:**

- d7-lower-makes-mask: 1 issue, "HPSS in a processed source, prepared: refused with invalidParameter, not accepted".
- d7-bin-guard: 6.
- d7-hardshares-annotation: `check-perf-annotations.sh` exit 1, "listed, not annotated: …MaskStrategy.swift
  hardShares".

**Deviation.** As the brief writes it, the test passed without step 4. The node's `SeparationMasks.init` refuses at
attach too, and the plan wraps a node's error (`inStage`) into the same error. The first implementer made the test
`async` and added a second refusal through `BufferSource(…).processed(by:).prepare()`, which lowers only; that one needs
step 4.

### D8 — The masks computed without overflow, underflow or a 0/0

**Findings:** A-18 (the subnormal medians), B-17, B-18, BL-4 and A-NB6.

**What the code does now.** The soft function takes the ratio first: k/c by `vDSP_vdiv`, then times the margin, then
the power. So no product of a median and a margin is formed in single precision. Then one pass over the bins:

- 0 where neither c nor m·k reaches the floor;
- the definition in double precision where a median is 0 or subnormal, or the ratio leaves the normal range. Both 0
  under a floor of 0 is ½.

`vvpowsf` takes an `Int32` count of at most 2²⁴ (A-NB6). The hard mask compares `Double(c) > m·Double(k)`, which is
exact (BL-4, the tie documented).

**Cause.**

- m·k overflowed (B-17).
- Subnormal medians gave 0/0 or a lost share (B-18, A-18).
- The hard mask compared a rounded product (BL-4).

**File:** `MaskStrategy.swift`.

**Tests:**

- `theMarginMultipliesTheRatio()` in `SeparationMaskTests`, `HarmonicPercussiveTests` and `OfflineSeparationTests`, for
  B-17 (`vb612EdgeCasesOfTheData`, `vb612EdgeCasesWriteTheData`).
- `subnormalMediansGetTheShareOfTheDefinition(power:)` in `SeparationMaskTests` and `OfflineSeparationTests`, for B-18
  (`vb530SoftMaskOnSubnormalMedians`) and A-18 (`e09Masks`).
- `SeparationMaskTests.everyShareIsTheDefinitionInDoublePrecision(power:)`.
- `theHardMaskComparesTheExactProduct()`.
- The audit of the Rules, added late: `HarmonicPercussiveTests.theNodeRunsWithoutAllocating()` on 33 bins of 10⁻⁴⁰
  under a floor of 0, so that the double-precision branch runs inside an audit.

**Seen failing:**

| Spec | Issues | What it printed |
|---|---|---|
| d8-margin-before-division | 52 | |
| d8-double-branch | 21 | |
| d8-hard-exact | 1 | |
| d8-nan-fallback | 16 | |
| d8-branch-allocates (in `d14-tests.sh`) | 1 | "expected no heap traffic, found 33000 allocation(s) of 1584000 byte(s), 33000 deallocation(s)" |

**Deviations:**

- **A third branch is kept** from the old code: `else if !(mask[index] >= 0) { 0.5 }`. For two infinite medians the
  brief's condition sends the bin to the vector path, and ∞/∞ there is NaN. `noShareIsEverNotANumber`, which "passes
  unchanged", expects ½. Evidence: d8-nan-fallback.
- **The audit was added late,** after D14's first gates.
- `SoftMask.makeMask`'s documentation no longer lists `resourceAllocationFailed`: there is no scratch now.

### D9 — The inversion reports: bounds that bound, every rate changer invertible, finite quantities

**Findings:** A-28, A-29, A-31, B-25, A-NB7, A-NB8, A-NB10, A-NB11, A-NB12 (INV-1), BL-13 and `Decimate`'s prediction;
CR-040 items 8 and 9.

**What the code does now.**

- **D9.1.**
  - `extension Subsample: InvertibleStage` and `extension Upsample: InvertibleStage` each give `inverse`,
    `inversionConditions(in:)` and `inversionRoundTrip(in:)`.
  - The function forms, `(ofSubsampling:…)` and `(ofUpsampling:…)`, return those stages' reports after their checks.
  - `BandlimitedInterpolation` is deleted (A-NB7). No test of it existed.
- **D9.2.** `RateChangeBound` predicts an upper bound on `relativeError` from the spectrum of the signal: its sums above
  the band, in the transition and in the passband. `Decimate`'s report uses the same bound: it calls `RateReport.check`
  first, compares on `comparedRange` and shifts by K − 1.
- **D9.3.** Two conditions, "a signal longer than the filters reach" (A-NB8) and "above the state floor" (A-NB10), are
  located by `InversionCondition.longerThanTheReach` and `.aboveTheStateFloor`.
- **D9.4.** `CepstralCoefficients` predicts the largest error of a frame: the largest dropped 2-norm over the frame's
  peak.
- **D9.5.** `Cepstrum`'s head-room is a difference of logarithms, a number (A-29). The floor is held against the largest
  part of its frame (A-NB10).
- **D9.6.** A measurement is finite: an edge value stands in for NaN and ±∞ (BL-13, A-NB11). `report()` appends
  `InversionCondition.ofValues(in:)`, so every report with a round trip states two more conditions, "a finite round
  trip" and "values in the normal range" (B-25). The prediction is +∞ where a value condition fails (INV-5's third
  exception, CR-040 item 8).

**Cause.**

- The rate predictions were energy shares, not bounds. On a tone plus noise, `Decimate(by: 4)` predicted about
  1.55·10⁻² where the largest relative error is 3.98·10⁻² (the designer's model). Its bound is now 0.818, against
  3.62·10⁻² measured.
- Rate changers other than `Decimate` were not `InvertibleStage`s.
- Quantities could be NaN or ±∞.

**Files:** `RateInversions.swift`, `DecimateInversion.swift`, `InversionReport.swift`, `StageInversions.swift` and
`spec-map.tsv`.

**Tests:**

- `InversionTests.subsampleIsUndoneByItsInterpolator()` and `upsampleIsUndoneBySubsample()`, for A-28 (no probe: a grep)
  and A-NB12.
- `theRateReportsBoundWhatTheyMeasure(fixture:)`, for A-31 (`r05InversionTruth`, `e13InversionData`) and `Decimate`'s
  prediction.
- `aSignalTheFiltersDoNotReachThroughIsReported(factor:)` and `aSignalBelowTheStateFloorIsReported(amplitude:)`.
- `aCoefficientReportBoundsTheLargestErrorOfAFrame(count:)` (`e17CepstralCoefficientsData`).
- `theHeadRoomOfALogSpectrumIsANumber()` (A-29, `t30StageReportsSampleRates`).
- `theFloorIsHeldAgainstTheLargestPartOfItsFrame()`.
- `aRoundTripThatLeavesTheRangeIsReportedWithFiniteNumbers()` (B-25, `t539FullRangeSignal`).
- `aMeasurementOfValuesThatAreNotNumbersIsFinite()` and `everyQuantityOfAReportIsFinite()`.

**Existing lines re-pinned to the new reports:**

- `InversionTests.swift` lines 24, 35, 149, 152, 168, 257 and 303–304, and comments 166 and 298.
- `InversionTests.swift:247`, D1's `loud.conditions.count == 1`, which became 3. This is not in the brief's list, but
  D9.6 makes it necessary.
- `DecimateInversionTests.swift` lines 30, 79 and 116.

**Seen failing:**

| Spec | Issues |
|---|---|
| d9-function-sinc | 1 |
| d9-subsample-shift | 1 |
| d9-function-upsampling | 1 |
| d9-energy-shares | 11 |
| d9-no-length-condition | 3 |
| d9-no-floor-condition | 3 |
| d9-rms-share | 2 |
| d9-headroom-quotient | 2 |
| d9-largest-magnitude | 1 |
| d9-raw-difference | 4 |
| d9-no-value-conditions | 64 |

d9-energy-shares printed, for example, "measured 0.0612, predicted 0.0205" at function-4 on sine-and-noise-0.01.

**Deviations:**

- **The 943 dB of the head-room test.** The brief gives 943 dB for a floor of 10⁻⁵⁰. That is the verifier's figure
  for its own fixture (`trap-t30.txt`: white noise of 4 096 values, seed 9 001, amplitude 0.5, through
  `STFT(frame: 256, hop: 128)`, which gives 942.986…). The music fixture gives 932.1 dB. So the 10⁻⁵⁰ case takes the
  verifier's fixture; no tolerance changed.
- **Upsample's round trip** calls `RateReport.check` before the stretch.
- **Subsample's transition and ripple theorems** are adapted to one filter; the brief gives no text for them.
- **The margins** are written `Double(-n)`, so that no −0 is exported.

### D10 — The two readings of §6.7

**Findings:** A-NB2 and BL-8 (wording); CR-040 items 10 and 11.

**What the code does now.** `.same` is SciPy's: the central part of the full result, as long as the first operand. The
code already computed it so; D10 records it and asserts it. `ConvolutionTests.theModesCutTheFullResult()` gains
CR-040 item 10's example: `DSP.convolve([1, 2, 3], [1, 2, 3, 4, 5, 6, 7], mode: .same, strategy: .direct) == [16, 22,
28]`, and the transform methods agree within 10⁻⁴.

**Seen failing:** d10-numpy-same (NumPy's `same`): 20 issues, including "count mismatch: 7 values, 3 expected".

### D11 — VIS-2 measured again; the documentation of what this cycle adds

**Findings:** the 27 VIS-2 findings, already fixed by WP-901b (evidence below). D11 adds the threading and allocation
contract of what this cycle adds:

- `MedianStrategy`'s default `filter` and `MetalMedian`/`AutomaticMedian`: background work only, never the main thread
  or the analysis thread. They block and allocate; the first call blocks for `MetalContext.sharedBlocking()`.
- `DSP.longestTransformLength`: "it does not allocate".
- `Upsample.inversionConditions`: "it allocates only the error it throws".

Step 5 was checked by reading: each new public symbol states its context and its allocation.

### D12 — STG-1, RT-3 at retirement, the tolerances of WP-612

**Findings:** GA-1, GB-1 … GB-8 and A-NB17.

**What the code does now:**

- The six stages' documentation states the settling time:
  - `Autocorrelation`, `OnsetStrength`, `Tempogram` and `HarmonicPercussive` (`Steps/`);
  - `Convolve` (Design);
  - `HPSS`, in its **Settling.** bullet.
- `Support.swift` gains `madeNodes`.
- `FullAnalysisAuditTests.fullAnalysis(into:probe:component:)` gains `component: = .harmonic`.
- A new `FullAnalysisRetirementTests` (GA-1).

**Tests:**

- `FullAnalysisRetirementTests.aRetiredPlanOfTheStockFullAnalysisIsFreedOffTheThreadThatRanIt()`.
- `ConvolveStageTests.theStageAddsNoLatencyAndSettlesInItsLengthLessOne()` (GB-2).
- `HPSSTests.theRecipeSettlesInItsFramesAndItsTimeKernel(alignment:)` (GB-7).
- The step's loop in `HarmonicPercussiveTests.theLookAheadIsLatencyAndFramesKeepTheirTimes()` (GB-6).

**Seen failing:**

| Spec | Mutation | Issues |
|---|---|---|
| d12-partitioned-settling | `ztd_partitioned.c:501` removed | 2 |
| d12-hp-settling | `settling: 0` | 6 |
| d12-retirement-held | | 1 |
| d12-retirement-append | | 1: "1 allocation(s) of 40 byte(s)" |

**Deviations:**

- The brief's `weak var` became `weak let` (`FullAnalysisRetirementTests.swift:30` and `:40`), because the compiler
  warned that the variable was never mutated. The d12-retirement-held mutation is applied to the `weak let` text.
- `ztd_fir.c` was not mutated: it is outside "What you may edit", and the brief says "or".

### D13 — The backlog

**BL-7.**

- **Now.** `OneShotConvolution.run(…, longest: Int = longestResult)` refuses a result longer than can be computed in one
  piece. A partitioned kernel that cannot be had is reported, not computed.
- **File:** `Convolution.swift`.
- **Tests:** `ConvolutionTests.aResultLongerThanCanBeComputedInOnePieceIsRefused()` and
  `aPartitionedKernelThatCannotBeHadIsReported()`, through `Support.swift`'s `AllocationSeam`.
- **Seen:** d13-longest-guard 1; d13-partitioned-guard 2 ("DSP.convolve: computed").

**BL-12.**

- **Now.** A feature rate at which no tempo of the range has a row is refused naming `featureRate`.
- **File:** `TempogramNodes.swift`.
- **Test:** `TempogramTests.aFeatureRateWithoutTemposIsNamed()`.
- **Seen:** d13-feature-rate-guard 4 (`range` named instead).

**BL-5.**

- `RhythmSeparationBenchmarkTests.theBatchIsBenchmarked()`, listed in `benchmark-filters.txt`. No baseline is written.
- The Tempogram rows run on 10 s of signal: 2 s give 184 curve values, fewer than the 384 the rows need.
- The HPSS row checks the samples the recipe covers, (184 − 1)·512 + 2 048 = 95 744 of 96 000, not the input's count.

The other backlog items are in the backlog list below.

### The table: finding, decision, test, seen failing

Every id of the brief's "Coverage": the 100 of the two verifiers, the nine gaps, the six proposals of
Verifier A and the defect of `Decimate`. That is 116 rows. "n/a" marks an item that is settled by a
document, by evidence or by a decision, not by code.

| Item | Settled by | Test | Seen failing (second implementer's runs) |
|---|---|---|---|
| A-1 | D4 | `ConvolutionTests.fullScaleOperandsGiveTheSameFiniteResultByEveryMethod(strategy:)`, `aResultBeyondSinglePrecisionIsTheLargestFloat()` | yes: d4-operand-scaling 121 issues; d4-clamp 189 issues |
| A-2 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| A-3 | D4 | `CorrelationTests.fullScaleOperandsGiveFiniteCorrelations(normalization:strategy:)` | yes: d4-operand-scaling 121 issues; d4-clamp 189 issues |
| A-4 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| A-5 | D4 | `CorrelationTests.fullScaleSignalsGiveFiniteAutocorrelations(normalization:strategy:)` | yes: d4-autocorrelate-scaling 80 issues |
| A-6 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| A-7 | D2.1 | `ConvolveStageTests.aRateNoKernelCanCountIsRefusedOnEveryPath()` | yes: trap before (d2-trap-convolve: Crash: xctest); after: passes alone; d2-convolve-check 1 issue |
| A-8 | D5 | `PartitionedKernelTests.fullScaleInputIsConvolvedWithoutOverflow(partition:block:)` | yes: d5-old-code 12 (stage) + 93 (kernel) issues; d5-window-scaling 74 issues |
| A-9 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| A-10 | D1, D6 | `OnsetStrengthTests.aFloorBeyondSinglePrecisionIsRefusedAndOneInsideItWorks()`, `aRiseBeyondTheRangeOfASumIsStillAValue()` | yes: d1-sites 3 issues (the onset test); d6-onset-fallback 8 issues |
| A-11 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| A-12 | D6 | `TempogramTests.aTempogramDoesNotDependOnTheScaleOfItsCurve(method:alignment:)` | yes: d6-tempogram-mean 12 issues; d6-wk-shift 94 issues |
| A-13 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| A-14 | D6 | the same test | yes: d6-fourier-shift 20 issues |
| A-15 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| A-16 | D2.2 | `MedianOracleTests.theReflectionHoldsAtTheEndsOfInt()`, `aKernelTheLanesDoNotTakeGivesNothing()` | yes: trap before (d2-trap-oracle: Crash: xctest); after: passes alone; d2-oracle-bound: Crash: xctest |
| A-17 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| A-18 | D1, D8 | `SeparationMaskTests.aPowerBeyondSinglePrecisionIsRefused()`, `subnormalMediansGetTheShareOfTheDefinition(power:)` | yes: d1-sites 5 issues (the mask test); d8-double-branch 21 issues |
| A-19 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| A-20 | D1 | `HarmonicPercussiveTests.marginsAndFloorsBeyondSinglePrecisionAreRefused(alignment:)` | yes: d1-hp-check 20 issues (the step) |
| A-21 | D6 | `HarmonicPercussiveTests.aLargeSignalIsSeparatedAsItsScaledCopy(scale:)` | yes: d6-hp-magnitudes 14 issues |
| A-22 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| A-23 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| A-24 | D2.3 | `HPSSTests.aFrameLongerThanATransformIsRefusedWhenAttached()` | yes: trap before: the first implementer's run only (07:39, a 2⁴⁰ window, stopped at 49 s), not repeated; after: passes alone |
| A-25 | D6 | `InverseSTFTTests.aRoundTripOfALargeSignalIsTheScaledRoundTrip(scale:)`, `HPSSTests.aLargeSignalComesBackAsItsScaledCopy(alignment:)`, `ValueStepTests.aLargeSpectrumHasFiniteMagnitudesAndPowers()` | yes: d6-inverse-scaling 12 issues; d6-stft-scaling 140 issues; d6-magnitudes-recompute 154 issues |
| A-26 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| A-27 | D2.4, D2.5 | `InversionTests.theRateReportsRefuseWhatNoStageTakes(factor:phase:)`, `aStretchNoBufferHoldsIsRefused()`, `aCoefficientReportIsRefusedWhereTheStageIs()` | yes: trap before (d2-trap-rates-now: Crash: xctest); after: passes alone; d2-stretch-bound 1 issue |
| A-28 | D9.1 | `InversionTests.subsampleIsUndoneByItsInterpolator()`, `upsampleIsUndoneBySubsample()` | yes: d9-function-sinc 1 issue; d9-subsample-shift 1 issue; d9-function-upsampling 1 issue |
| A-29 | D9.5 | `InversionTests.theHeadRoomOfALogSpectrumIsANumber()` | yes: d9-headroom-quotient 2 issues |
| A-30 | Already fixed (WP-901b); CR-VA-4 is CR-033 | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| A-31 | D9.2, D9.4 | `InversionTests.theRateReportsBoundWhatTheyMeasure(fixture:)`, `aCoefficientReportBoundsTheLargestErrorOfAFrame(count:)` | yes: d9-energy-shares 11 issues; d9-rms-share 2 issues |
| A-32 | D1 | `OfflineSeparationTests.offlineMarginsAndFloorsBeyondSinglePrecisionAreRefused()` | yes: d1-hp-check 14 issues (offline) |
| A-33 | Already fixed (WP-901b) on the types; members D11 | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| A-34 | D2.5 | `InversionTests.aCoefficientReportIsRefusedWhereTheStageIs()` | yes: trap before (d2-trap-coefficients: Crash: xctest); after: passes alone; d2-coefficients-first-lines-c 9 issues |
| A-35 | D1 | `ValueStepTests.decibelParametersBeyondSinglePrecisionAreRefused()`, `InversionTests.aDecibelReportIsRefusedWhereTheStageIs()` | yes: d1-decibels-checked 9 issues; d1-decibels-report 2 issues |
| B-1 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| B-2 | D4 | as A-1 | yes, as A-1 |
| B-3 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| B-4 | D4 | as A-3 | yes, as A-3 |
| B-5 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| B-6 | D4, D6 | as A-5; `AutocorrelationStepTests.largeFramesGiveTheirLagsByEveryNormalisation(normalization:)`, `theCoefficientsAreTheSameForEveryPowerOfTwo(j:)` | yes: d4-autocorrelate-scaling 80 issues; d6-autocorrelation-scaleback 24 issues; d6-wk-shift 94 issues |
| B-7 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| B-8 | D5 | `PartitionedKernelTests.fullScaleTapsAreConvolvedWithoutOverflow()`, `ConvolveStageTests.aFullScaleStreamEqualsTheOneShotConvolution(strategy:)` | yes: d5-old-code 12 (stage) + 93 (kernel) issues; d5-taps-scaling 12 (stage) + 23 (kernel) issues |
| B-9 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| B-10 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| B-11 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| B-12 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| B-13 | D2.2 | as A-16 | yes, as A-16 |
| B-14 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| B-15 | D7 | `check-perf-annotations.sh` (`hardShares`) | yes: d7-hardshares-annotation: `check-perf-annotations.sh` exit 1, "perf annotations: 1 check(s) failed", "listed, not annotated: Sources/ZTronDSPAnalysis/Separation/MaskStrategy.swift hardShares" |
| B-16 | D7 | `SeparationMaskTests.aStrategyThatCannotMakeAMaskIsRefusedWhenAttached()`, `aStrategyMayAllocateWhenItMakesItsMask()` | yes: d7-lower-makes-mask 1 issue |
| B-17 | D8 | `theMarginMultipliesTheRatio()` (SeparationMask, HarmonicPercussive, OfflineSeparation) | yes: d8-margin-before-division 52 issues |
| B-18 | D8 | `subnormalMediansGetTheShareOfTheDefinition(power:)` ×2; the audit in `HarmonicPercussiveTests.theNodeRunsWithoutAllocating()` | yes: d8-double-branch 21 issues; d8-branch-allocates 1 issue |
| B-19 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| B-20 | D1 | as A-20 | yes, as A-20 |
| B-21 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| B-22 | Already fixed (WP-901b) | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| B-23 | D2.4 | as A-27 | yes, as A-27 |
| B-24 | D2.4 | `InversionTests.theUpsamplingReportChecksItsRate()` | yes: d2-upsampling-rate-now 1 issue |
| B-25 | D9.6 | `InversionTests.aRoundTripThatLeavesTheRangeIsReportedWithFiniteNumbers()` | yes: d9-raw-difference 4 issues; d9-no-value-conditions 64 issues |
| B-26 | Already fixed (WP-901b) on the types; members D11 | docs.sh --audit; vis2_contract 105 lines, all [ok]; vis2_scan 0; vis2_decide 0 failing | n/a (evidence today) |
| B-27 | D3 | `OfflineSeparationTests.magnitudesThatAreNotFiniteOrAreNegativeAreRefusedOnEverySide(median:)` | yes: d3-magnitudes-check 60 issues |
| B-28 | D1 | as A-32 | yes, as A-32 |
| B-29 | D3 (BL-6 with it) | `OfflineSeparationTests.theBinsAreBoundedAlikeOnEverySide(median:)`, `MetalMedianFilterTests.aColumnLongerThanALaneIsRefused()` | yes: d3-bins-check 24 issues; d3-metal-guard 4 issues |
| A-NB1 | D3 | `ConvolutionTests.aNonFiniteValueIsRefusedBeforeAnyWork(strategy:)` | yes: d3-run-checks 97 issues (convolution) |
| A-NB2 | D10 | `ConvolutionTests.theModesCutTheFullResult()` | yes: d10-numpy-same 20 issues |
| A-NB3 | Already fixed (WP-905b) | `Docs/Numerics/currency-2026-11.md` rows 10, 11 | n/a (evidence today) |
| A-NB4 | D3 | `CorrelationTests.aNonFiniteValueIsRefusedByEveryNormalisation(normalization:)` | yes: d3-run-checks 404 issues (correlation); d3-autocorrelate-check 196 issues |
| A-NB5 | D2.2 | `MedianOracleTests.theMedianOfNothingIsZero()` | yes: d2-oracle-median 1 issue |
| A-NB6 | D8 (D7's bound) | `SeparationMaskTests.makingAMaskRefusesASpectrumItCannotHold()` | yes: d7-bin-guard 6 issues |
| A-NB7 | D9.1 | `BandlimitedInterpolation` deleted; `subsampleIsUndoneByItsInterpolator()` | yes: d9-function-sinc 1 issue |
| A-NB8 | D9.3 | `InversionTests.aSignalTheFiltersDoNotReachThroughIsReported(factor:)` | yes: d9-no-length-condition 3 issues |
| A-NB9 | D3 | `InversionTests.aReportOfValuesThatAreNotFiniteIsRefused()` | yes: d3-report-checks-now 16 issues |
| A-NB10 | D9.3, D9.5 | `aSignalBelowTheStateFloorIsReported(amplitude:)`, `theFloorIsHeldAgainstTheLargestPartOfItsFrame()` | yes: d9-no-floor-condition 3 issues; d9-largest-magnitude 1 issue |
| A-NB11 | D9.6 | `aMeasurementOfValuesThatAreNotNumbersIsFinite()`, `everyQuantityOfAReportIsFinite()` | yes: d9-raw-difference 4 issues; d9-no-value-conditions 64 issues |
| A-NB12 | D2.4, D9.1; VIS-2 part already fixed | `theRateReportsRefuseWhatNoStageTakes(factor:phase:)`, `upsampleIsUndoneBySubsample()` | yes: trap before (d2-trap-rates-now: Crash: xctest); after: passes alone; d9-function-upsampling 1 issue |
| A-NB13 | D2.4 | `theRateReportsRefuseWhatNoStageTakes(factor:phase:)` | yes: trap before (d2-trap-rates-now: Crash: xctest); after: passes alone |
| A-NB14 | D3 | as B-27 | yes, as B-27 |
| A-NB15 | D3 | `everyOfflineMedianRefusesTheSameInputs(median:)`, `aColumnLongerThanALaneIsRefused()` | yes: d3-metal-check 66 issues; d3-metal-guard 4 issues |
| A-NB16 | D13 step 1: left | — | n/a (left; part 4) |
| A-NB17 | D12 step 6: a line | — | n/a |
| A-NB18 | D3 | `everyOfflineMedianRefusesTheSameInputs(median:)` | yes: d3-metal-check 66 issues |
| A-NB19 | D6 | `ValueStepTests.theMagnitudeOfABinPastTheSquaresIsItsMagnitude()`, `aLargeSpectrumHasFiniteMagnitudesAndPowers()` | yes: d6-magnitudes-recompute 154 issues; d6-power-clip 1 issue |
| A-NB20 | D2.3 | `TransformTests.theBackendAndThePlansTakeAtMostTwoToTheTwentyFour()`, as A-24 | yes: d2-backend-bound 3 issues |
| A-NB21 | D1 | `ValueStepTests.decibelParametersBeyondSinglePrecisionAreRefused()` | yes: d1-decibels-checked 9 issues |
| A-NB22 | D2.3 | `StageValidationRangeTests.theLongestTransformIsTwoToTheTwentyFour()` | yes: d2-stagevalidation-bound 8 issues |
| A-NB23 | D13 step 2: the note under CR-023 item 11 | — | n/a |
| BL-1 | D13 step 3: CR-040 item 12, note under CR-023 item 12 | — | n/a |
| BL-2 | D13 step 4: note under CR-023 item 16 | — | n/a |
| BL-3 | D7 (CR-040 item 5) | `aStrategyMayAllocateWhenItMakesItsMask()` | yes, as B-16 |
| BL-4 | D8 step 3 (the tie, documented) | `SeparationMaskTests.theHardMaskComparesTheExactProduct()` | yes: d8-hard-exact 1 issue |
| BL-5 | D13 step 5 | `RhythmSeparationBenchmarkTests.theBatchIsBenchmarked()` | n/a (benchmark; 18 rows, no baseline) |
| BL-7 | D13 step 6 | `ConvolutionTests.aResultLongerThanCanBeComputedInOnePieceIsRefused()`, `aPartitionedKernelThatCannotBeHadIsReported()` | yes: d13-longest-guard 1 issue; d13-partitioned-guard 2 issues |
| BL-8 | D10 (CR-040 item 11) | — (wording) | n/a |
| BL-9 | D13 step 7: measured, not changed | the benchmark's `vswmax` rows | n/a (9/3 = 1.516, 81/3 = 2.183) |
| BL-10 | D3 | as B-27 | yes: d3-magnitudes-check 60 issues |
| BL-11 | D2.2 | `theMedianOfNothingIsZero()` | yes: d2-oracle-median 1 issue |
| BL-12 | D13 step 8 | `TempogramTests.aFeatureRateWithoutTemposIsNamed()` | yes: d13-feature-rate-guard 4 issues |
| BL-13 | D9.6 | `aMeasurementOfValuesThatAreNotNumbersIsFinite()` | yes: d9-raw-difference 4 issues |
| BL-14 | D2.3 | as A-NB22, A-24 | yes: d2-stagevalidation-bound 8 issues |
| GA-1 | D12 step 3 | `FullAnalysisRetirementTests.aRetiredPlanOfTheStockFullAnalysisIsFreedOffTheThreadThatRanIt()` | yes: d12-retirement-held 1 issue; d12-retirement-append 1 issue |
| GB-1 | D12 step 4 (record, docs) | `AutocorrelationStepTests.swift:296` | n/a (existing assertion) |
| GB-2 | D12 | `ConvolveStageTests.theStageAddsNoLatencyAndSettlesInItsLengthLessOne()` | yes: d12-partitioned-settling 2 issues |
| GB-3 | D12 step 4 (record, docs) | `OnsetStrengthTests.swift:280` | n/a (existing assertion) |
| GB-4 | D12 step 4 (record, docs) | `TempogramTests.swift:295` | n/a (existing assertion) |
| GB-5 | D12 step 4 (record, docs) | `TempogramTests.swift:298` | n/a (existing assertion) |
| GB-6 | D12 (docs; the step's assertion) | `HarmonicPercussiveTests.theLookAheadIsLatencyAndFramesKeepTheirTimes()` | yes: d12-hp-settling 6 issues |
| GB-7 | D12 | `HPSSTests.theRecipeSettlesInItsFramesAndItsTimeKernel(alignment:)` | yes: d12-hp-settling 6 issues |
| GB-8 | D12 step 5 | "Lens N: tolerances" below | n/a |
| CR-VA-1 | CR-040 items 1, 2 | — | n/a |
| CR-VA-2 | CR-040 item 6 | — | n/a |
| CR-VA-3 | CR-040 item 10 | — | n/a |
| CR-VA-4 | Already filed: CR-033 (Proposed) | `Docs/Process/changes/CR-033.md` | n/a (evidence today) |
| CR-VA-5 | CR-040 item 8 | — | n/a |
| CR-VA-6 | CR-040 item 9 | — | n/a |
| `Decimate`'s prediction | D9.2 | `theRateReportsBoundWhatTheyMeasure(fixture:)` (tone plus noise) | yes: d9-energy-shares 11 issues |

### Already fixed: today's evidence

- **The 27 VIS-2 findings** were fixed by WP-901b:
  - Verifier A: A-2, 4, 6, 9, 11, 13, 15, 17, 19, 22, 23, 26, 30 and 33;
  - Verifier B: B-1, 3, 5, 7, 9, 10, 11, 12, 14, 19, 21, 22 and 26.

  These are the second implementer's runs, after every edit (`s2-gates.sh`, 14:14:17–14:20:41):
  - `Scripts/docs.sh --audit`: exit 0, "docs: every public symbol is documented with its threading contract (VIS-2)".
  - `vis2_contract.py`, on Verifier A's file list plus `Nodes/FloatRange.swift`: exit 0, 105 lines, every one `[ok]`, no other line.
  - `vis2_scan.py`: "undocumented public declarations: 0".
  - Verifier B's `vis2_decide`, every package of the batch: exit 0; each of the 13 packages (WP-513, WP-514, WP-515, WP-516, WP-525, WP-526, WP-527, WP-529, WP-530, WP-531a, WP-532, WP-539, WP-612) "0 failing (V1 0, V2 0, V3 0)".
- **A-NB3** was fixed by WP-905b. `Docs/Numerics/currency-2026-11.md`, "Second pass of 2026-11-21", has these rows:
  - row 10, "One-shot convolution, correlation | Searched with row 1 | … | Current";
  - row 11, "Autocorrelation | Searched with row 10 | Wiener–Khinchin with zero-padding is the method in use |
    Current".
- **CR-VA-4** is filed as `Docs/Process/changes/CR-033.md`, whose status is "Proposed".

### STG-1

The figures of the nodes and of the steps, as the tests assert them now. Line numbers are those of today's files.

| Package | Stage | Latency | Settling time | Asserted by |
|---|---|---|---|---|
| WP-515 | `Autocorrelation` | 0 | `window` values | `AutocorrelationStepTests.swift:296` (window 192: 0 and 192) |
| WP-516 | `Convolve` | 0 | K − 1 samples | `ConvolveStageTests.theStageAddsNoLatencyAndSettlesInItsLengthLessOne()`, line 168 (31 and 300 taps, `.automatic`, `.partitioned`, `.direct`; the output settled K − 1 samples after a change) |
| WP-525 | `OnsetStrength` | 0 | `lag` frames | `OnsetStrengthTests.swift:280` (lag 3: 0 and 3) |
| WP-526 | `Tempogram(.autocorrelation)` | causal 0; centred `window − ⌊window/2⌋ − 1` | `window` less the latency | `TempogramTests.swift:295` (centred: `ahead` and `window − ahead`) |
| WP-527 | `Tempogram(.fourier)` | as WP-526 | as WP-526 | `TempogramTests.swift:298` (causal: 0 and `window`) |
| WP-531a | `HarmonicPercussive` | causal 0; centred (timeKernel − 1)/2 frames | timeKernel − 1 frames less the latency | `HarmonicPercussiveTests.swift:121` (the node: 8 and 8); the step's loop at :123 (kernel 17: causal 0 and 16, centred 8 and 8) |
| WP-532 | `HPSS` | frame − hop + look-ahead · hop samples | the sum of its steps' | latency `HPSSTests.swift:112` and `:118`; settling `HPSSTests.theRecipeSettlesInItsFramesAndItsTimeKernel(alignment:)`, line 145 |

`HPSS` 1 024/256 with kernels of 17 settles in these node figures:

- causal: [512, 16, 4], which is 5 632 samples;
- centred: [1 024, 8, 4], which is 4 096 samples.

What the test printed in the second implementer's Debug run:

- "measured D12: HPSS 1 024 / 256, kernels 17, causal: settling [512, 16, 4] → 5632 samples beyond a latency of 768;
  the largest difference before, 0.26883894 of the peak";
- for centred: "[1024, 8, 4] → 4096 samples beyond a latency of 2816 …, 0.23309436 of the peak".

The figure is an upper bound ("For the owner" 21).

### Lens N: tolerances

The package's tests hold one tolerance: `OfflineSeparationTests.swift:211` (`:198` at 70e1fb6). The three components
add up to the magnitudes within 10⁻⁶ of the frame maximum. `git log -L198,198:…` shows 5296abf alone.

Every other comparison of the package is exact. With today's lines (+13 against 70e1fb6, from D3's `StockMedian` at
line 50):

- the GPU's medians against the CPU lanes and the sort oracle, bit for bit (`:179–180`);
- the components and masks on either side (`:199`, `:215`);
- the hard components (`:218`);
- the stream against the offline separation (`:232`);
- the side taken and its result (`:99`, `:154`, `:156`, `:160`).

This cycle loosens none of them. The tests it adds:

- **D3's** are exact: parameter and reason compared as strings, and medians against `MedianOracle` bit for bit.
- **D8's** `subnormalMediansGetTheShareOfTheDefinition(power:)` is exact (½ and 0).
- **D8's** `theMarginMultipliesTheRatio()` holds masks and components within `.absolute(1e-6)` (`:375`, `:376`, `:381`).
  The reason: the soft mask of power 2 is computed in single precision, ratio first, and the definition's shares (⅕,
  ⅒, 1⁄17 …) are not floats. 10⁻⁶ is about 8 units in the last place near 1.

**A-NB17:** "WP-612 is ahead of WP-611d, which is `Implementing` and waits for the reference devices; `.automatic`
ships the initial `medianGPU` of 2²⁴ (`Implementation.swift:93`). The ledger is the integrator's."

### The range

**D0.6** was measured by the first implementer at 07:03–07:04, in Debug and in Release alike, with
`TransformOnsetProbe`:

- the onset per length is the table of CR-040 item 1 (part 5);
- q = 65: the inverse at 1 310 720 and 1 966 080 points. Forward noise fails from 2⁶⁷ on; an impulse at 2⁷⁶, at the
  lengths f · 2ⁿ from 384 on;
- the simulator answered "setup 2^24 granted".

So D2.3's bound stays 2²⁴. Since q ≥ 60, the rule of D5's and D6's Numbers was applied: their constants stand as the
brief gives them (`ZTD_PARTITIONED_INPUT` 30, `ZTD_PARTITIONED_TAPS` 20, `FloatScaling.band` 40). In the D6 run
(09:41–09:49) the probe ran again: "onset q=65", "setup 2^24 granted", and the 64 lines unchanged. It was then deleted.

**D0.7 hashes** (411 lines: 45 partitioned, 132 one-shot, 234 pipeline; Debug and Release sorted identically):

| When | Whose run | Changed lines against D0.7 | Note |
|---|---|---|---|
| after D4 | first | 0 | |
| after D5 | first | 0 | Debug and Release |
| after D6 | first | 1 | `stft-inverse-denormal 624d6e138d45be5a` → `279c66bd00bb8e05`, the same in both configurations |
| after D7 | first | that one line only | |
| after D8 | first | that one line only | `HarmonicPercussive` and `HPSS` keep D0.7's lines |

The D6 line moves for this reason:

- Its fixture is 64·2⁻¹⁴⁹. Its products with the window, held times 2^−c by `OverlapAdder`'s head-room, are subnormal,
  and the head-room drops their bits. The brief's own condition ("exact while the product … stays a normal number")
  excludes this fixture.
- The first implementer confirmed it with spec d6-headroom-hash (head-room 0): the D0.7 value came back.

The D8 lines stay because the probes use margins of 1 and normal medians, and their denormal fixtures lie under the
floor. So the new lines the brief expected after D8 do not occur on the probes' fixtures, and none is recorded.

**D14.4's last run of the probes** was the second implementer's, 13:26:57–13:29:07 (`s2-probes.txt`):

- PartitionedHashProbe: "✔ Test run with 1 test in 1 suite passed after 0.287 seconds".
- OrdinaryPathHashProbe: "✔ … 2 tests in 1 suite passed after 5.912 seconds" in Debug; likewise in Release.
- 411 lines each. "Debug: 411 lines; diff against D0.7: 2 changed lines" (the one line, old and new), and the same in
  Release.
- 0 changed lines against the runs after D8 and after D14; Debug equals Release.
- Both probes deleted again; no probe is in `Tests/`.

### The inversion bounds

D9's tests print 34 "bound …" lines: 10 fixtures × `subsample-4`, `decimate-4` and `function-4`, plus 4 coefficient
rows. Each of the second implementer's six full runs (three Debug, three Release) printed the same 34 lines. They are
identical to CR-040 item 9's code block (part 5) and to the first implementer's `d9-bound-lines.txt` (sorted, the diff
empty).

- Every ratio is below 1: the largest is 0.5033 (`coefficients-13/speech`), and the tonal rows lie between 0.011 and
  0.317.
- `Decimate`'s tone plus noise: 3.62·10⁻² against a bound of 0.818.

### The backlog (36 items)

| Item | Outcome |
|---|---|
| A-NB1 | D3, fixed |
| A-NB2 | D10, recorded and asserted (CR-040 item 10) |
| A-NB3 | already fixed (WP-905b) |
| A-NB4 | D3, fixed |
| A-NB5 | D2.2, fixed |
| A-NB6 | D8 with D7's bound, fixed |
| A-NB7 | D9.1, `BandlimitedInterpolation` deleted |
| A-NB8 | D9.3, fixed |
| A-NB9 | D3, fixed |
| A-NB10 | D9.3 and D9.5, fixed |
| A-NB11 | D9.6, fixed |
| A-NB12 | D2.4 and D9.1, fixed; its VIS-2 part already fixed |
| A-NB13 | D2.4, fixed |
| A-NB14 | D3, fixed |
| A-NB15 | D3, fixed |
| A-NB16 | left, D13 step 1: the test hooks stay `internal`, reached through `@testable`, VIS-1's convention for the whole tree ("For the owner" 19) |
| A-NB17 | the line above |
| A-NB18 | D3, fixed |
| A-NB19 | D6, fixed |
| A-NB20 | D2.3, fixed |
| A-NB21 | D1, fixed |
| A-NB22 | D2.3, fixed |
| A-NB23 | the note under CR-023 item 11; the owner's |
| BL-1 | CR-040 item 12 and the note under CR-023 item 12 |
| BL-2 | the note under CR-023 item 16 |
| BL-3 | D7 (CR-040 item 5) |
| BL-4 | D8 step 3 (the tie documented; the exact product) |
| BL-5 | D13: `RhythmSeparationBenchmarkTests`, 18 rows (part 3), no baseline |
| BL-7 | D13, fixed; both lines covered (part 3) |
| BL-8 | D10, CR-040 item 11 (wording) |
| BL-9 | measured, not changed: 9/3 = 1.516 and 81/3 = 2.183. Both are within 13.5, so `vDSP_vswmax` is not O(bands · maxSize); no F-m5b-1 |
| BL-10 | D3, fixed |
| BL-11 | D2.2, fixed |
| BL-12 | D13, fixed |
| BL-13 | D9.6, fixed |
| BL-14 | D2.3, fixed |

BL-9's figures are the first implementer's D13 Release medians (10:57–11:04). The least of each pair gives 1.516 and
2.182. The sentence is in `onset-strength.md`.

## 3. Gates and totals

Every figure in this part comes from the second implementer's runs after its last edit (13:10). The exceptions are
D0's figures, which are the first implementer's (06:24–07:03), and BL-5's rows.

### The gates of D14.4

Each final line is exact. D0's line is the same unless the third column says otherwise. All exited 0.

| Gate | When (2026-11-30) | Final line |
|---|---|---|
| `Scripts/lint-bans.sh` | 13:36:13–13:36:18 | "lint-bans: clean (parts 1, 2, 3, 4; 626 files)" (D0: 623 files) |
| `Scripts/check-dependency-graph.sh` | 14:14:19–14:14:20 | "check-dependency-graph: the graph equals §4.2 (10 targets, 3 products, sources scanned)" |
| `Scripts/api-digest.sh --check` | 14:14:20–14:15:08 | "api-digest: ZTronDSPUI references public symbols only" (the digest below) |
| `Scripts/compile-fixtures.sh --build` | 14:15:08–14:16:07 | "compile-fixtures: 8 valid fixtures compile, 141 invalid fixtures fail with their sentences" |
| `Scripts/order-matrix.sh --check` | 14:16:07–14:16:12 | "order-matrix: 57 stages on 21 domains, 142 cells accepted; the committed matrix is current" |
| `Scripts/golden.sh --check` | 14:16:12 | "golden: 11 golden MATLAB scripts pass the static check (Scripts/lib/matlab_check.py, MAT-2)"; `git diff --stat -- Tests/Golden` is empty: 0 lines |
| `Scripts/golden.sh --octave` | 14:16:12–14:16:23 | "golden: 11 of 11 golden MATLAB scripts ran under GNU Octave as they draw" |
| `Scripts/check-function-effects.sh` | 14:16:23–14:17:35 | "function effects: all checks passed" |
| `Scripts/check-registers.sh` | 13:36:18 | "registers: 24 rows, 53 ALG packages, 52 notes (0 supplementary), 213 tests and 143 files checked: OK" (D0: 140 files; the new cells name three more paths) |
| `Scripts/ledger.sh --check` | 14:17:35 | "ledger: 293 rows, consistent with §12 and §11" |
| `Scripts/tests/run-all.sh` | 13:36:18–13:44:53 | "run-all: every self-test passed (1347 checks in 20 suites, 2 skipped: see above)" |
| `extension_guide.py --check` | 13:33:35 | "extension-guide: ExtensionGuide.md is what its template makes (40 blocks of compiled code)" |
| `Scripts/external-parity.sh` | 13:33:35–13:34:54 | "external-parity: passed" |
| `gallery.sh build` | 14:20:35–14:20:40 | "** TEST BUILD SUCCEEDED **" |
| `Scripts/docs.sh --audit` | 14:14:17–14:14:19 | "docs: every public symbol is documented with its threading contract (VIS-2)" (D0 the same) |
| D11's scanners: `vis2_contract.py`; `vis2_scan.py`; `vis2_decide` | 14:20:40–14:20:41 | exit 0, 105 lines, every one `[ok]`, no other line; "undocumented public declarations: 0"; exit 0; each of the 13 packages (WP-513, WP-514, WP-515, WP-516, WP-525, WP-526, WP-527, WP-529, WP-530, WP-531a, WP-532, WP-539, WP-612) "0 failing (V1 0, V2 0, V3 0)" |
| `Scripts/check-perf-annotations.sh` | 14:17:35–14:18:51 | "perf annotations: all checks passed" |
| `Scripts/check-disassembly.sh` | 14:18:51–14:20:35 | "check-disassembly: all checks passed (25 callers, no call inside a loop)" |

`grep -rn MaskStrategy ExternalParity Examples`: 0 lines.

### The tests per target

`Scripts/xc.sh test`, every target, three times in Debug and then three times in Release (`d14-tests.sh`):

- Debug: 13:44:53–13:49:43, 13:49:43–13:54:49 and 13:54:50–13:59:48;
- Release: 13:59:48–14:02:21, 14:02:21–14:03:09 and 14:03:09–14:03:57.

D0's counts were the same in Debug and in Release.

| Target | D0 | After | Debug 1, 2, 3 | Release 1, 2, 3 |
|---|---|---|---|---|
| ZTronDSPUITests | 278 tests / 19 suites | 278 / 19 | passed, passed, passed | passed ×3 |
| ZTronDSPTests | 20 / 5 | 20 / 5 | passed ×3 | passed ×3 |
| ZTronDSPTestingTests | 55 / 8 (3 known issues) | 58 / 8 (3 known issues) | passed ×3 | passed ×3 |
| ZTronDSPMetalTests | 119 / 12 | 120 / 12 | passed ×3 | passed ×3 |
| ZTronDSPIOTests | 134 / 13 | 134 / 13 | passed ×3 | passed ×3 |
| ZTronDSPDesignTests | 437 / 47 | 437 / 47 | passed ×3 | passed ×3 |
| ZTronDSPCoreTests | 574 / 64 | 578 / 65 | passed, **failed (1 issue, flaky, below)**, passed | passed ×3 |
| ZTronDSPAnalysisTests | 447 / 42 | 521 / 44 | passed ×3 (151.5, 161.1, 157.1 s) | passed ×3 (12.7, 12.6, 12.6 s) |
| CZTronDSPTests | 235 / 31 | 239 / 31 | passed ×3 (25.6, 26.3, 25.1 s) | passed ×3 (5.7, 5.8, 5.7 s) |
| All | 2 299 | 2 385 | "** TEST EXECUTE SUCCEEDED **", "FAILED", "SUCCEEDED" | "SUCCEEDED" ×3 |

**`ZTronDSPCoreTests` three times in a row in Debug.** Because of the flaky test of Debug run 2 (below), `ZTronDSPCoreTests` ran alone three more times in a row in Debug after the six runs (`s2-after.sh`, 14:22:04–14:22:49). Each printed "Test run with 578 tests in 65 suites passed" and "** TEST EXECUTE SUCCEEDED **"; the three took 9.577, 9.581 and 9.502 s.

**Added:**

- Analysis: +74 tests and two suites, `FullAnalysisRetirementTests` and `RhythmSeparationBenchmarkTests`;
- Core: +4 tests and the suite `StageValidationRangeTests`;
- C: +4; Testing: +3; Metal: +1.

**Deleted:** no test. The probes were never part of D0's counts, and `BandlimitedInterpolation` had no test.

**Added and changed, by file:**

- `CZTronDSPTests/PartitionedKernelTests.swift`: added theSpectraOfLargeTapsAreReportedAsTheyAre(), fullScaleInputIsConvolvedWithoutOverflow(partition:block:), fullScaleTapsAreConvolvedWithoutOverflow(), aResultBeyondTheRangeIsTheLargestFloat(); changed processingIsAllocationFree().
- `ZTronDSPAnalysisTests/AutocorrelationStepTests.swift`: added largeFramesGiveTheirLagsByEveryNormalisation(normalization:), theCoefficientsAreTheSameForEveryPowerOfTwo(j:), aFloorBeyondSinglePrecisionIsRefused(); changed theNodeRunsWithoutAllocating().
- `ZTronDSPAnalysisTests/ConvolutionTests.swift`: added theFFTMethodRefusesALongerTransformThanItTakes(), aNonFiniteValueIsRefusedBeforeAnyWork(strategy:), fullScaleOperandsGiveTheSameFiniteResultByEveryMethod(strategy:), aResultBeyondSinglePrecisionIsTheLargestFloat(), anOperandThatIsZeroEverywhereGivesZerosAndNoTransform(strategy:), theResultFollowsAPowerOfTwoOfTheInputExactly(j:), aResultLongerThanCanBeComputedInOnePieceIsRefused(), aPartitionedKernelThatCannotBeHadIsReported(); changed theModesCutTheFullResult().
- `ZTronDSPAnalysisTests/ConvolveStageTests.swift`: added aFullScaleStreamEqualsTheOneShotConvolution(strategy:), theStageAddsNoLatencyAndSettlesInItsLengthLessOne(), aRateNoKernelCanCountIsRefusedOnEveryPath().
- `ZTronDSPAnalysisTests/CorrelationTests.swift`: added pastTheLongestTransformTheLagsComeFromThePartitionedCorrelation(), aNonFiniteValueIsRefusedByEveryNormalisation(normalization:), fullScaleOperandsGiveFiniteCorrelations(normalization:strategy:), fullScaleSignalsGiveFiniteAutocorrelations(normalization:strategy:), theCoefficientIsTheSameForEveryPowerOfTwo(j:); changed theTransformOfAnAutocorrelationPadsByRule().
- `ZTronDSPAnalysisTests/DecimateInversionTests.swift`: changed aBandLimitedFixturePasses(), anAliasingFixtureFailsWithTheAliasedEnergyWithinOneDecibel(inBand:above:), aFactorOfOneIsNoStage().
- `ZTronDSPAnalysisTests/FullAnalysisRetirementTests.swift`: added aRetiredPlanOfTheStockFullAnalysisIsFreedOffTheThreadThatRanIt().
- `ZTronDSPAnalysisTests/HPSSTests.swift`: added theRecipeSettlesInItsFramesAndItsTimeKernel(alignment:), aFrameLongerThanATransformIsRefusedWhenAttached(), aLargeSignalComesBackAsItsScaledCopy(alignment:); changed theRecipeRunsWithoutAllocating().
- `ZTronDSPAnalysisTests/HarmonicPercussiveTests.swift`: added marginsAndFloorsBeyondSinglePrecisionAreRefused(alignment:), aLargeSignalIsSeparatedAsItsScaledCopy(scale:), theMarginMultipliesTheRatio(); changed theLookAheadIsLatencyAndFramesKeepTheirTimes(), theNodeRunsWithoutAllocating().
- `ZTronDSPAnalysisTests/InverseSTFTTests.swift`: added aRoundTripOfALargeSignalIsTheScaledRoundTrip(scale:), aSpectrumBeyondTheRangeGivesFiniteSamples(); changed theNodeRunsWithoutAllocating().
- `ZTronDSPAnalysisTests/InversionTests.swift`: added aDecibelReportIsRefusedWhereTheStageIs(), theRateReportsRefuseWhatNoStageTakes(factor:phase:), theUpsamplingReportChecksItsRate(), aStretchNoBufferHoldsIsRefused(), aCoefficientReportIsRefusedWhereTheStageIs(), aReportOfValuesThatAreNotFiniteIsRefused(), subsampleIsUndoneByItsInterpolator(), upsampleIsUndoneBySubsample(), theRateReportsBoundWhatTheyMeasure(fixture:), aSignalTheFiltersDoNotReachThroughIsReported(factor:), aSignalBelowTheStateFloorIsReported(amplitude:), aCoefficientReportBoundsTheLargestErrorOfAFrame(count:), theHeadRoomOfALogSpectrumIsANumber(), theFloorIsHeldAgainstTheLargestPartOfItsFrame(), aRoundTripThatLeavesTheRangeIsReportedWithFiniteNumbers(), aMeasurementOfValuesThatAreNotNumbersIsFinite(), everyQuantityOfAReportIsFinite(); changed theReportOfAnExactPairIsExact(), aBandLimitedFixturePassesTheSamplingTheorem(), anAliasingFixtureFailsWithTheAliasedEnergyWithinOneDecibel(inBand:above:), theComplexCepstrumInvertsAndTheOthersDoNot(), cepstralCoefficientsInvertAtFullRank().
- `ZTronDSPAnalysisTests/OfflineSeparationTests.swift`: added offlineMarginsAndFloorsBeyondSinglePrecisionAreRefused(), theMarginMultipliesTheRatio(), subnormalMediansGetTheShareOfTheDefinition(power:), magnitudesThatAreNotFiniteOrAreNegativeAreRefusedOnEverySide(median:), theBinsAreBoundedAlikeOnEverySide(median:), everyOfflineMedianRefusesTheSameInputs(median:); changed whatMakesNoSeparationIsRefused().
- `ZTronDSPAnalysisTests/OnsetStrengthTests.swift`: added aRiseBeyondTheRangeOfASumIsStillAValue(), aFloorBeyondSinglePrecisionIsRefusedAndOneInsideItWorks(); changed aLevelThatIsNotFiniteNeverGivesAValueThatIsNot(), theNodeRunsWithoutAllocating().
- `ZTronDSPAnalysisTests/RhythmSeparationBenchmarkTests.swift`: added theBatchIsBenchmarked().
- `ZTronDSPAnalysisTests/RhythmSeparationStabilityTests.swift`: added theFrameNodesHoldTheStressSignalsAtTheTopOfTheRange().
- `ZTronDSPAnalysisTests/STFTTests.swift`: added theBinsFollowAPowerOfTwoOfTheSignalExactly(j:), aFullScaleSignalGivesFiniteBins(); changed theNodeRunsWithoutAllocating().
- `ZTronDSPAnalysisTests/SeparationMaskTests.swift`: added aPowerBeyondSinglePrecisionIsRefused(), aStrategyThatCannotMakeAMaskIsRefusedWhenAttached(), aStrategyMayAllocateWhenItMakesItsMask(), makingAMaskRefusesASpectrumItCannotHold(), theMarginMultipliesTheRatio(), subnormalMediansGetTheShareOfTheDefinition(power:), everyShareIsTheDefinitionInDoublePrecision(power:), theHardMaskComparesTheExactProduct(); changed theSoftMaskIsAShareOfPowers(), theHardMaskIsTheLimitOfTheSoftOne(), whereNeitherMedianReachesTheFloorBothMasksAreZero(), noShareIsEverNotANumber().
- `ZTronDSPAnalysisTests/SpectralCentroidTests.swift`: added aFloorBeyondSinglePrecisionIsRefused().
- `ZTronDSPAnalysisTests/TempogramTests.swift`: added aTempogramDoesNotDependOnTheScaleOfItsCurve(method:alignment:), aFloorBeyondSinglePrecisionIsRefused(), aFeatureRateWithoutTemposIsNamed(); changed theNodesRunWithoutAllocating().
- `ZTronDSPAnalysisTests/TransformTests.swift`: added theBackendAndThePlansTakeAtMostTwoToTheTwentyFour(), theTransformHoldsInputsOfTwoToTheSixtyAtEveryLength().
- `ZTronDSPAnalysisTests/ValueStepTests.swift`: added decibelParametersBeyondSinglePrecisionAreRefused(), theMagnitudeOfABinPastTheSquaresIsItsMagnitude(), aLargeSpectrumHasFiniteMagnitudesAndPowers(); changed theNodesRunWithoutAllocating().
- `ZTronDSPCoreTests/StatefulToolkitTests.swift`: added fullScaleFramesAreOverlapAddedWithoutOverflow(), anOutputBeyondTheRangeIsTheLargestFloat().
- `ZTronDSPCoreTests/ToolkitTests.swift`: added aDoubleIsUsedInSinglePrecisionOnlyWhereItFits(value:accepted:), theLongestTransformIsTwoToTheTwentyFour().
- `ZTronDSPMetalTests/MetalMedianFilterTests.swift`: added aColumnLongerThanALaneIsRefused().
- `ZTronDSPTestingTests/MedianOracleTests.swift`: added theReflectionHoldsAtTheEndsOfInt(), aKernelTheLanesDoNotTakeGivesNothing(), theMedianOfNothingIsZero(); changed theMedianIsTheMiddleOfTheSortedValues().
- `ExternalParity/Tests/ExtensionGuideTests/DesignExampleTests.swift`, outside the package's test targets: changed
  theReportStatesTheConditionAndMeasuresTheRoundTrip(), lines 197 and 210 (part 1).

Beyond the tests, the self-test `Scripts/tests/test-check-perf-annotations.sh` (line 41) and the compile fixture
`OrderRulesOfConvolutionRhythmAndSeparation.swift` (lines 172–176) changed (part 1).

`FullAnalysisAuditTests.swift` changes a helper only: `fullAnalysis(into:probe:component:)`. `Support.swift` gains
`madeNodes` and `AllocationSeam`.

### Tests seen flaky

**`ZTronDSPCoreTests/AlignedBufferTests/storageIsFreedWithTheBuffer()`** (`StorageAndDomainTests.swift:95`). Neither
the file nor `AlignedBuffer` has changed since 9c4b6f0.

- It failed once, in Debug run 2, after 2.999 s: "releasing the buffer frees its storage: 4 allocation(s) of 8016472
  byte(s), 3 deallocation(s)".
- It passed in Debug runs 1 and 3 and in all three Release runs.
- Run alone in Debug after the six runs, twice in a row (`s2-after.sh`, 14:21:03–14:22:04), it passed both times. Each run printed "Test run with 1 test in 1 suite passed after 0.001 seconds." and "** TEST EXECUTE SUCCEEDED **". `ZTronDSPCoreTests` whole then passed three times in a row (above, after the totals).
- The same failure, with the same figures, is in fix-m5a's D0 Debug log and in fix-m1's `d9-mutA` log. fix-m5a's
  report lists it under "Tests seen flaky".

### COV-3

D0.2 again (`ZTD_CI_CHANGED_FILES=touched-after.txt Scripts/ci.sh --gate 5 --gate 6`, 14:03:57–14:14:17): "ci: no gate
failed". The file list is D0's `touched.txt` plus `Nodes/FloatRange.swift` and `Steps/InverseSTFT.swift`, 34 files.
The aggregate went from 99.72 % (26 456 of 26 531 lines) at D0 to 99.71 % (27 212 of 27 290) after.

| File | D0 | After | Gate |
|---|---|---|---|
| `ZTronDSPCore/Toolkit/StageValidation.swift` | 98.21 % (55 of 56 lines) | 98.72 % (77 of 78 lines) | ok |
| `ZTronDSPCore/Toolkit/Padding.swift` | 100.00 % (50 of 50 lines) | 100.00 % (50 of 50 lines) | ok |
| `ZTronDSPCore/Toolkit/OverlapAdder.swift` | 100.00 % (56 of 56 lines) | 100.00 % (73 of 73 lines) | ok |
| `ZTronDSPDesign/Stages/Convolve.swift` | 100.00 % (41 of 41 lines) | 100.00 % (52 of 52 lines) | ok |
| `ZTronDSPTesting/MedianOracle.swift` | outside the denominator (COV-6) | outside the denominator (COV-6) |  |
| `ZTronDSPMetal/Compute/MetalMedianFilter.swift` | 100.00 % (54 of 54 lines) | 100.00 % (58 of 58 lines) | ok |
| `CZTronDSP/ztd_partitioned.c` | 100.00 % (225 of 225 lines) | 100.00 % (361 of 361 lines) | ok |
| `ZTronDSPAnalysis/Steps/OnsetStrength.swift` | 100.00 % (35 of 35 lines) | 100.00 % (35 of 35 lines) | ok |
| `ZTronDSPAnalysis/Steps/Autocorrelation.swift` | 100.00 % (52 of 52 lines) | 100.00 % (53 of 53 lines) | ok |
| `ZTronDSPAnalysis/Steps/SpectralCentroid.swift` | 100.00 % (62 of 62 lines) | 100.00 % (63 of 63 lines) | ok |
| `ZTronDSPAnalysis/Steps/SpectralValues.swift` | 100.00 % (93 of 93 lines) | 100.00 % (103 of 103 lines) | ok |
| `ZTronDSPAnalysis/Steps/HarmonicPercussive.swift` | 100.00 % (88 of 88 lines) | 100.00 % (96 of 96 lines) | ok |
| `ZTronDSPAnalysis/Steps/Tempogram.swift` | 100.00 % (59 of 59 lines) | 100.00 % (59 of 59 lines) | ok |
| `ZTronDSPAnalysis/Recipes/HPSS.swift` | 100.00 % (20 of 20 lines) | 100.00 % (20 of 20 lines) | ok |
| `ZTronDSPAnalysis/Separation/MaskStrategy.swift` | 100.00 % (51 of 51 lines) | 100.00 % (89 of 89 lines) | ok |
| `ZTronDSPAnalysis/Separation/OfflineSeparation.swift` | 100.00 % (61 of 61 lines) | 100.00 % (68 of 68 lines) | ok |
| `ZTronDSPAnalysis/Separation/MedianStrategy.swift` | 100.00 % (115 of 115 lines) | 100.00 % (129 of 129 lines) | ok |
| `ZTronDSPAnalysis/Correlation/Convolution.swift` | 98.56 % (137 of 139 lines) | 100.00 % (164 of 164 lines) | ok |
| `ZTronDSPAnalysis/Correlation/Correlation.swift` | 100.00 % (86 of 86 lines) | 100.00 % (126 of 126 lines) | ok |
| `ZTronDSPAnalysis/Nodes/WienerKhinchin.swift` | 100.00 % (35 of 35 lines) | 100.00 % (44 of 44 lines) | ok |
| `ZTronDSPAnalysis/Nodes/AutocorrelationNode.swift` | 100.00 % (86 of 86 lines) | 100.00 % (91 of 91 lines) | ok |
| `ZTronDSPAnalysis/Nodes/STFTNode.swift` | 100.00 % (66 of 66 lines) | 100.00 % (79 of 79 lines) | ok |
| `ZTronDSPAnalysis/Nodes/InverseSTFTNode.swift` | 100.00 % (60 of 60 lines) | 100.00 % (71 of 71 lines) | ok |
| `ZTronDSPAnalysis/Nodes/SpectralValueNode.swift` | 100.00 % (42 of 42 lines) | 100.00 % (45 of 45 lines) | ok |
| `ZTronDSPAnalysis/Nodes/OnsetStrengthNode.swift` | 100.00 % (66 of 66 lines) | 100.00 % (79 of 79 lines) | ok |
| `ZTronDSPAnalysis/Nodes/TempogramNodes.swift` | 100.00 % (142 of 142 lines) | 100.00 % (173 of 173 lines) | ok |
| `ZTronDSPAnalysis/Nodes/HarmonicPercussiveNode.swift` | 100.00 % (118 of 118 lines) | 100.00 % (112 of 112 lines) | ok |
| `ZTronDSPAnalysis/Transform/FFTBackend.swift` | 100.00 % (23 of 23 lines) | 100.00 % (26 of 26 lines) | ok |
| `ZTronDSPAnalysis/Inversion/RateInversions.swift` | 100.00 % (102 of 102 lines) | 100.00 % (291 of 291 lines) | ok |
| `ZTronDSPAnalysis/Inversion/StageInversions.swift` | 100.00 % (195 of 195 lines) | 98.56 % (206 of 209 lines) | ok |
| `ZTronDSPAnalysis/Inversion/DecimateInversion.swift` | 100.00 % (77 of 77 lines) | 100.00 % (105 of 105 lines) | ok |
| `ZTronDSPAnalysis/Inversion/InversionReport.swift` | 100.00 % (124 of 124 lines) | 100.00 % (166 of 166 lines) | ok |
| `ZTronDSPAnalysis/Nodes/FloatRange.swift` | new file | 100.00 % (70 of 70 lines) | ok |
| `ZTronDSPAnalysis/Steps/InverseSTFT.swift` | not in D0's list | 100.00 % (70 of 70 lines) | ok |

The gate's aggregate line: "coverage-gate: aggregate 99.71 % (27212 of 27290 lines), needs 97.50 %: ok".

Every file is at 97.5 % or more. The lines left uncovered:

- **`StageInversions.swift`, lines 168–170.** They are the guard of `CepstralCoefficients.inversionConditions` for a
  report with no frame, written in 5296abf. At 70e1fb6, `InversionTests.swift:312` reached it: a report without
  `after:`. D2.5's first line, which lowers the stage where it stands, now refuses that report first, as attaching the
  stage does.
- **`StageValidation.swift`, line 43:** `throw error.inStage(context.path)`, the rethrow of an error of
  `frequency.hertz` other than `invalidParameter`. It is the line D0 left uncovered too (55 of 56); this cycle moved it
  from line 40.

`Correlation/Convolution.swift` is at 100 % (164 of 164), so both lines of BL-7 are covered. `xccov` lists
`ztd_partitioned.c`: 100.00 %, 361 of 361 lines. `MedianOracle.swift` is outside the denominator (COV-6), as at D0.

### Benchmarks (D14.5)

Release, `bench-filters.txt` (`CZTronDSPTests/PartitionedKernelTests`, `ZTronDSPAnalysisTests/FullAnalysisAuditTests`).
Each row is the best of 6 launches, in ns, with the median in brackets. The runner is "Mac15,5 · Apple M3 · 8 cores".

| Workload | D0 (07:01–07:03) | Run 1 (13:29:07–13:31:34) | Run 2 (–13:32:35) | Run 3 (–13:33:35) | Limit |
|---|---|---|---|---|---|
| `kernel.fir.2001-taps.512`, the control | 24 870.0 (24 932.5) | 24 855.8 (24 920.0), −0.06 % | 24 860.0 (24 921.7), −0.04 % | 24 854.2 (24 916.7), −0.06 % | control |
| `kernel.partitioned.2001-taps.partition-512.480` | 7 950.0 (7 970.0) | 8 506.7 (8 535.0), **+7.00 %** | 8 529.2 (8 561.7), **+7.29 %** | 8 515.0 (8 540.0), **+7.11 %** | 5 % |
| `kernel.partitioned.2001-taps.partition-512.512` | 2 319.2 (2 321.7) | 2 461.7 (2 466.7), **+6.14 %** | 2 295.0 (2 466.7), −1.04 % | 2 294.2 (2 298.3), −1.08 % | 5 % |
| stock full analysis (§10.4), one block of 512 frames | 78 418.1 | 79 310.2, +1.14 % | 79 693.8, +1.63 % | 79 307.4, +1.13 % | 3 % |

`….480` is above its limit in all three runs; part 4 names D5.

**WP-541, the cost per block.** The line "measured WP-541" is printed by the audit in a Release test run. D0's figure
comes from D0.1's Release run of every target:

| Run | Processor time of 10 000 blocks | Per block | Against D0 | Share of audio time |
|---|---|---|---|---|
| D0 (06:29–06:32) | 0.866270875 s | 86.6 µs | — | 0.00812 |
| Release run 1 | 1.018390875 s | 101.8 µs | +17.6 % | 0.00955 |
| Release run 2 | 1.087035542 s | 108.7 µs | +25.5 % | 0.01019 |
| Release run 3 | 1.061310458 s | 106.1 µs | +22.5 % | 0.01005 |
| Alone 1 (Release, 14:22:49–14:24:46) | 0.793558042 s | 79.4 µs | −8.4 % (not like for like: D0 has no run alone) | 0.00744 |
| Alone 2 (Release, 14:24:46–14:25:01) | 0.804335375 s | 80.4 µs | −7.1 % (not like for like: D0 has no run alone) | 0.00754 |

- Each run audited "0 allocation(s) of 0 byte(s), 0 deallocation(s)", and the audits of WP-541 pass in Release.
- Every figure is below the verifier's 143 µs per block and far below §10.4's budget of 0.10 of audio time.
- The figure of the three Release full runs is above 3 % of D0's in all three.

The same line also came out of the first implementer's Release runs between the decisions, each of a part of the
targets:

- D4: 92.4 µs;
- D5: 88.3;
- D6: 89.4;
- D8: 85.9;
- D9: 101.0;
- D12 (five suites): 79.9 µs.

So, with every decision from D4 to D12 in the tree, the figure lay between 79.9 and 101.0 µs. What it measures is the
processor time of one thread while the other targets' tests run beside it.

The benchmark harness measures the same pipeline one test at a time. Its figure is within 3 % in all three runs: +1.14,
+1.63 and +1.13 %. With nothing beside it, `FullAnalysisAuditTests` ran alone twice more in Release (`s2-after.sh`, 14:22:49–14:25:01; each "Test run with 2 tests in 1 suite passed" and "** TEST EXECUTE SUCCEEDED **"). The audit printed 0.793558042 s and 0.804335375 s, 79.4 and 80.4 µs per block, each with "0 allocation(s) of 0 byte(s), 0 deallocation(s)" (the two "Alone" rows). D0 has no figure taken alone, so these two are not a before-and-after pair. They lie 8.4 and 7.1 % below D0's full-run figure, which shows how much the full runs' figure owes to the load beside it. The brief names D6 (one pass over each frame for its exponent) as the likely cost; the
owner decides ("For the owner" 23).

### BL-5's rows (D13), no baseline

These are the first implementer's recorded run: Release, 10:57–11:04, through `Scripts/benchmarks.sh`'s recording
(`bl5.json`). The medians, in ns:

| Workload | Median | Workload | Median |
|---|---|---|---|
| analysis.convolve.1024-255.direct | 10 075.0 | analysis.median-lanes.17-1025 | 3 380 191.7 |
| analysis.convolve.1024-255.fft | 17 108.3 | analysis.median-lanes.31-1025 | 7 699 641.7 |
| analysis.convolve.1024-255.partitioned | 13 050.0 | analysis.mask.soft-2.1025 | 272 575.0 |
| analysis.autocorrelation.2048-512-lag-1024 | 1 639 525.0 | analysis.harmonic-percussive.17-17 | 7 790 391.7 |
| analysis.convolve-stage.31 | 247 700.0 | analysis.harmonic-percussive.offline.17-17 | 6 868 100.0 |
| analysis.convolve-stage.4096 | 659 116.7 | analysis.hpss.2048-512-31-31 | 16 235 283.3 |
| analysis.onset-strength.128 | 942 483.3 | analysis.onset-strength.vswmax.131072-3 | 48 408.3 |
| analysis.tempogram.autocorrelation.384 | 5 424 608.3 | analysis.onset-strength.vswmax.131072-9 | 73 400.0 |
| analysis.tempogram.fourier.384 | 5 442 600.0 | analysis.onset-strength.vswmax.131072-81 | 105 666.7 |

No baseline is written ("For the owner" 22). The suite passes in each of the second implementer's six full runs. Its
figures there are taken under parallel load and are not quoted.

### The digest (D14.4)

`Scripts/api-digest.sh --check` passes (above). The diff of `Docs/API/` against 70e1fb6:

- **`ZTronDSPCore`, added:**
  - `StageValidation.singlePrecision(_:named:)` and `StageValidation.singlePrecision(_:named:in:)` (D1);
  - `DSP.longestTransformLength` (D2.3).
- **`ZTronDSPAnalysis`, added:**
  - the protocol `MaskFunction` and `MaskFunction.mask(_:against:margin:floor:into:count:)`;
  - `MaskStrategy.makeMask(binCount:)`, `SoftMask.makeMask(binCount:)` and `HardMask.makeMask(binCount:)` (D7);
  - `Subsample.inverse`, `Subsample.inversionConditions(in:)`, `Subsample.inversionRoundTrip(in:)`, `Upsample.inverse`,
    `Upsample.inversionConditions(in:)` and `Upsample.inversionRoundTrip(in:)` (D9.1, each `[extends ZTronDSPDesign]`).
- **`ZTronDSPAnalysis`, removed:** `MaskStrategy.mask(_:against:floor:into:count:)`, `SoftMask.mask(…)` and
  `HardMask.mask(…)` (D7).
- **Twelve conformance lines beyond the brief's symbols.** For each of `Subsample` and `Upsample`, the digest has
  `conformance ZTronDSPDesign.X :` `InvertibleStage`, `Swift.Equatable`, `Swift.Hashable`, `Swift.Sendable`,
  `Swift.SendableMetatype` and `ZTronDSPCore.StageValue`. This is how the digest records a type of another module that
  this module extends to a protocol: `Decimate` has the same six lines at 70e1fb6 (`ZTronDSPAnalysis.txt:411–416`).
  They are D9.1's two conformances, written as the digest writes them; no other symbol is behind them.
- **`spec-map.tsv`:** the seven lines check 3 asks for.
  - `MaskFunction` → `CR-040 item 4`.
  - The six members of the two conformances → `INV-1`.
  - The lines of `DSP.inversionReport(ofSubsampling:by:phase:sampleRate:)` and `(ofUpsampling:by:sampleRate:)` now
    name `CR-040 item 9`.
  - No removed symbol had a line.

`--check` printed, among its lines, "api-digest: 10 digests equal the built modules" and "api-digest:
Docs/API/spec-map.tsv lists every public symbol of 10 digests in 722 lines (562 at the specification, 160 at 13 change
requests)". The last `--update` was the first implementer's, in D9's run (10:33–10:44); the check passing today means
that `--update` would write the same files.

### Clean-up (D14.7), 14:28–14:29

- `xcrun simctl shutdown ztdsp-27`: exit 0, and `ztdsp-27` is listed as "Shutdown". No other simulator was touched:
  `d100-cost69-27`, which is not this cycle's, is still booted. `.build/xcode` is kept.
- `.build/tmp`: the 5 213 entries made since 06:21 were deleted. They were the temporary directories of the test runs,
  the lock files of the builds, `fix-m5b/` (its `backup/` already empty) and `fix-m5b-partitioned-head.c`. The 6 692
  older entries are left, `design-fix-m5b/` among them.
- `.build/logs/fix-m5b/` holds the logs, the hash lists and their diffs, `bl5.json`, the scripts and the mutation specs.
  The report quotes them, and nothing there was deleted.
- `.build/vis2` does not exist. The only `__pycache__` outside `.build` is `Tests/Golden/generators/__pycache__`
  (2026-11-29 21:33), with nothing in it written today.
- `git status --short`: 90 entries, the list of part 1.

## 4. What is open

Items that need a decision:

- **Partitioned .480 cost.** `kernel.partitioned.2001-taps.partition-512.480` stays above D14.5's 5 % in all three runs:
  +7.0, +7.3 and +7.1 % on the minimum. D5 is the likely cost:
  - `ztd_partitioned_shift`'s integer pass over each value of a window, for its largest binary exponent;
  - the 480-frame call goes through the head path, which takes its own region's exponent on every call;
  - the branch on the slots' exponents.

  `….512` is within the limit from run 2 on, and the control, fir, is unchanged. The owner decides (D14.5).
- **WP-541's figure.** The cost per block printed by WP-541's audit in the three Release full runs is above 3 % of
  D0's: +17.6, +25.5 and +22.5 %. The benchmark's own measure of the same pipeline is within 3 % (part 3). Run alone
  twice in Release, the audit printed 79.4 and 80.4 µs per block; D0 has no figure taken alone to set them against.
  D6's one pass per frame for its exponent is the decision the brief names. The owner decides ("For the owner" 23).
- **A flaky test, not this cycle's:** `AlignedBufferTests.storageIsFreedWithTheBuffer()` failed once, in Debug run 2.
  It passed alone twice in a row, and `ZTronDSPCoreTests` then passed three times in a row in Debug (part 3).

Nothing else is left undone of D1 … D14.

**Deviations from the brief.** Each is described with its decision in part 2, or in part 1.

- D0.5's filter named `PartitionedStructureTests`, which holds no benchmark. The first implementer used
  `CZTronDSPTests/PartitionedKernelTests` with `FullAnalysisAuditTests`, `.build/logs/fix-m5b/bench-filters.txt`.
- D1: the offline tuple cannot fail a test by itself; the shared check's narrowing does.
- D2.4: the 2²⁸ edge is tested by arithmetic, under the Rules' memory limit.
- D3: kernels of 1 in `theBinsAreBoundedAlikeOnEverySide`.
- D4: the autocorrelation case of the power-of-two property at a floor of 0.
- D5: the head-scaling mutation is seen by `aResultBeyond…` alone. The unreachable guards are kept.
- D6:
  - `vDSP_zvabs` gives NaN, and the detection is by `vDSP_sve`;
  - `recomputeInfiniteMagnitudes` is not annotated (`Double.squareRoot()`);
  - `OnsetStrengthTests` lines 122–128 changed;
  - the band's documentation says 2⁶⁵;
  - the InverseSTFT sentence is in `Steps/InverseSTFT.swift`;
  - `stft-inverse-denormal`'s hash moved;
  - the Tempogram audit takes blocks of 4 096.
- D7: a `prepare` case was needed for step 4 to be seen failing.
- D8:
  - the third branch is kept;
  - the audit of the Rules was added late;
  - the hash lines expected after D8 did not occur.
- D9:
  - the head-room test's 10⁻⁵⁰ case uses the verifier's fixture (942.986… dB), not music (932.1);
  - `InversionTests.swift:247` re-pinned, beyond the brief's list.
- D12: `weak let` for `weak var`; `ztd_fir.c` not mutated.
- D13:
  - the Tempogram rows on 10 s;
  - the HPSS row checks the samples the recipe covers.
- D14:
  - `Scripts/tests/test-check-perf-annotations.sh:41` changed (25 → 27): a self-test outside "What you may edit". The
    two lines the brief adds to `perf-annotated.txt` make it necessary: the one-line rule.
  - `ExternalParity/…/DesignExampleTests.swift` changed at two lines, 197 and 210. That is one over the one-line
    allowance. D9.6 (INV-5: every report with a round trip gains two conditions, as the brief lists) makes PreEmphasis's
    report hold 3 conditions. Left as it was, the external-parity gate fails ("Expectation failed:
    report.conditions.count == 1"), and line 210 fails next. Line 197 is in snippet `report-use`, so
    `Docs/ExtensionGuide.md` was regenerated.
  - Print lines were added, with no assertion or tolerance changed, so that each figure of CR-040 item 1 and of the
    stability notes is printed by its test (D14.2):
    - `ConvolutionTests.fullScaleOperandsGiveTheSameFiniteResultByEveryMethod`;
    - `CorrelationTests`: `expectNear` now returns its distance, and `fullScaleOperandsGiveFiniteCorrelations` and
      `fullScaleSignalsGiveFiniteAutocorrelations` print;
    - `ConvolveStageTests.aFullScaleStreamEqualsTheOneShotConvolution`;
    - `PartitionedKernelTests`: `expectWithinTheBound` returns its distance, and `fullScaleInput…`, `fullScaleTaps…`
      and `aResultBeyond…` print;
    - `InverseSTFTTests.aRoundTripOfALargeSignalIsTheScaledRoundTrip`;
    - `HPSSTests.aLargeSignalComesBackAsItsScaledCopy` ("measured D6 (A-25)").
  - CR-040's sentences changed beyond its two placeholders. Item 9's "(the designer's double-precision model, to be
    replaced by your figures)" became the measured looseness, with the designer's figures kept in parentheses. In
    "What would be reworked", item 1's clamps gain "of a tempogram's segment, of the overlap-add (`OverlapAdder`)",
    because D6 clamps there too.
- **The second implementer:**
  - **Its two edits** (part 1).
  - **Four specs replaced.** d2-third-branch, d2-trap-rates, d2-upsampling-rate and d3-report-checks no longer apply
    to the rewritten `RateInversions.swift`/`Correlation.swift`. They are replaced by `specs2/…-now`, which mutate the
    same checks as now written.
  - **Not repeated:**
    - A-24's trap "before" (the 2⁴⁰ window), which allocates past the machine's memory;
    - d6-headroom-hash, whose filter is the deleted probe;
    - D0, as the integrator asked.

### Seen, not in this cycle

- **Narrowing elsewhere.** `Gain` (`Gain.swift:93`, `Float(amount.linear)`), the alpha-beta smoother
  (`SmoothingStages.swift:155–217`) and `ChromaFold.swift:201` (`Float(threshold)`, `Float(floor)`) narrow a `Double`
  parameter to `Float`, as D1's sites did.
- **`ChannelMixer.sequence`** (`STFTNode.swift:28–41`; the sum at 33–38, the division at 39–40) sums the channels
  before it divides by their count. Channels near the largest float overflow.
- **M2's time-domain kernels** return ±∞ beyond the range (CR-040 item 1).
- **Audit B's observation.** `ChromaNormalization` (WP-524, M5c) has the shape of B-16: a strategy member called on
  the analysis thread.
- **A-NB16**, left (D13 step 1).
- **The rate bound's looseness and memory** (D9's Numbers). It is loose:
  - ×3.16 to ×3.75 where the loss is tonal;
  - ×51 to ×91 on band-limited signals, a DC and a full-scale sine;
  - ×22 to ×28 on noise;
  - ×2.0 to ×14.8 for `CepstralCoefficients`.

  The comparison leaves out S/2 + r samples at each end, and the bound needs about 500 MB for a filter of 2²⁰ taps
  (the brief's figure, not measured).

## 5. Change requests and decisions

### CR-040

`Docs/Process/changes/CR-040.md`, word for word, as a quotation:

> # CR-040 — What fix cycle 1 of M5b decides: results at the edge of single precision, parameters single precision holds, the longest transform, the mask's function, RT-2 per frame, values from the caller, the offline bounds, the numbers and the bounds of the inversion reports, `.same`, the partition, the floor of the masks
>
> | Field | Value |
> |---|---|
> | Status | Proposed |
> | Kind | Clarification and amendment of NUM-1 (§6.1), §9.3, §6.4.1, §5.3 and §5.11.1 (the mask strategy), RT-2 (§5.6), GPU-3 (§7.1), §6.7, §6.10, §6.13 (INV-1, the table, the predicted error, a new INV-5) and §12 (the oracle row of WP-513 and WP-514; the row of WP-537); amends the readings of CR-023 items 10, 12 and 16, and covers the case of CR-019 item 10; several items |
> | Raised by | Implementer of fix cycle 1 of M5b (fix-m5b); WP-513 … 516, 525 … 527, 529 … 532, 539, 541, 612. It takes over Verifier A's proposals CR-VA-1, CR-VA-2, CR-VA-3, CR-VA-5 and CR-VA-6 (CR-VA-4 is CR-033), and Verifier B's on §6.10's floor (BL-1) and on RT-2 (BL-3) |
> | Raised on | 2026-11-30 |
> | Packages paused | none: work continues on the proposed reading and is reworked if the owner decides otherwise |
> | Approved by | |
> | Approved on | |
>
> ## What
>
> 1. **A result beyond the range of single precision** (WP-513, 514, 515, 516, 525, 526, 527, 531a, 531b, 532; A-1, B-2,
>    A-3, B-4, A-5, B-6, A-8, B-8, A-10, A-12, A-14, A-21, A-25, A-NB19; CR-VA-1, its first half). NUM-1 asks for no NaN
>    and no infinity. It does not say what a function or a step returns when its true result, for finite input, lies
>    beyond the range of `Float`, nor that an intermediate must not leave that range when the result does not. Proposed,
>    after NUM-1's first sentence: "For finite input, a function, a step or a kernel of the analysis target returns finite
>    values. Where its arithmetic would leave the range of single precision, it computes on its operands, or on a frame,
>    times a power of two, and scales the result back; this changes no value that single precision holds as a normal
>    number. A true result beyond the range is returned as ±`Float.greatestFiniteMagnitude`."
>    - The scaling's caveats. A value of a one-shot operand more than 2¹²⁶ below the largest of its operand loses digits.
>      A spectrum whose bins lie beyond single precision saturates, so its resynthesis is finite but is not the signal:
>      `Float.greatestFiniteMagnitude` DC through `STFT` and `InverseSTFT` is the example.
>    - Not covered, and the owner's to decide: the stock time-domain kernels of M2 (the direct FIR, the biquad, the gain,
>      the rate changers) return ±∞ where their true output exceeds the range. Making every kernel saturate costs one
>      clip per block per kernel.
> 2. **A `Double` parameter used in single precision** (WP-525, 530, 531a, 531b, 532, 539, 612; A-10, A-18, A-20, B-20,
>    A-32, B-28, A-35, A-NB21; CR-VA-1, its second half). Proposed, in §9.3: "A `Double` parameter that the signal path
>    uses in single precision is refused with `invalidParameter`, naming it, when it is not finite, when it is larger in
>    magnitude than `Float.greatestFiniteMagnitude`, or when it is not 0 and smaller in magnitude than
>    `Float.leastNormalMagnitude`. A decibel floor is refused when the linear value it stands for, times the reference,
>    lies beyond that range." This is stricter than CR-VA-1, which refuses only a value that rounds to 0: a subnormal is
>    refused too, because vDSP does not promise to treat a subnormal operand as its value (B-18).
> 3. **The longest transform** (WP-502, 504, 532; A-24, A-NB20, A-NB22, BL-14). §6.4.1 gives a transform length a lower
>    bound and no upper one. Proposed, after "The transform length must be a power of two, or f·2ⁿ with f ∈ {3, 5, 15}
>    and n ≥ 4": "and at most 2²⁴ (`DSP.longestTransformLength`). A longer frame is rejected at attach time (O-17) as
>    well, and the nearest legal lengths an error suggests are at most 2²⁴." The one-shot functions follow it:
>    `DSP.convolve` and `DSP.correlate` with `.fft` forced refuse a longer transform, naming the strategy, and
>    `DSP.autocorrelate` takes its lags from the partitioned correlation past it.
> 4. **The mask strategy makes a function** (WP-530; B-16, B-15; CR-023 items 10 and 16). §5.11.1 puts a strategy's
>    members on the control context. `MaskStrategy.mask` was called on the analysis thread for every frame. Proposed, for
>    §5.3's mask strategy and §5.11.1: "`MaskStrategy` validates, and makes on the control context the `MaskFunction`
>    that the analysis thread calls for each frame (`makeMask(binCount:)`), as `MedianStrategy.makeFilter` and
>    `TempogramMethod.makeTransform` do." The public surface gains `MaskFunction` and `makeMask(binCount:)`, and loses
>    `MaskStrategy.mask`, `SoftMask.mask` and `HardMask.mask`.
> 5. **RT-2 in a node that runs per frame** (WP-526, 527, 529, 530, 531a; BL-3). In Verifier B's words (`WP-530-B.md`),
>    RT-2's second sentence becomes: "Dynamic dispatch is allowed once per kernel or node per block, and in a node that
>    runs per frame once per frame, for the node and for each strategy object it holds; never inside a per-sample or
>    per-bin loop."
> 6. **A value the caller gives that is not finite** (WP-513, 514, 515, 531b, 539, 612; A-NB1, A-NB4, A-NB9, B-27,
>    A-NB14, BL-10; CR-VA-2). In Verifier A's words, NUM-1 gains a last sentence: "A one-shot or offline function that is
>    given a non-finite value refuses it with `DSPError.invalidParameter`, naming the input and the index of its first
>    non-finite value; the check precedes any other work." The offline separation also refuses a negative magnitude, and
>    an inversion report a signal that is not finite. `MedianOracle`, a test oracle that does not throw, is left out.
> 7. **The offline bounds, alike on the GPU and the CPU** (WP-612; B-27, B-29, A-NB15, A-NB18; GPU-3, SEL-6). Proposed,
>    after GPU-3: "An offline median filter refuses the same inputs whichever side computes it, in the same order and
>    with the same parameter names. These are a row count outside 1 … 2²⁴, values that do not fill whole frames, a kernel
>    that is not odd from 1 to 255, and a value that is not finite. The offline separation refuses a spectrum of more
>    than 2²⁴ bins. Inside those bounds the GPU's result is the CPU's, bit for bit."
> 8. **The numbers of a report** (WP-539; A-29, B-25, BL-13, A-NB11; CR-VA-5). §6.13 gains, after INV-4, CR-VA-5's
>    INV-5 with a third exception: "**INV-5** The quantities of a report are finite, with three exceptions. The
>    signal-to-noise ratio of a round trip that is exact bit for bit is +∞. A relative error, measured or predicted,
>    held against a signal that is zero everywhere is +∞. The predicted error is +∞ where a condition says that no
>    relative bound speaks: a round trip that left the range of single precision, or a frame whose largest value lies
>    below `Float.leastNormalMagnitude`. A value of a round trip that is not finite counts as an error of
>    `Float.greatestFiniteMagnitude`. NUM-1 applies to every other quantity of a report." It covers the case of CR-019
>    item 10, the prediction for silence at a floor.
> 9. **What a prediction bounds, and the rate changers as stages** (WP-537, 539; A-28, A-31, A-NB7, A-NB8, A-NB10,
>    A-NB12; CR-VA-6). Proposed:
>    - The comment of §6.13's code block reads `// from the conditions: an upper bound on measuredError.relativeError`.
>      After the table, in CR-VA-6's words: "The predicted error bounds the largest error of the round trip relative to
>      the peak of the signal, or to the maximum of its own frame for frames (§6.1)." The conditions "a finite round
>      trip" and "values in the normal range" say where no relative bound speaks.
>    - The rows of the table:
>      - `Subsample`, `Decimate` → `Interpolate`, "Error when it fails": "At most the sum, over the spectrum of the
>        signal in Hann segments inside it, of each band's magnitude times the pair's error gain there: the pass band's
>        ripple and images, the transition band, and the band lost with its alias. The round trip is compared where the
>        filters reach the signal on both sides." Two conditions are added: "above the state floor" and "a signal
>        longer than the filters reach".
>      - `CepstralCoefficients`, "Error when it fails": "The 2-norm of a frame's dropped coefficients, against the
>        frame's largest value: a bound on every value of its error".
>    - INV-1: `Subsample` and `Upsample` conform to `InvertibleStage`. `Subsample`'s inverse is `Interpolate(by:)`, and
>      `Upsample`'s is `Subsample(by:)`. `DSP.inversionReport(ofSubsampling:by:phase:sampleRate:)` and
>      `DSP.inversionReport(ofUpsampling:by:sampleRate:)` return those stages' reports, the function forms that §12's row
>      of WP-537 names ("`Upsample`, `Subsample` as functions").
> 10. **`.same` when the second input is the longer** (WP-513, 514; A-NB2; CR-VA-3). In Verifier A's words, §6.7 gains,
>     after the code block: "`.same` returns as many values as the first input, from index ⌊(K − 1)/2⌋ of the full
>     result, as `scipy.signal.convolve(x, h, mode='same')` does, also when the second input is the longer." In the
>     oracle table, the row of WP-513 and WP-514 reads "`scipy.signal.convolve` (`numpy.convolve` for `.full` and
>     `.valid`), `scipy.signal.correlate`".
> 11. **The partition of the streaming `Convolve`** (WP-516; BL-8). §6.7's "(direct, or partitioned with the partition
>     equal to the block so that no latency is added)" becomes "(direct, or partitioned with the partition the largest
>     power of two a block holds, at least 8 and at most 2²⁰; no latency is added)".
> 12. **The floor of the masks** (WP-530; BL-1; CR-023 item 12). In Verifier B's words (`WP-530-B.md`), §6.10's "Where
>     the denominator is below the floor both masks are 0 (NUM-1)" becomes: "Where neither median reaches the floor —
>     `H` and `m_H·P` for `M_H`, `P` and `m_P·H` for `M_P` — the mask is 0 (NUM-1), and the bin goes to the residual;
>     with a floor of 0, a soft mask shares a bin whose medians are both 0 equally."
>
> ## Why
>
> - Items 1 and 6: the strategies of one function disagreed at the edge of the range and on a NaN, and NUM-1 could be
>   read either way. Scaling by a power of two is exact, so the ordinary results keep their bits.
> - Item 2: a parameter that changes on its way into single precision is not the one the caller gave.
> - Item 3: without a bound, a frame of 2⁴⁰ reached the framer and ended the process. The bound is the buffers' (CR-024
>   item 8), not vDSP's.
> - Items 4 and 5: the batch's other strategies already make, on the control context, the object the analysis thread
>   calls. RT-2's words predate nodes that run per frame.
> - Item 7: GPU-3 makes the CPU the oracle and the fall-back. It can be neither for an input only the GPU takes.
> - Items 8 and 9: a caller could not tell an intended infinity from an overflow, nor whether a prediction bounds the
>   error that the type calls the relative error. The subsampling report's round trip was not the stage's inverse.
> - Items 10, 11 and 12: the code does the useful thing, and the text says less or other.
>
> ## Evidence
>
> Measured on the iOS simulator `ztdsp-27` on 2026-11-30, unless a line says otherwise.
>
> - **Item 1:** before, a full-scale sine against 512 taps of `Float.greatestFiniteMagnitude / 1 024` through `Convolve`
>   gave 4 096 of 4 096 NaN (B-8). Noise ×10³⁰ through `STFT(256/64); InverseSTFT()` gave 3 903 NaN of 4 096 (A-25).
>   After, no value of these tests is NaN or ±∞, and each lies within its tolerance of the reference in double precision,
>   held to the range (gFM is `Float.greatestFiniteMagnitude`):
>   - D4, the one-shot functions: `DSP.convolve` of seven full-scale pairs in three modes, 43 248 values a strategy,
>     within 4.48·10⁻⁷ of the largest value by `.automatic` and `.fft`, 6.21·10⁻⁷ by `.partitioned` and 7.01·10⁻⁷ by
>     `.direct`, and `DSP.correlate` of four pairs by every normalisation within 4.72·10⁻⁷ and 6.21·10⁻⁷, against 10⁻⁵
>     (`fullScaleOperandsGiveTheSameFiniteResultByEveryMethod(strategy:)`,
>     `fullScaleOperandsGiveFiniteCorrelations(normalization:strategy:)`); `DSP.autocorrelate` of six signals, 261 values,
>     within 1.56·10⁻⁷ by the transform methods and 5.17·10⁻⁶ by `.direct`, against 10⁻⁵
>     (`fullScaleSignalsGiveFiniteAutocorrelations(normalization:strategy:)`).
>   - D5, the partitioned kernel: six inputs at the top of the range at seven pairs of partition and block, within
>     2.82·10⁻⁷ of max|x| · ‖h‖₁ at worst (partitions of 2²⁰; 1.16·10⁻⁷ at partitions of 8), and taps at the top of the
>     range within 4.32·10⁻⁷, against 10⁻⁶ (`fullScaleInputIsConvolvedWithoutOverflow(partition:block:)`,
>     `fullScaleTapsAreConvolvedWithoutOverflow`); B-8's sine through the stage, 13 821 finite values within 8.75·10⁻⁷ of
>     `DSP.convolve` by `.direct`, against 10⁻⁵ (`aFullScaleStreamEqualsTheOneShotConvolution(strategy:)`).
>   - D6, the frame nodes, against 10⁻⁶: `STFT(256/64); InverseSTFT()` of noise × 10²⁰ and × 10³⁰, within 3.52·10⁻⁷ and
>     3.02·10⁻⁷ of the peak of the round trip times the scale from sample 448 on
>     (`aRoundTripOfALargeSignalIsTheScaledRoundTrip(scale:)`); `HPSS` of noise × 10³⁰ at frames of 256 and kernels of 17,
>     within 2.22·10⁻⁷ causal and 2.51·10⁻⁷ centred (`aLargeSignalComesBackAsItsScaledCopy(alignment:)`);
>     `HarmonicPercussive` of noise × 3·10¹⁸, 10¹⁹ and 10²⁰, within 3.10·10⁻⁷
>     (`aLargeSignalIsSeparatedAsItsScaledCopy(scale:)`); the `Autocorrelation` step on noise × 2⁶³ and a constant of
>     10¹⁹, within 8.8·10⁻⁸ and 6.4·10⁻⁸ (`largeFramesGiveTheirLagsByEveryNormalisation(normalization:)`); the tempograms
>     of a click track times 10²⁰ and times 0.5 · gFM over its peak, within 1.66·10⁻⁷ causal and 2.41·10⁻⁷ centred by
>     autocorrelation and 3.09·10⁻⁷ by the Fourier method
>     (`aTempogramDoesNotDependOnTheScaleOfItsCurve(method:alignment:)`).
>   - A true result beyond the range is ±gFM: `aResultBeyondSinglePrecisionIsTheLargestFloat` (10²⁰ against 10²⁰),
>     `aResultBeyondTheRangeIsTheLargestFloat` (2 230 of the 4 096 values of noise × gFM against 8 taps of 1) and
>     `anOutputBeyondTheRangeIsTheLargestFloat` (the overlap-add).
>
>   The transform's onset of non-finite output, per length: the table below, measured on `ztdsp-27` in Debug and in
>   Release alike (`TransformOnsetProbe`, deleted after use), whose least is 2⁶⁵ (the host's Accelerate: 2⁶⁷ at the
>   earliest; the designer's emulation). A cell is the least e from 50 to 127 at which `VDSPFFTPlan` writes a value that
>   is not finite, forward for seeded noise in ±1, a constant of 1 and an impulse of 1 times 2ᵉ, and inverse for a
>   spectrum of seeded noise times 2ᵉ; it reads noise/constant/impulse/inverse, and "–" where no e up to 127 gives such a
>   value.
>
>   | n | 2ⁿ | 3 · 2ⁿ | 5 · 2ⁿ | 15 · 2ⁿ |
>   |---|---|---|---|---|
>   | n = 4 | 127/124/–/126 | 126/123/–/125 | 125/122/–/124 | 124/121/–/123 |
>   | n = 5 | 75/123/–/72 | 124/122/–/124 | 124/121/–/123 | 124/120/–/123 |
>   | n = 6 | 74/122/–/72 | 124/121/–/123 | 124/120/–/123 | 123/119/–/122 |
>   | n = 7 | 75/121/–/71 | 74/120/76/72 | 73/119/76/71 | 72/118/76/70 |
>   | n = 8 | 73/120/–/70 | 73/119/76/71 | 72/118/76/71 | 72/117/76/69 |
>   | n = 9 | 75/119/–/70 | 72/118/76/70 | 72/117/76/70 | 71/116/76/69 |
>   | n = 10 | 73/118/–/70 | 72/117/76/70 | 71/116/76/70 | 71/115/76/69 |
>   | n = 11 | 72/117/–/70 | 71/116/76/70 | 71/115/76/69 | 70/114/76/68 |
>   | n = 12 | 71/116/–/70 | 71/115/76/69 | 71/114/76/69 | 69/113/76/68 |
>   | n = 13 | 71/115/–/69 | 70/114/76/69 | 70/113/76/68 | 69/112/76/67 |
>   | n = 14 | 71/114/–/69 | 70/113/76/68 | 69/112/76/67 | 68/111/76/66 |
>   | n = 15 | 70/113/–/68 | 69/112/76/68 | 69/111/76/67 | 68/110/76/66 |
>   | n = 16 | 70/112/–/69 | 69/111/76/67 | 69/110/76/66 | 67/109/76/66 |
>   | n = 17 | 70/111/–/67 | 68/110/76/67 | 68/109/76/66 | 67/108/76/65 |
>   | n = 18 | 70/110/–/68 | 68/109/76/66 | 68/108/76/65 |  |
>   | n = 19 | 69/109/–/67 | 68/108/76/66 |  |  |
>   | n = 20 | 68/108/–/67 |  |  |  |
>   | n = 21 | 68/107/–/66 |  |  |  |
>
>   The least, 2⁶⁵, is the inverse at 1 310 720 and 1 966 080 points; forward noise first fails at 2⁶⁷, a constant at 2¹⁰⁷
>   to 2¹²⁴, and an impulse at 2⁷⁶ at the lengths f · 2ⁿ from 384 on, never at a power of two. Every transform input the
>   scaling leaves stays below 2⁶⁰, which `theTransformHoldsInputsOfTwoToTheSixtyAtEveryLength` pins at the 63 lengths:
>   below 2⁴² in the frame nodes, 2⁵¹ in the partitioned kernel, 2⁵² in the one-shot functions and 2⁵⁹ in
>   `WienerKhinchin`.
> - **Item 2:** `Float.greatestFiniteMagnitude` = 3.4028234663852886·10³⁸ and `Float.leastNormalMagnitude` =
>   1.1754943508222875·10⁻³⁸, both exact as `Double`. On the simulator `vDSP_vdiv` of two subnormals gave −∞ (B-18).
> - **Item 3:** the host grants `vDSP_DFT_zrop_CreateSetup` of 2²⁴, 2²⁵, 2³⁰ and 2³¹ points (the designer's probe). The
>   longest frame any stage asks for by default is 2¹⁶, and 2²⁴ points are 5.8 minutes at 48 kHz.
> - **Item 4:** `MaskStrategy.swift` and `HarmonicPercussiveNode.swift` before (B-16). After, the digest's diff, and
>   `aStrategyMayAllocateWhenItMakesItsMask`.
> - **Item 6:** before, NaN in `DSP.convolve` reached 3 values by `.direct`, 66 of 66 by `.fft` and 64 of 66 by
>   `.partitioned`; −∞ in a kernel made `.partitioned` throw "Could not allocate a partitioned kernel" (A-NB1).
> - **Item 7:** before, a NaN magnitude gave the GPU the masks of +∞, and the CPU others (B-27). Above 2²⁴ bins the GPU
>   computed and the CPU refused (B-29).
> - **Item 8:** before, noise × `Float.greatestFiniteMagnitude` gave the subsampling report an SNR of −∞ and `Decimate`'s
>   +∞, "exact" (B-25). `Cepstrum(.complex, floor: 5e-324)` reported a head-room of +∞ (A-29).
> - **Item 9:** before, the aliasing pair (0.5, 0.05) measured 0.184 against a prediction of 0.141 (A-31). A 1 kHz tone
>   plus noise of σ = 0.01 through `Decimate(by: 4)` measured 3.98·10⁻² against 1.55·10⁻² (this cycle's design). After:
>   the lines `bound <case> predicted <p> measured <r> ratio <r / p>` of `theRateReportsBoundWhatTheyMeasure(fixture:)`
>   and `aCoefficientReportBoundsTheLargestErrorOfAFrame(count:)`, the same in Debug and in Release (48 000 samples at
>   48 kHz and a factor of 4; `subsample-4` is the stage, `function-4` is
>   `DSP.inversionReport(ofSubsampling:by:phase:sampleRate:)`, and `coefficients-n` is `CepstralCoefficients(count: n)` of
>   40 bands of the speech fixture):
>
>   ```
>   bound coefficients-1/speech predicted 3.214526515044356 measured 0.8352920441751476 ratio 0.25984916915940315
>   bound coefficients-13/speech predicted 0.4326188095348463 measured 0.21774243271038998 ratio 0.5033124494621665
>   bound coefficients-39/speech predicted 0.06776014057617812 measured 0.015137775417247954 ratio 0.22340236145510328
>   bound coefficients-40/speech predicted 1e-05 measured 6.77048921717379e-07 ratio 0.0677048921717379
>   bound decimate-4/aliasing-0.1-0.4 predicted 2.683402178183145 measured 0.8493125631052595 ratio 0.31650587825053667
>   bound decimate-4/aliasing-0.3-0.3 predicted 1.675667861377189 measured 0.5301705153827417 ratio 0.31639355722142215
>   bound decimate-4/aliasing-0.4-0.002 predicted 0.01717347509416084 measured 0.004965894637025284 ratio 0.28916073245500207
>   bound decimate-4/aliasing-0.5-0.05 predicted 0.29277199723399533 measured 0.09223822961926115 ratio 0.31505140686505134
>   bound decimate-4/band-limited predicted 0.0020763131584062566 measured 4.083514706536396e-05 ratio 0.019667142646588216
>   bound decimate-4/dc-0.5 predicted 0.0015162409089238076 measured 1.6748905181884766e-05 ratio 0.011046335106320767
>   bound decimate-4/full-scale-sine predicted 0.0015013077639788245 measured 1.7330050468444824e-05 ratio 0.011543303035025975
>   bound decimate-4/sine-and-noise-0.01 predicted 0.8184631418282341 measured 0.03624325163184077 ratio 0.04428208159854671
>   bound decimate-4/transition-band predicted 1.040065727270596 measured 0.3237576171561166 ratio 0.3112857280719567
>   bound decimate-4/white-noise-0.2 predicted 20.18058899077778 measured 0.9039228053846886 ratio 0.04479169591124261
>   bound function-4/aliasing-0.1-0.4 predicted 5.36489796359789 measured 1.6986024848467989 ratio 0.31661412693628493
>   bound function-4/aliasing-0.3-0.3 predicted 3.3494375260924696 measured 1.0603252519951554 ratio 0.31656815323023957
>   bound function-4/aliasing-0.4-0.002 predicted 0.032569158432602885 measured 0.009927335956288015 ratio 0.3048078745059129
>   bound function-4/aliasing-0.5-0.05 predicted 0.5837345192284332 measured 0.18446983792344965 ratio 0.3160166682746081
>   bound function-4/band-limited predicted 0.0018028374874555105 measured 2.4796922841482713e-05 ratio 0.01375438607973512
>   bound function-4/dc-0.5 predicted 0.001239161704324516 measured 1.6629695892333984e-05 ratio 0.013420117676569952
>   bound function-4/full-scale-sine predicted 0.0012269730364496928 measured 1.7061829566955566e-05 ratio 0.01390562714917095
>   bound function-4/sine-and-noise-0.01 predicted 1.5797539530964266 measured 0.061227798800982135 ratio 0.03875780698694973
>   bound function-4/transition-band predicted 1.03983467800545 measured 0.2772366090934557 ratio 0.26661604479784684
>   bound function-4/white-noise-0.2 predicted 38.983263713669295 measured 1.4081521592212007 ratio 0.03612196684105336
>   bound subsample-4/aliasing-0.1-0.4 predicted 5.36489796359789 measured 1.6986024848467989 ratio 0.31661412693628493
>   bound subsample-4/aliasing-0.3-0.3 predicted 3.3494375260924696 measured 1.0603252519951554 ratio 0.31656815323023957
>   bound subsample-4/aliasing-0.4-0.002 predicted 0.032569158432602885 measured 0.009927335956288015 ratio 0.3048078745059129
>   bound subsample-4/aliasing-0.5-0.05 predicted 0.5837345192284332 measured 0.18446983792344965 ratio 0.3160166682746081
>   bound subsample-4/band-limited predicted 0.0018028374874555105 measured 2.4796922841482713e-05 ratio 0.01375438607973512
>   bound subsample-4/dc-0.5 predicted 0.001239161704324516 measured 1.6629695892333984e-05 ratio 0.013420117676569952
>   bound subsample-4/full-scale-sine predicted 0.0012269730364496928 measured 1.7061829566955566e-05 ratio 0.01390562714917095
>   bound subsample-4/sine-and-noise-0.01 predicted 1.5797539530964266 measured 0.061227798800982135 ratio 0.03875780698694973
>   bound subsample-4/transition-band predicted 1.03983467800545 measured 0.2772366090934557 ratio 0.26661604479784684
>   bound subsample-4/white-noise-0.2 predicted 38.983263713669295 measured 1.4081521592212007 ratio 0.03612196684105336
>   ```
>
>   No ratio is above 1. `Decimate`'s tone plus noise, compared where the filters reach the signal on both sides, measures
>   3.62·10⁻² against a bound of 0.818. The bound is loose: ×3.16 to ×3.75 where the loss is tonal, ×51 to ×91 on
>   band-limited signals, a DC and a full-scale sine, and ×22 to ×28 on noise; ×2.0 to ×14.8 for `CepstralCoefficients`
>   (measured; the designer's double-precision model gave ×3.1 to 3.7, ×30 to 80 and ×20 to 50).
> - **Item 10:** for `[1, 2, 3]` and `[1, …, 7]`, NumPy returns 7 values `[4, 10, 16, 22, 28, 34, 32]` and SciPy 3,
>   `[16, 22, 28]` (`numpy_same.py`). The goldens follow SciPy (`Tests/Golden/generators/convolution.py:9–12`), and
>   `theModesCutTheFullResult` holds `[16, 22, 28]`.
> - **Item 11:** a block of 441 frames takes a partition of 256, and a block of 1 a partition of 8. The stage equals the
>   one-shot convolution at blocks of 512, 64 and 441, with no latency (`theStageEqualsTheOneShotConvolution`).
> - **Item 12:** `vb530FloorRuleAgainstTheLiteralDenominator` (Verifier B): H = 10⁻⁶, P = 0, p = 2, floor 10⁻¹⁰ gives a
>   harmonic mask of 1, where the present words give 0.
>   `SeparationMaskTests.whereNeitherMedianReachesTheFloorBothMasksAreZero` holds the rule.
>
> ## Sections affected
>
> §5.3, §5.6 (RT-2), §5.11.1, §6.1 (NUM-1), §6.4.1, §6.7, §6.10, §6.13 (INV-1, the table, the code block, INV-5), §7.1
> (GPU-3), §9.3, §12 (the oracle row of WP-513 and WP-514; the row of WP-537).
>
> ## For a split (§11.7)
>
> None.
>
> ## Open blocking findings carried (FIX-3)
>
> None is left open. These blocking findings are settled in fix cycle 1 of M5b on the readings proposed here, and are
> reworked if the owner decides otherwise:
>
> | Finding | Settled on the reading of |
> |---|---|
> | A-1, B-2 (WP-513); A-3, B-4 (WP-514); A-5, B-6 (WP-515); A-8, B-8 (WP-516); A-12 (WP-526); A-14 (WP-527); A-21 (WP-531a, 531b, 532); A-25 (WP-532); A-10's second path (WP-525) | item 1 |
> | A-10 (WP-525); A-18 (WP-530); A-20, B-20 (WP-531a, 531b, 532); A-32, B-28 (WP-612); A-35 (WP-539) | item 2 |
> | A-24 (WP-532) | item 3 |
> | B-16, B-15 (WP-530) | item 4 |
> | B-27, B-29 (WP-612) | items 6 and 7 |
> | A-29, B-25 (WP-539) | item 8 |
> | A-28, A-31 (WP-539) | item 9 |
>
> ## Owner's decision
>
> <empty>
>
> What would be reworked if the owner decides otherwise:
>
> - **Item 1, ±∞ beyond the range:** the clamps go:
>   - the scale back of `OneShotCorrelation.scale` (D4);
>   - `ztd_scale_up_saturating` (D5);
>   - the clip of `FloatScaling.scale`, of `Power`, of a tempogram's segment, of the overlap-add (`OverlapAdder`) and of
>     the mean of the rises (D6).
>
>   The tests of the largest float then assert ±∞. The scaling stays, since it removes the NaN NUM-1 forbids.
> - **Item 1, extended to the M2 kernels:** a package of its own, with one clip per block per kernel.
> - **Item 2, CR-VA-1's rule:** the second `if` of `singlePrecisionProblem` refuses only a value below half the least
>   subnormal. The subnormal cases of D1's tests then pass, and D8's double-precision branch already gives them their
>   shares.
> - **Item 3, another bound:** `DSP.longestTransformLength` takes the other value, the partitioned path of
>   `DSP.autocorrelate` moves with it, and the tests take the new figure.
> - **Item 4 declined** (a §5.11.1 row "A mask | `MaskStrategy` | Analysis thread" in its place): `MaskStrategy.mask`
>   returns as the requirement, `MaskFunction` goes, and the digest and the compile fixture revert. `hardShares` keeps its
>   annotations.
> - **Item 5 declined:** a frame node would batch its frames so that it dispatches once per block, a package of its own.
> - **Item 6, replace by 0:** `FiniteValues.check` replaces and counts, as a source adapter does, and D3's tests assert
>   the replaced results.
> - **Item 7, the GPU above 2²⁴ bins:** `MedianOffline.check` keeps its row bound for the CPU lanes only. `.automatic`
>   takes the GPU above it, and the CPU is no longer the fall-back there, which GPU-3 would have to say.
> - **Item 8 with two exceptions:** the two value conditions predict 1 where they fail, with a theorem saying that no
>   bound holds there, and their tests change.
> - **Item 9, the RMS reading:** D9.2 and D9.4 are reworked. The rate reports predict the energy shares with round-off,
>   ripple and transition terms, and `CepstralCoefficients` the RMS share. The tests compare 10^(−SNR/20), not
>   `relativeError`, and `Decimate`'s change is undone. The conformances of D9.1 stay, since INV-1 asks for them either
>   way.
> - **Item 10, NumPy's `.same`:** `OneShotConvolution.span(.same, …)` returns max(N, K) values. The documentation and
>   the assertion of D10 change, and the goldens (5, 16) and (255, 1 024) are regenerated with `numpy.convolve`.
> - **Item 11, a partition equal to the block:** the partitioned kernel takes partitions that are not powers of two, a
>   change of the C kernel and a package of its own.
> - **Item 12 declined:** the masks compare the denominator Hᵖ + (m·P)ᵖ with the floor, not the medians. D8's floor test
>   and `whereNeitherMedianReachesTheFloorBothMasksAreZero` change with them.

### The four notes under CR-023

`Docs/Process/changes/CR-023.md`, word for word:

Under item 10:

> *Note, 2026-11-30, fix cycle 1 of M5b:* `MaskStrategy`'s requirement is now `makeMask(binCount:)`. It is made on the control context and returns the `MaskFunction` that the analysis thread calls (§5.11.1; CR-040 item 4). A conformer written outside the package conforms to that.

Under item 11:

> *Note, 2026-11-30, fix cycle 1 of M5b:* Verifier A's own reference (`WP-514-A.md:27`, `check_refs.py oneshot`) measured `.unbiased` by a transform method at most 3.0·10⁻⁶ of the largest value against 10⁻⁵, over 384 comparisons (x of 1 000 values; y of 4, 37, 300 and 1 500). The excess of 1.07·10⁻⁵ is that of the one fixture of 1 024 against 1 024 at its longest lags. The scaling of CR-040 item 1 is exact and leaves these figures as they are. The owner's decision is still asked.

Under item 12:

> *Note, 2026-11-30, fix cycle 1 of M5b:* not as §6.10 says today. CR-040 item 12 proposes the wording.

Under item 16:

> *Note, 2026-11-30, fix cycle 1 of M5b:* `ConvolutionStrategy`, `TempogramMethod`, `MedianStrategy` and `MaskStrategy` are named by §5.3 (lines 576, 583–585) and are not additions; their stock conformers, the requirements' other types and the functions listed are. Fix cycle 1 adds `MaskFunction` and `makeMask(binCount:)` (CR-040 item 4).

### For the owner

The brief proceeded on the assumption given with each question. So did both implementers.

1. **CR-040 item 1** (±gFM beyond the range): proceeded as approved.
   - The one-shot functions (D4), the partitioned kernel (D5) and the frame nodes (D6) give ±`Float.greatestFiniteMagnitude`.
   - M2's time-domain kernels are left (part 4).
2. **CR-040 item 4** (`makeMask`): proceeded as approved. `grep -rn MaskStrategy ExternalParity Examples` gives 0 lines
   today (part 3).
3. **CR-040 item 3** (2²⁴): proceeded. The simulator granted a setup of 2²⁴ (D0.6), so the bound is 2²⁴.
4. **The one-shot scaling's caveat:** accepted as assumed. It is stated in the functions' documentation and in
   `one-shot-convolution.md`.
5. **`MedianOracle.median([])` is 0:** done. `MedianOracleTests.swift:48` follows it.
6. **`TempogramTransform` is unchanged:** only its documentation says that a segment is finite (`Steps/Tempogram.swift`).
7. **CR-040 item 5** (a dispatch per frame): proceeded. The `MaskFunction` is called once per frame.
8. **CR-040 item 9** (an upper bound): proceeded. The looseness measured is in CR-040 item 9 and in part 4.
9. **CR-040 item 8** (INV-5's third exception): proceeded. `InversionCondition.ofValues`; the prediction is +∞ where a
   value condition fails.
10. **CR-040 items 10 and 11:** proceeded. `.same` is SciPy's and is asserted; the partition's wording is item 11's.
11. **Other packages' files:** changed as listed in part 1, for the integrator and their verifiers.
12. **The partitioned kernel's far slots:** implemented as written. The guard cannot be reached for finite input (D5);
    it is kept.
13. **CR-040 item 2** (a subnormal parameter refused): proceeded (`StageValidation.singlePrecision`).
14. **`DSP.autocorrelate` beyond 2²⁴** takes the partitioned correlation. The test uses a bound of 4 096 standing in for
    2²⁴.
15. **The small end is unchanged:** no node scales a small frame up.
16. **A gFM DC through `STFT` and `InverseSTFT`** comes back finite. The tests assert finiteness, not the signal.
17. **Seen and not fixed:** part 4, "Seen, not in this cycle".
18. **The rate report's comparison and memory:** as designed. No test goes beyond a few hundred megabytes; the 500 MB
    figure is the brief's.
19. **A-NB16:** left.
20. **BL-9:** measured at 1.516 and 2.183, within O(bands). No F-m5b-1 is recorded, and the node is unchanged.
21. **`HPSS`'s settling figure** is the sum of its steps, an upper bound, as documented. The test asserts it, and that
    the output settles within it.
22. **No benchmark baseline** is written for BL-5.
23. **WP-541's 3 % check:** reported (part 3). The benchmark's stock workload is within the limit; the audit's printed
    figure is above it in all three Release full runs (+17.6, +25.5 and +22.5 %). Alone, the audit printed 79.4 and
    80.4 µs per block, with no figure of D0's taken alone to set them against. The owner decides.
24. **CR-023 item 11** (A-NB23): the note gives the verifier's figures beside the item. The decision is the owner's.
