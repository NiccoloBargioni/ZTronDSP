# Fix cycle 1 of WP-501a … WP-512, WP-528, WP-534 … WP-538, WP-540 (fix-m5a)

All work below was done and seen passing in this cycle unless a line says otherwise. Two edited files are not named in
the brief's list: the line of another test, which the list allows when it is named, and D8's documentation of `Level`
(parts 1 and 4). One cell of the lens-R table stays open (part 4). Two gates failed on the first D12 run because of this
cycle's own changes; both were fixed and the gates passed again (part 3).

- **Brief and implementer.** `briefs/fix-designs/fix-cycle-1-m5a.md`, the fix design of 2026-11-29, with
  `briefs/60-common-rules-main-tree.md`. Implemented by fix-m5a alone: no sub-agent, workflow or other session.
- **Base.** `HEAD` 63fe08b ("Checkpoint: fix-m4b — check passed (round 0)"), branch `handover-chain`. `git status --short`
  was empty at the start. No commit appeared during the cycle: `HEAD` is still 63fe08b.
- **When.**
  - 2026-11-29 22:08 to 2026-11-30 01:35 Europe/Rome. The clock passed midnight during D11.
  - The task text said 2026-11-28 and the clock said 2026-11-29. Every date written in the tree is 2026-11-29, as the
    brief's texts give them.
- **Git.** Nothing committed, staged or stashed. No reset, checkout, clean, rebase or push. `git status --short` shows 49
  lines: 46 changed files and 3 new ones, this report among them.
- **Simulator.** Only `ztdsp-27` (36C3875A-8282-49E1-A35A-79475BF8FA22) was used, and it is shut down. Another project's
  `d100-cost69-27` was booted throughout and was not touched. No other simulator was used.
- **Disk.** 81 GiB free at the start, never below 76 GiB, 80 GiB at the end.
- **Notes and logs.**
  - Notes: `ZTronDSP-handoff/agent-states/fix-m5a-notes.md`.
  - Logs: `.build/logs/fix-m5a/`, with the scripts in `scripts/` and the undo specs in `specs/`. Each undo was applied and
    restored by `scripts/mutate.py`, with every file checked restored.

## 1. Files

Every path is relative to ROOT. No file was deleted. No file of another target (Metal, Design, IO, UI, the external
package, the gallery) was edited. `Docs/API/*.txt` did not change.

- **Core, production**
  - `Sources/ZTronDSPCore/Toolkit/Window.swift`: D1, D2, and `logged()`'s documentation (D6).
  - `Sources/ZTronDSPCore/Toolkit/OverlapAdder.swift`: documentation only (D11.2).
  - `Sources/ZTronDSPCore/Units/MelFormula.swift`: the protocol's documentation only (D11.1).
  - `Sources/ZTronDSPCore/Feeds/FeedSnapshot.swift`: `column(_:)` and its documentation (D9).
- **Analysis, production**
  - `Sources/ZTronDSPAnalysis/Windows/WindowAnalysis.swift` (D4, D5).
  - `Sources/ZTronDSPAnalysis/Windows/WindowDiagnostics.swift` (D6).
  - `Sources/ZTronDSPAnalysis/Steps/InverseSTFT.swift` (D6, D11.2).
  - `Sources/ZTronDSPAnalysis/Steps/ConstantQ.swift`, `Steps/ConstantQScale.swift`, `Steps/Tempogram.swift` (D6).
  - `Sources/ZTronDSPAnalysis/Nodes/CepstrumNodes.swift`, `Steps/Cepstrum.swift` (D7).
  - `Sources/ZTronDSPAnalysis/Nodes/LevelAndWaveformNodes.swift` (D8).
  - `Sources/ZTronDSPAnalysis/Steps/Level.swift`: `Level`'s documentation only (D8). **Outside the brief's list.** D8's
    change item 5 and its Moves ask for `Level`'s documentation, and the `Level` struct is in this file.
  - `Sources/ZTronDSPAnalysis/Export/FrameExports.swift` (D9).
  - `Sources/ZTronDSPAnalysis/Inversion/InversionReport.swift` (D10).
- **Core tests**
  - `Tests/ZTronDSPCoreTests/WindowTests.swift` (D1, D2, D3).
  - `Tests/ZTronDSPCoreTests/StatefulToolkitTests.swift`: the overlap-adder's tests (D11.2).
  - `Tests/ZTronDSPCoreTests/MedianNetworkTests.swift` (D11.3).
  - `Tests/ZTronDSPCoreTests/FeedTests.swift` (D9).
  - `Tests/ZTronDSPCoreTests/Golden/windows.json`, regenerated (D3.2).
- **Analysis tests**
  - `Tests/ZTronDSPAnalysisTests/WindowAnalysisTests.swift` (D4, D5, D6).
  - `Tests/ZTronDSPAnalysisTests/STFTTests.swift` (D1).
  - `Tests/ZTronDSPAnalysisTests/InverseSTFTTests.swift` (D1, D11.2).
  - `Tests/ZTronDSPAnalysisTests/CepstrumTests.swift`, `StabilityTests.swift` (D7).
  - `Tests/ZTronDSPAnalysisTests/LevelAndWaveformTests.swift` (D8).
  - `Tests/ZTronDSPAnalysisTests/ExportTests.swift` (D9).
  - `Tests/ZTronDSPAnalysisTests/InversionTests.swift` (D10).
  - `Tests/ZTronDSPAnalysisTests/MelTests.swift` (D11.1).
  - `Tests/ZTronDSPAnalysisTests/SpectralBenchmarkTests.swift`: **new** (D11.4).
  - `Tests/ZTronDSPAnalysisTests/Golden/window_analysis.json`, regenerated (D4.1).
- **Golden**
  - `Tests/Golden/generators/windows.py` (D3.2), `window_analysis.py` (D4.1), `cepstrum.py` (D7.1).
  - `Tests/Golden/manifest.json`: the three generators' lines, as `golden.sh --only <name>` writes them.
- **Scripts**
  - `Scripts/ci/perf-annotated.txt`: four lines, `CepstrumNodes.swift` `unwrap`, `removeRamp`, `addRamp` (D7.2) and
    `LevelAndWaveformNodes.swift` `meanSquareInDouble` (D8).
  - `Scripts/ci/benchmark-filters.txt`: one line, `ZTronDSPAnalysisTests/SpectralBenchmarkTests` (D11.4).
  - `Scripts/tests/test-check-perf-annotations.sh`: **not named in the brief's list**, line 41 only. It is "the lines of
    any other test that a decision's change makes necessary", which the list allows when the report names them. The
    self-test pins the package's own count of annotated functions, "perf annotations list: 21 functions annotated as
    listed". The four functions of D7.2 and D8 make it 25, and `Scripts/tests/run-all.sh` failed on it (part 3).
    fix-m1 set the count to 21 the same way (9c4b6f0).
- **Docs**
  - The numerics notes: `Docs/Numerics/window-smoothness.md`, `window-spectrum.md`, `cepstrum.md`,
    `complex-cepstrum.md`, `mel-filter-bank.md`, `median-network.md`.
  - `Docs/Numerics/register-audit-2026-11.md`: rows 16 … 19, 21 and 22 (lines 31 … 34, 36, 37) and their paragraphs
    (lines 543, 577, 594, 613, 660, 748, 787). Row 17 (line 32) is not in D12.2's list, but D11.4 settles B-14 for
    WP-507 too, and D12.2's rule moves every item this cycle fixes.
  - `Docs/Process/changes/CR-039.md`: **new**.
  - `Docs/Process/changes/CR-019.md`: one line under item 13.
  - `Docs/Process/reports/fix-cycle-1-WP-501-540.md`: **new**, this report.

## 2. Per item, in the order of the decisions

Ids are the verifiers' (A- for Verifier A, B- for Verifier B) and the audits' (GA-, GB-). "Seen failing" means: the named
spec was applied, the named tests were run on `ztdsp-27` in Debug, and the spec was restored. A *mutation* is a change of
code that no fix moved, used where a decision changes no code.

### D1 — A window is usable in both precisions or in neither (A-2, B-1, B-7, B-8)

- **What the code does now.**
  - `Window.samples(count:)` and `doubleSamples(count:)` return the two halves of one private `sampled(_:)`. It makes the
    window in both precisions and checks each with `check(_:precision:)` (formerly `checked`): double first, then single.
  - A window that is not finite, or zero everywhere, in either precision is refused by both entries. The message names
    the precision ("… in single precision").
  - `function()` returns `((Double) -> Double)?`, `nil` for the vDSP set, and no longer throws. `generated` no longer
    throws.
  - A window of one sample is its value at t = 0 (B-8). This is documented on `samples(count:)`, with no change of
    values; CR-039 item 5.
  - The vDSP Blackman of one sample, its half, and the symmetric Blackman of two samples are refused by both entries
    (B-7).
- **Cause.**
  - `samples(count:)` converted the checked doubles to `Float` without a check, and `doubleSamples(count:)` checked only
    its own precision.
  - For the vDSP set each entry checked its own vDSP call, so one window could get two verdicts.
- **Files, functions.** `Sources/ZTronDSPCore/Toolkit/Window.swift`: `sampled(_:)` (new, private), `samples(count:)`,
  `doubleSamples(count:)`, `generated`, `function()`, `check(_:precision:)`, and the documentation of the two entries.
- **Tests.**
  - `WindowTests.aWindowThatCannotBeUsedIsATypedError`, extended: five closures × two forms × both entries.
  - `WindowTests.theVDSPWindowsOfOneSampleHaveOneVerdict` (new).
  - `WindowTests.aWindowOfOneSampleIsItsValueAtZero` (new). It pins the values; no line is claimed for it.
  - `STFTTests.anUnusableWindowIsRefusedAtAttach` (new).
  - `InverseSTFTTests.anUnusableWindowIsRefusedAtAttach` (new).
- **Seen failing: yes.** Spec `d1-single-check` removes the single-precision check.
  - `aWindowThatCannotBeUsedIsATypedError`: 20 issues, each "reason?.contains("in single precision") → nil: <closure>,
    custom[.symmetric], samples|doubleSamples(count: 64|65): the samples were returned".
  - `theVDSPWindowsOfOneSampleHaveOneVerdict`: 3 issues, `refusedByBoth(.blackman, count: 1)`, `(.blackman.half, 1)` and
    `(.blackman.symmetric, 2)`. The double-precision samples [2⁻⁵⁴] were returned.
  - `STFTTests.anUnusableWindowIsRefusedAtAttach`: 10 issues. Two examples:
    - "1e39, .none: attached, and emitted 13 frames, 832 values not finite, the largest finite magnitude 0.0";
    - "1e39, .amplitude: … 0 values not finite, the largest finite magnitude 0.36131763". These are silently wrong
      frames (B-1).
  - `InverseSTFTTests.anUnusableWindowIsRefusedAtAttach`: 5 issues, for example "attached, and emitted 256 samples, 208
    not finite, 48 zero".
- **The brief's fact, corrected.** `{ t in t == 0.5 ? 4e38 : 1 }.symmetric` at 64 samples samples t = n/63, which is never
  0.5, so that window is usable at 64 samples. The test samples the symmetric forms at 65 (t = n/64) and the periodic ones
  at 64.
- `Scripts/external-parity.sh` after D1: "external-parity: passed". Its `DesignExampleTests` compares windows.

### D2 — A custom window compares by the values of its probes (B-2, A-7, B-9)

- **What the code does now.**
  - `Window.CustomShape.==` compares the probe values as numbers (`elementsEqual`): every NaN equals every other, and +0
    equals −0.
  - `hash(into:)` hashes them the same way: one NaN, and −0 as +0.
  - The brief's comments are in place. Custom windows that agree as numbers are equal.
- **Cause.** `==` and `hash(into:)` compared bit patterns. The test asserted a tautology (`a == b || a != b`) and `a == a`.
- **Files, functions.** `Sources/ZTronDSPCore/Toolkit/Window.swift`: `CustomShape.==` and `CustomShape.hash(into:)`.
- **Tests.** `WindowTests.customWindowsCompareByTheirProbeValues` (name kept):
  - two Hann closures written apart are equal, hash equal, and make a `Set` of one, for the plain, `.symmetric` and
    `.logged()` forms;
  - 0.25 at t = 1/2 differs, and so does the Hamming closure;
  - B-9's `t - 0.5` and `-(0.5 - t)` are equal;
  - `.nan` and `-.nan` are equal, with equal hashes.
