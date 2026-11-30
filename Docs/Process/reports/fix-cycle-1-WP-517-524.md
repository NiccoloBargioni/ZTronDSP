# Fix cycle 1 of M5c (WP-517 … WP-524, constant-Q and chroma): report of fix-m5c

2026-11-30, Europe/Rome. Brief: the fix design of 2026-11-30 (`fix-cycle-1-m5c.md`), with the common rules for an agent
in the main tree. Base: `abbe2e9` ("Checkpoint: fix-m5b — check passed (round 0)"), branch `handover-chain`.

Nothing is committed: every change below is in the working tree.

- **Where it was measured.** Every figure in this report was measured in this cycle on a Mac15,5 (Apple M3, 8
  cores), unless it is attributed to a verifier or to the design. Test figures come from the simulator `ztdsp-27`
  (iOS 27.0), through `Scripts/xc.sh`.
- **The source of each figure.** Each figure is quoted here from the line the test or script printed, so no claim
  rests on a file under `.build/`.
- **Line numbers.** They are today's unless a line says "abbe2e9".

The integrator records the cycle in the ledger; `Docs/Process/ledger.md` is unchanged.

## 1. Files

The paths are relative to ROOT (`/Users/admin/Documents/ZTronDSP`). The counts are of lines, from
`git diff --numstat abbe2e9`.

**Added (3)**

- `Docs/Process/changes/CR-041.md`: the change request, items 1–7, Proposed.
- `Docs/Process/reports/fix-cycle-1-WP-517-524.md`: this report.
- `Tests/CompileFixtures/invalid/O-14-ConstantQInOneBranchOfAnIf.swift`: BL-2.

**Added and deleted (2)**

- `Tests/ZTronDSPAnalysisTests/ConstantQHashProbe.swift`: the temporary hash probe of D0.6. It was written at 18:27,
  run at D0.6 and after each of D1 … D7 and at D10.4, and deleted at 19:54. It is not in the tree.
- `Tests/ZTronDSPAnalysisTests/ScratchTapsProbe.swift`: a temporary probe of one test, written at 20:31 and deleted at
  20:33. It checked two sentences against the taps the decimators use: the comment "exact, the least tap being a normal
  number" (`ConstantQNodes.swift:302`) and the head-room bullet of `half-band-decimator.md`. It printed "measured taps:
  53 taps, 0 zero, 0 subnormal, the least nonzero |tap| 5.787453e-20, times 2^-2 1.4468633e-20; every product exact:
  true, every product 0 or normal: true". It is not in the tree.

**Changed (35)**

Documentation, lists and scripts:

| File | Lines (+/−) | What changed |
|---|---|---|
| `Docs/API/ZTronDSPAnalysis.txt` | +7 / −5 | the digest after D6 (`Scripts/api-digest.sh --update --build`) |
| `Docs/API/spec-map.tsv` | +1 | `ChromaNormFunction`, CR-041 item 5 |
| `Docs/ExtensionGuide.template.md` | +1 / −1 | line 309, `ChromaNormalization.makeNorm` |
| `Docs/ExtensionGuide.md` | +1 / −1 | line 946; written by `Scripts/lib/extension_guide.py` |
| `Docs/Numerics/constant-q-transform.md` | +10 | D1, D3 (D10.2) |
| `Docs/Numerics/half-band-decimator.md` | +8 | D3 (D10.2) |
| `Docs/Numerics/sparse-kernel-product.md` | +5 / −1 | hazard 3, D3 (D10.2) |
| `Docs/Numerics/constant-q-scale.md` | +10 | D4 (D10.2) |
| `Docs/Numerics/register-audit-2026-11.md` | +3 / −3 | row 13, the paragraph on `sparse-kernel-product.md` and the Open paragraph (D10.3) |
| `Docs/Process/changes/CR-022.md` | +2 | the notes under items 5 and 8 (lines 20 and 24) |
| `Scripts/ci/perf-annotated.txt` | +7 | one line for D3, six for D6 |
| `Scripts/tests/test-check-perf-annotations.sh` | +1 / −1 | line 41: the package's count of annotated functions, 27 → 34 (D10.4; part 5) |

Sources:

| File | Lines (+/−) | What changed |
|---|---|---|
| `Sources/ZTronDSPAnalysis/ConstantQ/ConstantQGeometry.swift` | +33 / −15 | D2, D5, D8 |
| `Sources/ZTronDSPAnalysis/ConstantQ/ConstantQKernel.swift` | +4 / −2 | D8, comments only |
| `Sources/ZTronDSPAnalysis/ConstantQ/ConstantQSchedule.swift` | +19 / −7 | D1 |
| `Sources/ZTronDSPAnalysis/ConstantQ/ConstantQStrategy.swift` | +57 / −17 | D1 (the bullet), D7, D8 |
| `Sources/ZTronDSPAnalysis/Nodes/ChromaNodes.swift` | +53 / −22 | D6 |
| `Sources/ZTronDSPAnalysis/Nodes/ConstantQNodes.swift` | +48 / −10 | D3 |
| `Sources/ZTronDSPAnalysis/Nodes/ConstantQScaleNodes.swift` | +46 / −3 | D4 |
| `Sources/ZTronDSPAnalysis/Nodes/FloatRange.swift` | +23 | D3: `FloatScaling.sumIsFinite`, `FloatScaling.replaceNonFinite` |
| `Sources/ZTronDSPAnalysis/Nodes/STFTNode.swift` | +24 / −2 | D3 (see below) |
| `Sources/ZTronDSPAnalysis/Recipes/ChromaRecipes.swift` | +7 / −3 | D8, D9 step 3 |
| `Sources/ZTronDSPAnalysis/Steps/ChromaFold.swift` | +168 / −71 | D5, D6, D8 |
| `Sources/ZTronDSPAnalysis/Steps/ConstantQ.swift` | +13 / −6 | D1, D3 (the bullets), D8 |
| `Sources/ZTronDSPAnalysis/Steps/ConstantQScale.swift` | +27 / −10 | D4, D8 |
| `Sources/ZTronDSPAnalysis/ZTronDSPAnalysis.docc/ZTronDSPAnalysis.md` | +1 | ``ChromaNormFunction`` in the topics |

`Nodes/STFTNode.swift` is M5a's file (WP-503, WP-504). D3 changed only `ChannelMixer`, at these lines (today's):

- 8–9: the class comment;
- 13–14: `remixed`;
- 24 and 28: its allocation and its `nil`;
- 35: the guard;
- 46–62: the remix.

The STFT node's scaled frame of fix-m5b, abbe2e9's lines 93–105, is now at 115–127, and unchanged.

Tests:

| File | Lines (+/−) | What changed |
|---|---|---|
| `Tests/CompileFixtures/valid/OrderRulesOfConstantQAndChroma.swift` | +5 / −1 | D6: `Halved` makes `HalvedNorm` |
| `Tests/ZTronDSPAnalysisTests/ChromaTests.swift` | +180 / −11 | D5, D6 |
| `Tests/ZTronDSPAnalysisTests/ConstantQGeometryTests.swift` | +59 | D2 |
| `Tests/ZTronDSPAnalysisTests/ConstantQKernelTests.swift` | +2 | D9 step 10 |
| `Tests/ZTronDSPAnalysisTests/ConstantQScaleTests.swift` | +140 / −2 | D4 |
| `Tests/ZTronDSPAnalysisTests/ConstantQScheduleTests.swift` | +129 | D1, D3 |
| `Tests/ZTronDSPAnalysisTests/ConstantQStabilityTests.swift` | +23 | D3 |
| `Tests/ZTronDSPAnalysisTests/ConstantQTests.swift` | +199 | D3, D7 |
| `Tests/ZTronDSPAnalysisTests/STFTTests.swift` | +31 | D3 |

`STFTTests.swift` is M5a's suite. It gains test 5 of D3 at line 159, and the three-channel run in
`theNodeRunsWithoutAllocating` at lines 362–367.

**Read and unchanged.** `Docs/Numerics/constant-q-kernel.md`: no decision changes what it says, and
`ConstantQKernel.swift` changed in comments only (D10.2).

**Other rows' files, for the integrator.**

- **WP-503 and WP-504 (M5a, *Verifying*).** `Sources/ZTronDSPAnalysis/Nodes/STFTNode.swift`, at the lines above;
  `Tests/ZTronDSPAnalysisTests/STFTTests.swift`.
- **WP-541 (M5b, *Verifying*).** Nothing of its files changed. Its audit holds `ChromaCQT`, which D6 changed, and
  D10.5 measured it.
- **WP-901b (*Verifying*).** D8 rewrote the type statements it wrote at its checkpoint `53a095d` (m9-docs):
  - those of `ConstantQGeometry` (`ConstantQGeometry.swift`) and `MultirateSparseKernelStrategy`
    (`ConstantQStrategy.swift`);
  - those of `ConstantQ` (`Steps/ConstantQ.swift`) and `ConstantQScale` (`Steps/ConstantQScale.swift`);
  - those of `ChromaFold` and the four stock normalisations (`Steps/ChromaFold.swift`);
  - that of `ChromaCQT` (`Recipes/ChromaRecipes.swift`).

  `ConstantQKernel`'s statement dates from the first commit, `5296abf`. D7 reworded WP-901b's comment of the `latency`
  witness, and wrote the `makeNode` witness's own.
- **WP-905c (*Verifying*).** `Docs/Numerics/register-audit-2026-11.md`, row 13 and its two paragraphs.
  `Docs/Numerics/sparse-kernel-product.md` gains hazard 3's new text, and its line 30 stays as WP-905c wrote it.

## 2. Per item, in the order of the decisions

How each fix was seen failing:

- **A trap test** ran alone, in a process of its own, first against abbe2e9's code and then after the change.
- **Every mitigation** was undone once in the tree, the test run, and the file restored and compared byte for byte
  with its copy, using the script `mutate.py`.

The probe of each test is the verifiers' reproduction it was written from:

- Verifier A's `r5…` in `VerifierA/probes/VerifierAReproProbes.swift`, and its `VA_T…` trap suites;
- Verifier B's `p5…` in `VerifierB/Probes/VerifierBProbeTests.swift`.

No probe file was copied into the tree, and no build script of the verifiers was run. Their scanner
`vis2_scan.py` was run, as the brief allows (D8).

### D1 — The hop: A-4, A-5, B-5 and audit A's G5 (CR-041 item 1)

**What the code does now.** `ConstantQSchedule.init(geometry:hop:filterLength:)` checks three things in turn.

1. **At most 25 octaves** (`ConstantQSchedule.mostOctaves`). More are refused naming `octaves`: "for 26 octaves the hop
   would be a multiple of 2^25, above the longest hop supported, 16777216 (2^24): no hop exists, and the transform
   spans at most 25 octaves".
2. **A hop of at most 2²⁴.** A longer hop is refused naming `hop`: "…above the longest supported, 16777216 (2^24); the
   nearest is 16777216".
3. **A hop of at least 1 that is a multiple of 2^(octaves − 1).** Any other hop is refused, naming the nearest legal
   hops. They are computed from a hop that is at most 2²⁴, so no sum can overflow.

Every entry that makes a schedule therefore throws `invalidParameter` for every `Int`, and none traps:

- the steps `ConstantQ(hop:)`, `.constantQ(hop:)`, `ChromaCQT(hop:to:)` and `.chromaCQT(hop:to:)`;
- the strategy's `latency(of:hop:window:sparsity:)` and `makeNode(…)`.

The four steps refuse a hop below 1 before the schedule sees it: "Invalid parameter hop: 0 is below 1".

**Cause.**

- **A-4, B-5.** The divisibility guard ran first, and its message computed `below + step`. That sum overflows for a
  hop within `step` of `Int.max`.
- **G5.** The bound of 2²⁴ was checked after the divisibility guard. A hop above 2²⁴ that is no multiple was therefore
  told a multiple above 2²⁴, which was refused in its turn: 16 777 217 was told 16777280.
- **A-5.** From 26 octaves on no hop is legal, yet the message named 2^(octaves − 1).

**Files and functions.**

- `ConstantQ/ConstantQSchedule.swift`: `init(geometry:hop:filterLength:)`, the new `static let mostOctaves = 25`, and
  the `Throws` paragraph.
- The bounds stated in `MultirateSparseKernelStrategy`'s documentation (`ConstantQ/ConstantQStrategy.swift`) and in
  `ConstantQ`'s (`Steps/ConstantQ.swift`).

**Tests.**

- `ConstantQScheduleTests.everyEntryRefusesAHopNearTheEndOfIntWithATypedError()` (`ConstantQScheduleTests.swift:224`).
  It feeds nine hops (`Int.max`, `Int.max − 1`, `Int.max − 62`, `Int.max − 63`, 16 777 217, 16 777 280, 0, −1 and
  `Int.min`) to the schedule, `latency`, `makeNode` and the four steps. It was written from these probes:
  - Verifier A: `r519_constantQHopIntMaxTraps`, `r519_constantQHopIntMaxMinusOneTraps`, `r522a_makeNodeOfHopIntMaxTraps`,
    `r522b_latencyOfHopIntMaxTraps` and `r524_chromaCQTHopIntMaxTraps`;
  - Verifier B: `p519_latency_hop_IntMax`, `p519_makeNode_hop_IntMax` and `p524_recipe_hop_IntMax`.
- `ConstantQScheduleTests.everyHopAnErrorNamesIsAccepted()` (`:255`). It was written from A's
  `r519_theHopNamedForTwentySixOctavesIsLegal`, from audit A's 16 777 217 (G5), and from Verifier B's hop messages.

**Seen failing.**

- **Test 1 against abbe2e9's code.** Alone, in a process of its own, it printed "Restarting after unexpected exit,
  crash, or test timeout" and "** TEST EXECUTE FAILED **" (exit 65), and the result bundle says "Crash: xctest". The
  traced run printed one line per hop; the last was "measured D1 trace: hop 9223372036854775807". The process stops at
  the first hop of the list, `Int.max`; the brief expected `Int.max − 1`.

  After the change, test 1 alone passed: "✔ Test run with 1 test in 1 suite passed".
- **The bound put back after the divisibility.**
  - Test 1 crashes again at `Int.max`.
  - Test 2 records "Expectation failed: again == nil": 16 777 217 is told 16777280, which is refused. It then crashes
    at its last hop, `Int.max`.
- **The guard on the octaves removed.** Test 2 fails with 3 issues:
  - hop 512 is told "…for 26 octaves it is a multiple of 33554432 (2^25); the nearest is 33554432";
  - 16 777 216 is told the same;
  - 33 554 432 is told "…above the longest supported, 16777216 (2^24); the nearest is 16777216", which names `hop`
    and not `octaves`.