- **Seen failing: yes.**
  - Gate m501c appends an address comparison to `==`: 5 issues, for example "a == b && a.hashValue == b.hashValue →
    false (two closures written apart …)". The others are the symmetric, logged, rising/negated and NaN pairs.
  - With the bit-pattern comparison restored in both `==` and the hash: 2 issues.
    - "rising == negated && rising.hashValue == negated.hashValue → false: +0 and −0 at a probe point are one value".
    - "undefined == alsoUndefined → false: every NaN at a probe point is one value".

### D3 — The vDSP set: the symmetric forms tested; the golden grid at 4 096 (B-4; A-1, B-5)

- **3.1, B-4.**
  - `WindowTests.theVDSPWindowsAreTheVDSPCallsBitForBit` now compares the symmetric form of all four vDSP windows:
    `.hann`, `.hann(.normalized)`, `.hamming` and `.blackman`.
    - At 1, 2, 7, 64, 1 000 and 2 048 samples, in both precisions, the form is vDSP of count − 1 closed by its first
      value, bit for bit.
    - `.symmetric.half` is its first (count + 1) / 2 values.
    - One sample is [1].
    - At two samples, Hann (both scalings) and Blackman are refused by both entries, and Hamming is [h₀, h₀].
  - No production code changed.
  - **Seen failing: yes.** Gate m501a (`values[count - 1] = 0`) gave 15 issues. Two examples: "symmetric → [1034147596,
    0] expected → [1034147596, 1034147596]: hamming.symmetric, 2 samples", and "blackman.symmetric, 7 samples in double
    precision".
  - Hann and single-precision Blackman cannot see this gate: their first sample is 0.
- **3.2, A-1 and B-5.**
  - `Tests/Golden/generators/windows.py` adds 4 096 to its counts. It was regenerated with `PYTHONDONTWRITEBYTECODE=1
    TMPDIR=… Scripts/golden.sh --only windows`, which printed "manifest written: 207 files of 29 generators, 0 pending".
  - The 120 old cases are byte-identical and in their old order. 20 cases of 4 096 samples are added, for 140.
  - `WindowTests.thePackageWindowsMatchTheirOracle` pins `7 * 2 * (3 + 4 + 3)`.
  - **Seen failing: yes.** With the `HEAD` `windows.json` put back: "golden.cases.count → 120, 7 * 2 * (3 + 4 + 3) → 140".

### D4 — The first null from the window's own transform; the overlap-add threshold pinned (A-4, GA-4; B-11)

- **4.1, what the code does now.** `WindowAnalysis.spectrum(of:checkpoint:)` finds the first null with
  `firstNull(of:nearPoint:step:checkpoint:)`.
  - It starts from the grid's first local minimum k.
  - It scans `power(of:at:)` at 64 points per grid step over [max(k − 2, 0)·h, (k + 1)·h]. That is the window's own
    transform, |Σ w[n]·e^(−j2πfn/N)|², in double precision, with the phasor set afresh every 256 samples.
  - It takes the scan's first local minimum (else its least point) and refines it by golden section to 10⁻⁹ bin.
  - It serves every window: where the transform has no zero, the first null is its first local minimum (GA-4).
- **Cause.** The null was taken from a chord between neighbouring complex values of the padded transform. The periodic
  Blackman has two zeros, at 3 bins and about 3.055 bins, with a −96 dB lobe between them, so a chord through points that
  straddle both landed between them.
- **Files, functions.**
  - `Sources/ZTronDSPAnalysis/Windows/WindowAnalysis.swift`: `spectrum(of:checkpoint:)`,
    `firstNull(of:nearPoint:step:checkpoint:)` (new), `power(of:at:)` (new).
  - `Tests/Golden/generators/window_analysis.py`: frames 64, 100, 333, 999, 1 000, 1 001, 1 024, 1 500, 2 000, 3 000
    and 4 096, for 88 cases. The 24 old cases are identical.
- **Tests.**
  - `WindowAnalysisTests.theFiguresOfTheStockWindowsEqualTheReference` (name kept). It has 88 cases, and its transform
    length now follows `nextFastLength(16·count)`.
  - `WindowAnalysisTests.theFirstNullIsWhereTheTransformItselfIsZero` (new). Measured first nulls, in bins:

    | Window | Frame | First null |
    |---|---|---|
    | Blackman | 98 | 5.999999999681394 |
    | Blackman | 100 | 6.0000000001434115 |
    | Blackman | 162 | 6.000000000203613 |
    | Blackman | 206 | 5.999999999943665 |
    | Blackman | 330 | 5.999999999770092 |
    | Blackman | 999 | 5.999999999920646 |
    | Blackman | 1 000 | 5.999999999946627 |
    | Blackman | 1 001 | 5.99999999998192 |
    | Hann | 64 | 4.0 |
    | Hann | 100 | 3.999999999856589 |
    | Hann | 1 000 | 4.000000000064133 |

  - Against the oracle, over the 88 cases, the worst difference is 5.97·10⁻⁷ bin.
- **Seen failing: yes.**
  - Spec `d4-chord` puts the chord block back.
    - The golden test gives 7 issues, "deviation … exceeds 0.05", for Blackman at 100 (6.081219757403232), 999, 1 000,
      1 001, 1 500, 2 000 and 3 000.
    - The new test gives 10 issues: all eight Blackman frames (98 reads 6.0786389293528185, …), plus Hann at 100
      (4.002369545371556) and 1 000 (4.002538555494636). That is more than the brief's "100, 999, 1 000, 1 001", because
      the test's tolerance is 10⁻⁶.
  - Spec `d4-narrow` makes the bracket one step narrower. The new test gives 4 issues (98 reads 6.110110508874058, and
    162, 206, 330), while the golden test passes. This undo is why the new test exists.
- **4.2, B-11.**
  - `WindowAnalysisTests.theOverlapAddVerdictTurnsAtItsThreshold` (new). Its ripples at 1 024 samples:

    | Window | Hop | Ripple |
    |---|---|---|
    | Gaussian σ 0.1 | 128 | 1.1530265660424553e-05 |
    | Kaiser β 14 | 128 | 4.746677177358313e-06 |
    | Kaiser β 24 | 128 | 9.96695338360499e-10, inside (10⁻¹⁰, 10⁻⁹) |
    | Hann (frame 256) | 64 | 3.330669073875469e-16 |

  - No production code changed.
  - **Seen failing: yes.** Gate m501f2 (the threshold ×10⁶) gives 3 issues, "isConstantOverlapAdd → true,
    row.isConstant → false", for Gaussian σ 0.1, Kaiser β 14 and Kaiser β 24. ×10 gives 1 issue, the β 24 row.
- `window-spectrum.md` lines 7, 21 and 34 were rewritten.

### D5 — A jump of the window placed between the frame's own samples (A-3, B-10, GA-2, GB-5)

- **What the code does now.** `WindowAnalysis.jumps(ofDerivative:on:peak:window:frame:)` places a jump of order 0 on the
  frame's own samples when the frame is above 4 096 samples.
  - Around the place found on the grid of 2¹² points, it takes the steepest step of the window sampled on its own frame:
    `steepestStep(of:around:reach:)`, with reach frame / 4 096 + 2.
  - The samples come from `grid(of:intervals:)`, extracted from `grids(of:frame:)`, and are made once per call.
  - WIN-6's limit, 2⁻¹² of the frame, is kept. CR-039 item 1 proposes WIN-4's reading.
- **Cause.** The jump was placed on the finest grid, 2⁻¹² of the frame, which is coarser than a sample above 4 096
  samples.
- **Files, functions.** `Sources/ZTronDSPAnalysis/Windows/WindowAnalysis.swift`: `grid(of:intervals:)` (new),
  `grids(of:frame:)`, `jumps(ofDerivative:on:peak:window:frame:)`, and the initialiser's call.
- **Tests.** `WindowAnalysisTests.anInteriorJumpIsLocatedWithinOneSample(frame:position:)` (name kept).
  - It adds 8 192, 16 384 and 65 536 samples, and holds the place within one sample (`1.0 / Double(frame)`).
  - Measured, in samples off: 64, 0.0047; 1 024, 0.0858 and 0.075; 4 096, 0.176; 8 192, 0.48; 16 384, 0.1 and 0.46;
    65 536, 0.18.
- **Seen failing: yes.** Spec `d5-no-refinement` gives 2 issues.
  - 16 384: "abs(jump.position − position) → 0.00011962890624994671, 1.0 / Double(frame) → 6.103515625e-05: found at
    0.5999755859375". That is 1.96 samples off.
  - 65 536: "→ 0.00011718750000000444 … 1.52587890625e-05: found at 0.2442626953125". That is 7.68 samples off.
- `window-smoothness.md` lines 7, 19, 44 and 51 were updated. For GA-2 and GB-5, CR-039 is filed (item 1).

### D6 — Every step of the analysis target that takes a window logs it (A-6)

- **What the code does now.** A window written `.logged()` is reported once per attachment by `STFT`, `InverseSTFT`,
  `ConstantQ`, `ConstantQScale` and `Tempogram`.
  - `InverseSTFT` has an internal `let logs: Bool`, and its key holds it. Its public initialiser takes `window.isLogged`.
    `STFT.inverse` passes `false`, so the pair reports its window once.
  - `ConstantQ` and `ConstantQScale` log with the first atom's length and no hop.
  - `Tempogram`'s key gains `logs`.
  - `WindowDiagnostics.logAttachment(of:frame:hop:)` takes `hop: Int?`. Without a hop it writes no overlap-add lines.
  - `Window.logged()`'s documentation names the five steps. It says that `STFT.inverse` does not log again and that a
    filter design does not log.
- **Cause.** Only `STFT` called the logger.
- **Files, functions.**
  - `Sources/ZTronDSPAnalysis/Windows/WindowDiagnostics.swift`: `logAttachment(of:frame:hop:)` and the header.
  - `Sources/ZTronDSPAnalysis/Steps/InverseSTFT.swift`, `Steps/ConstantQ.swift`, `Steps/ConstantQScale.swift`,
    `Steps/Tempogram.swift`: their lowering closures and keys.
  - `Sources/ZTronDSPCore/Toolkit/Window.swift`: `logged()`'s documentation.
- **Tests** (new):
  - `WindowAnalysisTests.aLoggedSynthesisWindowIsReportedOncePerAttachment`;
  - `WindowAnalysisTests.aLoggedAndAnUnloggedInverseAreDifferentSteps`;
  - `WindowAnalysisTests.theConstantQStepsAndTheTempogramReportALoggedWindow`: 17 lines, no hop, no overlap-add line.
    It reads "window hann: 7339 samples" for the two constant-Q steps and "384 samples" for the tempogram.
- **Seen failing: yes.** Every file was restored after each spec.
  - Without the call in the inverse's closure:
    - `aLoggedSynthesisWindowIsReportedOncePerAttachment`, 2 issues, "once.count → 0: one report per attachment";
    - `aLoggedAndAnUnloggedInverseAreDifferentSteps`, "heard.count == 1 → false".
  - With `logs` out of the inverse's key, the second test alone fails.
  - Each of `ConstantQ`, `ConstantQScale` and `Tempogram` without the call fails with "heard.count → 0: <step>: one
    report per attachment".
- **Behaviour change named by the brief.**
  - Logged windows are reported by four more steps.
  - `STFT(window: w.logged()).inverse != InverseSTFT(window: w.logged())` now, since the two differ in `logs`. Unlogged
    windows compare as before.

### D7 — The cepstrum's floor at the transform's error floor; RT-7 layer 2 of the cepstrum nodes (GA-1, A-12; B-15)

- **7.1, what the code does now.**
  - For `.real` and `.power`, `CepstrumNode.process` raises the magnitude under the logarithm to the larger of the floor
    and 10⁻⁷ of the frame's largest magnitude (`Cepstrum.relativeFloor`). For `.power` that is 10⁻¹⁴ of the largest
    |X|². It costs one `vDSP_maxvD` per frame.
  - `.complex` keeps the absolute floor, because it is inverted.
  - The documentation of `Cepstrum` says so; CR-039 item 2.
- **Cause.** The absolute floor, 10⁻¹⁰, lies far below the single-precision transform's own error floor, which is 0.5 to
  1.7·10⁻⁷ of the frame's largest (CR-019 item 11). So the logarithm weighed bins of round-off as signal.
- **Files, functions.**
  - `Sources/ZTronDSPAnalysis/Nodes/CepstrumNodes.swift`: `CepstrumNode`'s `relativeThreshold`, `init` and `process`.
  - `Sources/ZTronDSPAnalysis/Steps/Cepstrum.swift`: `relativeFloor` and the documentation.
  - `Tests/Golden/generators/cepstrum.py`: the same floor. Every file it writes is byte-identical; only its source hash
    moves.
- **Tests.**
  - `CepstrumTests.theCepstralPitchOfALowHarmonicFixtureIsWithinOnePerCentOnEveryFrame(frequency:)` (new): 97, 233 and
    415.3 Hz.
  - `CepstrumTests.thePitchOfAHarmonicFixtureIsWithinOnePerCent(fundamental:)` (name kept; it now prints).
  - `CepstrumTests.theFloorUnderTheLogarithmIsRelativeToTheFrame` (new).
  - `StabilityTests`: the helper `cepstra(of:frame:hop:floors:)` and
    `theRealCepstrumOfTheStressSpectraIsItsDefinitionRoundedOnce` take the relative floor into the definition.
- **Seen failing: yes.** Spec `d7-absolute-floor` removes the line.
  - At 97 Hz: "18 of 57 frames off by more than 1 %, the worst by 3.3511289616221003 %".
  - At 233 Hz the worst is 0.8387618822089592 %, and at 415.3 Hz 0.2989047239006414 %. Both pass.
  - The floor test gives 3 issues:
    - `.real` c[0] is −13.795272827148438 for −9.194600044192043;
    - `.real` c[1] is 0.02023756504058838 for 0.01574032778413898;
    - `.power` c[0] is 528.5342407226562 for 338.16267989062544.
  - The stability test fails with "beyond → [full-scale-sine, dc, nyquist at floor 1e-10]".
- **7.2, B-15.**
  - `unwrap`, `removeRamp` and `addRamp` are extracted from `process` as static functions of `CepstrumNodes.swift`. Each
    is in `#if ZTRONDSP_PERF_ANNOTATIONS` / `@_noAllocation @_noLocks`, and all three are listed in
    `Scripts/ci/perf-annotated.txt`.
  - `Scripts/check-perf-annotations.sh` printed "perf annotations: all checks passed".
  - **Seen failing: yes.** With the block of `unwrap` removed, `--fixtures` printed "listed, not annotated:
    Sources/ZTronDSPAnalysis/Nodes/CepstrumNodes.swift unwrap" and "perf annotations: 1 check(s) failed".
- **Notes updated.**
  - `cepstrum.md`: hazard 2, the table, the windowed-constant paragraph, mitigations 1 and 2, the stress test, and the
    register paragraph.
  - `complex-cepstrum.md`: hazard 4 and the mitigation.
  - The WP-510 figures of `complex-cepstrum.md` do not move. Re-measured: `full-scale-sine` 3.5254758819550807e-07,
    `impulse` 2.027961869544015e-07, ….

### D8 — `Level` reads a finite level for every signal (B-6)

- **What the code does now.**
  - For `.rms`, a single-precision mean square that is not finite is summed again in double precision. This is
    `LevelNode.meanSquareInDouble(_:_:)`, annotated and listed in `perf-annotated.txt`.
  - Every value is clamped to 770.6368 dB, the level of the largest finite sample (`ceiling`). So a window that holds +∞
    reads 770.64 dB, never ∞.
  - `Level`'s documentation states the range, −160 dB to 770.64 dB. It makes no NaN claim: `.peak`'s `vDSP_maxmgv`
    makes none.
- **Cause.** `bound.meanSquare` sums squares in single precision. For finite samples from about 1.8·10¹⁹ the sum
  overflows above 3.4·10³⁸, and nothing bounded the level.
- **Files, functions.**
  - `Sources/ZTronDSPAnalysis/Nodes/LevelAndWaveformNodes.swift`: `LevelNode`'s `ceiling`, `init`, `process` and
    `meanSquareInDouble(_:_:)`.
  - `Sources/ZTronDSPAnalysis/Steps/Level.swift`: the documentation (part 1).
  - `Scripts/ci/perf-annotated.txt`: one line.
- **Tests.**
  - `LevelTests.constantsAndSilenceReadWhatTheyAre` (name kept). It adds constants from 10¹⁷ to 10²⁰, the largest float,
    and a 1 kHz sine of 2·10¹⁸, for both kinds, each against the definition from the same samples within 10⁻⁴ dB.
    Measured: 340.0, 360.0, 380.0, 400.0 and 770.6368 dB; the sine reads 363.0103 (rms) and 366.0206 (peak).
  - `LevelTests.aFrameHoldingInfinityReadsTheCeiling` (new): 770.6368 dB for both kinds.
- **Deviation from the brief.**
  - Through `process(_:format:)` an infinity never reaches the node. `OfflineRunner.run` replaces a non-finite sample by
    0 where the signal enters (NUM-1, `Sources/ZTronDSPCore/Engine/OfflineRunner.swift:92`). The first run read
    −6.0296574 dB (rms) and −6.0206 dB (peak).
  - So the test hands the block to the compiled plan directly, as a step upstream would:
    `OfflineRunner(stages:format:blockSize:crossovers:).plan.process(FrameView(…))`.
- **Seen failing: yes.**
  - Without the fallback (`d8-fallback`): 4 issues, for example "a constant 1e+18, rms: element 0 is 770.6367797851562
    where 359.99999986369016 was expected". The others are 10¹⁹, 10²⁰ and the sine.
  - Without the fallback and the clamp: 10 issues ("element 0 is inf where 359.99999986369016 was expected"), plus 4 in
    the infinity test.
  - Without the clamp (`d8-clamp`): the infinity test gives 4 issues, "element 2 is inf where 770.6367883820725 was
    expected".
  - With the perf block of `meanSquareInDouble` removed: "listed, not annotated:
    Sources/ZTronDSPAnalysis/Nodes/LevelAndWaveformNodes.swift meanSquareInDouble".

### D9 — A snapshot's export checks the layout first (A-15, A-10, B-13)

- **What the code does now.**
  - `FeedSnapshot`'s `script()`, which is behind `matlabScript()`, begins with `checkLayout()`. As
    `DSPError.invalidParameter`, it refuses:
    - a waveform whose `rowCount` is not 2 (unless it is empty);
    - a row count whose product with the column count (one column per time) overflows;
    - values that do not fill columns × rows.
  - A heat map larger than `MATLABScript.elementLimit` is refused with `.exportTooLarge` before the transposed copy is
    made (A-10).
  - `FeedSnapshot.column(_:)` (Core) computes its start without overflow, and is empty for a column that `values` does
    not hold whole.
- **Cause.** The export read `values` by the snapshot's own counts without checking them. A ragged snapshot trapped
  (index out of range), and an oversized one was copied (16 MB) before it was refused.
- **Files, functions.**
  - `Sources/ZTronDSPAnalysis/Export/FrameExports.swift`: `script()`, `checkLayout()` (new), and the `matlabScript()`
    documentation.
  - `Sources/ZTronDSPCore/Feeds/FeedSnapshot.swift`: `column(_:)` and its documentation.
- **Tests** (new):
  - `ExportTests.aSnapshotWhoseValuesDoNotFillItIsATypedError`;
  - `ExportTests.anExportTooLargeIsRefusedBeforeAnythingIsCopied`;
  - `FeedTests.aColumnTheValuesDoNotHoldIsEmpty`.

  The trap tests ran alone first, each in a process of its own.
- **Allocation audit, as the brief foresaw.**
  - `expectNoAllocations` cannot audit a throw. In a test process, a bare `throw DSPError.exportTooLarge` through
    `Result {}` allocates 3 blocks of 384 bytes. This was seen with a temporary diagnostic, since removed.
  - The test uses `countAllocations` and holds `counts.bytes < 65_536`; the copy is 16 008 000 bytes. It is skipped
    under the Thread Sanitizer, as `expectNoAllocations` is.
  - Measured: "the refusal of 4 002 000 values allocated 2 allocation(s) of 344 byte(s), 2 deallocation(s)".
- **Seen failing: yes.**
  - Without `checkLayout()`: "Swift/ContiguousArrayBuffer.swift:695: Fatal error: Index out of range", then "Crash:
    xctest" at the uneven heat map.
  - With the uneven case also out of the test: 4 issues (the waveform of 3 values, the waveform of rowCount 3, the heat
    map without times, rowCount −1), then "Crash: xctest" at the overflowing product.
  - Without the size check: "allocated 4050127 allocation(s) of 180387129 byte(s)", and "Expectation failed:
    counts.bytes < 65_536".
  - With the old `column(_:)`: "Swift/Array.swift:430: Fatal error: Array index is out of range", then "Crash: xctest".
  - After the fix each passed alone.
- **Metal.** The Metal target draws a ragged snapshot as far as it goes; D9 rejects a guard there. Metal: "✔ Test run
  with 119 tests in 12 suites passed".

### D10 — The error of a silent frame is measured (B-3)

- **What the code does now.** `InversionMeasurement.init(_:)` keeps the largest error of a frame whose original is zero
  everywhere, and holds it against the peak of the whole signal. The relative error is infinite when that peak is 0 and
  the error is not. `relativeError`'s documentation says so.
- **Cause.** Such a frame was skipped, so its error never entered the relative error.
- **Files, functions.** `Sources/ZTronDSPAnalysis/Inversion/InversionReport.swift`: `InversionMeasurement.init(_:)` and
  `relativeError`'s documentation.
- **Tests.**
  - `InversionTests.aMeasurementIsWhatItsNameSays` (name kept) gains `mixed` (== 0.5) and `alone` (== 1).
  - `InversionTests.binsAtTheFloorOfTheLogarithmAreCounted` prints its INV-2 figures.
- **Seen failing: yes.** Spec `d10-silent` gives 2 issues: "mixed.relativeError == 0.5 … → 0.10000002384185791" and
  "alone.relativeError == 1 … → 0.10000002384185791".
- The INV-2 line is the same before and after ("predicted 25.727369819665718, measured 25.725982647425386"), and the
  WP-510 line does not move: the fixtures have no silent frame that errs.

### D11 — The backlog, and the report's records

- **11.1, A-5.**
  - `MelTests.theConversionsRoundTripAndEqualTheReference` (name kept). 0 Hz returns exactly 0 for both formulas. Both
    are held to `.relative(1e-9)` at 10⁻⁹, 10⁻⁶, 10⁻³ and 1 Hz, every 37.3 Hz up to 96 kHz, and at 96 kHz: 2 578
    frequencies.
  - Measured:
    - Slaney at worst 1.4692100470082936e-15, at 64 379.8 Hz;
    - HTK at worst 8.371926514150923e-16, at 34 763.6 Hz;
    - both 0.0 at 10⁻⁹, 10⁻⁶ and 10⁻³ Hz.

    This equals the brief's emulation to the digit.
  - The header of `MelFormula` now reads "inverses of each other: for the stock formulas a round trip returns a
    frequency from 10⁻⁹ Hz to 96 kHz within 10⁻⁹ of itself, relative (measured: within 1.5·10⁻¹⁵)".
    `mel-filter-bank.md:18` states the range.
  - **Seen failing: yes.** With `log1p` replaced by `log(1 + x)`: 2 issues.
    - "HTK at 1e-09 Hz: value is 1.000044491661356e-09 where 1e-09 was expected: deviation 4.449166135594307e-14 exceeds
      1.0000444916613561e-18 (relative tolerance 1e-09)".
    - "HTK at 1e-06 Hz: value is 1.00000003833145e-06 …".

    It printed 4.449·10⁻⁵, 3.833·10⁻⁸ and 6.0·10⁻¹¹; 10⁻³ Hz passes. This is as the brief predicted.