**Printed now** (D10.1's run of the tests with temporary prints, 19:45; CR-041 item 1 quotes them).

At 7 octaves:

- `Int.max`, `Int.max − 1`, `Int.max − 62`, `Int.max − 63`, 16 777 217 and 16 777 280 are told "a hop of … samples is
  above the longest supported, 16777216 (2^24); the nearest is 16777216". The schedule, `latency`, `makeNode` and
  the four steps all say so.
- 0, −1 and `Int.min` are told "…a multiple of 64 (2^6); the nearest is 64" by the schedule, `latency` and
  `makeNode`. The four steps refuse them first, with "Invalid parameter hop: 0 is below 1", each with its own hop.
- 500 is told 448 and 512; 1 000 is told 960 and 1 024; 100 is told 64 and 128; 63 and 1 are told 64.

Elsewhere:

- At 3 octaves, 502 is told 500 and 504.
- At one octave, 0 is told "a hop is at least one sample; the nearest is 1".
- At 25 octaves, 2²⁴ is accepted, with a latency of 469 762 023 samples, and 2²⁴ − 1 is told 16777216.
- At 26 octaves, 512, 2²⁴ and 2²⁵ are refused naming `octaves`, with "no hop exists".

Every hop a message names is accepted.

### D2 — The geometry at every index: A-1, B-1, B-2, A:B-1 and A:B-2 (CR-041 item 2)

**What the code does now.**

- **`ConstantQGeometry.frequency(ofBin:)`.** It takes the octave and the position within it with
  `bin.quotientAndRemainder(dividingBy:)`, flooring for negative bins. It returns
  `minimumFrequency · 2^octave · 2^((position + tuning)/B)`, never more than `Double.greatestFiniteMagnitude`, and 0
  (or a subnormal) far below the range.
- **`atomLength(ofBin:)`.** It goes through `length(_:)`, which gives `Int(exactly:)` of the length rounded up and at
  least 1. Where that is beyond `Int`, or not finite, it gives `Int.max`. A frequency of 0 makes the length +∞, and so
  `Int.max`.
- **The documentation.** Both functions are defined and documented for every `Int` (CR-041 item 2). Each says
  "Usable on any thread; it does not allocate."
- **The refusal of a highest bin beyond the Nyquist frequency.** It names "above 1.7976931348623157e+308 Hz" where the
  bin's frequency saturates, not "inf" (A:B-1).

**Cause.** At abbe2e9 the octave was `Int((Double(bin) / Double(B)).rounded(.down))`, and the position was
`bin − octave · B`. This failed three ways:

- for B = 1 at `Int.max` the conversion of 2⁶³ traps;
- for B = 64 and B = 1 200 the product overflows (A-1, B-1);
- `pow(2, Double(octave))` overflowed to +∞ (B-2).

`length` was `Int(max(exact.rounded(.up), 1))`, which traps for a length of 2⁶³ or more, or one that is +∞ (A-1).
A:B-2 asked for the range of usable lengths to be stated, and the documentation now does so.

**Files and functions.** `ConstantQ/ConstantQGeometry.swift`:

- `frequency(ofBin:)`, `atomLength(ofBin:)` and `length(_:)`, with their comments;
- the `at` of the Nyquist refusal in `init`.

**Tests.**

- **`ConstantQGeometryTests.theIndexFunctionsAreDefinedForEveryInt()`** (`ConstantQGeometryTests.swift:184`), a trap
  test. It was written from A's `r517_frequencyOfBinIntMaxTraps` and `r517_atomLengthOfBinMinus1800Traps`, and B's
  `p517_…` index probes.
  - It covers B = 1, 36, 64 and 1 200, on one octave from 32.70 Hz at 48 kHz.
  - The bins are `Int.max`, `Int.min`, 36 900, −36 900, −39 600, −2 160, −1 800 and −1 700.
- **`theIndexFunctionsKeepTheirBitsInsideTheirRange()`** (`:206`). It was written from A's
  `r517_frequencyOfAnAdmittedBinIsFinite`. Every bin from −64·B to 64·B keeps the bit pattern of abbe2e9's
  expression. D10.1 printed "336138 frequencies compared bit for bit, 0 differing".
- **`aRefusalNamesTheBoundItEnforces()`** (`:234`). It was written from A:B-1, the backlog item: Verifier A ran no probe
  of its own for it.

**Seen failing.**

- **Test 1 against abbe2e9's code.** In a process of its own it printed "Fatal error: Double value cannot be converted
  to Int because the result would be greater than Int.max" and "Restarting after unexpected exit, crash, or test
  timeout" (exit 65). The last trace line was "measured D2 trace: B = 1, bin 9223372036854775807". After the change,
  alone: passed.
- **The old octave line put back.** The same fatal error, at the same trace line.
- **`return value` for the `Swift.min`.** Test 1 fails with 11 issues, for example:
  - "B = 1, bin 9223372036854775807: inf Hz";
  - "B = 36, bin 36900: inf Hz";
  - "semitones.frequency(ofBin: 36_900) → inf".
- **`Int(max(…))` back in `length(_:)`.** "Fatal error: Double value cannot be converted to Int because it is either
  infinite or NaN". The last trace line was "B = 1, bin -9223372036854775808".
- **`let at = "at \(highest) Hz"`.** Test 3 fails with 1 issue. The message read "Invalid parameter octaves: the
  highest of 252 bins sits at 1.7976931348623157e+308 Hz, which is not below the Nyquist frequency of 24000.0 Hz at
  this position; not one octave above 1e+307 Hz fits below it".

**Printed now** (D10.1). Each line gives B, the bin, its frequency and its atom length at 48 kHz.

| B | `Int.max` | `Int.min` | 36 900 | −36 900 | −1 700 |
|---|---|---|---|---|---|
| 1 | 1.7976931348623157e+308 Hz, 1 | 0 Hz, `Int.max` | 1.7976931348623157e+308 Hz, 1 | 0 Hz, `Int.max` | 0 Hz, `Int.max` |
| 36 | 1.7976931348623157e+308 Hz, 1 | 0 Hz, `Int.max` | 1.7976931348623157e+308 Hz, 1 | 9.095878219805168e-308 Hz, `Int.max` | 1.9919793957831885e-13 Hz, `Int.max` |
| 64 | 1.7976931348623157e+308 Hz, 1 | 0 Hz, `Int.max` | 1.1945300177611221e+175 Hz, 1 | 8.95330373153107e-173 Hz, `Int.max` | 3.299749205157495e-07 Hz, 13 358 598 527 232 |
| 1 200 | 1.7976931348623157e+308 Hz, 1 | 0 Hz, `Int.max` | 59055800319.99999 Hz, 1 | 1.8109973969524777e-08 Hz, 4 587 264 277 988 156 | 12.249857374429665 Hz, 6 781 731 |

Verifier A's 5 693 942 944 527 606 784 samples for bin −1 700 at B = 36 is the same formula at 22.05 kHz. At 48 kHz
the length exceeds `Int.max`, and the function now says `Int.max`. Inside −64·B … 64·B no bit moved.

### D3 — Loud input gives finite coefficients: A-6, B-7 and BL-4, with G4 measured end to end (CR-040 item 1)

**What the code does now.** Three mechanisms, each where a value can leave the range of single precision.

1. **The mixdown.** `ChannelMixer.sequence(of:from:count:)` (`Nodes/STFTNode.swift:46–62`) forms the mean of the
   channels as before. Where that mean is not all finite (`FloatScaling.sumIsFinite`, one `vDSP_sve`), it forms the
   mean again:
   - from every channel times 2⁻ᵏ, where k = `Int.bitWidth − (channelCount − 1).leadingZeroBitCount` makes 2ᵏ at
     least the channel count;
   - with `vDSP_vsmul`/`vDSP_vsma`;
   - scaled back by 2ᵏ, saturating (`FloatScaling.scale`).

   Only the means that are not finite are replaced (`FloatScaling.replaceNonFinite`), and every finite mean keeps its
   bits.
2. **The decimators' head-room.** The first decimator's taps are the half-band taps times 2⁻²
   (`ConstantQNode.headroom = 2`). Every octave below the highest therefore carries its signal times 2⁻²
   (`ConstantQOctave.headroom`: 0 at depth 0, 2 below). No partial sum of any decimator then exceeds 0.7391 times the
   largest sample (test 3).
3. **The octave frame.** `ConstantQNode.transform(_:)` transforms the frame and checks its coefficients with two
   `vDSP_sve`. Where they are not all finite, it does three things:
   - it transforms the frame again as its copy times 2⁻ᵉ, e from `FloatScaling.exponent(ofLargestIn:)`, through
     `coefficients(of:scaledBy:intoReal:imaginary:)`;
   - it shifts the result by `level.headroom + e`, saturating at ±`Float.greatestFiniteMagnitude`;
   - it shifts a frame that needed no second pass by `level.headroom` alone, which is exact.

**Cause.**

- **A-6.** vDSP's transform of finite samples is not finite from about 2⁶⁵ on, as fix-m5b measured. The NaN came out
  of the octave's own transform.
- **B-7.** At ±`Float.greatestFiniteMagnitude`, two more sums overflowed: the half-band decimator's partial sums
  (ℓ1(h) = 1.629 > 1), and the mixdown's sum of the channels.
- **BL-4.** `sparse-kernel-product.md`'s hazard 3 said the transform of finite samples is finite. That held only
  while it did not overflow.

**Files and functions.**

- `Nodes/FloatRange.swift`: `FloatScaling.sumIsFinite(_:count:)`, and `FloatScaling.replaceNonFinite(in:from:count:)`,
  an annotated leaf loop (RT-7 layer 2).
- `Nodes/ConstantQNodes.swift`:
  - `ConstantQNode.headroom`, and `ConstantQOctave.headroom`;
  - the first decimator's taps;
  - `transform(_:)`, and `coefficients(of:scaledBy:intoReal:imaginary:)`;
  - `HalfBandDecimator`'s comment.
- `Nodes/STFTNode.swift`: `ChannelMixer`'s `remixed`, the remix and the class comment.
- `Steps/ConstantQ.swift`: the NUM-1 bullet.
- `Scripts/ci/perf-annotated.txt`: the line `Sources/ZTronDSPAnalysis/Nodes/FloatRange.swift | replaceNonFinite`.

**Tests.**

1. `ConstantQTests.aLoudClickGivesTheCoefficientsOfAClickOfOneTimesItsValue()` (`ConstantQTests.swift:496`). It was
   written from A's `r521_aLoudClickGivesFiniteBins`. Through `Magnitude()`, it shows audit A's G4 gone.
2. `ConstantQTests.fullScaleInputGivesFiniteCoefficients(octaves:)` (`:536`), with arguments 1, 3 and 7. It was written
   from B's `p521_step_extremeSamples(octaves:)`. Its stereo case at 7 octaves is the design's (D3): no probe mixed
   channels down.
3. `ConstantQScheduleTests.theDecimatorsBelowTheTopHaveHeadRoomForEveryFiniteInput()` (`ConstantQScheduleTests.swift:119`).
   No probe: it pins the design's arithmetic on the real taps.
4. `ConstantQStabilityTests.theTransformOfEveryStressSignalAtTheLargestFloatIsFinite()`
   (`ConstantQStabilityTests.swift:305`). The stress test of hazard 3 (BL-4), on `StressFixture.signals`.
5. `STFTTests.aMixdownOfChannelsNearTheLargestFloatIsTheirMean()` (`STFTTests.swift:159`). The mixdown half of B-7,
   from the design: no verifier probe ran the mixer.
6. The allocation audits:
   - `ConstantQTests.theNodeRunsWithoutAllocating` (`:565`) gains a run behind `Gain(.linear(0x1p100), ramp: 0)`, and a
     three-channel run behind `Gain(.linear(Double(Float.greatestFiniteMagnitude)), ramp: 0)`. The test asserts that
     the remix runs in it.
   - `STFTTests.theNodeRunsWithoutAllocating` (`:344`) gains the same three-channel run.

**Seen failing** (each mitigation undone in turn).

- **The post-check removed.**
  - Test 1 fails with 4 issues: "a click of 1e+25: 3224 coefficients and 1612 magnitudes not finite"; 1e+30: 6176 and
    3088; 2^83: 1612 not finite; 2^100: 3088 not finite. 10²² and 2⁷³ stay finite.
  - Test 4 fails with 8 issues, every fixture but silence (full-scale-sine 6690, full-scale-square 6720, white-noise
    4035 and impulse 20 values not finite, among them).
- **The shift back without the head-room** (`shift = exponent`). Test 1 fails with 2 issues: at 2⁸³ and 2¹⁰⁰, "the
  worst coefficient off by 0.38279596589869996 of M".
- **The first decimator made from `taps`** (no head-room).
  - Test 2 fails with 7 issues, at 3 and 7 octaves, for example "3 octaves, +gFM: 23184 of 34776 not finite" and
    "7 octaves, +gFM: 22464 of 26208 not finite".
  - Test 4 fails with 5 issues: full-scale-sine 432, full-scale-square 5376, dc 5376, denormal 5376 and white-noise
    4632 values not finite.
- **The remix removed.**
  - Test 5 fails with 3 issues: "6669 magnitudes not finite", and not equal to one channel, in all three cases.
  - Test 2 fails with 1 issue: "7 octaves, two channels of +gFM, mixed down: 26208 of 26208 not finite, 13104
    magnitudes".
- **`headroom = 1`.** Test 3 fails with 11 issues, d = 2 … 12, with "the largest bound 1.4782262283295826".

**Printed now** (every run of `ZTronDSPAnalysisTests`, Debug and Release alike).

- Test 1:
  - "click 1e+22: 41 frames, 0 coefficients and 0 magnitudes not finite, the largest magnitude 6.4541086e+19";
  - 1e+25: the largest 6.454108e+22; 1e+30: 6.454109e+27;
  - "click 2^73: 41 frames, M = 6.095732990224496e+19, the worst coefficient off by 7.263834929392099e-23 of M, 0 not
    finite";
  - 2^83: M = 6.242030581989884e+22; 2^100: M = 8.181554324425781e+27; the same 7.263834929392099e-23 of M.
- Test 2, for each of +gFM, −gFM, ±gFM alternating and noise in ±gFM, and for two channels of +gFM at 7 octaves:
  - 1 octave: 505 frames, 0 of 12 120 coefficient parts not finite;
  - 3 octaves: 483 frames, 0 of 34 776 not finite;
  - 7 octaves: 52 frames, 0 of 26 208 not finite.
- Test 3, one line per depth: see "The range" below.
- Test 4: 9 fixtures × 56 frames, 0 values not finite.
- Test 5: two channels of +gFM, +gFM with +gFM/2, and three channels of −gFM, each 13 frames, 0 magnitudes not
  finite, and equal to one channel of 3.4028235e+38, 2.5521175e+38 and −3.4028235e+38: "true".

### D4 — `ConstantQScale`: A-10, B-9, A:B-9, A-11, B-10, B-8 and BL-6 (CR-041 item 3; CR-040 item 1)

**What the code does now.**

- **The axis.** `ConstantQScale.lower(_:)` refuses a linear axis outside 2 … 2²³ + 1 bins
  (`DSP.longestTransformLength / 2 + 1`) with `unsupportedConfiguration`: "ConstantQScale needs the spectra of a
  transform of at most 16777216 points, from 2 to 8388609 bins: the linear-frequency axis at this position has …".
  It does so before any arithmetic on the count.
- **The Nyquist frequency.** It refuses one that is not positive, or whose double is not finite: "ConstantQScale lays
  its bins on a sample rate of twice the Nyquist frequency, which must be positive and finite: the linear-frequency
  axis at this position reaches … Hz".
- **The nodes.** Each node's `process` runs `bands(of:into:)`. Where the bands of a frame are not all finite
  (`FloatScaling.sumIsFinite`), it scales the spectrum by 2⁻ᵉ into `scaled` and computes the bands again into
  `rescued`. It then scales them back by 2ᵉ, saturating, and replaces only the bands that were not finite
  (`replaceNonFinite`).
  - The banded node is `.native`'s; the dense node is `.accelerate`'s.
  - A finite band keeps its bits. A band beyond the range is `Float.greatestFiniteMagnitude`.

**Cause.**

- **A-10, B-9.** The guard admitted any count of 2 or more. `2 · (bins − 1)` left `Int` from 2⁶² + 1 bins on, and
  `geometry.binCount · bins` at 2⁵⁸ + 1 bins: a transform of 2⁵⁹ points passes the check of a fast length, and the
  bands times 2⁵⁸ + 1 are beyond `Int.max` (48 bands in Verifier A's probe, 36 in D4's test 1).
- **A:B-9.** One bin was refused as if there were no axis. A Nyquist frequency of the largest `Double` was doubled into
  +∞ and refused in words that named neither.
- **A-11, B-10.** A band is a dot product in single precision, and nothing kept it finite where it lies beyond the
  range.
- **B-8.** The two refusals of `ConstantQProjection` (lines 41 and 44) were never run, because the step refuses the same
  cases first.
- **BL-6.** SEL-6 asks for 10⁻⁶, and the test asserted 10⁻⁴.

**Files and functions.**

- `Steps/ConstantQScale.swift`: `lower(_:)` (the guards and their comment) and the step's bullets.
- `Nodes/ConstantQScaleNodes.swift`, in both nodes: `scaled`, `rescued`, `bands(of:into:)` and `process`; and the
  file's header comment.

**Tests.**

1. `ConstantQScaleTests.aLinearAxisTheStepCannotComputeIsRefusedWithItsReason()` (`ConstantQScaleTests.swift:291`), a
   trap test. It was written from these probes:
   - Verifier A: `r523_aLinearAxisOf2To62Plus1BinsTraps` and `r523_aLinearAxisOf2To58Plus1BinsTraps`;
   - Verifier B: `p523_scale_axisBins_IntMax` and `p523_scale_axisBins_2pow61plus1`;
   - and A:B-9's two messages.
2. `aLoudSpectrumGivesFiniteBandsThatSaturateBeyondTheRange()` (`:311`). It was written from A's
   `r523_aLoudSpectrumGivesFiniteBands` and B's `p523_scale_extremeSpectra`.
3. `theProjectionRefusesWhatItCannotWeigh()` (`:376`): B-8.
4. `theNodesGiveTheProjectionInDoublePrecisionAndAgreeWithEachOther` (`:85`; lines 110–111 at abbe2e9) asserts SEL-6 at
   `.relative(1e-6)` and prints the largest relative differences (BL-6). It was written from B's
   `p523_sel6_bandedAgainstDense`.
5. `theNodesRunWithoutAllocating` (`:454`) gains two runs on `Power()` behind `Gain(.linear(0x1p100), ramp: 0)`. One
   uses the banded node and one the dense node, and in both every frame takes the scaled pass.

**Seen failing.**

- **Test 1 against abbe2e9's code.** Alone and traced, it recorded an issue for 1 bin: the message lacked "from 2 to
  8388609 bins". It then printed "Crash: xctest"; the last trace line was "288230376151711745 bins" (2⁵⁸ + 1). After
  the change, alone: passed.
- **`bins <= mostBins` removed.** The issue for 2²³ + 2 bins, then "Crash: xctest" at 2⁵⁸ + 1.
- **The banded node's post-check removed.** 24 issues, all under `.native`:
  - the saturated counts read [0, 0, 0, 0];
  - "A-11, magnitudes, native, 3e+36: 10 bands not finite or on the wrong side of the largest float"; 1e37: 52; the
    largest float: 144.
- **The dense node's post-check removed.** The same 24 issues, under `.accelerate`.
- **The banded node's `replaceNonFinite` turned into a copy of every rescued band.** 2 issues: "A-11, magnitudes,
  native: 29 of 29 quiet bands differ", and the same for powers.
- **The dense node's turned into the same copy.** The same 2 issues, under `.accelerate`.
- **Test 3.** Its seen-failing was not run: the guards it reaches are in `ConstantQ/ConstantQProjection.swift`, which
  the brief forbids editing. Its effect is measured instead:
  - the file was at 96.15 % of its lines at D0 (50 of 52, "FAIL"), lines 41 and 44 never run;
  - it is at 100.00 % (52 of 52) after (part 3).

**Printed now.**

- **Test 2** (counts of bands saturated at 10³⁶, 3·10³⁶, 10³⁷ and the largest float):
  - A-11's step: magnitudes [0, 5, 26, 72] and powers [0, 0, 21, 72];
  - B-10's step: magnitudes [0, 0, 15, 36] and powers [0, 0, 10, 36];
  - `.native` and `.accelerate` agree in each case.
  - The quiet case: "2^127 below bin 186 and 2^-60 above: 29 bands read only the quiet bins, 0 differ from 2^-60 times
    their reference". All four runs printed this.
- **SEL-6** (BL-6), in Debug and in Release to the last digit, over 28 frames of 60 bands:
  - magnitudes: dense from banded 4.156918260333865e-07, automatic 2.9962651554836897e-07;
  - powers: 3.489518968065493e-07 and 3.1756576945868376e-07.
- **Test 1's messages** (D10.1):
  - 1, 2²³ + 2, 2⁵⁸ + 1, 2⁶¹ + 1, 2⁶² + 1 and `Int.max` bins are told "…from 2 to 8388609 bins: the linear-frequency
    axis at this position has …";
  - 2²³ + 1 bins pass the guard and are refused by the frame check: "a single frame does not resolve it";
  - a Nyquist frequency of the largest `Double`, +∞, NaN, 0 and −1 is told "…twice the Nyquist frequency, which must be
    positive and finite…";
  - half the largest `Double` passes and is refused by the geometry: "the atom of the lowest bin, at 1000.0 Hz, would
    be longer than 10¹² samples".

### D5 — `ChromaFold`'s axis: A-13, A-14, A-15 and B-12 (CR-041 item 3)

**What the code does now.**

- **The bounds of the geometry.** `ConstantQGeometry` bounds the octaves and the bins per octave with
  `mostOctaves = 32` and `mostBinsPerOctave = 1_200`, and its messages interpolate them: "between 1 and 1200 bins".
- **`ChromaFold.checkAxis(binsPerOctave:binCount:in:)`.** `lower(_:)` calls it after its axis guard. It refuses two
  kinds of axis:
  - bins per octave that are not a multiple of 12 from 12 to 1 200, naming `binsPerOctave`, with the nearest in range:
    "the nearest is 1200";
  - more bins than 32 octaves of them, with `unsupportedConfiguration`: "ChromaFold folds at most 32 octaves of 12
    bins, 384 bins, the most a constant-Q axis has: the axis at this position has 385".
- **`pitchClasses(minimumFrequency:binsPerOctave:binCount:)`.** Below `.leastNormalMagnitude` it takes the
  frequency's octave and fraction apart, so the note of a subnormal lowest bin is finite.

**Cause.**

- **A-14, B-12 (1).** The suggestion `(binsPerOctave / 12 + 1) * 12` overflowed for `Int.max − 6 … Int.max`.
- **A-15, B-12 (3).** Nothing bounded the axis, so an axis of `Int.max` bins was mapped one element at a time: the
  verifier saw 6.3 GB and stopped it.
- **A-13, B-12 (2).** `log2(minimumFrequency / 440)` of a frequency below about 1.1·10⁻³²¹ Hz is −∞, and `Int(…)` of it
  trapped.

**Files and functions.**

- `ConstantQ/ConstantQGeometry.swift`: `mostOctaves`, `mostBinsPerOctave`, and the guards of `init`.
- `Steps/ChromaFold.swift`: `checkAxis(binsPerOctave:binCount:in:)` and its call in `lower(_:)`; `pitchClasses`, with
  its comment; the step's bullet.

**Tests.**

1. `ChromaTests.anAxisTheFoldCannotUseIsRefusedAtOnce()` (`ChromaTests.swift:342`), a trap test. It was written from
   these probes:
   - Verifier A: `r524_aConstantQAxisOfIntMaxBinsPerOctaveTraps` and `r524_aConstantQAxisOfIntMaxBinsIsRefused`;
   - Verifier B: `p524_fold_axisBinsPerOctave_IntMax` and `p524_fold_axisBinCount_IntMax`.
2. `ChromaTests.theLowestBinOfAnyPositiveFrequencyHasAClass()` (`:378`), a trap test. It was written from A's
   `r524_aConstantQAxisFromASubnormalFrequencyTraps` and B's `p524_fold_axisMinimum`.

**Seen failing.**

- **Test 1 against abbe2e9's code.** Alone and traced, it printed "Crash: xctest". The last trace line was
  "9223372036854775807 bins per octave": the overflow of the suggestion, a trap with no message.

  This run left out the test's direct calls of `ChromaFold.checkAxis`, which the old code does not have (DECISION,
  part 5). After the change, alone: passed.