- **11.2, A-13.**
  - The documentation of `OverlapAdder` and of `InverseSTFT` takes the brief's sentences, with two changes in the
    inverse's.
    - The figure is this cycle's: "for causal Hann 4 096/1 024, 42 dB over the 26 624 samples a test signal gives back,
      against 138 dB from one frame in". Audit A's 46 dB was on its own signal, and the figure over the whole output
      depends on the signal and its length.
    - "from one frame in in causal framing" reads "and, in causal framing, from one frame in".
  - Core tests (new): `OverlapAdderTests.anExactFrameIsExactFromTheFirstSample` and
    `anErrorAFrameCarriesIsDividedByTheWindow`. Measured: "sample 1 errs by 0.006640493869781494, predicted δ / w[1] =
    0.006640518289297852; samples 256 ..< 832 by at most 1.4901161193847656e-06, predicted 2δ / 1.5 =
    1.3333333299669903e-06".
  - `InverseSTFTTests.theRoundTripReconstructsTheSignal(stft:)` gains `STFT(frame: 4_096, hop: 1_024, normalization:
    .power)`, for 12 cases.
  - `InverseSTFTTests.theCausalStartCarriesTheTransformsRoundOff` (new). Measured: "input samples 0 … 4 out as [0.0, 0.0,
    0.0, 0.0, 0.0]; largest error over 5 ..< 64 0.0025824234, over 64 ..< 1 024 2.270937e-05, over 1 024 ..< 4 096
    2.3841858e-07, from 4 096 on 2.9802322e-07; SNR 42.00714383348618 dB over the whole output, 138.05022355674947 dB
    from sample 4 096".
  - No code moves, so there is no undo. Two mutations show that the tests bite.
    - Dividing by `Swift.max(weight, 1e-3)` fails both Core tests: "element 0 is -1.365602838632185e-05 where
      -0.6021828651428223 was expected … 14 of 255 elements out of tolerance", and "sample 1: δ / w[1]: value is
      0.7456160687506781 where 0.006640518289297852 was expected".
    - Taking the floor as 0 fails the Analysis test: "output[delay ..< delay + 5].allSatisfy { $0 == 0 }: input samples
      0 … 4 come out as 0".
  - CR-039 item 7.
- **11.3, B-12.**
  - The comment at `MedianNetworkTests.swift:47` now says what the line asserts: pruning is idempotent, and the network
    is not minimal.
  - `MedianNetworkTests.theExchangesThatCanBeDroppedOneAtATimeAreCounted` (new) tests every 0–1 input bit-parallel: a
    lane is a `UInt64` mask over 64 inputs. The pruned network is right on every input.
  - Measured, the brief's table to the pair:
    - kept [3, 8, 14, 24, 32, 39, 49];
    - droppable [0, 1, 0, 5, 5, 1, 0];
    - 5 lanes [[0, 4]];
    - 9 lanes [[1, 2], [5, 6], [0, 8], [2, 4], [3, 5]];
    - 11 lanes [[9, 10], [5, 6], [9, 10], [0, 8], [1, 9]];
    - 13 lanes [[0, 8]].
  - **Seen failing** (a mutation, `exchanges = MedianNetwork.sorting(count)`): 4 issues, "kept → [3, 9, 16, 28, 38, 48,
    59]", "droppable → [0, 2, 2, 9, 11, 10, 10]", "dropped[5] → [[0, 4], [3, 4]]", and nine pairs for 9 lanes.
  - `median-network.md`: lines 29 and 35, and the B-12 clause of line 37. Its "One exchange dropped … (13 issues)" is
    kept.
- **11.4, A-14 and B-14.**
  - `Tests/ZTronDSPAnalysisTests/SpectralBenchmarkTests.swift` (new) follows the brief's table.
  - The inverse's expected count is its frames plus the three blocks of its 768-sample preroll. The node emits once per
    hop of zeros, as read in `InverseSTFTNode.process`.
  - `Scripts/ci/benchmark-filters.txt` gains `ZTronDSPAnalysisTests/SpectralBenchmarkTests`.
  - The figures are in part 3. The workload tuple's closure was renamed from `sink` to `emitted` at D12 (part 3).
- **11.5, A-8, A-9, A-11.** Already fixed by m9-docs; the evidence is below.
- **11.6, GB-1 and GB-2.** The coverage is below and in part 3.
- **11.7, GB-3.** The lens-R table is below.
- **11.8, B-16 and B-17.** No code; CR-039 items 3 and 4.

### D12 — The change requests, the notes, the gates

- CR-039 is written, and so is the note under CR-019 item 13 (part 5). The register audit and the six notes are updated
  (part 1).
- The gates found two defects of this cycle on their first run (00:36–00:47).
  - **`Scripts/lint-bans.sh`:** "lint-bans: 2 violations (parts 1, 2, 3, 4; 623 files)". The lines were
    "Tests/ZTronDSPAnalysisTests/SpectralBenchmarkTests.swift:86: [APR-1] `.sink` needs a change request approved by the
    owner and an entry in Docs/Process/approvals.md", and the same at line 88.
    - The workload tuple's closure was named `sink`, and the rule `\.\s*sink\s*[({]` (Combine's `sink`,
      `Scripts/lib/lint_bans.py:367`) matches the call `workload.sink()`.
    - Fixed: the element is renamed `emitted` (lines 50, 54, 59, 63, 68, 71, 76, 79, 86 and 88).
  - **`Scripts/tests/run-all.sh`:** "run-all: FAILED: lint-bans ci check-perf-annotations (3 of 1347 checks failed)".
    - The lint-bans and ci self-tests failed on the violation above ("the package itself is clean", "a clean copy passes
      gates 2, 3, 4 and 7").
    - check-perf-annotations failed with "… all of them (output lacks: perf annotations list: 21 functions annotated as
      listed)"; the check printed 25.
    - Fixed: `Scripts/tests/test-check-perf-annotations.sh:41` reads 25 (part 1).
  - After both fixes:
    - `lint-bans` printed "lint-bans: clean (parts 1, 2, 3, 4; 623 files)";
    - the self-test printed "14 checks, 0 failed";
    - the benchmark test alone passed ("✔ Test run with 1 test in 1 suite passed");
    - `ZTronDSPAnalysisTests` passed three more times in Debug and three in Release;
    - `run-all` printed "run-all: every self-test passed (1347 checks in 20 suites, 2 skipped: see above)".
- **Clean-up.**
  - `ztdsp-27` is shut down.
  - Under `.build/tmp`, the 4 510 entries my runs added are deleted: 3 494 `TemporaryDirectory.*`, 10 lock files, 1 005
    files of `swift-generated-sources`, and `fix-m5a/`. Its depth-2 listing equals the one taken before D0.
  - `.build/ci`, `ci-gallery`, `gallery`, `xcode-effects` and `xcode-perf`, all made by my runs, are deleted. The listing
    of `.build` equals the one before D0, and `.build/xcode` is kept.
  - No `__pycache__` of mine: only the baseline `Tests/Golden/generators/__pycache__/_oracle.cpython-310.pyc` (Nov 29
    04:46) is there.

### Already fixed, with today's evidence

- **A-8.** `WindowDiagnostics.swift:29–30` (`HEAD` 27–28): "The report, one line per property: what a logged window
  writes (WIN-5). Usable on any thread; it allocates the lines." `:70` (`HEAD` 68): "The report as text: ``lines``, one
  per line. Usable on any thread; it allocates the text." D6's header moved them two lines down.
- **A-9.**
  - `FrameExports.swift:18`, on `FeedSnapshot.matlabScript()`: "Runs in the background (BG-1, MAT-6), from any context,
    and allocates the text it returns."
  - `FrameExports.swift:180–181`, on `InversionReport.matlabScript()` (`HEAD` 156–157; D9 moved it): "The work runs on
    the background executor (BG-1, MAT-6), from any context, and allocates."
- **A-11.** `InversionReport.swift:279–281` (`HEAD` 276–278; D10 moved it): "The work runs on the background executor
  (BG-1): the call may be made from any context, the main actor included, and can be cancelled (BG-3)."
- **`Scripts/docs.sh --audit`.** D0 at 22:28 and D12 at 00:48 both ended "docs: every public symbol is documented with
  its threading contract (VIS-2)".
- **GA-3, GB-4: `golden.sh --octave`.** D0 at 22:28 and D12 at 00:38 both ended "golden: 11 of 11 golden MATLAB scripts
  ran under GNU Octave as they draw".