- **Test 2 against abbe2e9's code.** Alone, it printed "Fatal error: Double value cannot be converted to Int because it
  is either infinite or NaN". The last trace line was "5e-324 Hz". After the change, alone: passed.
- **`binsPerOctave <= most` removed.** "Crash: xctest"; the traces show `Int.max`, `Int.max − 6`, and last
  9223372036854775800 (`Int.max − 7`).
  - The brief expected `Int.max − 7` to attach. It is a multiple of 12, so it passes the guard, and
    `mostOctaves * binsPerOctave` then overflows.
- **The guard `binCount <= mostBins` removed.** 3 issues:
  - 385 bins "attached";
  - "12 per octave, 9223372036854775807 bins: nil";
  - "1200 per octave, 38401 bins: nil".
- **The call of `checkAxis` in `lower` removed.** 6 issues: `Int.max`, `Int.max − 6`, `Int.max − 7`, 1 212 and 1 201 bins
  per octave "attached", and 385 bins "attached".
- **`log2(ratio)` alone.** "Fatal error: Double value cannot be converted to Int because it is either infinite or NaN",
  at "5e-324 Hz".

**Printed now** (D10.1).

- `Int.max`, `Int.max − 6`, `Int.max − 7`, 1 212 and 1 201 bins per octave: "…chroma need a multiple of 12 from 12 to
  1200, so that every semitone has as many bins; the nearest is 1200".
- 385 bins at 12 per octave: "ChromaFold folds at most 32 octaves of 12 bins, 384 bins, the most a constant-Q axis
  has: the axis at this position has 385".
- `checkAxis` refuses (12, `Int.max`) and (1 200, 38 401).
- Bin 0, by the print's own logarithms, and the classes of bins 0 … 3:

  | Bin 0 at | Note | Classes of bins 0 … 3 |
  |---|---|---|
  | 5e-324 Hz | −12 924 | [0, 1, 2, 3] |
  | 9.790324977431686e-306 Hz (440 · `.leastNormalMagnitude`) | −12 195 | [9, 10, 11, 0] |
  | its `nextDown` | — | [9, 10, 11, 0] |
  | 1.7976931348623157e+308 Hz | 12 252 | [0, 1, 2, 3] |

### D6 — The chroma norm: A-16, A-17, B-13, B-14, A:B-11, BL-5 and BL-8 (CR-041 item 5)

**What the code does now.**

- **The normalisation makes its function on the control context.** `ChromaNormalization` now requires
  `makeNorm() throws(DSPError) -> any ChromaNormFunction`. `ChromaFold.lower(_:)` calls it once, to refuse there, and
  the node holds the `ChromaNormFunction` it makes. The analysis thread calls that function's
  `norm(of: UnsafeBufferPointer<Double>) -> Double`.
- **The stock norms.** Each stock normalisation returns a `final class`: `UnitChromaNorm`, `SumChromaNorm`,
  `EuclideanChromaNorm` or `LargestChromaNorm`. Their loops are three annotated leaves of `enum ChromaNorms`: `sum`,
  `largest`, and `sumOfSquares`, which divides by the largest value first.
  - `.l1` and `.l2` saturate at `Double.greatestFiniteMagnitude`; `.none` is 1.
- **The node.** It folds, thresholds, normalises and divides in double precision, using the annotated `fold`, `keep`
  and `divide`. It uses `threshold` and `floor` as `Double`s, as given.

**Cause.**

- **A-16, B-13 (b).** The node summed and normalised in `Float`, and made a frame twelve zeros when its total or norm
  was not finite.
- **A-17, B-13 (a), A:B-11.** The stock norms summed or squared in `Float`: `.l2` overflowed from class sums of
  2·10¹⁹, and underflowed to 0 for subnormals.
- **BL-5.** `Float(threshold)` made +∞ of a threshold beyond `Float`.
- **B-14, BL-8.** The leaf loops of the norms and of the node carried no RT-7 annotations, and the norm was called
  through an existential inside the loops' function.

**Files and functions.**

- `Steps/ChromaFold.swift`:
  - the protocol `ChromaNormalization` (`makeNorm()`) and the new public protocol `ChromaNormFunction`;
  - the four stock `makeNorm()`, the four norm classes, and `ChromaNorms`;
  - `Key`, with a `Double` threshold and floor;
  - `lower(_:)`, and the bullets.
- `Nodes/ChromaNodes.swift`: `ChromaFoldNode` (the `Double` sums, `fold`, `keep`, `divide`, and the header).
- What moved with them:
  - `Docs/API/ZTronDSPAnalysis.txt`, `Docs/API/spec-map.tsv` and the DocC catalogue;
  - `Docs/ExtensionGuide.template.md` and `Docs/ExtensionGuide.md`;
  - the valid compile fixture;
  - `Scripts/ci/perf-annotated.txt`, six lines.

**Tests.**

1. `ChromaTests.aLoudFrameIsNormalisedAsTheDefinitionSays()` (`ChromaTests.swift:245`). It was written from A's
   `r524_aLoudFrameIsItsChroma` and B's `p524_fold_extremeMagnitudes`.
2. `theStockNormsAreFiniteForEveryFiniteFrame()` (`:261`). It was written from A's
   `r524_theNormsOfFiniteValuesAreFinite` and B's `p524_norms_extremeValues`.
3. `aThresholdAndAFloorBeyondSinglePrecisionAreUsedAsTheyAre()` (`:290`). It was written from B's
   `p524_fold_threshold_floor`.
4. `aNormalisationIsMadeIntoItsFunctionWhenThePlanIsCompiled()` (`:302`). No probe: it is the design's.

What changed in the tests that already existed:

- `aFrameBelowTheFloorIsTwelveZeros` (`:224`) now asserts the definition: for 24 of the largest float, twelve 1s, twelve
  `Float.greatestFiniteMagnitude` and twelve 1/√12.
- The test types (lines 6–58).
- The node test (`function: MaximumChromaNormalization().makeNorm()`).
- `theNodesRunWithoutAllocating` (`:486`), behind `Gain(.linear(0x1p100))`.

B-14 and BL-8 are checked by the RT-7 layer-2 gate, `Scripts/check-perf-annotations.sh`.

**Seen failing.** The four tests cannot run against abbe2e9's code, because they use `makeNorm()` and
`ChromaNormFunction`. Their seen-failing is these mutations:

- **`fold` summing in `Float`.** Test 1 fails with 5 issues, all at the largest float: ".max", ".l1", ".l2" (twelve
  0.0), ".none" and "halved".
- **`EuclideanChromaNorm` as a `Float` sum of squares.** Test 1 fails with 7 issues: under `.l2`, twelve 0.0 for v = 10¹⁹,
  2·10¹⁹, 10³⁰, 1.4·10³⁷, 1.5·10³⁷, 3·10³⁷ and the largest float. The brief said "from 2·10¹⁹": it fails from 10¹⁹,
  whose class sums of 2·10¹⁹ square beyond the range.
- **`sumOfSquares` without the division by `largest`.** Test 2 fails with 3 issues:
  - l2 of twelve 10²⁰⁰ is 1.7976931348623157e+308, saturated;
  - l2 of twelve 10⁻²⁰⁰ is 0.0;
  - l2 of twelve 5e-324 is 0.0.
- **`return sum` for the `Swift.min` of `sum`.** Test 2: "l1 of twelve gFM = inf" (2 issues).
- **The `Swift.min` of `EuclideanChromaNorm` removed.** Test 2: "l2 of twelve gFM = inf" (2 issues).
- **The node's threshold and floor narrowed as the old line did.** Test 3, 2 issues: 36 bins of the largest float under
  `threshold: 1e39` and under `floor: 1e39` give twelve zeros.
- **`_ = try normalization.makeNorm()` removed from `lower`.** Test 4, 1 issue: "lowered".
- **B-14 and BL-8** (static: `perf_annotations.py --root` on copies of `Sources/`, the tree untouched):
  - the annotation block of `ChromaNorms.sumOfSquares` removed: "listed, not annotated:
    Sources/ZTronDSPAnalysis/Steps/ChromaFold.swift sumOfSquares", "perf annotations list: 1 problem(s)", exit 1;
  - that of `ChromaFoldNode.fold` removed: "listed, not annotated: Sources/ZTronDSPAnalysis/Nodes/ChromaNodes.swift
    fold", exit 1;
  - the copy unchanged: "perf annotations list: 34 functions annotated as listed", exit 0.

**Printed now.**

- **Test 2, in every run of the target.** The norms of twelve v, as `l1`, `l2`, `max`, `none`:

  | v | l1 | l2 | max | none |
  |---|---|---|---|---|
  | 1.7976931348623157e+308 | 1.7976931348623157e+308 | 1.7976931348623157e+308 | 1.7976931348623157e+308 | 1.0 |
  | 1e+200 | 1.1999999999999997e+201 | 3.4641016151377546e+200 | 1e+200 | 1.0 |
  | 2e+19 | 2.4e+20 | 6.928203230275509e+19 | 2e+19 | 1.0 |
  | 1e-200 | 1.2000000000000002e-199 | 3.4641016151377545e-200 | 1e-200 | 1.0 |
  | 1.401298464324817e-45 | 1.6815581571897805e-44 | 4.854240273557654e-45 | 1.401298464324817e-45 | 1.0 |
  | 5e-324 | 6e-323 | 1.5e-323 | 5e-324 | 1.0 |

- **D10.1, 24 bins of v at 12 per octave.** For v = 1, 10¹⁸, 10¹⁹, 2·10¹⁹, 10³⁰, 1.4·10³⁷, 1.5·10³⁷, 3·10³⁷ and the
  largest float, every class reads:
  - `.max` 1.0, `.l1` 0.083333336 and `.l2` 0.28867513;
  - `.none` 2v, which is 3.4028235e+38 for the largest float, saturated.
- **D10.1, the threshold and the floor.** Class sums of 3 × the largest float give [1.0] under `threshold: 1e39` and
  under `floor: 1e39`; class sums of 2 × the largest float give [0.0] under both.

### D7 — The strategy refuses what its node cannot use: A:B-6 and A:B-7

**What the code does now.**

- **`latency(of:hop:window:sparsity:)`** calls `checkKernelArguments(window:sparsity:)` first. It refuses a sparsity
  outside 0 up to but not 1, NaN included ("…from 0 up to but not 1"), and the window `.hann.half` ("…covers the first
  half of a frame only"), as `makeNode` does.
- **`makeNode(…)`** refuses three more arguments before it allocates:
  - fewer than one channel, naming `channelCount`;
  - a channel the blocks do not have, naming `channel`: "the blocks have 2 channels";
  - blocks of fewer than one frame, naming `maximumBlockFrames`.

  It gives the mixer `min(maximumBlockFrames, ConstantQNode.chunkLimit)`, so a node for blocks of any size runs in
  chunks of 1 024.
- The two requirements' `Throws` lines and the two witnesses' comments say so.

**Cause.**

- **A:B-6.** `latency` ignored the sparsity and the window.
- **A:B-7.** `makeNode` checked neither the channel against the count nor the block size. A node for blocks of
  `Int.max` frames asked for a buffer of `Int.max` elements.

**Files and functions.** `ConstantQ/ConstantQStrategy.swift`:

- `checkKernelArguments(window:sparsity:)`, `latency(…)` and `makeNode(…)`;
- the documentation of the requirements and the witnesses.

**Tests.**

1. `ConstantQTests.theStrategyRefusesWhatItsNodeCannotUse()` (`ConstantQTests.swift:275`). It was written from these
   probes:
   - Verifier B: `p519_latency_sparsity`, `p519_makeNode_otherInts` and `p519_makeNode_extremeArguments_run`;
   - Verifier A: the "latency sparsity" probes of `VA_T08`.
2. `ConstantQTests.aNodeForBlocksOfAnySizeRunsInChunks()` (`:339`). It was written from B's `p519_makeNode_otherInts`,
   blocks of `Int.max` frames on two channels.

**Seen failing.**

- **Both tests against abbe2e9's code.**
  - Test 1 printed "✘ … failed after 0.070 seconds with 18 issues": `latency` accepted the seven sparsities (NaN, +∞,
    −∞, ±the largest double, −0.1 and 1) and `.hann.half`; `makeNode` accepted 0, −1 and `Int.min` channels, the
    channels −1, 2, `Int.max` and `Int.min` of 2, and blocks of 0, −1 and `Int.min` frames.
  - Test 2: "Caught error: Could not allocate a buffer of 9223372036854775807 elements".

  After the change, each alone passed.
- **The `checkKernelArguments` call in `latency` removed.** 8 issues.
- **The channel guard removed.** 4 issues.
- **The guard on `channelCount` removed.** 3 issues.
- **The guard on `maximumBlockFrames` removed.** 3 issues.
- **`maximumFrames: maximumBlockFrames` for the `min(…)`.** Test 2: "Caught error: Could not allocate a buffer of
  9223372036854775807 elements".

### D8 — VIS-2: A-2, B-3, A-3, A-7, B-6, A-8, A-12, B-11, A-18 and B-15 (CR-033's reading)

**What the code does now.** Eleven type statements cover every member of their type, in the formula of VIS-2: "An
immutable value. It and every member of it are usable on any thread[, but …]; …, and no other member allocates." Each
names the members that allocate or that belong to the control context. The `makeNode` witness has its own comment (D7):
"Control context, as the requirement says: it allocates, designs and transforms." The `latency` requirement's second
paragraph says what B-6 asked.

**Cause.** The statements gave the context of the type, or the allocation of creating one, but not both for every
member. Several members had no comment of their own. Lens A read VIS-2 as asking both of every public symbol
(lesson 1).

**Files.** Comments only:

- `ConstantQ/ConstantQGeometry.swift`, `ConstantQ/ConstantQKernel.swift` and `ConstantQ/ConstantQStrategy.swift`;
- `Steps/ConstantQ.swift`, `Steps/ConstantQScale.swift` and `Steps/ChromaFold.swift`;
- `Recipes/ChromaRecipes.swift`.

The four stock normalisations' statements were written with D6. The protocol `ChromaNormalization` says "`makeNorm()`
runs on the control context (§5.11.1) and may allocate" (DECISION, part 5).

**Tests.** None can fail on a comment, and D8 claims no line. Instead it was checked three ways:

- **`Scripts/docs.sh --audit`.** Its last line: "docs: every public symbol is documented with its threading contract
  (VIS-2)". At D0 it printed the same.
- **The two scanners of D0.3.**
  - The doc-scan of the designer (`design-fix-m5c/doc-scan-main.py`): 121 lines, all 121 `[context alloc]`. D0.3 had
    120, all `[context alloc]`. The four stock `norm` lines became `makeNorm` lines, and `protocol ChromaNormFunction`
    is new.
  - Verifier B's `vis2_scan.py`, on the eight files: 122 lines, "findings: 0". D0.3 had 121, "findings: 0". New:
    `protocol ChromaNormFunction` (own comment); `frequency`, `atomLength` (D2) and `makeNode` (D7) are now covered by
    comments of their own.
- **The eleven statements, read back** (a line break may split the words). Each holds "It and every member of it are
  usable on any thread".

**Seen failing.** Not applicable to a comment. One check did fail during D8: the brief's text for the protocol
`ChromaNormalization` had no allocation statement. `docs.sh --audit` then printed "docs: 1 finding (VIS-2)" ("protocol
ChromaNormalization: its comment does not say whether it allocates"), and `vis2_scan` "findings: 1". After the
DECISION's three words both passed.

**VIS-2: the finding, the symbols, the sentence that covers them.**

| Finding | Symbols (from the verifiers' lists) | Statement (file:line of the comment; declaration) |
|---|---|---|
| A-2, B-3 | `ConstantQGeometry`: `binCount`, `alpha`, `q`, `frequency(ofBin:)`, `frequencies`, `atomLength(ofBin:)`, `atomLengths`, `axis` | `ConstantQGeometry.swift:25` (28): "An immutable value. It and every member of it are usable on any thread; creating one allocates only the error it throws, `frequencies` and `atomLengths` allocate the arrays they return, and no other member allocates." `frequency(ofBin:)` (130) and `atomLength(ofBin:)` (147) also say "Usable on any thread; it does not allocate." |
| A-3, B-4 | `ConstantQKernel`: `dense()`, `columnCount`, `nonZeroCount`, `columnRange` | `ConstantQKernel.swift:194` (198): "…usable on any thread, but creating one, which allocates and transforms, and `applied(toReal:imaginary:)`, which allocates: neither is for the analysis thread. `dense()` allocates the two arrays it returns, and no other member allocates." `dense()` (347) keeps WP-901b's "It allocates the two arrays it returns" (345–346). |
| A-7, B-6 | `ConstantQ`: the type, `Input`, `Output`, `channels`, `activation`, `init`, `lower(_:)`, the `constantQ` modifier; `MultirateSparseKernelStrategy`: the type, `init(backend:)`, the `latency` and `makeNode` witnesses; `multirateSparseKernel(backend:)`; the ORD-4 overload | `Steps/ConstantQ.swift:43` (47): "…but `lower(_:)`, which runs on the control context and may allocate. Its strategy is kept boxed …; no other member allocates." `ConstantQStrategy.swift:77` (84): "…but `latency(of:hop:window:sparsity:)` and `makeNode(…)`, which run on the control context and allocate: the first the schedule's arrays, and on its first call the half-band filter, which is kept; the second the node and all it holds. Its backend is kept boxed (`AnyStrategy`): …; no other member allocates." The witnesses: `latency` 117–119 (120), `makeNode` 154–157 (158). The modifier (168), `multirateSparseKernel` (190, 194) and the overload have comments of their own. |
| A-8 | the `makeNode` witness | `ConstantQStrategy.swift:154–157`: "…Control context, as the requirement says: it allocates, designs and transforms." |
| A-12, B-11 | `ConstantQScale`: the type, `activation`, `init`, `stageDescription`, `lower(_:)`, `buildPartialBlock(accumulated:next:)`, the `constantQScale` modifier; the overloads | `ConstantQScale.swift:35` (39): "…but `lower(_:)` …may allocate. `stageDescription` allocates the description it returns, the first read of `rule` may allocate the rule, which is kept, and no other member allocates." `buildPartialBlock` (179) and the modifier (189) have their own. |
| A-18, B-15 | the four stock normalisations, their `init`s and `makeNorm()` (were `norm(of:)`); `ChromaFold`: the type, `Input`, `Output`, `threshold`, `floor`, `activation`, `init`, `normalization`, `lower(_:)`, the `chromaFold` modifier; `ChromaCQT`: the type, `Input`, `Output`, `expansion`, `activation`, both `init`s, both `chromaCQT` modifiers; the overloads | `ChromaFold.swift:34, 46, 58, 71` (36, 48, 60, 73), each stock type: "…but `makeNorm()`, which runs on the control context and allocates the function it returns; no other member allocates." `ChromaFold.swift:201` (206): "…but `lower(_:)`, which runs on the control context and allocates. Its normalisation is kept boxed …; no other member allocates." `ChromaRecipes.swift:25` (27): "…creating one allocates its expansion, and no other member allocates." `lower` (288), `chromaFold` (312), the second `init` of `ChromaCQT` (59) and `chromaCQT` (79, 91) have their own. |

The scanner mapped every symbol of these types to the statement or to a comment of its own; its output lists 122
symbols and "findings: 0". The seven ORD-4 overloads (`Order/OrderDiagnostics+ConstantQ.swift`, comments at 15, 25,
31, 39, 44, 50 and 57) each say "Never called, being unavailable: no context runs it, and it allocates nothing."
WP-901b wrote these, so G-1 is already fixed.

### D9 — The backlog, the gaps and the change requests

1. **BL-1 and change request A.** CR-041 item 6 extends CR-040 item 5, RT-2 per frame or per chunk, to C function
   pointers. No code changed. The nodes dispatch once per frame or chunk:
   - `plan.forward` through `any FFTPlan`, once per octave frame;
   - the C decimator through its function pointer, once per octave per chunk;
   - `function.norm(of:)` through `any ChromaNormFunction`, once per frame (D6).
2. **BL-2.** `Tests/CompileFixtures/invalid/O-14-ConstantQInOneBranchOfAnIf.swift`, the brief's text.
   - The compiler's own output for it gives no sentence of its own. A copy with an `expect` line that cannot match, in
     `.build/tmp`, since deleted, printed "9:50: error: failed to produce diagnostic for expression; please submit a
     bug report (https://swift.org/contributing/#reporting-bugs)" and nothing else. So the `expect` line stays.
   - `Scripts/compile-fixtures.sh` went from 141 invalid fixtures to 142: "compile-fixtures: 8 valid fixtures compile,
     142 invalid fixtures fail with their sentences".
3. **BL-3.** `ChromaRecipes.swift:16–20`, the brief's sentence: the recipe takes `fmin`, `octaves`, `binsPerOctave`,
   `tuning`, `gamma` and `hop` of `ConstantQ`, and `normalization` and `threshold` of `ChromaFold`. Adding the
   arguments was rejected: that is new public surface, and the tap is one line longer.
4. **BL-7 and change request B.** CR-040 item 1, option (1) of change request B, is the reading on which D2, D3, D4 and
   D6 settle B-2, B-7, B-10 and B-13. CR-041's table of carried findings names them against it. No code changed.
5. **A:B-8.** CR-022 item 2, the owner's. Nothing changed. The declared latency of the defaults is 39 335 samples at
   48 kHz and 18 919 at 22.05 kHz; §6.8's half atoms, by Verifier A, are 37 750 and 17 342.
   - The 18 919 is D9.9's print for (7 octaves, 36 bins, hop 512) at 22.05 kHz.
   - The 39 335 is the latency `half-band-decimator.md` gives, which D3's test 2 had to exceed (65 536 samples).
6. **A:B-10 and CR-A3.** CR-041 item 4 takes CR-A3's wording. `ChromaFold`'s comment states the anchor. D5's test 2
   pins it at the ends of the range, and `aBinBelongsToTheClassOfTheSemitoneNearestToIt` inside it.
7. **CR-A2.** CR-041 item 7 takes CR-A2's wording, with Verifier A's figures: 2.75·10⁻⁷, 6.47·10⁻⁷ and 8.34·10⁻³. Both
   readings it keeps are tested already. No code changed.
8. **G1.** The flakiness record is in this report (below) and in the notes, with no claim resting on `.build/`.
9. **G2 and G3.** The section "Lens N: tolerances" below.
10. **A:B-3.** The assertion is at `ConstantQKernelTests.swift:277–278`, after the `length: 500` line. It passed in
    every run.

### The table: every item of "Coverage" (63 rows)

The tests are in `Tests/ZTronDSPAnalysisTests/`. "Own process" means a trap test run alone against abbe2e9's code.

**Findings of Verifier A (18).**

| Item | Package | Settled by | Test | Seen failing, and what it printed |
|---|---|---|---|---|
| A-1 | WP-517 | D2 | `ConstantQGeometryTests.theIndexFunctionsAreDefinedForEveryInt` | Yes. Own process: "Fatal error: Double value cannot be converted to Int because the result would be greater than Int.max", at "B = 1, bin 9223372036854775807". The old `length`: "…either infinite or NaN", at `Int.min`. |
| A-2 | WP-517 | D8 | none (a comment) | Not applicable: `docs.sh --audit` and the two scanners pass |
| A-3 | WP-518 | D8 | none (a comment) | Not applicable |
| A-4 | WP-519 (reached from 521, 522a, 522b, 524) | D1, CR-041 item 1 | `ConstantQScheduleTests.everyEntryRefusesAHopNearTheEndOfIntWithATypedError` | Yes. Own process: "Crash: xctest", the last trace "hop 9223372036854775807". The same with the bound put back after the divisibility. |
| A-5 | WP-519 | D1 | `ConstantQScheduleTests.everyHopAnErrorNamesIsAccepted` | Yes. Without the bound on the octaves, 3 issues: "…for 26 octaves it is a multiple of 33554432 (2^25); the nearest is 33554432". |
| A-6 | WP-521, 522a | D3, CR-040 item 1 | `ConstantQTests.aLoudClickGivesTheCoefficientsOfAClickOfOneTimesItsValue`; the stress test of BL-4 | Yes. Without the post-check, 4 issues: "a click of 1e+25: 3224 coefficients and 1612 magnitudes not finite". |
| A-7 | WP-521 | D8; its ORD-4 half by WP-901b | none | Not applicable |
| A-8 | WP-522a | D8, with D7's witness comment | none | Not applicable |
| A-9 | WP-522b | Already fixed: WP-901b | — | Evidence: `ConstantQStrategy.swift:117–119` (below) |
| A-10 | WP-523 | D4, CR-041 item 3 | `ConstantQScaleTests.aLinearAxisTheStepCannotComputeIsRefusedWithItsReason` | Yes. Own process: "Crash: xctest", the last trace "288230376151711745 bins". Without the bound: the same at 2⁵⁸ + 1. |
| A-11 | WP-523 | D4, CR-040 item 1 | `ConstantQScaleTests.aLoudSpectrumGivesFiniteBandsThatSaturateBeyondTheRange` | Yes. Without the banded node's pass, 24 issues: "A-11, magnitudes, native, 3e+36: 10 bands not finite or on the wrong side of the largest float". The dense node's: 24 more. |
| A-12 | WP-523 | D8; its ORD-4 half by WP-901b | none | Not applicable |
| A-13 | WP-524 | D5 | `ChromaTests.theLowestBinOfAnyPositiveFrequencyHasAClass` | Yes. Own process: "Fatal error: Double value cannot be converted to Int because it is either infinite or NaN", at "5e-324 Hz". |
| A-14 | WP-524 | D5 | `ChromaTests.anAxisTheFoldCannotUseIsRefusedAtOnce` | Yes. Own process: "Crash: xctest", at "9223372036854775807 bins per octave". |
| A-15 | WP-524 | D5 | `ChromaTests.anAxisTheFoldCannotUseIsRefusedAtOnce` | Yes. Without `binCount <= mostBins`, 3 issues: "12 per octave, 9223372036854775807 bins: nil". Without the call of `checkAxis`, 6 issues. |
| A-16 | WP-524 | D6, CR-041 item 5 | `ChromaTests.aLoudFrameIsNormalisedAsTheDefinitionSays` | Yes. With `fold` summing in `Float`, 5 issues at the largest float (".l2" twelve 0.0). |
| A-17 | WP-524 | D6 | `ChromaTests.theStockNormsAreFiniteForEveryFiniteFrame` | Yes. With `return sum`: "l1 of twelve gFM = inf". Without the division by `largest`: l2 of twelve 10⁻²⁰⁰ = 0.0. |
| A-18 | WP-524 | D8 and D6; its ORD-4 half by WP-901b | none | Not applicable |

**Findings of Verifier B (15).**

| Item | Package | Settled by | Test | Seen failing, and what it printed |
|---|---|---|---|---|
| B-1 | WP-517 | D2 | `theIndexFunctionsAreDefinedForEveryInt` (B = 1, 36, 64, 1 200) | Yes, as A-1 |
| B-2 | WP-517 | D2, CR-041 item 2, CR-040 item 1 | the same | Yes. With `return value` for the `Swift.min`, 11 issues: "B = 36, bin 36900: inf Hz". |
| B-3 | WP-517 | D8 | none | Not applicable. `frequency(ofBin:)` and `atomLength(ofBin:)` also say "it does not allocate". |
| B-4 | WP-518 | Already fixed: WP-901b | — | Evidence: `ConstantQKernel.swift:345–346` |
| B-5 | WP-519 | D1 | `everyEntryRefusesAHopNearTheEndOfIntWithATypedError` | Yes, as A-4 |
| B-6 | WP-521 | D8, with the witness comments of D7 | none | Not applicable |
| B-7 | WP-521, 522a | D3 | `ConstantQTests.fullScaleInputGivesFiniteCoefficients(octaves:)`, `STFTTests.aMixdownOfChannelsNearTheLargestFloatIsTheirMean`, `ConstantQScheduleTests.theDecimatorsBelowTheTopHaveHeadRoomForEveryFiniteInput` | Yes. Without the head-room, 7 issues: "3 octaves, +gFM: 23184 of 34776 not finite". Without the remix, 3 issues: "6669 magnitudes not finite". With `headroom = 1`, 11 issues. |
| B-8 | WP-523 | D4 (test 3); COV-3 measured in D10.6 | `ConstantQScaleTests.theProjectionRefusesWhatItCannotWeigh` | Not run: the guards are in `ConstantQProjection.swift`, which may not be edited. COV-3: 96.15 % (50 of 52, "FAIL") at D0, 100.00 % (52 of 52) at D10.6. |
| B-9 | WP-523 | D4 | `aLinearAxisTheStepCannotComputeIsRefusedWithItsReason` | Yes, as A-10 |
| B-10 | WP-523 | D4 | `aLoudSpectrumGivesFiniteBandsThatSaturateBeyondTheRange` (B-10's step) | Yes. Among the 24 issues of each node: B-10's magnitudes and powers. |
| B-11 | WP-523 | D8 | none | Not applicable |
| B-12 | WP-524 | D5, all three parts | D5's tests 1 and 2 | Yes. (1) "Crash: xctest" at `Int.max` bins per octave. (2) "Fatal error: …either infinite or NaN" at 5e-324 Hz. (3) 385 bins "attached" without the guard or the call. |
| B-13 | WP-524 | D6 | D6's tests 1 and 2 | Yes. `EuclideanChromaNorm` summing squares in `Float`: 7 issues, `.l2` twelve 0.0 from 10¹⁹. |
| B-14 | WP-524 | D6 | `Scripts/check-perf-annotations.sh` (RT-7 layer 2) | Yes, statically: "listed, not annotated: Sources/ZTronDSPAnalysis/Steps/ChromaFold.swift sumOfSquares", exit 1. |
| B-15 | WP-524 | D8 and D6 | none | Not applicable |

**Backlog of Verifier A (11).**

| Item | Package | Settled by | Test | Seen failing, and what it printed |
|---|---|---|---|---|
| A:B-1 | WP-517, 523 | D2 | `ConstantQGeometryTests.aRefusalNamesTheBoundItEnforces` | Yes. With the old `at`, 1 issue: "…sits at 1.7976931348623157e+308 Hz…". |
| A:B-2 | WP-517 | D2: the documentation, CR-041 item 2 | `theIndexFunctionsAreDefinedForEveryInt` (the lengths) | Not applicable: documentation |
| A:B-3 | WP-518 | Already fixed: fix-m5b D2.3; pinned by D9 step 10 | `ConstantQKernelTests.argumentsOutOfRangeAreRefused` (277–278) | Pins a property and claims no line: the line is fix-m5b's |
| A:B-4 | WP-520 | Already fixed: WP-905c | — | Evidence: `sparse-kernel-product.md:30` |
| A:B-5 | WP-521 | Already fixed: fix-m5b D6 | — | Evidence: `STFTNode.swift:115–127` |
| A:B-6 | WP-522b | D7 | `ConstantQTests.theStrategyRefusesWhatItsNodeCannotUse` | Yes. Against abbe2e9's code, 18 issues. Without the call in `latency`, 8. |
| A:B-7 | WP-522a | D7 | the same, and `ConstantQTests.aNodeForBlocksOfAnySizeRunsInChunks` | Yes. Without a guard, 4, 3 or 3 issues. Without the `min`: "Caught error: Could not allocate a buffer of 9223372036854775807 elements". |
| A:B-8 | WP-522b | D9 step 5: the owner's, CR-022 item 2 | — | Left as it is, with its figures |
| A:B-9 | WP-523 | D4 | `aLinearAxisTheStepCannotComputeIsRefusedWithItsReason` | Yes. Against abbe2e9's code: the issue for 1 bin, whose message lacked "from 2 to 8388609 bins". |
| A:B-10 | WP-524 | D9 step 6, CR-041 item 4 | `theLowestBinOfAnyPositiveFrequencyHasAClass` pins it | Not applicable: a change request |
| A:B-11 | WP-524 | D6 | `theStockNormsAreFiniteForEveryFiniteFrame` | Yes. Without the division by `largest`: l2 of twelve 5e-324 = 0.0. |

**Backlog of Verifier B (8).**

| Item | Package | Settled by | Test | Seen failing, and what it printed |
|---|---|---|---|---|
| BL-1 | WP-519, 521, 522a, 524 | D9 step 1, CR-041 item 6 | — | Not applicable: a change request |
| BL-2 | WP-521 | D9 step 2 | the O-14 fixture | `compile-fixtures`: 142 invalid fixtures, where there were 141 |
| BL-3 | WP-524 | D9 step 3 | — | A comment |
| BL-4 | WP-520, 521, 522a | D3 (hazard 3) | `ConstantQStabilityTests.theTransformOfEveryStressSignalAtTheLargestFloatIsFinite` | Yes. Without the post-check, 8 issues. Without the head-room, 5. |
| BL-5 | WP-524 | D6 | `ChromaTests.aThresholdAndAFloorBeyondSinglePrecisionAreUsedAsTheyAre` | Yes. Narrowed as before: 2 issues, twelve zeros for 36 bins. |
| BL-6 | WP-523 | D4 | `theNodesGiveTheProjectionInDoublePrecisionAndAgreeWithEachOther`, at 10⁻⁶ | Pins a property. The worst is 4.16·10⁻⁷, in Debug and in Release. |
| BL-7 | WP-517, 521, 522a, 523, 524 | D9 step 4, CR-040 item 1 | — | Not applicable |
| BL-8 | WP-524 | D6 | `Scripts/check-perf-annotations.sh` | Yes, statically: "listed, not annotated: Sources/ZTronDSPAnalysis/Nodes/ChromaNodes.swift fold", exit 1. |

**The gaps of the two audits (6).**

| Item | Package | Settled by | Test | Seen failing, and what it printed |
|---|---|---|---|---|
| G1 (the flakiness record lived under `.build`) | all nine | D9 step 8, D10.6 | — | The record is below |
| G2 (lens N's tolerance duty) | WP-517 | D9 step 9 | — | The table is below |
| G3 (the same, for alignment and latency) | WP-522b | D9 step 9 | — | The table is below |
| G4 (A-6's NaN counted after `Magnitude`) | WP-521, 522a | Already fixed: fix-m5b D6 (`FloatScaling.magnitudes`); D3's tests run `ConstantQ(); Magnitude()` end to end | D3's tests 1 and 2 | 0 magnitudes not finite, every case (part 2) |
| G5 (no hop above 2²⁴ that is no multiple) | WP-519 | D1 (test 2) | `everyHopAnErrorNamesIsAccepted` | Yes. With the old order: "Expectation failed: again == nil" (16 777 217 is told 16777280). |
| G-1 (the ORD-4 overloads had no comment) | WP-521, 523, 524 | Already fixed: WP-901b | — | Evidence: the seven comments (below) |

**The proposals (5).**

| Item | Package | Settled by | Test | Seen failing, and what it printed |
|---|---|---|---|---|
| CR-A1 (VIS-2 for witnesses and unavailable overloads) | WP-521 | Already filed: CR-033, Proposed; D8 applies its reading | — | — |
| CR-A2 (the dense projection of WP-523's row) | WP-523 | CR-041 item 7 | — | — |
| CR-A3 (the class of bin 0) | WP-524 | CR-041 item 4 | — | — |
| A of Verifier B (RT-2 per frame or chunk) | WP-521 | CR-041 item 6 | — | — |
| B of Verifier B (NUM-1 at the edge of `Float`) | WP-521 | CR-040 item 1 | — | — |

### The items already fixed: the evidence seen today

- **A-9.** `ConstantQ/ConstantQStrategy.swift:117–119`; the witness is at line 120. Abbe2e9 had it at 93–95, and D7
  added a clause. It reads: "The delay of the lowest octave, from the schedule of the octaves for `hop`, checked
  (O-17), for a window and a sparsity a kernel can be made with. Control context, as the requirement says; it allocates
  the schedule's arrays, and the first call also designs the half-band filter, which is kept."
- **B-4.** `ConstantQ/ConstantQKernel.swift:345–346`, before `dense()` at 347 (abbe2e9: 341–342): "…It allocates the two
  arrays it returns."
- **A:B-3.**
  - `Tests/ZTronDSPAnalysisTests/TransformTests.swift:110–121`, `theBackendAndThePlansTakeAtMostTwoToTheTwentyFour()`,
    asserts that `TransformLength.admit(1 << 25)`'s message contains "at most 16 777 216" and no "nearest".
  - D9 step 10's assertion, `ConstantQKernelTests.swift:277–278`: `refusal(length: .max)` contains "a transform takes at
    most 16 777 216 points (2²⁴), not 9223372036854775807". It passed in every run.
- **A:B-4.** `Docs/Numerics/sparse-kernel-product.md:30`: "Under one ε of the terms in every row of these spectra … on
  white-noise spectra through 18 other kernels a row reaches 3.58 ε·T, still inside (2n + 1)·ε·T (wave 3, m5c, backlog
  B-4 of lens A)." It is unchanged.
- **A:B-5.** `Sources/ZTronDSPAnalysis/Nodes/STFTNode.swift:115–127` (abbe2e9: 93–105). Above the band, the frame is
  transformed as its copy times 2^−shift, and the bins are scaled back, saturating.
- **G4.** `FloatScaling.magnitudes` (`Nodes/FloatRange.swift`: its comment at 107–110, the function at 111–119;
  abbe2e9: 88–96) forms in double precision every magnitude that is not finite.
- **G-1.** `Sources/ZTronDSPAnalysis/Order/OrderDiagnostics+ConstantQ.swift`: the seven overloads at 18, 28, 34, 41, 47,
  52 and 59. Their comments, at 15, 25, 31, 39, 44, 50 and 57, each end "Never called, being unavailable: no context
  runs it, and it allocates nothing."
- **CR-A1.** `Docs/Process/changes/CR-033.md`, Status: Proposed.

### The range

Every figure below was printed by the tests in every run of `ZTronDSPAnalysisTests`, in Debug and in Release alike,
unless the line says otherwise.

**D3, test 1: the largest coefficient.** A click of v through `ConstantQ(); Magnitude()` at the defaults, 60 000
samples, 41 frames:

| v | Not finite | The largest magnitude, or M |
|---|---|---|
| 10²² | 0 coefficients, 0 magnitudes | 6.4541086e+19 |
| 10²⁵ | 0, 0 | 6.454108e+22 |
| 10³⁰ | 0, 0 | 6.454109e+27 |
| 2⁷³ | 0 | M = 6.095732990224496e+19; the worst coefficient off by 7.263834929392099e-23 of M from 2⁷³ times that of a click of 1 |
| 2⁸³ | 0 | M = 6.242030581989884e+22; the same 7.263834929392099e-23 of M |
| 2¹⁰⁰ | 0 | M = 8.181554324425781e+27; the same 7.263834929392099e-23 of M |

**D3, test 3: the bound per depth.** The taps rounded to single precision, ℓ1(h) = 1.6292831910395762 (53 taps). The
cascade is ℓ1(g_{d−1}); the bound is ℓ1(h) · ℓ1(g_{d−1}) · 2⁻² of the largest sample. Debug and Release printed the
same twelve lines (their md5 is equal):

| d | ℓ1(g_{d−1}) | Bound |
|---|---|---|
| 1 | 1.0 | 0.40732079775989405 |
| 2 | 1.6292831910395762 | 0.663640929151026 |
| 3 | 1.7693158250961365 | 0.7206791333673634 |
| 4 | 1.8033769007231164 | 0.734552917864305 |
| 5 | 1.8118105418512305 | 0.7379881152966291 |
| 6 | 1.8138861348478363 | 0.7388335474918315 |
| 7 | 1.8144012008521235 | 0.7390433445875967 |
| 8 | 1.8145297285303017 | 0.7390956965840064 |
| 9 | 1.8145618692751708 | 0.7391087881778472 |
| 10 | 1.8145699254975614 | 0.7391120696447782 |
| 11 | 1.8145719604555257 | 0.7391128985254797 |
| 12 | 1.8145724898645637 | 0.7391131141647913 |

The design had computed ℓ1(h) = 1.6315 and a largest bound of 0.7413. ℓ1(h) of the taps in double precision is
1.6292831946038833 ("measured WP-519").

**D3, test 5: the three mixdowns.** Each case gave 13 frames, 0 magnitudes not finite, and frames equal to those of one
channel:

| Channels | Equal to one channel of |
|---|---|
| two channels of +`Float.greatestFiniteMagnitude` | 3.4028235e+38 |
| +gFM with +gFM/2 | 2.5521175e+38 |
| three channels of −gFM | −3.4028235e+38 |

**D3, tests 2 and 4.** Full scale: at 1 octave, 505 frames, 0 of 12 120 parts not finite; at 3 octaves, 483 frames, 0
of 34 776; at 7 octaves, 52 frames, 0 of 26 208. This held for +gFM, −gFM, ±gFM alternating, noise in ±gFM, and two
channels of +gFM mixed down at 7 octaves. The stress signals at the largest float through five octaves: 9 fixtures ×
56 frames, 0 values not finite. Their largest magnitudes:

| Fixture | The largest magnitude |
|---|---|
| dc | 1.3267445485841686e+37 |
| decaying-tail | 1.4332390589716598e+37 |
| denormal | 1.3267445485841686e+37 |
| full-scale-sine | 3.3498712363076107e+38 |
| full-scale-square | 4.131209772745234e+38 |
| impulse | 1.114734035087758e+37 |
| nyquist | 6.149216332496838e+36 |
| silence | 0.0 |
| white-noise | 1.0560067194381024e+38 |

**D4: the bands saturated.** Counts of bands saturated at 10³⁶, 3·10³⁶, 10³⁷ and the largest float, the same under
`.native` and `.accelerate`:

| Step | Magnitudes | Powers |
|---|---|---|
| A-11's | [0, 5, 26, 72] | [0, 0, 21, 72] |
| B-10's | [0, 0, 15, 36] | [0, 0, 10, 36] |

The quiet case, in all four A-11 runs: "2^127 below bin 186 and 2^-60 above: 29 bands read only the quiet bins, 0 differ
from 2^-60 times their reference".

**D6: the chroma at the edges.** See D6's "Printed now": the norms of twelve v from 5e-324 to the largest double, all
finite. For 24 bins of v at 12 per octave, from v = 1 to the largest float, every class reads 1.0 under `.max`,
0.083333336 under `.l1` and 0.28867513 under `.l2`; under `.none` it reads 2v, saturated at 3.4028235e+38.

**D0.6's hash lines.** The probe is `ConstantQHashProbe.swift`, since deleted. It printed 93 lines: the stress signals
through `ConstantQ` at 5 and 7 octaves, the four chroma normalisations, `ConstantQScale` on both tiers, and the five
steps that mix stereo down (`STFT`, `Waveform`, `Level` in two modes, `Autocorrelation` and `ConstantQ`). It ran at D0, after each of D1 … D7, and once more at D10.4, in Debug and in Release; the two were
identical every time.

- After D1, D2, D4, D5 and D7, no line moved against the run before.
- D3 moved 3 lines, the `impulse` fixture through `ConstantQ`.
- D6 moved 24 lines, all of chroma.
- No line moved after D6.

The other 66 lines kept their D0 values. Among them are every `denormal` line, the `decaying-tail` lines outside
chroma, every stereo line, and the six `cqscale-chroma` lines of silence, denormal and impulse. The 27 lines that
moved, D0 against D10.4:

| Line | D0 | D10.4 | Moved at |
|---|---|---|---|
| cq5/impulse (6720) | 9e5b4c19103b9e10 | 280d4e43348fe63d | D3 |
| cq7/impulse (26208) | 363365384116e684 | fca4425219db5a8b | D3 |
| cq7-gamma/impulse (58464) | ac4ffc7089179ff1 | 895833fdbf38d648 | D3 |
| chroma-max/full-scale-sine (624) | 7559a06670959058 | e02836fd74eba83b | D6 |
| chroma-l1/full-scale-sine | d50251343b21f0cb | beeb7ec8d51bc47d | D6 |
| chroma-l2/full-scale-sine | 507ed54c99eef5f6 | c5a9e6ece08bb7c8 | D6 |
| chroma-none/full-scale-sine | 7f9f156c6608dacd | 85b6a2355d0d2521 | D6 |
| chroma-max/impulse | 9a47d06f5a952108 | 2ce74f436da2ac1f | D6 |
| chroma-l1/impulse | 6973923a924b363d | fd1e5d3979042ffe | D6 |
| chroma-l2/impulse | 1a5c044b4703aefe | 190ae8991d084cc0 | D6 |
| chroma-none/impulse | bff0979fe912e0dc | bc4c1689305c02a2 | D6 |
| chroma-max/white-noise | 1c255d04055dde49 | 3007e1108f9da889 | D6 |
| chroma-l1/white-noise | ec213513216f337f | 1e1f9bd009a85bae | D6 |
| chroma-l2/white-noise | d39af67514944023 | f900877eb7166958 | D6 |
| chroma-none/white-noise | 3912f46dfa50136e | 992ffa6c904cdb1 | D6 |
| cqscale-chroma-native/full-scale-sine (348) | d7ac8621db1b54c8 | 82e8ae180d7c74d1 | D6 |
| cqscale-chroma-accelerate/full-scale-sine | 820e4112bd4190c4 | 3d54324f8e26296a | D6 |
| cqscale-chroma-native/full-scale-square | 4e0124ce7c279b47 | 717a5adec9bbeffc | D6 |
| cqscale-chroma-accelerate/full-scale-square | 974c6b5b19d2c9dd | 61656e95c02cdd13 | D6 |
| cqscale-chroma-native/dc | 4fe82a8f1ce197ca | bd0aa7b6555439aa | D6 |
| cqscale-chroma-accelerate/dc | 82bf73aaa832d0e5 | 4aa16eae6993f097 | D6 |
| cqscale-chroma-native/nyquist | fad59c22206f075f | 772b9f9cf1efdad9 | D6 |
| cqscale-chroma-accelerate/nyquist | 518c8f1751821052 | 3ed9a9640abd73a8 | D6 |
| cqscale-chroma-native/decaying-tail | e6a3a83939ab4e1e | b71212c8dab95c50 | D6 |
| cqscale-chroma-accelerate/decaying-tail | b9bc2de914578838 | acbe9aaeafee0c1a | D6 |
| cqscale-chroma-native/white-noise | 798284f87bdc1aab | bbe9c1c0b837c91b | D6 |
| cqscale-chroma-accelerate/white-noise | a9f330653ed404ef | 62a2feb64d7743b3 | D6 |

The brief allowed the `denormal`, `decaying-tail` and `impulse` lines to move at D3 (the state floor moves from 10⁻²⁰ to
4·10⁻²⁰ of the signal). Only `impulse` moved. A scaling by a power of two is exact unless a value meets the state floor,
the subnormal range or the largest float, and the head-room moves where the first two act.

### Lens N: tolerances (G2, G3; D9 step 9)

The worst values were measured by temporary prints beside the assertions (19:42:46–19:42:59). The two files were then
restored and compared byte for byte. The histories come from `git log --format='%h %ad' --date=short -L<n>,<n>:<file>`,
which only reads.

**Every tolerance below has one history entry: `5296abf 2026-11-18`, the first commit, which wrote today's value. None
was loosened, and none was changed in this cycle.** `8f3b9c6` (2026-11-22) inserted 10 lines into
`ConstantQScheduleTests.swift` and touched none of these lines.

`ConstantQGeometryTests.swift`: no test was inserted above them, so the lines are those of abbe2e9.

| Line | What it bounds | Tolerance | Basis | Worst today |
|---|---|---|---|---|
| :21 | every frequency against the golden vectors (7 cases) | relative 10⁻¹² | row WP-517, "match the definitions": double precision | 6.04·10⁻¹⁶ (quarter-tones-long); 2.7·10⁻¹⁶ … 6.0·10⁻¹⁶ over the 7 cases |
| :23 | `alpha` against the golden vectors | relative 10⁻¹⁴ | the same | 3.57·10⁻¹⁶ |
| :24 | `q` against the golden vectors | relative 10⁻¹⁴ | the same | 0.0 |
| :35 | C1 against 32.7032 Hz | absolute 5·10⁻⁵ | the constant's rounding to four decimals | 4.34·10⁻⁶ Hz |
| :40 | a frequency against its formula | relative 10⁻¹³ | row WP-517: double precision | 3.59·10⁻¹⁶ |
| :71 | tuning | relative 10⁻¹³ | the same | 2.11·10⁻¹⁶ |
| :78 | a geometry shifted by one bin | relative 10⁻¹³ | the same | 0.0 |
| :177 | the axis against the frequencies | relative 10⁻¹³ | the same | 2.66·10⁻¹⁶ |
| :89 | a variable-Q atom against its formula | 1 sample | a length is a whole number of samples, rounded up | 0 samples |

Verifier A measured 1.2·10⁻¹⁵ for the same frequencies. No document derives the values 10⁻¹², 10⁻¹³ and 10⁻¹⁴; each
lies more than 160 times above today's worst. They are reported as the brief asks, and left.

`ConstantQScheduleTests.swift`: D1 and D3 inserted tests above the alignment tests, so the lines moved. Today's lines,
with abbe2e9's in brackets:

| Line | What it bounds | Tolerance | Basis | Worst today | One sample off would give |
|---|---|---|---|---|---|
| :86 [86] | a tone through the decimators | 1.5·10⁻³ | `half-band-decimator.md`: "a tone in the pass band comes out as itself within 1.5·10⁻³" | 6.47·10⁻⁶ (0.01 of the Nyquist frequency), 3.26·10⁻⁵ (0.1), 4.44·10⁻⁵ (0.25), 3.50·10⁻⁵ (0.39) | 2 sin(πf/2) of a delay error of one sample: 0.031, 0.31, 0.77 and 1.15 |
| :338 [209] | the frame on an impulse is the largest | factor 1 + 10⁻⁴ | row WP-522b, "aligned to the sample"; no document gives the value | the largest neighbour 0.99946 of the peak, in all four cases (octaves/hop 1/1, 2/2, 4/8, 6/32) | 1.0019 of the peak where the lagging octave is the deepest or the only one; 1.00000004 … 1.00000007 at the depth above; 0.99946 elsewhere. `:338` alone catches the lag of the deepest octave only |
| :344 [215] | the magnitudes before and after an impulse | 2·10⁻⁴ of the peak | the same | 2.10·10⁻⁷ (1 octave), 1.58·10⁻⁷ (2), 1.59·10⁻⁷ (4), 2.59·10⁻⁷ (6) | measured on a scratch copy, one octave a sample of its own rate late: 0.0873 (1 octave); 0.0873 and 0.0873 (2); 0.0860, 0.0861, 0.0873 and 0.0873 (4); 0.0568, 0.0860, 0.0860, 0.0861, 0.0873 and 0.0873 (6). That is 284 to 437 times the tolerance. The test's own estimate, 2π · hop / N, was 0.0873, 0.1745, 0.698 and 1.489 |
| :365 [236] | the latency against half the longest atom and the filters | latency ∈ [half, half + filters + scale] | `half-band-decimator.md` (delay; whole lags): scale = 2^(octaves − 1), one sample of the lowest octave's rate | (5, 12, 64, γ 0): 1799 in [1424, 1830]; (7, 36, 512, 0): 18919 in [17344, 19046]; (1, 24, 100, 0): 180 in [180, 181]; (6, 24, 96, 5): 2375 in [1600, 2438] | the bracket is one sample of the lowest octave's rate wider than the filters |
| :367 [238] | that half atom against the definition | ≤ scale | the same | 6 ≤ 16; 2 ≤ 64; 0 ≤ 1; 5 ≤ 32 | the same |
| :372 [243] | the settling | [half − scale, half + 2·filters + 2·scale] | the same | 1814 in [1408, 2236]; 18982 in [17280, 20684]; 180 in [179, 182]; 2406 in [1568, 3276] | the same |
| :379 [250] | the time stamps | absolute 10⁻⁹ s | double precision of k · hop / rate | 9.71·10⁻¹⁷ s (7 octaves, 20 460 samples) | a frame stamped one sample off: 1/22 050 s = 4.54·10⁻⁵ s |

**Brief facts.** The latency assertions are at lines 236 and 238 of abbe2e9, not 235 and 237: 235 is `let filters`, and
237 a comment. 243 is right.

**D2's own tolerances.** D2's tests add none. `theIndexFunctionsKeepTheirBitsInsideTheirRange` compares bit for bit.
Across 336 138 frequencies, the old and new formulas differed in 0 (D10.1).

### The flakiness record (G1)

Every run of D10.6, in order. The configuration is Debug unless it says Release. "test" builds first; "test-only" runs
the last build.

| # | Start | Command | Totals | Failed |
|---|---|---|---|---|
| 1 | 19:56:34 | `Scripts/xc.sh test ZTronDSPAnalysisTests` | "✔ Test run with 542 tests in 44 suites passed after 173.807 seconds." | none |
| 2 | 20:00:22 | `Scripts/xc.sh test-only ZTronDSPAnalysisTests` | 542 in 44, passed after 177.435 s | none |
| 3 | 20:03:22 | `Scripts/xc.sh test-only ZTronDSPAnalysisTests` | 542 in 44, passed after 172.938 s | none |
| 4 | 20:06:19 | `ZTD_CONFIG=Release Scripts/xc.sh test ZTronDSPAnalysisTests` | 542 in 44, passed after 13.507 s | none |
| 5 | 20:08:27 | `ZTD_CONFIG=Release Scripts/xc.sh test-only ZTronDSPAnalysisTests` | 542 in 44, passed after 13.143 s | none |
| 6 | 20:08:43 | `ZTD_CONFIG=Release Scripts/xc.sh test-only ZTronDSPAnalysisTests` | 542 in 44, passed after 13.028 s | none |
| 7 | 20:08:59 | `Scripts/xc.sh test` (every target), to 20:15:03 | "** TEST EXECUTE SUCCEEDED **"; per target in part 3 | none |
| 8 | 20:15:03 | `ZTD_CONFIG=Release Scripts/xc.sh test` (every target), to 20:17:40 | "** TEST EXECUTE SUCCEEDED **"; per target in part 3 | none |
| 9 | 20:17:40 | `Scripts/ci.sh --gate 5 --gate 6` (coverage), to 20:28:18 | "ci: no gate failed" | none |

Each run exited 0, and its log holds no "✘" line. No test failed in any run, so none needed running alone, and
no test was seen flaky. The three known issues of `ZTronDSPTestingTests` are its own. They are in every run of every
target, D0's included: `expectNoAllocationsRecordsAnIssueWhenTheBlockAllocates`,
`aNodeThatAllocatesIsCaughtOnTheTestsOwnThread` and `expectCloseRecordsAnIssueOnFailureOnly`.

Before D10, each decision's run of the target also passed, with no test failing:

| After | Totals (Debug) |
|---|---|
| D1 | 524 tests in 45 suites, after 169.932 s |
| D2 | 527 in 45, 166.035 s |
| D3 | 532 in 45, 171.337 s |
| D4 | 535 in 45, 189.135 s |
| D5 | 537 in 45, 182.880 s |
| D6 | 541 in 45, 182.493 s |
| D7 | 543 in 45, 188.196 s |

The 45th suite, and the 543rd test, were the hash probe.

### The backlog: 19 items, each with its outcome

| Item | Outcome |
|---|---|
| A:B-1 | Fixed (D2): the Nyquist refusal names the bound it enforces, "above … Hz", where it named a frequency of +∞ or 1.8·10³⁰⁸ |
| A:B-2 | Documented (D2): `frequency(ofBin:)` and `atomLength(ofBin:)` say what they give at every `Int`; CR-041 item 2 |
| A:B-3 | Already fixed by fix-m5b (D2.3); pinned by D9 step 10's assertion |
| A:B-4 | Already fixed by WP-905c: `sparse-kernel-product.md:30` |
| A:B-5 | Already fixed by fix-m5b (D6): `STFTNode.swift:115–127` |
| A:B-6 | Fixed (D7): `latency` refuses the sparsity and the window that `makeNode` refuses |
| A:B-7 | Fixed (D7): `makeNode` refuses a channel, a channel count or a block size no node can read, and takes blocks of any size |
| A:B-8 | Left, with its figures, for the owner: CR-022 item 2 |
| A:B-9 | Fixed (D4): one bin, and a Nyquist frequency of the largest `Double`, are refused with the bound each exceeds |
| A:B-10 | A change request: CR-041 item 4, the class of bin 0. D5's test 2 pins it |
| A:B-11 | Fixed (D6): the stock norms of subnormal frames are finite and not 0 |
| BL-1 | A change request: CR-041 item 6, RT-2 per frame or chunk, a C function pointer included. No code |
| BL-2 | Fixed: the fixture `O-14-ConstantQInOneBranchOfAnIf.swift` (142 invalid fixtures) |
| BL-3 | A comment: `ChromaRecipes.swift:16–20` names the arguments the recipe takes |
| BL-4 | Fixed (D3): hazard 3 holds for every finite input, and its stress test fails without either mitigation |
| BL-5 | Fixed (D6): `threshold` and `floor` are used in double precision, as given |
| BL-6 | Fixed (D4): SEL-6 asserted at 10⁻⁶, a tightening; 4.16·10⁻⁷ at worst |
| BL-7 | A change request: CR-040 item 1, option (1), the reading D2, D3, D4 and D6 work on. No code |
| BL-8 | Fixed (D6): the chroma node's leaf loops are annotated and listed (RT-7 layer 2) |

## 3. Gates and totals

### The tests: D0 against D10

**Every target, once in Debug and once in Release** (`Scripts/xc.sh test`, then `ZTD_CONFIG=Release Scripts/xc.sh
test`). Each run ended "** TEST EXECUTE SUCCEEDED **", D0 at 17:49:24–17:56:20 (Debug) and 17:56:20–17:59:20 (Release),
D10 at 20:08:59–20:15:03 and 20:15:03–20:17:40. Debug and Release gave the same counts, in tests and suites, in the
order of the log:

| Target | D0, Debug and Release | D10, Debug and Release |
|---|---|---|
| `ZTronDSPUITests` | 278 in 19 | 278 in 19 |
| `ZTronDSPTests` | 20 in 5 | 20 in 5 |
| `ZTronDSPTestingTests` | 58 in 8, with 3 known issues | 58 in 8, with the same 3 known issues |
| `ZTronDSPMetalTests` | 120 in 12 | 120 in 12 |
| `ZTronDSPIOTests` | 134 in 13 | 134 in 13 |
| `ZTronDSPDesignTests` | 437 in 47 | 437 in 47 |
| `ZTronDSPCoreTests` | 578 in 65 | 578 in 65 |
| `ZTronDSPAnalysisTests` | 521 in 44 | 542 in 44 |
| `CZTronDSPTests` | 239 in 31 | 239 in 31 |
| **All** | **2 385** | **2 406** |

The D10 Debug run printed, for Analysis, "✔ Test run with 542 tests in 44 suites passed after 168.490 seconds."; the
Release run, "… after 13.434 seconds.". The 21 tests more are the ones this cycle added, and no test was deleted
(the probe was never in a run of D0 or D10):

- `ChromaTests`: `aLoudFrameIsNormalisedAsTheDefinitionSays`, `theStockNormsAreFiniteForEveryFiniteFrame`,
  `aThresholdAndAFloorBeyondSinglePrecisionAreUsedAsTheyAre`, `aNormalisationIsMadeIntoItsFunctionWhenThePlanIsCompiled`,
  `anAxisTheFoldCannotUseIsRefusedAtOnce`, `theLowestBinOfAnyPositiveFrequencyHasAClass`;
- `ConstantQGeometryTests`: `theIndexFunctionsAreDefinedForEveryInt`, `theIndexFunctionsKeepTheirBitsInsideTheirRange`,
  `aRefusalNamesTheBoundItEnforces`;
- `ConstantQScaleTests`: `aLinearAxisTheStepCannotComputeIsRefusedWithItsReason`,
  `aLoudSpectrumGivesFiniteBandsThatSaturateBeyondTheRange`, `theProjectionRefusesWhatItCannotWeigh`;
- `ConstantQScheduleTests`: `theDecimatorsBelowTheTopHaveHeadRoomForEveryFiniteInput`,
  `everyEntryRefusesAHopNearTheEndOfIntWithATypedError`, `everyHopAnErrorNamesIsAccepted`;
- `ConstantQStabilityTests`: `theTransformOfEveryStressSignalAtTheLargestFloatIsFinite`;
- `ConstantQTests`: `theStrategyRefusesWhatItsNodeCannotUse`, `aNodeForBlocksOfAnySizeRunsInChunks`,
  `aLoudClickGivesTheCoefficientsOfAClickOfOneTimesItsValue`, `fullScaleInputGivesFiniteCoefficients(octaves:)`;
- `STFTTests`: `aMixdownOfChannelsNearTheLargestFloatIsTheirMean`.

Tests changed under their names:

- `ChromaTests.aFrameBelowTheFloorIsTwelveZeros`, the test types and the node test (D6);
- `ChromaTests.theNodesRunWithoutAllocating`, `ConstantQTests.theNodeRunsWithoutAllocating`,
  `STFTTests.theNodeRunsWithoutAllocating` and `ConstantQScaleTests.theNodesRunWithoutAllocating`, which gain the runs
  of D3, D4 and D6;
- `ConstantQScaleTests.theNodesGiveTheProjectionInDoublePrecisionAndAgreeWithEachOther`, re-pinned from 10⁻⁴ to 10⁻⁶
  (BL-6);
- `ConstantQKernelTests.argumentsOutOfRangeAreRefused`, which gains D9 step 10's assertion.

**`ZTronDSPAnalysisTests`, three runs in a row in each configuration.** At D0 the target ran once in each configuration,
inside the runs of every target: 521 tests in 44 suites, passed. At D10 (the flakiness record, part 2):

| Configuration | Run 1 | Run 2 | Run 3 |
|---|---|---|---|
| Debug | 542 in 44, passed after 173.807 s | 542 in 44, 177.435 s | 542 in 44, 172.938 s |
| Release | 542 in 44, passed after 13.507 s | 542 in 44, 13.143 s | 542 in 44, 13.028 s |

**The allocation audits in Release.** Gate 5 of the coverage run printed "ok: the allocation-audit tests in Release (7
filter(s))". WP-541's audit, in the Release run of every target, printed: "measured WP-541: stock full analysis,
Release, simulator: 10 000 blocks of 512 frames (106.66666666666667 s of signal) took their thread 0.985044834 s of
processor time, source included: processing time ÷ audio time 0.009234795318749999 (1.1903445 s passed meanwhile); 0
allocation(s) of 0 byte(s), 0 deallocation(s)".

### The coverage of the touched files (COV-3)

`Scripts/ci.sh --gate 5 --gate 6`, with D0's `touched.txt`. It already held every source file this cycle changed. The
DocC catalogue is not a source file.

- D0: 17:59:20–18:09:53. It exited 1, "ci: FAILED", for COV-3 of `ConstantQProjection.swift` alone (B-8).
- D10: 20:17:40–20:28:18. It exited 0: "coverage-gate: pass (changed-files)", "ci: no gate failed".

| File | D0 | D10 |
|---|---|---|
| `ConstantQ/ConstantQGeometry.swift` | 100.00 % (78 of 78) | 100.00 % (85 of 85) |
| `ConstantQ/ConstantQSchedule.swift` | 100.00 % (56 of 56) | 100.00 % (64 of 64) |
| `ConstantQ/ConstantQStrategy.swift` | 100.00 % (45 of 45) | 100.00 % (71 of 71) |
| `ConstantQ/ConstantQKernel.swift` | 99.09 % (217 of 219) | 99.54 % (218 of 219) |
| `ConstantQ/ConstantQProjection.swift` | **96.15 % (50 of 52), FAIL** | **100.00 % (52 of 52)** |
| `Steps/ConstantQ.swift` | 100.00 % (63 of 63) | 100.00 % (63 of 63) |
| `Steps/ConstantQScale.swift` | 98.80 % (82 of 83) | 98.94 % (93 of 94) |
| `Steps/ChromaFold.swift` | 100.00 % (79 of 79) | 100.00 % (113 of 113) |
| `Recipes/ChromaRecipes.swift` | 100.00 % (32 of 32) | 100.00 % (32 of 32) |
| `Nodes/ConstantQNodes.swift` | 99.17 % (238 of 240) | 99.23 % (257 of 259) |
| `Nodes/ConstantQScaleNodes.swift` | 100.00 % (95 of 95) | 100.00 % (125 of 125) |
| `Nodes/ChromaNodes.swift` | 100.00 % (52 of 52) | 100.00 % (63 of 63) |
| `Nodes/FloatRange.swift` | 100.00 % (70 of 70) | 100.00 % (82 of 82) |
| `Nodes/STFTNode.swift` | 100.00 % (79 of 79) | 100.00 % (98 of 98) |

Every file is at 97.5 % or more, so no uncovered line needs naming. `ConstantQProjection.swift` is at 100.00 % (B-8).

Gate 6's totals:

| | D0 | D10 |
|---|---|---|
| Aggregate | 99.72 % (27 213 of 27 290 lines) | 99.73 % (27 393 of 27 467) |
| `CZTronDSP` | 99.80 % | 99.80 % |
| `ZTronDSPCore` | 99.71 % | 99.71 % |
| `ZTronDSPDesign` | 99.56 % | 99.56 % |
| `ZTronDSPMetal` | 100.00 % | 100.00 % |
| `ZTronDSPAnalysis` | 99.84 % (6 120 of 6 130) | 99.89 % (6 300 of 6 307) |
| `ZTronDSPIO` | 99.48 % | 99.48 % |
| `ZTronDSPUI` | 99.64 % | 99.64 % |

Both runs had 17 lines `coverage:ignore` (0.06 %).

Gate 5, D10:

- "ok: tests in Debug";
- "ok: the gallery's hosted suites, with no known issue" ("✔ Test run with 24 tests in 8 suites passed");
- "ok: the allocation-audit tests in Release (7 filter(s))".

The coverage build warns "comparison with '.nan' using '>=' is always false". The warning is at
`Tests/ZTronDSPCoreTests/BindingTests.swift:259`, in Core, and was in D0's coverage log too.

### `Scripts/docs.sh --audit`

- D0: "docs: every public symbol is documented with its threading contract (VIS-2)".
- D10: "docs: every public symbol is documented with its threading contract (VIS-2)"

### The benchmark (D10.5)

`Scripts/benchmarks.sh --launches 3`, Release, with the same filter file
(`ZTronDSPAnalysisTests/FullAnalysisAuditTests`), on the runner "Mac15,5 · Apple M3 · 8 cores". The figure is the best
of three launches.

| | "stock full analysis (§10.4), source included, one block of 512 frames at 48 kHz" |
|---|---|
| D0.5, 18:25:09–18:25:52 | 79342.1 ns (median 79342.1) |
| D10.5, 19:54:03–19:55:53 | 79821.9 ns (median 79821.9) |

The difference is +479.8 ns, +0.60 %, inside the brief's 3 %. fix-m5b's run gave about 143 µs per block. "measured
WP-541" (10 000 blocks, the processor time of their thread, 0 allocations) gave:

- D0: 1.186451167 s, in the Release run of every target (118.6 µs a block);
- D10: 0.985044834 s in the same run (98.5 µs a block), and 1.023626583 s, 1.034945417 s and 1.150094917 s in the
  three Release runs of the target alone (102.4, 103.5 and 115.0 µs a block).

These are single runs on a shared machine, so their spread is wider than the change the benchmark measures.

### The digest (D10.4, D6)

`Scripts/api-digest.sh --update --build` ran at 19:23 ("api-digest: 10 digests written to Docs/API"). Its diff
against abbe2e9 is 12 lines, all in `ZTronDSPAnalysis` and all D6's. They are exactly the brief's set:

- **Added:**
  - `swift.protocol ChromaNormFunction : protocol ChromaNormFunction : AnyObject`;
  - `ChromaNormFunction.norm(of:) : func norm(of classes: UnsafeBufferPointer<Double>) -> Double`;
  - `ChromaNormalization.makeNorm() : func makeNorm() throws(DSPError) -> any ChromaNormFunction`;
  - `makeNorm() : func makeNorm() -> any ChromaNormFunction` of `L1ChromaNormalization`, `L2ChromaNormalization`,
    `MaximumChromaNormalization` and `UnscaledChromaNormalization`.
- **Removed:** `ChromaNormalization.norm(of:)` and the four stock `norm(of:)`, each
  `func norm(of chroma: UnsafeBufferPointer<Float>) -> Float`.

The reason is CR-041 item 5: the normalisation makes its function on the control context, and the analysis thread calls
it in double precision (A-16, A-17, B-13). `Docs/API/spec-map.tsv` gains one line:
"ZTronDSPAnalysis ChromaNormFunction CR-041 item 5 the function a chroma normalisation makes for the analysis thread".
No removed symbol had a line.

### The gates (D10.4), with their exact final lines

The D10 lines are from the chain `run-steps.sh d10g …`, 20:33:25–20:49:16. It ran after the hash probe and both
temporary probes were deleted, and after every document was written: it saw the tree as handed over. The lines of
`run-all.sh` and the second line of `lint-bans.sh` are from the chain `d10h`, after the edit below. The D0 lines are
from the chain of 17:49–18:25.

| Gate | D0 | D10 |
|---|---|---|
| `Scripts/lint-bans.sh` | "lint-bans: clean (parts 1, 2, 3, 4; 626 files)" | "lint-bans: clean (parts 1, 2, 3, 4; 626 files)"; again after the edit of part 5, "lint-bans: clean (parts 1, 2, 3, 4; 626 files)" |
| `Scripts/check-dependency-graph.sh` | "check-dependency-graph: the graph equals §4.2 (10 targets, 3 products, sources scanned)" | "check-dependency-graph: the graph equals §4.2 (10 targets, 3 products, sources scanned)" |
| `Scripts/api-digest.sh --check` | "api-digest: ZTronDSPUI references public symbols only" | "api-digest: ZTronDSPUI references public symbols only" |
| `TMPDIR="$PWD/.build/tmp" Scripts/compile-fixtures.sh --build` | "compile-fixtures: 8 valid fixtures compile, 141 invalid fixtures fail with their sentences" | "compile-fixtures: 8 valid fixtures compile, 142 invalid fixtures fail with their sentences" |
| `TMPDIR="$PWD/.build/tmp" Scripts/order-matrix.sh --check` | "order-matrix: 57 stages on 21 domains, 142 cells accepted; the committed matrix is current" | "order-matrix: 57 stages on 21 domains, 142 cells accepted; the committed matrix is current" |
| `Scripts/golden.sh --check` | "golden: 11 golden MATLAB scripts pass the static check (Scripts/lib/matlab_check.py, MAT-2)" | "golden: 11 golden MATLAB scripts pass the static check (Scripts/lib/matlab_check.py, MAT-2)" |
| `Scripts/golden.sh --octave` | "golden: 11 of 11 golden MATLAB scripts ran under GNU Octave as they draw" | "golden: 11 of 11 golden MATLAB scripts ran under GNU Octave as they draw" |
| `Scripts/check-function-effects.sh` | "function effects: all checks passed" | "function effects: all checks passed" |
| `Scripts/check-registers.sh` | "registers: 24 rows, 53 ALG packages, 52 notes (0 supplementary), 213 tests and 143 files checked: OK" | "registers: 24 rows, 53 ALG packages, 52 notes (0 supplementary), 213 tests and 152 files checked: OK" |
| `Scripts/ledger.sh --check` | "ledger: 293 rows, consistent with §12 and §11" | "ledger: 293 rows, consistent with §12 and §11" |
| `Scripts/tests/run-all.sh` | "run-all: every self-test passed (1347 checks in 20 suites, 2 skipped: see above)" | "run-all: every self-test passed (1347 checks in 20 suites, 2 skipped: see above)" (the second run, 20:49:32–20:58:19; the first failed, below) |
| `python3 -I -B Scripts/lib/extension_guide.py --check` | "extension-guide: ExtensionGuide.md is what its template makes (40 blocks of compiled code)" | "extension-guide: ExtensionGuide.md is what its template makes (40 blocks of compiled code)" |
| `Scripts/external-parity.sh` | "external-parity: passed" | "external-parity: passed" |
| `Examples/ZTronDSPGallery/gallery.sh build` | "** TEST BUILD SUCCEEDED **" | "** TEST BUILD SUCCEEDED **" |
| `Scripts/docs.sh --audit` | "docs: every public symbol is documented with its threading contract (VIS-2)" | "docs: every public symbol is documented with its threading contract (VIS-2)" |
| `Scripts/check-perf-annotations.sh` | "perf annotations: all checks passed" | "perf annotations: all checks passed" |
| `Scripts/check-disassembly.sh` | "check-disassembly: all checks passed (25 callers, no call inside a loop)" | "check-disassembly: all checks passed (25 callers, no call inside a loop)" |

Every gate exited 0 at D0. At D10 every gate exited 0, `run-all.sh` in its second run.

- **`run-all.sh`, the first run, failed.** 20:36:04–20:44:36, exit 1: "run-all: FAILED: check-perf-annotations (1 of 1347 checks failed)".
  - The check that failed is "… all of them" of `Scripts/tests/test-check-perf-annotations.sh`. It expected "perf
    annotations list: 27 functions annotated as listed", and the tree printed 34.
  - The self-test pins the package's count of annotated functions, and D3 and D6 add the brief's seven listed functions.
    No other self-test failed.
  - Line 41 now reads 34, a test line that a decision's change makes necessary (part 5). fix-m5a and fix-m5b changed
    the same line the same way.
  - Alone, the self-test then printed "14 checks, 0 failed".
  - The second run of `run-all.sh`, 20:49:32–20:58:19, exit 0: "run-all: every self-test passed (1347 checks in 20 suites, 2 skipped: see above)".
  - `lint-bans.sh` again after the edit, 20:58:19–20:58:24, exit 0: "lint-bans: clean (parts 1, 2, 3, 4; 626 files)".
- **The registers.** They count 152 files where D0 counted 143. The nine more are the paths of the test files that row
  13's new Open cell names (D10.3): `ConstantQTests.swift` twice, `ConstantQScheduleTests.swift` twice,
  `ConstantQStabilityTests.swift`, `STFTTests.swift`, and `ConstantQScaleTests.swift` three times.
- **compile-fixtures.** The one invalid fixture more is O-14 (BL-2).
- **`Tests/Golden`.** `git diff --stat -- Tests/Golden` is empty: no generator ran, and no golden vector changed.
- **The digest.** `--check` also printed "api-digest: 10 digests equal the built modules" and "api-digest:
  Docs/API/spec-map.tsv lists every public symbol of 10 digests in 723 lines (562 at the specification, 161 at 14 change
  requests)". Its diff against abbe2e9 is 12 lines, 5 removed and 7 added, all in `Docs/API/ZTronDSPAnalysis.txt`. No
  other digest changed.
- **Perf annotations.** `Scripts/ci/perf-annotated.txt` has 33 lines that are not comments, where abbe2e9 had 26.
  The seven more are one of D3 (`FloatRange.swift | replaceNonFinite`) and six of D6 (`ChromaFold.swift | sum`,
  `largest`, `sumOfSquares`; `ChromaNodes.swift | fold`, `keep`, `divide`). The gate built the package with
  `ZTRONDSP_PERF_ANNOTATIONS` on (20:46:04–20:47:28) and printed "ok    the package builds with the setting on: its
  annotated leaf loops are clean".
- **External parity and the gallery.** `grep -rn` of `ChromaNormalization`, `ConstantQStrategy` and `ChannelMixer` over
  `ExternalParity` and `Examples` is empty: 0 lines.
- **The two scanners of D0.3.** They ran after the gates, on the tree as handed over. `doc-scan-main.py` printed 121
  lines, all 121 `[context alloc]`. `vis2_scan.py` on the eight files printed 122 lines and "findings: 0". Both outputs
  are, byte for byte, those of D8's check at 19:40.

**Tests seen flaky:** none. No test failed in any run of D10.6, nor in any run of a decision (part 2).

### The clean-up (D10.7), 20:59

- **The simulator.** `ztdsp-27` (36C3875A-8282-49E1-A35A-79475BF8FA22) was shut down with `xcrun simctl shutdown`.
  The only simulator still booted is another project's, `d100-cost69-27`, which this cycle did not touch.
- **`.build/tmp`.** Every entry this cycle made was deleted: `fix-m5c/` with its backups, 4 059 empty
  `TemporaryDirectory.*` that the tools left, and the ten SwiftPM lock files they made. `design-fix-m5c/` was left
  alone, and so were the entries made before 17:48.
- **`.build/logs/fix-m5c/`.** The empty `.out` files and the sorted copies of the hash lines were deleted. The logs this
  report quotes are kept, with the scripts and mutation specs that made them. `.build/xcode` is kept.
- **`__pycache__`.** None is mine: every Python run of mine used `-I -B`. The tree's only `__pycache__` is
  `Tests/Golden/generators/__pycache__`, which was there before.
- **`git status --short`.** It shows 35 files changed and 2 added, then this report: only files the brief lets me edit.
  `Scripts/tests/test-check-perf-annotations.sh` is one of them under "the lines of any other test that a decision's
  change makes necessary". Nothing is committed. HEAD is still `abbe2e9`, and no commit appeared during the cycle.

## 4. What is open

**Not done, and why.**

- **B-8, D4's test 3: no seen-failing run.** The guards it reaches are lines 41 and 44 of
  `ConstantQ/ConstantQProjection.swift`, and the brief forbids editing that file. What the test settles was measured
  instead: the file went from 96.15 % (50 of 52, lines 41 and 44 never run) to 100.00 % (52 of 52).
- **D6's four tests were not run against abbe2e9's code.** They call `makeNorm()` and `ChromaNormFunction`, which the
  old code does not have. Their seen-failing is the seven mutations of D6.
- **D5's test 1 against abbe2e9's code** left out its direct calls of `ChromaFold.checkAxis`, which the old code does
  not have. They are reached only after the `Int.max` that stops the process.
- **Nothing is committed** (the common rules). The ledger is unchanged: the integrator records the cycle.

**Open, and not this cycle's to settle.**

- **A:B-8, the latency against §6.8's half atom.** It waits for the owner: CR-022 item 2. The declared latency of the
  defaults is 39 335 samples at 48 kHz and 18 919 at 22.05 kHz. Verifier A gives §6.8's half atoms as 37 750 and
  17 342.
- **CR-041, items 1–7,** and CR-040 item 1, on which D2, D3, D4 and D6 work, are Proposed.
- **CR-020 item 9** stays open, as the register audit says.

**The brief's facts that differ from what was measured.** The work followed what was measured.

1. **D0.6.** `ConstantQScale()` (7 octaves of 36 from C1) is refused after `STFT(frame: 2_048, …)`: "a single frame
   does not resolve it", the lowest atom being about 75 000 samples. The probe used `ConstantQScale(fmin: .hertz(440),
   octaves: 5, binsPerOctave: 12)`, whose lowest atom is about 1 833 samples.
2. **D1, test 1 against the old code.** It stops the process at the first hop of its list, `Int.max`, where
   `below + step` is 2⁶³, not at `Int.max − 1`.
3. **D3, test 1.** 60 000 samples leave the defaults (latency 39 335) 41 frames, so the test asserts more than 30, not
   50.
4. **D3, test 2.** At 7 octaves, 32 768 samples give no frame, so the test feeds 65 536 samples at every octave count.
5. **D3, test 3.** ℓ1(h) of the taps the decimators use is 1.6292831910395762, not 1.6315, and the largest bound is
   0.7391131141647913, not 0.7413.
6. **D4, test 2.** The quiet case has 29 bands that read only quiet bins, so it asserts at least 10, not 30.
7. **D5.** The refusals interpolate the constants and print "1200", not "1 200". No test or document depends on
   "1 200".
8. **D5, the guard `binsPerOctave <= most` removed.** The process stops at `Int.max − 7`, where the brief expected the
   pipeline to attach: a multiple of 12 passes the guard, and `mostOctaves * binsPerOctave` then overflows. The test
   fails all the same.
9. **D6, `EuclideanChromaNorm` summing squares in `Float`.** It fails from 10¹⁹ a bin, not 2·10¹⁹: the class sums of
   frames of 10¹⁹ are 2·10¹⁹, whose squares leave the range.
10. **D6, `sumOfSquares` without the division by `largest`.** The l2 norm of twelve 10²⁰⁰ is the largest double,
    saturated by the `Swift.min`, not +∞.
11. **D6, the protocol `ChromaNormalization`.** The brief's comment had no allocation statement, and `docs.sh --audit`
    and both scanners graded it so. "and may allocate" was added (part 5).
12. **D9 step 9.** The latency assertions are at lines 236 and 238 of abbe2e9, not 235 and 237.
13. **Lines that moved since the brief was written.**
    - `ConstantQKernel.swift:341–342` (B-4) is now 345–346.
    - `ConstantQStrategy.swift:93–95` (A-9) is now 117–119.
    - `Nodes/STFTNode.swift:93–105` (A:B-5) is now 115–127.
    - `FloatScaling.magnitudes`, at `FloatRange.swift:88–96`, is now at 111–119.

### Seen, not in this cycle

- **`Gain` and the alpha-beta smoother narrow a `Double` parameter to `Float`,** as fix-m5b's report also says:
  - `Sources/ZTronDSPDesign/Stages/Gain.swift:93`, `let factor = Float(amount.linear)`;
  - `Sources/ZTronDSPDesign/Stages/SmoothingStages.swift`, lines 155–156, 170, 174, 211 and 216–217.

  `ChromaFold`'s threshold and floor no longer narrow (D6).
- **The stock time-domain kernels of M2 return ±∞ beyond the range** (CR-040 item 1). `Gain(.linear(0x1p100))` gives
  ±∞ for samples above 2²⁸. The audits behind it are fed white noise of amplitude 0.5
  (`expectNoAllocationsRunning`, `Sources/ZTronDSPTesting/AllocationAudit.swift:249`). The decimators no longer depend
  on it (D3's head-room).
- **O-14 has no diagnostic of its own.** Swift 6.4 says "failed to produce diagnostic for expression; please submit a
  bug report" for `if x { STFT(…) } else { ConstantQ() }`, and the fixture pins that (D9 step 2).
- **A:B-8 waits for the owner** (above). With the declared latency, 39 335 against 37 750 at 48 kHz, and 18 919
  against 17 342 at 22.05 kHz.

## 5. Change requests and decisions

### CR-041, word for word as written

`Docs/Process/changes/CR-041.md`, Status Proposed. It was written from the brief's text at D0.8 (18:31). Its six
places for figures were filled with measured ones: those of items 1, 2 and 3 (two) and item 5's at D10.1 (19:50), and
item 5's cost after D10.5 (20:31).

~~~markdown
# CR-041 — What fix cycle 1 of M5c decides: the hop's bound, the geometry at every index, what the steps of §6.8 accept, the class of bin 0, the chroma norm made on the control context and computed in double precision, RT-2 per frame or chunk, the row of WP-523

| Field | Value |
|---|---|
| Status | Proposed |
| Kind | Clarification and amendment of O-17 (§5.8), §6.8 (the geometry, `ConstantQ`, `ConstantQScale`, `ChromaFold`), §5.3 and §5.11.1 (the chroma normalisation), RT-2 (§5.6) and §12 (the row of WP-523); amends the readings of CR-022 items 5 and 8 and the wording of CR-040 item 5; several items |
| Raised by | Implementer of fix cycle 1 of M5c (fix-m5c); WP-517 … 524. It takes over Verifier A's proposals CR-A2 and CR-A3 (CR-A1 is CR-033) and Verifier B's change request A (its change request B is CR-040 item 1) |
| Raised on | 2026-11-30 |
| Packages paused | none: work continues on the proposed reading and is reworked if the owner decides otherwise |
| Approved by | |
| Approved on | |

## What

1. **The hop's bound, and the octaves a hop exists for** (WP-519, 521, 522a, 522b, 524; A-4, A-5, B-5; audit A's G5;
   CR-022 item 5). §6.8 and O-17 ask for a hop divisible by 2^(octaves − 1) and give it no upper bound. The code bounds
   it at 2²⁴ (`ConstantQSchedule.longestHop`), so from 26 octaves on no hop exists. Proposed, after "`hop` must be
   divisible by 2^(octaves − 1)": "and at most 2²⁴ samples (`DSP.longestTransformLength`). A transform with a hop
   (`ConstantQ`, `ChromaCQT`) therefore spans at most 25 octaves, and more are refused when the pipeline is attached,
   naming `octaves`. A hop above 2²⁴ is refused naming 2²⁴. A hop that is no multiple is refused naming the nearest
   multiples, each of them legal. `ConstantQScale`, which has no hop, keeps its 32 octaves."
2. **The geometry at every index** (WP-517; A-1, B-1, B-2, and the backlog items A:B-1 and A:B-2 of Verifier A).
   §6.8 defines f_k = f_min·2^((k + tuning)/B) and N_k = ⌈Q·f_s / (f_k + γ/α)⌉ for every k. In `Double` and `Int` they
   leave their range far from the bins of a geometry. Proposed, in §6.8 after the geometry: "`frequency(ofBin:)` and
   `atomLength(ofBin:)` are defined for every `Int`. Where f_k leaves the range of `Double`, it is
   `Double.greatestFiniteMagnitude` above it and 0 below it. Where N_k exceeds `Int.max`, or f_k + γ/α is 0, it is
   `Int.max`. Far below bin 0 the lengths are the formula's, and no frame holds them." This is CR-040 item 1's
   saturation, for the `Double` and `Int` results of the geometry.
3. **What the steps of §6.8 accept** (WP-523, 524; A-10, B-9, A-13, A-14, A-15, B-12, and Verifier A's backlog item
   A:B-9). §9.3 forbids a trap reachable from public API, and §6.8 bounds neither axis these steps read. Proposed, in
   §6.8:
   - for `ConstantQScale`: "It follows a linear-frequency axis of 2 to 2²³ + 1 bins, the spectra of a transform of at
     most 2²⁴ points, whose Nyquist frequency is positive and at most half the largest `Double`. Another axis is refused
     when the pipeline is attached (`unsupportedConfiguration`), and the reason names the bound.";
   - for `ChromaFold`: "It folds a constant-Q axis whose bins per octave are a multiple of 12 from 12 to 1 200, of at
     most 32 octaves of them. Bins per octave outside that are refused naming the nearest legal values, and a longer
     axis is refused with `unsupportedConfiguration`. Every positive finite lowest frequency has a pitch class."
4. **The class of bin 0** (WP-524; Verifier A's backlog item A:B-10; Verifier A's CR-A3). §6.8 says "Bin k belongs to
   pitch class round(12·k / B) mod 12". Read literally, bin 0 is class 0, which a chroma feed labels C (VC-5), whatever
   note the transform starts on. In CR-A3's words, the sentence becomes: "Bin k belongs to pitch class
   (c₀ + round(12·k / B)) mod 12, where c₀ is the class of the semitone nearest to f_min, C being 0; so each class
   collects the B/12 bins nearest to its semitone in every octave, and the classes are C first whatever note the
   transform starts on. Tuning has already moved the bins and does not move the classes." This is what `ChromaFold`
   does and documents. Item 3 extends it to every positive finite f_min.
5. **The chroma normalisation, made on the control context and computed in double precision** (WP-524; A-16, A-17,
   B-13, B-14, and the backlog items A:B-11, BL-5 and BL-8; CR-022 item 8).
   - §5.11.1 puts a strategy's members on the control context, and `ChromaNormalization.norm(of:)` was called on the
     analysis thread for every frame, the shape of CR-040 item 4.
   - NUM-1 and CR-040 item 1 ask for finite results. Yet the fold summed, normalised and divided in single precision,
     and narrowed `threshold` and `floor` to it. So loud frames whose exact chroma single precision holds came out as
     twelve zeros, and the L2 norm overflowed from 2·10¹⁹.

   Proposed, for §5.3's chroma row and for §6.8: "`ChromaNormalization` makes, on the control context, the
   `ChromaNormFunction` that the analysis thread calls once per frame (`makeNorm()`), as `MaskStrategy.makeMask` does
   (CR-040 item 4). The fold sums the magnitudes of a class, applies the threshold, takes the norm and divides in
   double precision, and uses `threshold` and `floor` as the `Double`s they are given as. A frame whose norm is 0, not
   finite or below `floor` is twelve zeros; a quotient is at most `Float.greatestFiniteMagnitude`." The public surface
   gains `ChromaNormFunction`, its `norm(of:)`, `ChromaNormalization.makeNorm()` and the four stock `makeNorm()`. It
   loses `ChromaNormalization.norm(of:)` and the four stock `norm(of:)`.
6. **RT-2 per frame or chunk, through a C function pointer too** (WP-519, 521, 522a, 524; BL-1; Verifier B's change
   request A). RT-2 allows dynamic dispatch "once per kernel or node per block". CR-040 item 5 adds "per frame" for the
   node and each strategy object it holds. This batch also dispatches once per chunk, and through a C function
   pointer:
   - `plan.forward` through `any FFTPlan` once per octave frame;
   - the half-band decimator's C function once per octave per chunk of at most 1 024 samples;
   - the chroma norm once per frame.

   Proposed, in change request A's words, as RT-2's last sentence: "Dynamic dispatch — through a protocol, an
   existential, a closure or a C function pointer — is allowed once per kernel or node per block, and, for a node that
   works frame by frame or in chunks, once per frame or chunk for each member it holds (a transform plan, a
   normalisation function, a C kernel); never inside a per-sample or per-bin loop." If both are approved, this wording
   replaces CR-040 item 5's.
7. **The row of WP-523** (WP-523; Verifier A's CR-A2). The row asks for "≡ the dense projection computed in double
   precision, within 10⁻⁵ of the frame maximum", and does not say through which weights at the default sparsity of
   0.01.
   - Through the step's own thinned weights, the step is within 2.75·10⁻⁷.
   - Through the whole response, it is within 8.34·10⁻³ at sparsity 0.01 and 6.47·10⁻⁷ at sparsity 0.

   In CR-A2's words, the row becomes: "≡ the dense projection of the same weights computed in double precision, within
   10⁻⁵ of the frame maximum, at every sparsity; with sparsity 0, ≡ the projection through the whole response within
   10⁻⁵; a bin-centre tone peaks in its bin; powers use the squared response."

## Why

- Items 1 and 3: the code refused or trapped where the text was silent. A refusal with a reason is what O-17 and §9.3
  ask for, and a bound the code holds belongs in the text.
- Item 2: §6.8 defines the formula for every k. Returning +∞ or trapping is not a value of it, and saturating is CR-040
  item 1's answer.
- Item 4: the literal reading labels every A of a transform from A2 as C. The code's reading is the one under which the
  feed is "C first" and §6.8's acceptance holds.
- Item 5: the batch's other strategies already make, on the control context, the object the analysis thread calls.
  Double precision costs twelve conversions per frame and makes the fold exact wherever its result is representable.
- Item 6: read word for word, these calls break RT-2; read by its purpose (no dispatch in a per-sample loop, a bounded
  cost per block), none does. Two verifiers should not grade the same line differently.
- Item 7: under one reading the row is met by design, and under the other it is missed by design. The next verifier
  should not have to choose.

## Evidence

Measured on the iOS simulator `ztdsp-27` on 2026-11-30, unless a line says otherwise.

- Item 1:
  - before: at 7 octaves the hops `Int.max`, `Int.max − 1` and `Int.max − 62` stopped the process, and 16 777 217 was
    told "16777216 and 16777280", the second refused in its turn;
  - after, printed by a temporary `print` beside the assertions of
    `ConstantQScheduleTests.everyEntryRefusesAHopNearTheEndOfIntWithATypedError` and `everyHopAnErrorNamesIsAccepted`
    (removed afterwards):
    - at 7 octaves, `Int.max`, `Int.max − 1`, `Int.max − 62`, `Int.max − 63`, 16 777 217 and 16 777 280 are refused by
      `ConstantQSchedule`, `latency` and `makeNode` with "a hop of 9223372036854775807 samples is above the longest
      supported, 16777216 (2^24); the nearest is 16777216" (each with its hop), and by `ConstantQ(hop:)`,
      `.constantQ(hop:)`, `ChromaCQT(hop:to:)` and `.chromaCQT(hop:to:)` with the same reason after "Invalid parameter
      hop: " and before "(at ConstantQ[0])" or "(at Tap[0] › ConstantQ[0])";
    - at 7 octaves, `ConstantQSchedule`, `latency` and `makeNode` tell 0, −1 and `Int.min` "…cannot be used: the hop
      halves from each octave to the next, so for 7 octaves it is a multiple of 64 (2^6); the nearest is 64" (the four
      steps refuse them before, with "Invalid parameter hop: 0 is below 1", each with its hop), and the schedule tells
      1 and 63 the same; 100 is told 64 and 128, 500 is told 448 and 512, 1 000 is told 960 and 1 024, and every hop
      named is accepted. At 3 octaves 502 is told 500 and 504; at one octave 0 is told "a hop is at least one sample;
      the nearest is 1";
    - at 25 octaves the hop 16 777 216 is accepted (latency 469 762 023 samples), and 16 777 215 is told "…for 25
      octaves it is a multiple of 16777216 (2^24); the nearest is 16777216";
    - at 26 octaves the hops 512, 2²⁴ and 2²⁵ are refused naming `octaves`: "for 26 octaves the hop would be a multiple
      of 2^25, above the longest hop supported, 16777216 (2^24): no hop exists, and the transform spans at most 25
      octaves".
- Item 2:
  - before: `frequency(ofBin: .max)` was +∞ (B-1), and `atomLength(ofBin: −1 800)` with one bin per octave trapped
    (A-1);
  - after, printed by a temporary `print` beside the assertions of
    `ConstantQGeometryTests.theIndexFunctionsAreDefinedForEveryInt` (removed afterwards): from C1 at 1, 36, 64 and
    1 200 bins per octave, `frequency(ofBin: .max)` is 1.7976931348623157e+308 Hz and `atomLength(ofBin: .max)` 1
    sample; `frequency(ofBin: .min)` is 0 Hz and `atomLength(ofBin: .min)` 9 223 372 036 854 775 807 samples. At 36
    bins per octave bin 36 900 is 1.7976931348623157e+308 Hz, bin −1 800 is 2.9·10⁻¹⁴ Hz with an atom of `Int.max`
    samples, and bin −39 600 is 0 Hz with an atom of `Int.max` samples. At one bin per octave bin −1 800, which
    trapped, is 0 Hz with an atom of `Int.max` samples;
  - `theIndexFunctionsKeepTheirBitsInsideTheirRange` compared 336 138 frequencies bit for bit with the expression of
    abbe2e9, and none differed.
- Item 3:
  - before: axes of 2⁵⁸ + 1, 2⁶² + 1 and `Int.max` bins stopped the process (A-10), and a Nyquist frequency of the
    largest `Double` was refused as "a sample rate … not inf" (A:B-9); bins per octave of `Int.max − 6` … `Int.max`
    trapped, a lowest frequency of 1·10⁻³²² Hz trapped, and an axis of `Int.max` bins hung (A-13, A-14, A-15);
  - after, printed by a temporary `print` beside the assertions (removed afterwards):
    - `ConstantQScaleTests.aLinearAxisTheStepCannotComputeIsRefusedWithItsReason`: axes of 1, 2²³ + 2, 2⁵⁸ + 1,
      2⁶¹ + 1, 2⁶² + 1 and `Int.max` bins are refused with "Unsupported configuration: ConstantQScale needs the spectra
      of a transform of at most 16777216 points, from 2 to 8388609 bins: the linear-frequency axis at this position has
      9223372036854775807 (at ConstantQScale[1])", each with its count. An axis of 2²³ + 1 bins passes, and the frame
      check refuses its lowest bin ("…a single frame does not resolve it…"). Nyquist frequencies of the largest
      `Double`, +∞, NaN, 0 and −1 are refused with "Unsupported configuration: ConstantQScale lays its bins on a sample
      rate of twice the Nyquist frequency, which must be positive and finite: the linear-frequency axis at this position
      reaches 1.7976931348623157e+308 Hz", each with its value. Half the largest `Double` passes, and the geometry
      refuses "the atom of the lowest bin, at 1000.0 Hz, would be longer than 10¹² samples";
    - `ChromaTests.anAxisTheFoldCannotUseIsRefusedAtOnce`: bins per octave of `Int.max`, `Int.max − 6`, `Int.max − 7`,
      1 212 and 1 201 are refused with "Invalid parameter binsPerOctave: 9223372036854775807 bins per octave do not fold
      onto twelve pitch classes: chroma need a multiple of 12 from 12 to 1200, so that every semitone has as many bins;
      the nearest is 1200 (at ChromaFold[1])", each with its value. An axis of 385 bins of 12 per octave is refused with
      "Unsupported configuration: ChromaFold folds at most 32 octaves of 12 bins, 384 bins, the most a constant-Q axis
      has: the axis at this position has 385". The check alone refuses `Int.max` bins of 12 per octave and 38 401 of
      1 200 in the same words;
  - the class of bin 0 at the ends of `Double` (computed by the designer): note −12 924, class 0, for the least
    subnormal; note −12 195, class 9, for 440·2⁻¹⁰²² Hz and its predecessor; note 12 252, class 0, for the largest
    `Double`. Measured by `ChromaTests.theLowestBinOfAnyPositiveFrequencyHasAClass`, with a temporary `print` that
    computed the note from its own logarithms: bins 0 … 3 are classes 0, 1, 2, 3 at 5·10⁻³²⁴ Hz (note −12 924) and at
    1.7976931348623157e+308 Hz (note 12 252), and 9, 10, 11, 0 at 9.790324977431686·10⁻³⁰⁶ Hz and its predecessor
    (note −12 195), as the designer computed.
- Item 4: Verifier A's 72 tones from A2 all peak in their class under the code's reading (`WP-524-A.md`;
  `ChromaTests.aBinBelongsToTheClassOfTheSemitoneNearestToIt`).
- Item 5:
  - before: `.max` gave twelve zeros from 1.5·10³⁷ a bin, and `.l2` from 10¹⁹; `.none` and `.l1` gave them at 3·10³⁷
    (A-16, A-17, B-13); a threshold or a floor of the largest `Double` made every frame zeros (BL-5);
  - after:
    - `ChromaTests.aLoudFrameIsNormalisedAsTheDefinitionSays`, with a temporary `print` beside its assertions (removed
      afterwards): frames of 24 bins of 1, 10¹⁸, 10¹⁹, 2·10¹⁹, 10³⁰, 1.4·10³⁷, 1.5·10³⁷, 3·10³⁷ and the largest
      `Float` are twelve 1s under `.max`, twelve 0.083333336 under `.l1`, twelve 0.28867513 (1/√12) under `.l2`, and
      under `.none` twelve copies of the class sum 2v: 2·10¹⁹ for bins of 10¹⁹, and 3.4028235e+38, the largest
      `Float`, for bins of the largest `Float`;
    - `ChromaTests.theStockNormsAreFiniteForEveryFiniteFrame` prints "measured D6 norms of twelve …": l1, l2, max and
      none of twelve values of the largest `Double` are 1.7976931348623157e+308 three times and 1; of 5·10⁻³²⁴ they
      are 6·10⁻³²³, 1.5·10⁻³²³, 5·10⁻³²⁴ and 1; of the least subnormal `Float` 1.68·10⁻⁴⁴, 4.854·10⁻⁴⁵,
      1.401·10⁻⁴⁵ and 1; of 10²⁰⁰ 1.2·10²⁰¹, 3.4641016151377546·10²⁰⁰, 10²⁰⁰ and 1; of 10⁻²⁰⁰ 1.2·10⁻¹⁹⁹,
      3.4641016151377545·10⁻²⁰⁰, 10⁻²⁰⁰ and 1; of 2·10¹⁹ 2.4·10²⁰, 6.928203230275509·10¹⁹, 2·10¹⁹ and 1;
    - `ChromaTests.aThresholdAndAFloorBeyondSinglePrecisionAreUsedAsTheyAre`, with a temporary `print`: class sums of
      three times the largest `Float` (1.02·10³⁹) pass a threshold and a floor of 10³⁹ as twelve 1s, and sums of twice
      it (6.8·10³⁸) are twelve zeros under either; `ChromaCQT(threshold: .greatestFiniteMagnitude)` attaches and
      runs;
  - the cost: `Scripts/benchmarks.sh --launches 3` on `FullAnalysisAuditTests` (Release, the best of three launches)
    gives one block of 512 frames at 48 kHz, source included, 79 342.1 ns before the cycle and 79 821.9 ns after it,
    +0.60 %. "measured WP-541" (Release, 10 000 blocks, the processor time of their thread, one run each, with 0
    allocations) gave 1.186451167 s before, in the run of every target (118.6 µs a block); after, 0.985044834 s in
    the run of every target (98.5 µs a block), and 1.023626583 s, 1.034945417 s and 1.150094917 s in three runs of
    `ZTronDSPAnalysisTests` alone (102.4, 103.5 and 115.0 µs a block).
- Item 6:
  - `Nodes/ConstantQNodes.swift` (`transform`, `HalfBandDecimator.process`) and `Nodes/ChromaNodes.swift`;
  - every allocation audit of these nodes passes, and fails when an allocation is added (WP-521-B.md, WP-524-B.md);
  - the counting backend of Verifier B shows one transform per octave per hop (`r13_oneTransformPerOctavePerHop`).
- Item 7: `WP-523-A.md` (Verifier A's `ref-results-alignment-pseudo-chroma.json`, key `523.dense`):
  - `ConstantQScaleTests.thePseudoConstantQOfTheFixturesEqualsTheDenseProjection` compares at sparsity 0;
  - `ConstantQStabilityTests.theBandsOfEveryStressSignalAreSumsOfNonNegativeTerms` compares at the default sparsity,
    through the step's own weights summed in double precision.

## Sections affected

§5.3 (the chroma row), §5.6 (RT-2), §5.8 (O-17), §5.11.1, §6.8 (the geometry, `ConstantQ`, `ConstantQScale`,
`ChromaFold`), §12 (the row of WP-523).

## For a split (§11.7)

None.

## Open blocking findings carried (FIX-3)

None is left open. These blocking findings are settled in fix cycle 1 of M5c on the readings proposed here and in
CR-040, and are reworked if the owner decides otherwise:

| Finding | Settled on the reading of |
|---|---|
| A-4, A-5, B-5 (WP-519; reached from WP-521, 522a, 522b, 524) | item 1 |
| A-1, B-1 (WP-517) | item 2 |
| B-2 (WP-517) | item 2 and CR-040 item 1 |
| A-10, B-9 (WP-523); A-13, A-14, A-15, B-12 (WP-524) | item 3 |
| A-16, A-17, B-13, B-14 (WP-524) | item 5 and CR-040 item 1 |
| A-6, B-7 (WP-521, 522a); A-11, B-10 (WP-523) | CR-040 item 1 |

## Owner's decision

<empty>

What would be reworked if the owner decides otherwise:

- **Item 1, another bound:** `ConstantQSchedule.longestHop` and `mostOctaves` take the other values, and the tests the
  new figures.
- **Item 2, refusing instead of saturating:** the two functions would throw, a change of public signature. Their
  callers in the package pass only indices they made, and would not change.
- **Item 3, other bounds:** `ConstantQScale`'s `mostBins`, and `ConstantQGeometry.mostOctaves` and
  `mostBinsPerOctave`, take them.
- **Item 4, the literal reading:** `pitchClasses` drops c₀. The chroma of a transform from A2 then labels its A's as C,
  and the tests from A2 are re-pinned.
- **Item 5 declined** (a §5.11.1 row "A chroma norm | `ChromaNormalization` | Analysis thread" in its place):
  - `norm(of:)` returns as the requirement, and `makeNorm()` and `ChromaNormFunction` go;
  - the digest, `Docs/API/spec-map.tsv`, the extension guide and the compile fixture revert;
  - the fold stays in double precision, which NUM-1 asks for on its own.
- **Item 6 declined:** a frame node batches its frames so that it dispatches once per block, a package of its own.
- **Item 7, the whole response at the default sparsity:** the default `sparsity` of `ConstantQScale` becomes 0, or
  the row's tolerance 10⁻²; no other code changes.
~~~

**The figures against the design.**

- **The designer's figures that CR-041 keeps were reproduced.** Item 5's "the L2 norm overflowed from 2·10¹⁹" is the
  class sums of frames of 10¹⁹ a bin; D6's mutation of `EuclideanChromaNorm` reproduced it.
- **One sentence of mine was corrected before the end.** My first D10.1 text of item 1 implied that the four steps tell
  0, −1 and `Int.min` "the nearest is 64". They refuse them first, with "Invalid parameter hop: 0 is below 1". It is
  the schedule, `latency` and `makeNode` that tell them "the nearest is 64", and the sentence now says so.
- **Where the design's figures differ, outside CR-041.** In `half-band-decimator.md`, the head-room gives
  ℓ1(h) = 1.6292831910395762 and a largest bound of 0.7391131141647913, where the design had 1.6315 and 0.7413.

### The two notes under CR-022, word for word

Under item 5 (line 20):

~~~markdown
   *Note (fix cycle 1 of M5c, 2026-11-30):* the hop is also at most 2²⁴, so a transform with a hop spans at most 25 octaves. A hop above 2²⁴ is told 2²⁴, a hop the octaves cannot halve is told the nearest legal hops, and more octaves than a hop exists for are refused naming `octaves` (CR-041 item 1, Proposed).
~~~

Under item 8 (line 24):

~~~markdown
   *Note (fix cycle 1 of M5c, 2026-11-30):* `ChromaNormalization` makes, on the control context, the `ChromaNormFunction` the analysis thread calls (`makeNorm()`). The fold sums, normalises and divides in double precision, with `threshold` and `floor` as given; a frame is twelve zeros below the floor, and when its norm is 0 or not finite (CR-041 item 5, Proposed).
~~~

### For the owner: the brief's ten points, and what was done

1. **CR-041, items 1–7, Proposed.** It is written with every item and the figures measured. What would be reworked if
   you decide otherwise is in each item.
2. **The flush floor of the decimators** (D3). The head-room of 2⁻² is enough: test 3's largest bound is
   0.7391131141647913, below 1 − 10⁻³ at every depth up to 12. So the floor is 4·10⁻²⁰ of the signal, 388 dB below a
   full scale of 1 (it was 400), and not 8·10⁻²⁰. Of the three fixtures the brief named, only the `impulse` lines of
   the hash probe moved (cq5, cq7, cq7-gamma); `denormal` and `decaying-tail` kept their bits.
3. **The scaling's caveat** (CR-040 item 1). It was implemented as designed. What was measured:
   - a click of 2⁷³, 2⁸³ or 2¹⁰⁰ gives 2ᵉ times the coefficients of a click of 1, within 7.263834929392099e-23 of the
     largest magnitude;
   - in D4's quiet case, the 29 bands that read only quiet bins equal 2⁻⁶⁰ times their reference: "0 differ".
4. **The mixdown changed in M5a's file.** `ChannelMixer.sequence` (`Nodes/STFTNode.swift`, at the lines of part 1)
   remixes where the mean is not finite. `STFTTests.aMixdownOfChannelsNearTheLargestFloatIsTheirMean` covers it. Every
   finite mean keeps its bits: the hash probe's twelve stereo lines, through `STFT`, `Waveform`, `Level`,
   `Autocorrelation` and `ConstantQ`, did not move.
5. **A:B-8, the latency** (CR-022 item 2). Left as it is: 39 335 samples at 48 kHz against §6.8's half atom of
   37 750, and 18 919 at 22.05 kHz against 17 342.
6. **O-14 has no diagnostic of its own.** The fixture pins "failed to produce diagnostic for expression" (D9 step 2), and
   `compile-fixtures` counts 142 invalid fixtures.
7. **WP-541's cost.** +0.60 % by the benchmark (79 342.1 ns before, 79 821.9 ns after), below 3 %. Nothing to decide.
8. **The chroma's last bits move** (D6). 24 lines of the hash probe moved at D6, and only chroma ones.
   `git diff --stat -- Tests/Golden` is empty: no golden vector changed.
9. **B-12's third part.** D5 bounds the axis: an axis of more than `mostOctaves · binsPerOctave` bins is refused before
   any arithmetic on it, whether the hang falls under §9.3 or not. `anAxisTheFoldCannotUseIsRefusedAtOnce` holds it.
10. **The M2 kernels.** Nothing here changes them. The audits behind `Gain(.linear(0x1p100))` feed white noise of
    amplitude 0.5. The decimators no longer depend on the kernels' range (D3's head-room).

### Every decision taken in this cycle (from the notes)

- **D0.6, the probe's geometry.** `ConstantQScale(fmin: .hertz(440), octaves: 5, binsPerOctave: 12)`, because the
  defaults are refused after a frame of 2 048 (part 4, fact 1).
- **D3, test 1** asserts more than 30 frames (part 4, fact 3).
- **D3, test 2** feeds 65 536 samples at every octave count (part 4, fact 4).
- **D4, test 2's quiet case** asserts at least 10 bands (part 4, fact 6).
- **D4, test 3's seen-failing** was not run: the file may not be edited (part 4).
- **D5's messages** interpolate the constants: "1200" (part 4, fact 7).
- **D5, test 1 against the old code** leaves out its direct calls of `checkAxis` (part 4).
- **D6, the node's factory** captures `[threshold, floor]`, so the closure holds the two values, not the step, as the
  removed line's locals did. `process` reads `self.sums.baseAddress` (the brief's `sums.baseAddress`), spelled so that
  the local cannot be read as itself.
- **D6's tests** cannot run against the old code: their seen-failing is the mutations.
- **D6, the protocol `ChromaNormalization`.** "`makeNorm()` runs on the control context (§5.11.1); the function it
  returns belongs to the analysis thread" became "`makeNorm()` runs on the control context (§5.11.1) and may allocate;
  the function it returns belongs to the analysis thread". These are the words of the requirement's own comment, "it may
  allocate"; without them `docs.sh --audit` printed "docs: 1 finding (VIS-2)".
- **The order of D10.** First D10.4's hash probe, and the probe deleted. Then D10.5 and D10.6, which run code that no
  longer changes. Then the figures they gave went into CR-041, the stability notes and the register audit, documents
  only. Last, every gate of D10.4, so the gates saw the tree as handed over.
- **D10.3, row 13 of the register audit.**
  - Its Mutations cell counts 12 more mutations, all killed: the brief's D3 and D4 mitigations (eight); D1's two, the
    bound after the divisibility and the bound on the octaves; and D4's bound on the bins. The notes now carry those
    hazards.
  - Its Open cell also names `STFTTests.aMixdownOfChannelsNearTheLargestFloatIsTheirMean`.
  - Its "Notes against the code" cell and its Stress tests column stay as they were, as fix-m5b left its rows.
- **D10.1, CR-041's cost line.** It gives the benchmark, and "measured WP-541" before and after in the same all-target
  Release run, beside the three Release runs of the target alone.
- **B-14 and BL-8, seen failing statically.** `perf_annotations.py --root` ran on copies of `Sources/` under
  `.build/tmp`, deleted after, and the tree was not touched. The build with the setting on is the gate
  `check-perf-annotations.sh`.
- **The taps probe.** A temporary test checked the comment at `ConstantQNodes.swift:302` and the half-band note's "each
  tap is scaled exactly" against the real taps (part 1). It was deleted after its one run.
- **D10.4, the self-test of the perf-annotation list.** `Scripts/tests/test-check-perf-annotations.sh:41` pins the
  package's count of annotated functions. D3 and D6 add the brief's seven, so it reads 34 where it read 27. This is
  "the lines of any other test that a decision's change makes necessary". fix-m5a (21 → 25) and fix-m5b (25 → 27)
  changed the same line the same way.