- **A-5, the code half.** `MelFormula.swift:56–66` (`HEAD` 55–65; D11.1's header added a line above):
  - line 60: `Self.melsPerNeper * Foundation.log1p(hertz / 700)`;
  - line 66: `700 * Foundation.expm1(mel / Self.melsPerNeper)`.
- **GB-1 and GB-2.**
  - `Sources/ZTronDSPCore/Units/Frequency.swift`: 99.30 % (142 of 143 lines) at D0, and the same at D12. It is above
    97.5 %, so its one uncovered line is not named. No decision touches the file.
  - `Sources/ZTronDSPAnalysis/Steps/STFT.swift`: 100.00 % (55 of 55) at D0 and at D12.

### The table

| Item | Decision | Test | Seen failing; what it printed |
|---|---|---|---|
| A-1 (WP-501b) | D3.2: the golden grid gains 4 096 (140 cases) | `WindowTests.thePackageWindowsMatchTheirOracle` | yes: with `HEAD`'s `windows.json`, "golden.cases.count → 120, 7 * 2 * (3 + 4 + 3) → 140" |
| A-2 (WP-501c) | D1: one sampler, both precisions checked | `WindowTests.aWindowThatCannotBeUsedIsATypedError` | yes: 20 issues, "reason?.contains("in single precision") → nil … the samples were returned" |
| A-3 (WP-501e) | D5: the jump placed on the frame's samples; CR-039 item 1 | `WindowAnalysisTests.anInteriorJumpIsLocatedWithinOneSample(frame:position:)` | yes: 1.96 samples off at 16 384, 7.68 at 65 536 |
| A-4 (WP-501f) | D4.1: the first null from the window's own transform | `theFiguresOfTheStockWindowsEqualTheReference`, `theFirstNullIsWhereTheTransformItselfIsZero` | yes: chord, 7 and 10 issues (Blackman 100 reads 6.081219757403232); narrow bracket, 4 issues |
| A-5 (WP-508, 535) | Code half fixed by fix-m1; D11.1: test, header, note | `MelTests.theConversionsRoundTripAndEqualTheReference` | yes: `log(1 + x)`, 2 issues, "HTK at 1e-09 Hz: value is 1.000044491661356e-09 …" |
| A-6 (WP-501g) | D6: five steps log; CR-039 item 6 | `aLoggedSynthesisWindowIsReportedOncePerAttachment`, `aLoggedAndAnUnloggedInverseAreDifferentSteps`, `theConstantQStepsAndTheTempogramReportALoggedWindow` | yes: "once.count → 0", "heard.count == 1 → false", "heard.count → 0: ConstantQ …" |
| A-7 (WP-501c) | D2 | `WindowTests.customWindowsCompareByTheirProbeValues` | yes: m501c, 5 issues, "a == b && a.hashValue == b.hashValue → false" |
| A-8 (WP-501g) | Already fixed (m9-docs) | `docs.sh --audit` | not applicable: nothing changed |
| A-9 (WP-540) | Already fixed (m9-docs) | `docs.sh --audit` | not applicable: nothing changed |
| A-10 (WP-540) | D9: the size check before the copy | `ExportTests.anExportTooLargeIsRefusedBeforeAnythingIsCopied` | yes: "allocated 4050127 allocation(s) of 180387129 byte(s)" |
| A-11 (WP-537) | Already fixed (m9-docs) | `docs.sh --audit` | not applicable: nothing changed |
| A-12 (WP-511, 509) | D7.1: the relative floor; CR-039 item 2; CR-019 item 13's note | `theCepstralPitchOfALowHarmonicFixtureIsWithinOnePerCentOnEveryFrame(frequency:)`, `theFloorUnderTheLogarithmIsRelativeToTheFrame` | yes: "18 of 57 frames off by more than 1 %, the worst by 3.3511289616221003 %" |
| A-13 (WP-505) | D11.2: the documentation; tests pin the causal start; CR-039 item 7 | `anExactFrameIsExactFromTheFirstSample`, `anErrorAFrameCarriesIsDividedByTheWindow`, `theCausalStartCarriesTheTransformsRoundOff` | no code moved; mutations: "14 of 255 elements out of tolerance", "input samples 0 … 4 come out as 0" |
| A-14 (WP-503) | D11.4: the benchmark suite | `SpectralBenchmarkTests.theSpectralFrontEndIsBenchmarked` | a benchmark: it asserts the workloads' frame counts, and no time |
| A-15 (WP-540) | D9: `checkLayout()` | `ExportTests.aSnapshotWhoseValuesDoNotFillItIsATypedError` | yes: "Fatal error: Index out of range", "Crash: xctest" |
| B-1 (WP-501c) | D1 (the defect of A-2) | `STFTTests` and `InverseSTFTTests.anUnusableWindowIsRefusedAtAttach` | yes: 10 and 5 issues, "attached, and emitted 13 frames, 832 values not finite" |
| B-2 (WP-501c) | D2 | `WindowTests.customWindowsCompareByTheirProbeValues` | yes: m501c, 5 issues |
| B-3 (WP-537) | D10 | `InversionTests.aMeasurementIsWhatItsNameSays` | yes: "mixed.relativeError == 0.5 … → 0.10000002384185791" |
| B-4 (WP-501a) | D3.1 | `WindowTests.theVDSPWindowsAreTheVDSPCallsBitForBit` | yes: m501a, 15 issues, "symmetric → [1034147596, 0] expected → [1034147596, 1034147596]" |
| B-5 (WP-501b) | D3.2 (the defect of A-1) | `WindowTests.thePackageWindowsMatchTheirOracle` | yes: as A-1 |
| B-6 (WP-506) | D8: double-precision fallback and ceiling | `constantsAndSilenceReadWhatTheyAre`, `aFrameHoldingInfinityReadsTheCeiling` | yes: "element 0 is 770.6367797851562 where 359.99999986369016 was expected"; "element 2 is inf …" |
| B-7 (WP-501a) | D1: refused in both precisions | `WindowTests.theVDSPWindowsOfOneSampleHaveOneVerdict` | yes: 3 issues, `refusedByBoth(.blackman, count: 1)`, … |
| B-8 (WP-501b) | D1: documented, values unchanged; CR-039 item 5 | `WindowTests.aWindowOfOneSampleIsItsValueAtZero` | pins a property; no line claimed |
| B-9 (WP-501c) | D2 | `WindowTests.customWindowsCompareByTheirProbeValues` | yes: bit patterns, "rising == negated … → false: +0 and −0 at a probe point are one value" |
| B-10 (WP-501e) | D5 (the defect of A-3) | `anInteriorJumpIsLocatedWithinOneSample(frame:position:)` | yes: as A-3 |
| B-11 (WP-501f) | D4.2: the threshold pinned | `WindowAnalysisTests.theOverlapAddVerdictTurnsAtItsThreshold` | yes: m501f2, 3 issues (×10⁶), 1 (×10), "isConstantOverlapAdd → true, row.isConstant → false" |
| B-12 (WP-528) | D11.3: the claim corrected, the counts pinned | `MedianNetworkTests.theExchangesThatCanBeDroppedOneAtATimeAreCounted` | mutation: "kept → [3, 9, 16, 28, 38, 48, 59]" |
| B-13 (WP-540) | D9 (the defect of A-15) | `aSnapshotWhoseValuesDoNotFillItIsATypedError`, `FeedTests.aColumnTheValuesDoNotHoldIsEmpty` | yes: traps, "Swift/Array.swift:430: Fatal error: Array index is out of range" |
| B-14 (the twelve) | D11.4 | `SpectralBenchmarkTests.theSpectralFrontEndIsBenchmarked` | a benchmark; figures in part 3 |
| B-15 (WP-510) | D7.2: three leaf loops annotated and listed | `Scripts/check-perf-annotations.sh` | yes: "listed, not annotated: … CepstrumNodes.swift unwrap" |
| B-16 (WP-512) | D11.8: CR-039 item 3 | none (no code) | not applicable |
| B-17 (WP-504, 505, 512, 536) | D11.8: CR-039 item 4, not started (the owner's) | none (no code) | not applicable |
| GA-1 (WP-511) | D7.1 | as A-12 | yes: as A-12 |
| GA-2 (WP-501e) | CR-039 item 1 filed | — | not applicable |
| GA-3 (WP-540, 501g) | Already fixed (WP-910) | `golden.sh --octave` | not applicable: 11 of 11 at D0 and D12 |
| GA-4 (WP-501f) | D4.1: the first minimum serves every window | `theFirstNullIsWhereTheTransformItselfIsZero`; the golden test (Gaussian, Kaiser, …) | yes: as A-4 |
| GB-1 (WP-508) | Measured | coverage | not applicable: 99.30 % (142 of 143) at D0 and D12 |
| GB-2 (WP-501g) | Measured | coverage | not applicable: 100.00 % (55 of 55) at D0 and D12 |
| GB-3 (the twelve) | D11.7: the lens-R table | — | one cell open (WP-505, layer 2; part 4) |
| GB-4 (WP-540) | Already fixed, with GA-3 | `golden.sh --octave` | not applicable |
| GB-5 (WP-501e) | CR-039 item 1 filed | — | not applicable |

### WP-511 on `ztdsp-27`, before and after

- **Before**, from the undo run with the absolute floor:
  - 97 Hz: 18 of 57 frames off by more than 1 %, the worst 3.3511289616221003 %;
  - 110 Hz 0.9743638472123579 %, 220 Hz 0.5417355624112217 %, 329.63 Hz 0.2537946339693382 %, 440 Hz
    0.08370832963423296 %;
  - 233 Hz 0.8387618822089592 %, 415.3 Hz 0.2989047239006414 %.
- **They match audit A's simulator figures (18 frames), not the host's aligned ones (43).**
- **After**, every frame is within 0.1 %, as in the brief's column "off 64 B":
  - 97 Hz 0.0669970954816366 %, with confidence 0.8794 … 0.8914;
  - 233 Hz 0.0595682168723176 %; 415.3 Hz 0.0825774948079674 %;
  - 110 Hz 0.03888910466974432 %; 220 Hz 0.031557950106534095 %; 329.63 Hz 0.030627379561934457 %; 440 Hz
    0.0513458251953125 %.

### Lens R for the twelve packages (D11.7, GB-3)

Four columns read the same for every row, and their cells are not repeated in the table:

- **RT-1:** does not apply. A Swift node on the analysis thread is not code of the audio I/O thread.
- **RT-7 layer 1:** does not apply. There is no C in these packages.
- **RT-8:** does not apply. There is no hardware source.
- **RT-9:** does not apply. None of them creates a thread.

Two columns rest on the same checks for every row:

- **RT-2** holds by the allocation audit in the RT-7 layer 3 column, and by `Scripts/lint-bans.sh` for locks, logging
  and `await`.
- **RT-7 layer 4** holds by `Scripts/lint-bans.sh`, "lint-bans: clean (parts 1, 2, 3, 4; 623 files)", since `Nodes/`
  is a hot directory.

| Package | RT-2 and RT-7 layer 3 | RT-3 | RT-4 | RT-5 | RT-6 | RT-7 layer 2 |
|---|---|---|---|---|---|---|
| WP-502 | holds: `TransformTests.aPlanTransformsWithoutAllocating` (1 000 forward and inverse transforms); `FullAnalysisAuditTests` through `STFT` | holds: the plan's buffers are made in its throwing `init(length:)`; the audit | does not apply: a plan called inside a node; nothing crosses threads | holds: 8 `AlignedBuffer`s in `TransformPlans.swift` | does not apply: no state between calls | does not apply: vDSP calls only |
| WP-504 | holds: `STFTTests.theNodeRunsWithoutAllocating`; `FullAnalysisAuditTests.tenThousandBlocksOfTheStockFullAnalysisAllocateNothing` (10 000 blocks) | holds: buffers made in the throwing `init`; the audits | does not apply: frames handed along the plan | holds: 3 (`scratch`, `taper`, `windowed`) | does not apply: the framer holds samples; no recursion | does not apply: vDSP only (the loops walk blocks and frames) |
| WP-505 | holds: `InverseSTFTTests.theNodeRunsWithoutAllocating` | holds: buffers made in the throwing `init`, the `OverlapAdder`'s included | does not apply: samples handed along the plan | holds: 2 in `InverseSTFTNode` (`signal`, `finished`), 4 in `OverlapAdder` | does not apply: the accumulator is shifted out and its tail set to 0 every hop | **open:** the node calls vDSP only, but `OverlapAdder.add`'s normalising loop (Core, WP-118, `OverlapAdder.swift:66–70`) is a Swift leaf loop it runs every hop, not annotated (part 4) |
| WP-506 | holds: `LevelTests.theNodeRunsWithoutAllocating` | holds: no buffer of its own; the plan's buffers are made at compile; the audit | holds: the measuring spelling is `Tap { Level; Emit(to:) }`, a result's latest-value slot: `LevelTests.theMeasuringSpellingIsItsTapExpansion`, `aMeasuringLevelPassesTheSamplesOnAndWritesItsBinding`; Core `ExecutionTests.aBoundResultReceivesTheLatestValue` | holds: no stored buffer; it reduces the ring's views | does not apply: whole frames reduced, no running sum (D8) | holds: `Vector` `meanSquare` and `maximum`, and `LevelNode.meanSquareInDouble` (D8), listed; `check-perf-annotations.sh` |
| WP-507 | holds: `SpectralCentroidTests.theNodeRunsWithoutAllocating`; `FullAnalysisAuditTests` (`SpectralCentroid(to:)`) | holds: `ramp` made in the throwing `init` | holds: `SpectralCentroidTests.theMeasuringSpellingIsItsTapExpansion`, `aMeasuringCentroidPassesTheSpectrumOnAndWritesItsBinding`; `ExecutionTests.aBoundResultReceivesTheLatestValue` | holds: 1 (`ramp`) | does not apply: frame by frame | holds: `Vector` `sum` and `dot`, listed |
| WP-509 | holds: `CepstrumTests.theNodesRunWithoutAllocating` (real, power) | holds: buffers made in the throwing `init` | does not apply: cepstra handed along the plan | holds: 12 in `CepstrumNodes.swift` | does not apply: frame by frame | does not apply: vDSP only (the relative floor is one `vDSP_maxvD`) |
| WP-510 | holds: `CepstrumTests.theNodesRunWithoutAllocating` (complex, `InverseCepstrum`) | holds: as WP-509 | does not apply: as WP-509 | holds: as WP-509 | does not apply: frame by frame; the unwrapped phase is made afresh each frame | holds: `unwrap`, `removeRamp`, `addRamp` (D7.2), listed; "perf annotations: all checks passed" |
| WP-511 | holds: `CepstrumTests.theNodesRunWithoutAllocating` (`Lifter`, `CepstralPitch`) | holds: as WP-509 | holds: `CepstrumTests.theMeasuringSpellingIsItsTapExpansion`, `aMeasuringPitchPassesTheCepstrumOnAndWritesItsBinding`; `ExecutionTests.aBoundResultReceivesTheLatestValue` | holds: as WP-509 | does not apply: frame by frame | does not apply: vDSP only |
| WP-512 | holds: `CepstralCoefficientTests.theNodesRunWithoutAllocating` (with `MFCC`) | holds: buffers made in the throwing `init` | holds: `MFCC(to:)` writes a `HeatmapFeed`'s sequence-locked `ColumnStore`: `CepstralCoefficientTests.theRecipeFillsAFeedOrABinding`; Core `FeedTests.readersNeverSeeATornColumn`, `EngineRegressionTests.aStoreOfOneColumnNeverHandsOutATornOne` | holds: 3 (`input`, `transformed`, `basis`) | does not apply: frame by frame | does not apply: vDSP and BLAS only |
| WP-534 | holds: `ValueStepTests.theNodesRunWithoutAllocating` (with `Spectrogram`); `FullAnalysisAuditTests` (`Spectrogram`, `Power`, `Decibels`) | holds: no buffer of its own | holds: `ValueStepTests.aSpectrogramFillsItsFeedAndLeavesTheSamplesAlone`; `FeedTests.readersNeverSeeATornColumn` | holds: no stored buffer; it works in the plan's | does not apply: element-wise | does not apply: vDSP only |
| WP-535 | holds: `MelTests.theNodesRunWithoutAllocating` (with `MelSpectrogram`); `FullAnalysisAuditTests` (`MelScale`) | holds: buffers made in the throwing `init` | holds: `MelTests.downstreamTheAxisIsMelByBandCentres` (a `MelSpectrogram` into a `HeatmapFeed`); `FeedTests.readersNeverSeeATornColumn` | holds: 6 in `MelNodes.swift` | does not apply: frame by frame | holds: `Vector.Native.dot` and `dotSIMD`, listed; the node's loops walk bands and call them |
| WP-536 | holds: `WaveformTests.theNodeRunsWithoutAllocating` | holds: no buffer of its own | holds: `WaveformTests.aWaveformFeedSpacesThePairsOfAFrame`; a `WaveformFeed` holds the same `ColumnStore`, checked by `FeedTests.readersNeverSeeATornColumn` | holds: no stored buffer; the pairs go into the plan's | does not apply: the least and greatest value per stretch, no recursion | does not apply: vDSP (`vDSP_minv`, `vDSP_maxv`) only |

Two corrections of the designer's reading:

- **RT-4** applies to WP-506, 507 and 511 too, not only to WP-512, 534, 535 and 536. Their measuring spelling (`Level(…,
  to:)`, `SpectralCentroid(to:)`, `CepstralPitch(to:)`) is `Tap { step; Emit(to: binding) }`, which writes a result's
  latest-value slot.
- **RT-7 layer 2**: "the `Vector` functions for the rest" holds only for WP-506, 507 and 535. WP-502, 504, 509, 511,
  512, 534 and 536 have no Swift leaf loop: their per-element work is vDSP or BLAS. WP-505 is open (above).

### Behaviour that changes

The brief's list, each as seen:

- a window unusable in either precision is refused by every entry, with the precision named (D1);
- custom windows that agree as numbers are equal (D2);
- the null-to-null width moves at frames that are not powers of two (D4: Blackman at 1 000 samples read 6.0793 bins with
  the chord, and reads 6.0000);
- a jump is placed between the frame's samples above 4 096 (D5);
- logged windows are reported by four more steps (D6);
- the real and power cepstra floor relative to the frame (D7);
- `Level` reads at most 770.64 dB and never ∞ (D8);
- a ragged snapshot is refused by the export, and `column(_:)` of one is empty (D9);
- a silent frame's error is measured (D10).

One addition: `STFT(window: w.logged()).inverse` and `InverseSTFT(window: w.logged())` are no longer equal (D6).

## 3. Gates and totals

### The gates

| Gate | D0 (2026-11-29 22:28–22:45) | D12 |
|---|---|---|
| `Scripts/lint-bans.sh` | "lint-bans: clean (parts 1, 2, 3, 4; 622 files)" | 00:36 "lint-bans: 2 violations (parts 1, 2, 3, 4; 623 files)" (D12 above); after the fix, 01:20 "lint-bans: clean (parts 1, 2, 3, 4; 623 files)" |
| `Scripts/check-dependency-graph.sh` | "check-dependency-graph: the graph equals §4.2 (10 targets, 3 products, sources scanned)" | the same |
| `Scripts/api-digest.sh --check` | "api-digest: 10 digests equal the built modules" … "api-digest: ZTronDSPUI references public symbols only" | the same |
| `compile-fixtures.sh --build` | "compile-fixtures: 8 valid fixtures compile, 141 invalid fixtures fail with their sentences" | the same |
| `order-matrix.sh --check` | "order-matrix: 57 stages on 21 domains, 142 cells accepted; the committed matrix is current" | the same |
| `golden.sh --check` | "golden: 11 golden MATLAB scripts pass the static check (Scripts/lib/matlab_check.py, MAT-2)" | "golden: 207 files of 29 generators match the manifest", then the same last line |
| `golden.sh --octave` | "golden: 11 of 11 golden MATLAB scripts ran under GNU Octave as they draw" | the same |
| `check-function-effects.sh` | "function effects: all checks passed" | the same |
| `check-registers.sh` | "registers: 24 rows, 53 ALG packages, 52 notes (0 supplementary), 213 tests and 139 files checked: OK" | "… 213 tests and 140 files checked: OK" (the register now names `Scripts/ci/…` files) |
| `ledger.sh --check` | "ledger: 293 rows, consistent with §12 and §11" | the same |
| `Scripts/tests/run-all.sh` | "run-all: every self-test passed (1347 checks in 20 suites, 2 skipped: see above)" | 00:46 "run-all: FAILED: lint-bans ci check-perf-annotations (3 of 1347 checks failed)" (D12 above); after the fixes, 01:20 the same line as D0 |
| `extension_guide.py --check` | "extension-guide: ExtensionGuide.md is what its template makes (40 blocks of compiled code)" | the same |
| `external-parity.sh` | "external-parity: passed" | the same (00:46–00:48) |
| `gallery.sh build` | "** TEST BUILD SUCCEEDED **" | the same |
| `docs.sh --audit` | "docs: every public symbol is documented with its threading contract (VIS-2)" | the same |
| `check-perf-annotations.sh` | "perf annotations: all checks passed" | the same |
| `check-disassembly.sh` | "check-disassembly: all checks passed (25 callers, no call inside a loop)" | the same |

### Tests per target, every target once

`Scripts/xc.sh test` and `ZTD_CONFIG=Release Scripts/xc.sh test`, with tests and suites per target:

| Target | D0 Debug | D0 Release | D12 Debug | D12 Release |
|---|---|---|---|---|
| ZTronDSPUITests | 278 / 19 | 278 / 19 | 278 / 19 | 278 / 19 |
| ZTronDSPTests | 20 / 5 | 20 / 5 | 20 / 5 | 20 / 5 |
| ZTronDSPTestingTests | 55 / 8, 3 known issues | 55 / 8, 3 known issues | 55 / 8, 3 known issues | 55 / 8, 3 known issues |
| ZTronDSPMetalTests | 119 / 12 | 119 / 12 | 119 / 12 | 119 / 12 |
| ZTronDSPIOTests | 134 / 13 | 134 / 13 | 134 / 13 | 134 / 13 |
| ZTronDSPDesignTests | 437 / 47 | 437 / 47 | 437 / 47 | 437 / 47 |
| ZTronDSPCoreTests | 568 / 64, **1 failed** (flaky, below) | 568 / 64 | 574 / 64 | 574 / 64 |
| ZTronDSPAnalysisTests | 433 / 41 | 433 / 41 | 447 / 42 | 447 / 42 |
| CZTronDSPTests | 235 / 31 | 235 / 31 | 235 / 31 | 235 / 31 |
| **All** | 2 279 | 2 279 | 2 299 | 2 299 |
| Final line | `** TEST EXECUTE FAILED **` (22:10–22:15) | `** TEST EXECUTE SUCCEEDED **` | `** TEST EXECUTE SUCCEEDED **` (00:28–00:33) | `** TEST EXECUTE SUCCEEDED **` (00:33–00:36) |

These D12 full runs came before D12's rename in `SpectralBenchmarkTests.swift`. `ZTronDSPAnalysisTests`, the only
target that file is in, ran three more times in each configuration after it (below).

**Tests added (20).**

- Core (+6):
  - `WindowTests.theVDSPWindowsOfOneSampleHaveOneVerdict`;
  - `WindowTests.aWindowOfOneSampleIsItsValueAtZero`;
  - `FeedTests.aColumnTheValuesDoNotHoldIsEmpty`;
  - `OverlapAdderTests.anExactFrameIsExactFromTheFirstSample`;
  - `OverlapAdderTests.anErrorAFrameCarriesIsDividedByTheWindow`;
  - `MedianNetworkTests.theExchangesThatCanBeDroppedOneAtATimeAreCounted`.
- Analysis (+14, and one suite, `SpectralBenchmarkTests`):
  - `STFTTests.anUnusableWindowIsRefusedAtAttach`;
  - `InverseSTFTTests.anUnusableWindowIsRefusedAtAttach`;
  - `WindowAnalysisTests.theFirstNullIsWhereTheTransformItselfIsZero`;
  - `WindowAnalysisTests.theOverlapAddVerdictTurnsAtItsThreshold`;
  - `WindowAnalysisTests.aLoggedSynthesisWindowIsReportedOncePerAttachment`;
  - `WindowAnalysisTests.aLoggedAndAnUnloggedInverseAreDifferentSteps`;
  - `WindowAnalysisTests.theConstantQStepsAndTheTempogramReportALoggedWindow`;
  - `CepstrumTests.theCepstralPitchOfALowHarmonicFixtureIsWithinOnePerCentOnEveryFrame(frequency:)`;
  - `CepstrumTests.theFloorUnderTheLogarithmIsRelativeToTheFrame`;
  - `LevelTests.aFrameHoldingInfinityReadsTheCeiling`;
  - `ExportTests.aSnapshotWhoseValuesDoNotFillItIsATypedError`;
  - `ExportTests.anExportTooLargeIsRefusedBeforeAnythingIsCopied`;
  - `InverseSTFTTests.theCausalStartCarriesTheTransformsRoundOff`;
  - `SpectralBenchmarkTests.theSpectralFrontEndIsBenchmarked`.

**Tests changed, under their names.** No test was renamed, and no test of a file outside the brief's list was changed.

- Core: `WindowTests.aWindowThatCannotBeUsedIsATypedError`, `customWindowsCompareByTheirProbeValues`,
  `theVDSPWindowsAreTheVDSPCallsBitForBit`, `thePackageWindowsMatchTheirOracle`, and the comment at
  `MedianNetworkTests.swift:47`.
- Analysis:
  - `WindowAnalysisTests.theFiguresOfTheStockWindowsEqualTheReference` and
    `anInteriorJumpIsLocatedWithinOneSample(frame:position:)`;
  - `CepstrumTests.thePitchOfAHarmonicFixtureIsWithinOnePerCent(fundamental:)` (a print);
  - `StabilityTests`' helper `cepstra(of:frame:hop:floors:)` and `theRealCepstrumOfTheStressSpectraIsItsDefinitionRoundedOnce`;
  - `LevelTests.constantsAndSilenceReadWhatTheyAre`;
  - `InversionTests.aMeasurementIsWhatItsNameSays`, and `binsAtTheFloorOfTheLogarithmAreCounted` (a print);
  - `InverseSTFTTests.theRoundTripReconstructsTheSignal(stft:)` (12 cases);
  - `MelTests.theConversionsRoundTripAndEqualTheReference`.

### The three runs, and the two targets of D1 and D9

Every run below ended with exit 0 and passed.

- `ZTronDSPCoreTests`, "✔ Test run with 574 tests in 64 suites passed":
  - Debug: after 9.476, 9.524 and 9.370 seconds;
  - Release: after 4.937, 4.994 and 4.841 seconds.
- `ZTronDSPAnalysisTests`, "✔ Test run with 447 tests in 42 suites passed":
  - Debug, before D12's rename: after 115.210, 118.572 and 113.633 seconds;
  - Release, before the rename: after 12.046, 12.051 and 12.054 seconds;
  - Debug, after the rename (01:02–01:09): after 114.503, 113.482 and 117.416 seconds;
  - Release, after the rename: after 12.178, 13.115 and 12.002 seconds.
- `ZTronDSPMetalTests`, "✔ Test run with 119 tests in 12 suites passed": Debug after 7.055 seconds, Release after
  0.674.
- `ZTronDSPDesignTests`, "✔ Test run with 437 tests in 47 suites passed": Debug after 67.067 seconds, Release after
  2.195.

### Coverage (COV-3)

The command was `ZTD_CI_CHANGED_FILES=.build/logs/fix-m5a/touched.txt Scripts/ci.sh --gate 5 --gate 6`.

- D0 ran 22:18–22:28 and ended "ci: no gate failed".
- D12 ran 00:51–01:00 and ended "ci: no gate failed". It used `touched-after.txt`, which is `touched.txt` plus
  `Steps/Level.swift`.

| File | D0 | D12 |
|---|---|---|
| `Sources/ZTronDSPCore/Toolkit/Window.swift` | 99.36 % (155 of 156) | 100.00 % (160 of 160) |
| `Sources/ZTronDSPCore/Toolkit/OverlapAdder.swift` | 100.00 % (56 of 56) | 100.00 % (56 of 56) |
| `Sources/ZTronDSPCore/Units/MelFormula.swift` | 100.00 % (32 of 32) | 100.00 % (32 of 32) |
| `Sources/ZTronDSPCore/Feeds/FeedSnapshot.swift` | 100.00 % (48 of 48) | 100.00 % (50 of 50) |
| `Sources/ZTronDSPAnalysis/Windows/WindowAnalysis.swift` | 100.00 % (397 of 397) | 100.00 % (472 of 472) |
| `Sources/ZTronDSPAnalysis/Windows/WindowDiagnostics.swift` | 100.00 % (47 of 47) | 100.00 % (47 of 47) |
| `Sources/ZTronDSPAnalysis/Steps/InverseSTFT.swift` | 100.00 % (67 of 67) | 100.00 % (70 of 70) |
| `Sources/ZTronDSPAnalysis/Steps/ConstantQ.swift` | 100.00 % (60 of 60) | 100.00 % (63 of 63) |
| `Sources/ZTronDSPAnalysis/Steps/ConstantQScale.swift` | 98.75 % (79 of 80) | 98.80 % (82 of 83) |
| `Sources/ZTronDSPAnalysis/Steps/Tempogram.swift` | 100.00 % (56 of 56) | 100.00 % (59 of 59) |
| `Sources/ZTronDSPAnalysis/Nodes/CepstrumNodes.swift` | 100.00 % (181 of 181) | 100.00 % (195 of 195) |
| `Sources/ZTronDSPAnalysis/Steps/Cepstrum.swift` | 100.00 % (160 of 160) | 100.00 % (160 of 160) |
| `Sources/ZTronDSPAnalysis/Nodes/LevelAndWaveformNodes.swift` | 100.00 % (110 of 110) | 100.00 % (124 of 124) |
| `Sources/ZTronDSPAnalysis/Export/FrameExports.swift` | 100.00 % (146 of 146) | 100.00 % (164 of 164) |
| `Sources/ZTronDSPAnalysis/Inversion/InversionReport.swift` | 100.00 % (123 of 123) | 100.00 % (124 of 124) |
| `Sources/ZTronDSPAnalysis/Steps/Level.swift` | not in D0's list | 100.00 % (48 of 48) |
| `Sources/ZTronDSPCore/Units/Frequency.swift` (GB-1) | 99.30 % (142 of 143) | 99.30 % (142 of 143) |
| `Sources/ZTronDSPAnalysis/Steps/STFT.swift` (GB-2) | 100.00 % (55 of 55) | 100.00 % (55 of 55) |

Every touched file is at 97.5 % or more. `ConstantQScale.swift` keeps the one uncovered line it had at D0.

The aggregate and per-target figures (COV-2):

| | D0 | D12 |
|---|---|---|
| aggregate | 99.71 % (26315 of 26391) | 99.71 % (26455 of 26531) |
| ZTronDSPCore | 99.70 % (8581 of 8607) | 99.71 % (8588 of 8613) |
| ZTronDSPAnalysis | 99.85 % (5419 of 5427) | 99.84 % (5552 of 5561) |
| CZTronDSP | 99.79 % (2354 of 2359) | 99.79 % (2354 of 2359) |
| ZTronDSPDesign | 99.55 % (5136 of 5159) | 99.55 % (5136 of 5159) |
| ZTronDSPMetal | 100.00 % (1434 of 1434) | 100.00 % (1434 of 1434) |
| ZTronDSPIO | 99.48 % (1153 of 1159) | 99.48 % (1153 of 1159) |
| ZTronDSPUI | 99.64 % (2238 of 2246) | 99.64 % (2238 of 2246) |

The coverage run came before D12's rename in a test file; no production line changed after it.

### The digest

Unchanged. `Scripts/api-digest.sh --check` printed "api-digest: 10 digests equal the built modules" at D0 and at D12.
No public symbol was added, changed or removed, and `Docs/API/` shows no change in `git status`.

### The manifest diff

`git diff Tests/Golden/manifest.json`:

- `windows` and `window_analysis` change their output and source hashes;
- `cepstrum` changes its `sourceSha256` alone. Every file it writes is byte-identical.

```diff
@@ -101,7 +101,7 @@
     }
    ],
    "source": "Tests/Golden/generators/cepstrum.py",
-   "sourceSha256": "4f7d9257ba5747a5c59bcc7807e3a05b7cda169b6a27ee691f80b92f2e05df06"
+   "sourceSha256": "b8852dca0bb4f170f12449550177a1723a59c28f94308900041e4eb34be09b1f"
   },
   {
    "generator": "colormaps",
@@ -1014,22 +1014,22 @@
    "outputs": [
     {
      "path": "Tests/ZTronDSPAnalysisTests/Golden/window_analysis.json",
-     "sha256": "3aa863993d3ca614b2d142f17abb24302198c98162e3eb07590984a02401d9e1"
+     "sha256": "5bc662c258ab38460d9949e541c9829ddb112901dcf772b59843ca7671ce4946"
     }
    ],
    "source": "Tests/Golden/generators/window_analysis.py",
-   "sourceSha256": "5924ad3ef1506e96ee49531c4081a705e43ce37d6e450db7c6bd9dcbac1f9b96"
+   "sourceSha256": "ccbd5d7fd1eb1b6d817a7dc29358585d3f7900c8ad1a61f65381f013990b206f"
   },
   {
    "generator": "windows",
    "outputs": [
     {
      "path": "Tests/ZTronDSPCoreTests/Golden/windows.json",
-     "sha256": "840588d05ac3adb2bcde02440749126b91d4768fc05d64f79391c5272f5db81d"
+     "sha256": "6bdeb7f37fcc6d993a048e01cf350e0211eb56d253a7825d56ee3df8cf27554e"
     }
    ],
    "source": "Tests/Golden/generators/windows.py",
-   "sourceSha256": "a14efd4dd21ef523a3d372b42d50939733a49fa4e8884c6ff8ee914d24137278"
+   "sourceSha256": "abc2dfab397106527d4cb99f449fc0041da338a305f7c3f7b1ead28142e24645"
   }
```

### Benchmarks (D11.4): no baseline

- `Scripts/benchmarks.sh` ran 00:09:47–00:14:22 and ended with exit 0.
- It printed `benchmarks: runner "Mac15,5 · Apple M3 · 8 cores"; 11 suites, 3 launch(es) each, Release, one test at a
  time` and "benchmarks: 334 workloads, the best of 33 launches".
- **No baseline:** `Tests/Benchmarks/` does not exist, so nothing is compared and no claim is made.
- Each figure is over 96 000 samples (2 s at 48 kHz). The compile row is the plan compiled with no signal.

| Workload | Least | Median |
|---|---|---|
| analysis.framer.2048-512 | 6 933.3 ns | 6 958.3 ns |
| analysis.stft.2048-512 | 667 816.7 ns | 669 983.3 ns |
| analysis.inverse-stft.1024-256 | 1 125 541.7 ns | 1 127 325.0 ns |
| analysis.level.rms | 165 683.3 ns | 166 408.3 ns |
| analysis.spectral-centroid.2048-512 | 736 425.0 ns | 740 408.3 ns |
| analysis.cepstrum.real-4096-512 | 3 322 841.7 ns | 3 328 458.3 ns |
| analysis.cepstral-coefficients.13 | 869 358.3 ns | 872 441.7 ns |
| analysis.mel.128 | 841 483.3 ns | 846 583.3 ns |
| analysis.compile.stft.2048-512 | 140 250.0 ns | 140 825.0 ns |

The run came before D12's rename of the workload tuple's closure (`sink` to `emitted`), which changes no measured code.
`benchmarks.sh` was not run again.

### Tests seen flaky

- **`ZTronDSPCoreTests/AlignedBufferTests/storageIsFreedWithTheBuffer()`** (`StorageAndDomainTests.swift:95`).
  - It failed once, in D0's full Debug run, before any change of mine: "counts.deallocations → 3, counts.allocations → 4:
    releasing the buffer frees its storage: 4 allocation(s) of 8016472 byte(s), 3 deallocation(s)". It took 3.269 s, on
    a loaded machine.
  - It passed twice in a row alone (22:46), and in every later run of the target.
- **`ZTronDSPCoreTests/ProcessorCostTests/aProcessorOfOneMultiplicationAgainstTheStockGain()`**
  (`ProcessorCostTests.swift:173`), a timing budget.
  - It failed in launch 2 of 3 of `benchmarks.sh`: "Expectation failed: outOfPlace <= 1.05".
  - Launches 1 and 3 passed. The script keeps the best launch; the logs are in `.build/logs/fix-m5a/benchmarks-launches/`.
  - It is not this cycle's code.

## 4. What is open

- **RT-7 layer 2 for WP-505 (the lens-R table's open cell).**
  - `OverlapAdder.add`'s normalising loop (`Sources/ZTronDSPCore/Toolkit/OverlapAdder.swift:66–70`: one division per
    sample of a hop) is a pure-Swift leaf loop. The inverse runs it on the analysis thread every hop. It is neither
    extracted nor listed in `perf-annotated.txt`.
  - It is WP-118's code, in Core. It is not among the three real-time changes this brief allows.
  - Layer 3 covers it: `InverseSTFTTests.theNodeRunsWithoutAllocating`.
  - Left for the integrator to give to a package.
- **CR-039** is Proposed, and the owner's decision is empty.
- **Not run again after D12's rename** in `SpectralBenchmarkTests.swift`: `benchmarks.sh`, the coverage run, and the
  full runs of every target. That file is a test file of `ZTronDSPAnalysisTests` only; the target ran three times in
  each configuration after the rename, and `lint-bans` and `run-all` passed.
- **Done means 8, to the letter.** `git status --short` shows one file the brief's list does not name:
  `Sources/ZTronDSPAnalysis/Steps/Level.swift`, documentation only (5 lines in, 2 out). D8's item 5 and its Moves ask for
  `Level`'s documentation, and `Level` is declared in that file. The other unnamed file,
  `Scripts/tests/test-check-perf-annotations.sh`, is the line of another test that the list allows (part 1).
- The ledger is not edited: the integrator records the cycle. Nothing is committed.

### Seen, not in this cycle

1. `vDSP_DFT_Execute`'s single-precision round-off depends on the alignment of its buffers and on the Accelerate build
   (D7.1).
   - Figures with a tolerance near the transform's floor are not portable.
   - With the absolute floor, `ztdsp-27` gave 18 frames off at 97 Hz, as audit A did. The 43 of the host's aligned
     emulation are the designer's figure, not measured here.
2. The median network is not minimal. 1 of 8 exchanges for 5 lanes and 5 of 24 for 9 could be dropped, and also 5 of 32
   for 11 lanes and 1 of 39 for 13 (D11.3, pinned).
3. `InversionMeasurement` passes over a NaN error (`Swift.max` with NaN keeps the other value). This is register row
   22's open wave-3 item A-NB11, "frames that are not finite read as exact". D10's maximum over silent frames is
   `Swift.max` too, and keeps that behaviour.
4. `WindowAnalysis.isFinite` is true for every report it returns, since a window that is not finite is refused (D1).
5. `Level` reads its floor, −160 dB, for a frame that holds NaN (D8). This is the brief's statement; it was not
   measured in this cycle, and the documentation makes no NaN claim.
6. **`Scripts/benchmarks.sh` cannot report a failed launch whose filter holds a "/".** Its line `sed "s/^/benchmarks:
   launch $launch of $filter: /"` failed with "sed: 1: … bad flag in substitute command: 'P'", so the failing launch's
   lines were not printed. The script is not in this brief's list.
7. **`Docs/Numerics/inversion-analysis.md:43` does not state D10's rule**, that a silent frame's error is held against
   the whole signal's peak. The file is not in this brief's list.
8. **NUM-1 at the runner's input hides non-finite samples from a step.** `OfflineRunner.swift:92` replaces them by 0, so
   a test of a non-finite frame has to drive the plan directly (D8).
9. **An error path allocates in a test process.** A bare throw through `Result {}` allocates 3 blocks of 384 bytes, so
   `expectNoAllocations` cannot audit a refusal (D9).
10. **The `Window` documentation may be conservative.** `Window.swift:18–20` and `:122` say that comparing and hashing a
    custom window allocates. After D2, neither `==` nor `hash(into:)` makes an array. This was not measured, and the
    sentences are left as written.
11. The two flaky tests above.

## 5. Change requests and decisions

### CR-039, word for word as written (`Docs/Process/changes/CR-039.md`)

```markdown
# CR-039 — What fix cycle 1 of M5a decides: a window's grids and its two precisions, the cepstrum's floor, the DCT's choice, the reach of SEL and of WIN-5, the causal start of a round trip

| Field | Value |
|---|---|
| Status | Proposed |
| Kind | Clarification and amendment of WIN-3, WIN-4 and WIN-5 (§6.4.2), §6.4.1 (the inverse), §6.6 and §7.4; amends nothing of another change request; several items |
| Raised by | Implementer of fix cycle 1 of M5a (fix-m5a); WP-501a … 501g, 505, 509, 511, 512 |
| Raised on | 2026-11-29 |
| Packages paused | none: work continues on the proposed reading and is reworked if the owner decides otherwise |
| Approved by | |
| Approved on | |

## What

1. **WIN-4's grids, against WIN-6** (WP-501e; findings A-3, B-10; audit gaps GA-2, GB-5). WIN-4's continuity row says
   "grids of N, 2N and 4N points". WIN-6 says that no step is finer than 2⁻¹² of the frame. Above 1 024 samples the two
   cannot both hold. Proposed, for the row: "the largest jump between neighbouring points on grids of 2¹⁰, 2¹¹ and 2¹²
   points, whatever the frame, the frame edges included, where the outside is 0. A jump that does not shrink as the grid
   is refined is a discontinuity. A jump of the window itself is placed between the two samples of the frame it
   separates, within one sample at every frame length; a discontinuity of a derivative is placed within one step of the
   finest grid, 2⁻¹² of the frame."
2. **The cepstrum's floor** (WP-509, WP-511; A-12; the regrade GA-1). §6.6 says "Logarithms are floored (default
   10⁻¹⁰)". Proposed: "Logarithms are floored (default 10⁻¹⁰). The real and the power cepstrum raise the magnitude to the
   larger of that floor and 10⁻⁷ of the frame's largest magnitude, the single-precision transform's error floor (§6.1,
   E-30). The complex cepstrum, which is inverted, keeps the stated floor alone."
3. **The DCT of the cepstral coefficients** (WP-512; B-16). §7.4's row says "The length rule, then measured"; §6.6 says
   "The decision is arithmetic (E-09)", and the code follows §6.6. Proposed, for §7.4's row: "The length rule (§6.6,
   E-09); nothing to measure."
4. **SEL's reach** (WP-504, 505, 512, 536; B-17). A node's own element-wise work (the STFT's window multiply and channel
   mixer, the inverse's scale, the waveform's least and greatest values, the coefficients' orthonormal scale) calls vDSP
   at every size. So a forced `.native` does not reach it, and small sizes do not take the Swift loops §7.4's table
   chooses. The question for the owner: do SEL-1 and SEL-2 cover a node's internal element-wise work? Proposed: yes,
   bound through `Vector.Bound` when the node is made (SEL-3), as a package of its own. It is not started.
5. **WIN-3's two precisions, and a window of one sample** (WP-501a … 501c; A-2, B-1, B-7, B-8). Proposed for WIN-3:
   "Checked, as errors, at attach time: a sample that is not finite, or a window that is zero everywhere, in the
   single-precision samples the steps apply or in the double-precision samples that the analyses, the normalisations and
   the designs read: a window is usable only when both are; and, with an `InverseSTFT` downstream, a window and hop that
   fail the non-zero overlap-add condition (O-17)." A window of one sample is its value at t = 0 in the periodic form,
   and in every form of the package's own shapes; the symmetric form of the vDSP set is [1]. So Hann and Blackman of one
   sample are refused, and SciPy, which returns [1] for every window of one sample, differs. Proposed: no change of
   values.
6. **WIN-5's reach** (WP-501g; A-6). Proposed: "For a window written `.logged()` the analysis is also run once per
   attachment, for every step of the analysis target that takes it (`STFT`, `InverseSTFT`, `ConstantQ`,
   `ConstantQScale`, `Tempogram`), on the control context … The `InverseSTFT` that `STFT.inverse` makes does not log the
   window its analysis logs. A filter design's window is not logged: the analysis is in the analysis target, above the
   design target."
7. **The reconstruction SNR of the inverse** (WP-505; A-13). §6.4.1 says "Reconstruction SNR ≥ 100 dB for
   constant-overlap-add configurations". Proposed: "… from the first sample in centred framing, and from one frame in in
   causal framing. Before that, one frame of a window near zero covers each sample, and the transform's round-off is
   divided by it."

## Why

- Item 1: the two clauses contradict each other above 1 024 samples. The analysis keeps WIN-6's limit and places a jump
  of the window on the samples the steps apply.
- Item 2: with the absolute floor, WP-511's acceptance fails at 97 Hz. The bins below the transform's own floor hold
  round-off, and the logarithm weighs them as signal.
- Item 3: the two sections contradict each other, and the code follows §6.6.
- Item 4: the letter of SEL-1 and SEL-2 may or may not reach this work, and it is the owner's to say.
- Item 5: one window must get one verdict whichever precision reads it.
- Item 6: a recipe or an analysis–synthesis pair would otherwise report one written window twice. A design cannot reach
  the analysis.
- Item 7: in causal framing the start cannot meet 100 dB with window-sum normalisation.

## Evidence

Measured on the iOS simulator `ztdsp-27` on 2026-11-29 unless a line says otherwise.

- **Item 1** (fix cycle 1 of M5a, D5; `WindowAnalysisTests.anInteriorJumpIsLocatedWithinOneSample`): without the
  refinement an interior jump was placed 1.96 samples off at 16 384 samples and 7.68 off at 65 536. Between the frame's
  own samples it is 0.46 and 0.18 off (0.48 at 8 192).
- **Item 2** (D7), the cepstral pitch on harmonic fixtures (STFT 4 096/512, 48 kHz;
  `CepstrumTests.theCepstralPitchOfALowHarmonicFixtureIsWithinOnePerCentOnEveryFrame` and
  `thePitchOfAHarmonicFixtureIsWithinOnePerCent`):
  - with the absolute floor, 18 of 57 frames are off at 97 Hz (3.351 %), and 0.974 % at 110 Hz;
  - with the relative floor, every frame is within 0.1 % (0.067 % at 97 Hz and 0.039 % at 110 Hz; at most 0.083 %, at
    415.3 Hz);
  - the speech and music goldens do not change: every file `Tests/Golden/generators/cepstrum.py` writes is
    byte-identical with the relative floor, and only the generator's source hash moves in the manifest.
  - The single-precision transform's round-off, and so the figures with the absolute floor, also depend on the
    alignment of its buffers and on the Accelerate build. The designer's emulation on the host found 43 frames off at
    97 Hz with all four buffers 64-byte aligned, and 18 with one of them not; on `ztdsp-27` this cycle measured 18, as
    audit A did.
- **Item 3:** `Steps/CepstralCoefficients.swift:50–58`.
- **Item 5:** vDSP's periodic Blackman of one sample is 0 in single precision and 2⁻⁵⁴ in double precision
  (`WindowTests.theVDSPWindowsOfOneSampleHaveOneVerdict`: with the single-precision check removed, the double-precision
  samples [2⁻⁵⁴] were returned).
- **Item 7:** audit A, causal Hann 4 096/1 024: 46.2 dB over the whole output, 137.8 dB from sample 4 096. This cycle
  (`InverseSTFTTests.theCausalStartCarriesTheTransformsRoundOff`, `.power`, on the test's signal of white noise and a
  440 Hz sine, 26 624 samples back): 42.0 dB over the whole output and 138.1 dB from sample 4 096; input samples 0 … 4
  come out as 0 (w² is at or below the floor 10⁻¹⁰ there), samples 5 … 63 are off by up to 2.6·10⁻³, samples 64 … 1 023
  by up to 2.3·10⁻⁵, and from sample 4 096 on by at most 3.0·10⁻⁷.

## Sections affected

§6.4.1, §6.4.2 (WIN-3, WIN-4, WIN-5), §6.6, §7.4 (the DCT row; SEL-1 to SEL-3 for item 4).

## For a split (§11.7)

None.

## Open blocking findings carried (FIX-3)

None is left open. These blocking findings and gaps are settled in fix cycle 1 of M5a on the readings proposed
here, and are reworked if the owner decides otherwise:

| Finding | Settled on the reading of |
|---|---|
| A-3 (WP-501e, Verifier A, lens N); gaps GA-2 and GB-5 (this change request is FIX-4's) | item 1 |
| A-12 (WP-511, 509, Verifier A, lens N; blocking by audit A's regrade); gap GA-1 | item 2 |
| A-2 (WP-501c, Verifier A, lens A) and B-1 (WP-501c, Verifier B, lens N) | item 5 |
| A-6 (WP-501g, Verifier A, lens A) | item 6 |

## Owner's decision

<empty>

What would be reworked if the owner decides otherwise:

- **Item 1, grids of N, 2N and 4N points:** WIN-6's limit goes, `Limit.finestGrid` follows the frame, and the smoothness
  verdicts are measured again.
- **Item 2 declined:** WP-511's acceptance is not met, and the cepstral pitch needs another reading, such as a
  double-precision transform for its input.
- **Item 3 declined:** the coefficients' step measures a crossover, with a calibration workload and a table entry.
- **Item 4 approved:** a package of its own.
- **Item 5, [1] for every window of one sample:** `sampled(_:)` treats a count of 1 apart, and Blackman of one sample
  becomes usable.
- **Item 6, logging in designs too:** the analysis, or a logging hook, moves down to Core.
- **Item 7 declined:** the causal start needs another normalisation, such as a floor relative to the largest Σw², as a
  package of its own.
```

**Where CR-039 differs from the brief's text.** The brief asks for my own figures in place of the designer's.

- The Evidence opens with where it was measured.
- Item 1 names its test and adds 0.48 at 8 192.
- Item 2:
  - names its tests and adds 0.083 % at 415.3 Hz;
  - replaces "no bin of theirs lies below 10⁻⁷ of its frame's largest" with what was measured: the files are
    byte-identical;
  - attributes the host's 43 and 18 to the designer's emulation, and gives this cycle's 18.
- Item 5 names its test.
- Item 7 adds this cycle's figures beside audit A's: 42.0 dB rather than 46.2 dB over the whole output, on another signal
  and length.
- The FIX-3 field lists the four settled readings. "from one frame in in causal framing" is kept as the brief gives it.

### The note under CR-019 item 13, word for word (`Docs/Process/changes/CR-019.md:28`)

```markdown
    *Note, 2026-11-29, fix cycle 1 of M5a:* met with a margin. At 110 Hz the worst frame is 0.039 % (it was 0.974 %), with the relative floor of CR-039 item 2.
```

### For the owner

None of these blocked the work. Each was carried out on the brief's assumption.

1. **CR-039 item 1** (WIN-4's grids fixed at 2¹⁰ … 2¹² points; a jump of the window between the frame's own samples).
   - Done as D5: the grids are unchanged and WIN-6's limit is kept.
   - A jump of order 0 above 4 096 samples is placed on the frame's samples, within one sample at 8 192, 16 384 and
     65 536.
   - Assumed approved; filed as item 1.
2. **CR-039 item 2** (the relative floor for the real and power cepstra; `.complex` keeps the absolute floor).
   - Done as D7.1.
   - WP-511's acceptance is met on every frame at 97, 110, 220, 233, 329.63, 415.3 and 440 Hz.
   - The goldens are byte-identical.
   - Assumed approved.
3. **The transform's round-off depends on alignment and on the Accelerate build.**
   - Nothing was changed for it, and no tolerance moved.
   - On `ztdsp-27` the absolute floor gave 18 frames off at 97 Hz, as audit A did. The host's 43 is the designer's
     emulation.
   - Recorded in CR-039 item 2's evidence and in part 4. Assumed noted, with no action.
4. **CR-039 item 3** (§7.4's DCT row: "the length rule; nothing to measure"). No code. Filed as item 3; assumed
   approved.
5. **CR-039 item 4** (SEL's reach into a node's own element-wise work). Nothing done. It is filed as a question, with a
   package of its own proposed. The owner decides.
6. **CR-039 item 5** (one verdict for both precisions; a window of one sample keeps its values).
   - Done as D1.
   - The vDSP Blackman of one sample, its half, and the symmetric Blackman of two are refused by both entries.
   - The one-sample values are documented and unchanged.
   - Assumed approved.
7. **CR-039 item 6** (WIN-5 covers the analysis target's steps; `STFT.inverse` does not log again; designs do not log).
   Done as D6, with three tests. Assumed approved.
8. **CR-039 item 7** (§6.4.1's 100 dB from one frame in, for causal framing).
   - No code. The documentation of `OverlapAdder` and `InverseSTFT` says so.
   - Three tests pin it: 138.1 dB from sample 4 096, and 42.0 dB over the whole output of the test's signal.
   - Assumed approved.
9. **`Level` reads 770.6368 dB for a frame that holds +∞** (D8). Done. Tested by handing the plan the block, since NUM-1
   zeroes a non-finite input in `process(_:format:)`. Assumed acceptable.
10. **A ragged snapshot is refused by the export and drawn as far as it goes by Metal** (D9).
    - Done in the export.
    - Metal is unchanged and its 119 tests pass in Debug and Release.
    - Assumed acceptable.
11. **The median network keeps exchanges the median does not need** (D11.3).
    - Nothing changed in the network. The counts are pinned by `theExchangesThatCanBeDroppedOneAtATimeAreCounted`, and
      the note is corrected.
    - Assumed left for a later optimisation, if wanted.
