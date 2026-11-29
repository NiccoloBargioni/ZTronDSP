# Fix cycle 1 of M1: WP-101 to WP-121 (fix-m1)

| | |
|---|---|
| Implementer | fix-m1, alone, in the main tree `/Users/admin/Documents/ZTronDSP` |
| Brief | `ZTronDSP-handoff/briefs/fix-designs/fix-cycle-1-m1.md`, with `briefs/60-common-rules-main-tree.md` |
| Branch and base | `handover-chain` at 487843f; nothing committed, nothing pushed |
| When | 2026-11-28 22:33 to 2026-11-29 01:48 (Europe/Rome) |
| Simulator | `ztdsp-27` (iOS 27), booted by my first run and shut down at the end; no other simulator touched |
| Notes | `ZTronDSP-handoff/agent-states/fix-m1-notes.md`; every log is in `.build/logs/fix-m1/` |

**Outcome.**
- Every decision, D1 to D20, is carried out as the brief gives it, and the three audit gaps are closed: WP-101 (D6),
  WP-119 (D18) and WP-121 (D20).
- Every fix has a regression test that was seen failing without it. A trap test was seen crashing before its fix
  and passing after, each time alone in a process of its own. The few tests that cannot fail by their nature are
  pins, marked as such in the table of part 2.
- Where the work departs from the brief, the reason is given at the decision. Either a fact of the brief did not
  hold when measured (D5, D9, D12, D13), or assertions were added so that the brief's own mutation fails (D11), or
  the brief left a place out (D13, D14, D15).
- CR-036 and CR-037 are filed as `Proposed`.
- D21 (part 3): every gate passes; `ZTronDSPCoreTests` passed three runs in a row in Debug and in Release; every
  test target passed in Debug and in Release, 2167 tests (D0: 2121); every touched file is at or above 97.5 %. The
  first full Debug run crashed once, in a test outside this cycle's files, which then passed twice alone and in
  every later run: it is reported as flaky, by name (part 3, part 4). Nothing is committed.
- Repair round 1 (2026-11-29 02:53–03:40, the last section) fixed what the check of round 0 found. Its blocking
  defect B1 was the description line of the A-20 pin, which could not fail. That line now asserts, and it was seen
  failing under the check's mutation m6. The notes N1 and N2 are fixed too. Every gate and test run passed again.

## 1. Files

Every path is relative to ROOT. No file of the tree was deleted, and nothing was committed. "New" marks a file this cycle added.

**Documentation and process**

- `Docs/API/ZTronDSPCore.txt`: D21, written only by `Scripts/api-digest.sh --update` (D5, D8, D11; the diff is in part 3).
- `Docs/Process/changes/CR-036.md` (new): D11.
- `Docs/Process/changes/CR-037.md` (new): D14.
- `Docs/Process/reports/fix-cycle-1-WP-101-121.md` (new): this report.
- `Docs/Release/0.1.0-checklist.md`: the new `disassembly` row (D13), and "in 20 suites" in the `self-tests` row (D13, D19).

**Scripts**

- `Scripts/check-disassembly.sh` (new), `Scripts/lib/disassembly.py` (new), `Scripts/tests/test-check-disassembly.sh` (new): D13.
- `Scripts/release-check.sh` (the `disassembly` item and its header line) with `Scripts/tests/test-release-check.sh`: D13
  (and, in repair round 1, the label of `test-release-check.sh:262`: N1).
- `Scripts/ci/benchmark-filters.txt` (`ZTronDSPCoreTests/ToolkitBenchmarkTests`): D13.
- `Scripts/check-perf-annotations.sh`, `Scripts/lib/perf_annotations.py` (new), `Scripts/ci/perf-annotated.txt` (new),
  `Scripts/tests/test-check-perf-annotations.sh` (new): D19.
- `Scripts/tests/run-all.sh` (SUITES gains `check-disassembly` and `check-perf-annotations`): D13, D19.
- `Scripts/lib/matlab_check.py`: D5.

**Core sources** (`Sources/ZTronDSPCore/`)

- `Toolkit/RateChange.swift`: D1, D19.
- `Toolkit/HistoryBuffer.swift`, `Toolkit/OverlapAdder.swift`: D2.
- `Units/RollOff.swift`: D3.
- `Math/Complex.swift`: D4.
- `Export/MATLABScript.swift`: D5.
- `Units/Frequency.swift`, `Units/MelFormula.swift`: D6.
- `Units/Amplification.swift`: D7.
- `Errors/DSPError.swift`: D8.
- `Signal/AudioBlock.swift`, `Domains/Frames.swift`: D9 (documentation).
- `Environment/DSPEnvironment.swift`, `Compiler/PlanCompiler.swift` (`checkCountable` only): D10.
- `Domains/SignalDomain.swift`: D11.
- `Feeds/FeedAxis.swift`: D12.
- `Toolkit/Vector.swift`: D14, D15.
- `Toolkit/Implementation.swift`: D16.
- `Toolkit/Padding.swift`; `Toolkit/StageValidation.swift` (a comment and a message only): D17.
- `Toolkit/Ramp.swift`: D18, D19.
- `Parameters/ParameterVector.swift`: D20 (documentation).

**Other targets' sources, with their lines**

- `Sources/ZTronDSPAnalysis/Export/FrameExports.swift:138`, `:187`: `return try script`, before `subplot` (D5).
- `Sources/ZTronDSPMetal/Calibration/CrossoverMeasurement.swift:196`: `try` before `subplot` (D5).
- `Sources/ZTronDSPDesign/Systems/SystemAnalysis+MATLAB.swift:97`, `:105`, `:108`, `:110`, `:112`, `:115`, `:117`: `try` before
  `subplot` and `axis` (D5).
- `Sources/ZTronDSPAnalysis/Steps/CepstralCoefficients.swift:56–58`: the comment (two lines) and the condition
  `if bands >= 16, DSP.isFastLength(bands)` (D17).
- `Sources/ZTronDSPAnalysis/Transform/FFTBackend.swift:58–59`, `:67`, `:95`: two comments and an error message, on the
  lengths (D17).
- Not changed, although the brief allows it: `Sources/ZTronDSPAnalysis/Windows/WindowAnalysisExport.swift`. Its chain
  already begins `return try MATLABScript()` (line 22), which covers its `subplot` calls at lines 38 and 44, as the brief
  says.

**Golden**

- `Tests/Golden/generators/_matlab.py`, `Tests/Golden/generators/matlab_writer.py`: D5 (and, in repair round 1, a space
  at `_matlab.py:100`: N2).
- `Tests/ZTronDSPCoreTests/Golden/script_writer.m`: regenerated by `Scripts/golden.sh --only matlab_writer` (D5).
- `Tests/Golden/generators/_rhythm.py`, `Tests/Golden/generators/constant_q.py`: D17.
- `Tests/Golden/manifest.json`: written by `Scripts/golden.sh` only (D5: the two hashes of `matlab_writer`; D17:
  `constant_q`'s `sourceSha256`).

**Core tests** (`Tests/ZTronDSPCoreTests/`)

- `ToolkitTests.swift`: D1 (`RateChangeTests`), D14 (`VectorElementwiseTests`), D15 (`VectorReductionTests`), D16
  (`CrossoverTableTests`), D17 (`PaddingTests`).
- `StatefulToolkitTests.swift`: D2, D18, D20.
- `UnitsTests.swift`: D3, D6, D7.
- `ErrorsAndComplexTests.swift`: D4, D8.
- `MATLABScriptTests.swift`: D5.
- `StorageAndDomainTests.swift`: D9, D11, D12.
- `EnvironmentTests.swift`, `CountableValueRegressionTests.swift`: D10 (and, in repair round 1,
  `CountableValueRegressionTests.swift:529–532`: B1).
- `CustomDomainTests.swift` (new): D11.
- `ToolkitBenchmarkTests.swift` (new): D13.

**Other targets' tests, with their lines**

- `Tests/ZTronDSPDesignTests/ResponseValueTests.swift:92`: the expected upper edge is now `3_819.718_634_205_488`
  (D6; a one-line adaptation, explained in D6).
- `Tests/ZTronDSPAnalysisTests/TransformTests.swift:35`, `:70`, `:90–91`, `:95`, `:128–131` (D17).
- `Tests/ZTronDSPAnalysisTests/CorrelationTests.swift:195` (D17).
- `Tests/ZTronDSPAnalysisTests/CepstralCoefficientTests.swift:37`, `:46` (D17; the brief's line 36 is line 37 in the
  tree).

**Fixtures**

- `Tests/CompileFixtures/invalid/BorrowedViewsAreNotSendable.swift` (new): D9.
- `Tests/CompileFixtures/invalid/ENV-3-AssigningADerivedValue.swift`, `…/ENV-3-SettingADerivedKeyByKeyPath.swift`,
  `…/ENV-3-SettingADerivedKeyByType.swift` and `Tests/CompileFixtures/valid/SettableAndCustomEnvironmentKeys.swift`
  (all new): D10.
- `Tests/CompileFixtures/invalid/O-11-EnvelopeIntoAFloatBinding.swift` (new): D11.
- `Tests/Fixtures/MATLAB/valid/complex-and-zeros.m` and `Tests/Fixtures/MATLAB/invalid/{complex-one-argument,
  complex-two-sizes,zeros-infinite,zeros-not-whole,zeros-one-argument}.m` (all new): D5.
- `Tests/Fixtures/Disassembly/{clean,dirty,epilogue,missing}/{caller.s,expected-callers}` (new): D13.
- `Tests/Fixtures/PerfAnnotations/static/{good,missing,unlisted}/{Sources/Leaf.swift,perf-annotated.txt}` (new): D19.

## 2. Per item, in the order of the decisions

Every count below is what the run printed ("N tests in M suites passed"). "Seen failing" means: the new or
changed test ran against the old code, or the fix was undone by a script of exact replacements; the test failed
with the message quoted; the fix was restored, `cmp` equal to its backup each time. A trap test ran alone first,
each time in a process of its own, with a filtered `Scripts/xc.sh test 'ZTronDSPCoreTests/<Suite>/<test>()'`.

### D0 — Measurements before the first change

Taken 2026-11-28 22:34–23:05 on the clean tree at 487843f (`git status --short` empty; disk 96 GiB free at the
start, 92 at the end). The figures are in part 3, beside D21's. The benchmark of D0.4 was taken after D13 and
before D14, as the brief says.

### D1 — Rate change (A-38, A-39, A-40, B-9, B-10, B-26)

- **Now.** `subsampled(_:by:phase:)` and `subsample(_:count:by:phase:into:)` take any `Int` as factor and
  phase. A factor below 1 counts as 1, and the phase is wrapped into `0 ..< factor` by one rule in both forms.
  The step to the next kept index is taken only when `factor < count − index`, so no index or phase passes
  `Int.max`. The pointer form writes at most ⌈count / factor⌉ samples, as its documentation now states, and its
  next phase lies in `0 ..< factor`. `upsampled` states that a result beyond memory stops the process.
- **Cause.** The index and the phase were advanced by the factor without asking whether the sum passes `Int.max`:
  a trap in the array form, a wrap to a negative index and writes out of bounds in the pointer form. The pointer
  form clamped the phase where the array form wrapped it.
- **Changed.** `Sources/ZTronDSPCore/Toolkit/RateChange.swift`: the bodies of `subsampled` and `subsample`, and
  the documentation of both and of `upsampled`, as the brief gives them.
- **Tests** (`ToolkitTests.swift`, `RateChangeTests`): `aHugeFactorIsAValidFactor()` (trap),
  `thePointerFormStaysInsideItsRoomForAHugeFactor()`, `bothFormsWrapAPhaseAlike()`.
- **Seen failing: yes.** Against the old file:
  - the trap test alone crashed three times, "Exceeded max restart count of 2", exit 65; the crash report reads
    "Swift runtime failure: arithmetic overflow" in `subsampled<A>(_:by:phase:)`, `RateChange.swift:6`, from
    the test's first line;
  - `thePointerFormStaysInsideItsRoomForAHugeFactor()`: 4 issues, the destination `[-7, 5, 4, 3, 2, 1, 0, 99,
    -7]` and the fresh one `[-7, 1, 0, 99, -7, -7, -7, -7, -7]`;
  - `bothFormsWrapAPhaseAlike()`: 170 issues.

  After: the trap test alone "1 test in 1 suite passed", with no crash report; `RateChangeTests` 8 passed; Core
  514 passed.

### D2 — History and overlap-add initialisers (A-41, B-11, A-42)

- **Now.** `HistoryBuffer(count:)` throws `resourceAllocationFailed(what: "a history of N samples")` when the
  doubled storage cannot be counted in an `Int`, instead of trapping. `OverlapAdder.init` refuses a floor that
  is negative or not finite with `invalidParameter(parameter: "floor", …)`. Its documentation says "at or below
  the floor", as the code zeroes.
- **Cause.** `2 * count` was formed before `AlignedBuffer` could refuse the size, and any floor was accepted.
- **Changed.** `Sources/ZTronDSPCore/Toolkit/HistoryBuffer.swift` (`init(count:)` and its Throws line);
  `Sources/ZTronDSPCore/Toolkit/OverlapAdder.swift` (the guard and four documentation lines).
- **Tests** (`StatefulToolkitTests.swift`): `aHistoryTooLargeToExistIsATypedError()` (trap, `HistoryBufferTests`),
  `aFloorThatIsNegativeOrNotFiniteIsATypedError()` (`OverlapAdderTests`).
- **Seen failing: yes.**
  - The trap test alone crashed three times, exit 65: "Swift runtime failure: arithmetic overflow" in
    `HistoryBuffer.init(count:)`, `HistoryBuffer.swift:25`.
  - The floor test: 5 issues, "an error was expected but none was thrown and "ZTronDSPCore.OverlapAdder" was
    returned".

  After: the trap test alone passed with no crash report; the two suites "11 tests in 2 suites passed"; Core 516
  passed.

### D3 — `RollOff` (A-6, B-1, A-7)

- **Now.** The `description` of `.order(n)` never traps: `Int(exactly:)`, else the value printed whole. So
  `order()` throws for `.order(.max)`: "order 9223372036854775808 asks for an order above 4 096".
- **`.up`** takes a slope within 10⁻⁶ *relative* of a whole order as that order (CR-029 item 1), and rounds every
  other slope up.
  - **Behaviour change, named as the brief asks:** a slope below half an order now goes up to order 1, instead
    of throwing "less than half an order".
- **Cause.** `Int(value)` of 2⁶³; the slack `1e-6 * max(1, nearest)`.
- **Changed.** `Sources/ZTronDSPCore/Units/RollOff.swift`: `description`, the `.up` branch of `order(rounding:)`,
  and the documentation of `case up`.
- **Tests** (`UnitsTests.swift`, `RollOffTests`): `aHugeOrderIsATypedErrorWithoutATrap()` (trap),
  `upAllowsOnePartInAMillionAndNoMore()`.
- **Seen failing: yes.**
  - The trap test alone: "Fatal error: Double value cannot be converted to Int because the result would be greater
    than Int.max", with the crash report in `RollOff.description` at `RollOff.swift:128`; exit 65.
  - The `.up` test: 1 issue, its last line, "Invalid parameter rollOff: 6.020599913279624e-07 dB per octave is
    less than half an order".

  After: the trap test alone passed. `RollOffTests` 7, Core 518 and `ZTronDSPDesignTests` 339 passed.

### D4 — `Complex` (A-14, B-3, A-15)

- **Now.** For a negative `n`, `pow(z, n)` is the power of the reciprocal, by `exponent.magnitude`. So every
  `Int` is an exponent, `Int.min` included, and a power too small for `Double` is 0, not NaN. The non-finite
  results of `/`, `reciprocal`, `log`, `exp` and `pow` are documented.
- **Cause.** `-exponent` traps for `Int.min`, and the reciprocal of an overflowed power gave NaN.
- **Changed.** `Sources/ZTronDSPCore/Math/Complex.swift`: the body and documentation of `pow`, and the
  documentation of `/`, `reciprocal`, `log` and `exp`.
- **Tests** (`ErrorsAndComplexTests.swift`, `ComplexTests`):
  `aPowerOfTheSmallestIntegerIsComputedWithoutATrap()` (trap), `theNonFiniteResultsAreTheDocumentedOnes()`.
- **Seen failing: yes.**
  - The trap test alone crashed three times, exit 65: "arithmetic overflow" in `static Complex.pow(_:_:)`,
    `Complex.swift:133`.
  - The other test: 2 issues. `pow(.zero, -1)` gave "inf + nanj", and `pow(Complex(2, 2), -2_000).magnitude`
    gave nan.

  After: `ComplexTests` 8, Core 520 and Design 339 passed.

### D5 — The MATLAB writer (A-44, B-13, A-45, B-12, A-46, B-27)

- **Now.**
  - **Shapes (A-44, B-13).** `matrix(_:values:rows:columns:)` and `matrix(_:rows:)` take the shape's product
    with `multipliedReportingOverflow`. A shape they cannot hold is refused with an `invalidParameter` that names
    it, instead of a trap.
  - **Complex vectors (A-45, B-12).** A vector with any element whose imaginary part is not finite, or with a −0
    part, is written whole as `name = complex([real parts], [imaginary parts]);`. Octave 11.3 reads that back
    exactly.
  - **Empty matrices.** One with rows or columns is written `zeros(rows, columns)`, so its shape reads back.
  - **Text MATLAB cannot run (A-46, B-27).**
    - Reserved words, and the functions the writer itself calls, are refused as variable names. The reserved
      words are those of Octave 11.3's `iskeyword()` that begin with a letter.
    - Every line break (`Character.isNewline`) in quoted text, comments and plot expressions becomes a space.
    - `axis(_:)` and `subplot(_:_:_:)` are `throws(DSPError)`, and refuse a keyword or a panel they cannot
      write.
  - **Checker and mirrors.**
    - `Scripts/lib/matlab_check.py` accepts `complex` of two real arrays of one size, and `zeros` of two whole
      numbers, with six fixtures.
    - `_matlab.py` and `matlab_writer.py` mirror the writer.
    - The golden `script_writer.m` gains the four statements.
- **Cause.**
  - `rows * columns` was formed before the refusal.
  - Elements were written as `re ± |im|i` literals.
  - Empty shapes were written `[; ]` or `[]`.
  - The checks of names, line breaks, `axis` and `subplot` were missing.
- **Changed.**
  - `Sources/ZTronDSPCore/Export/MATLABScript.swift`:
    - the sets `reservedWords` and `writtenFunctions`, and `oneLine`;
    - `checkName`, `quoted`, `comment`, `plotting` and `imagesc`;
    - `vector(_:real:imaginary:)`, both `matrix` forms, `axis(_:)` and `subplot`.
  - `Scripts/lib/matlab_check.py`.
  - `Tests/Golden/generators/_matlab.py` and `matlab_writer.py`.
  - `Tests/ZTronDSPCoreTests/Golden/script_writer.m`, and its two hashes in `Tests/Golden/manifest.json`.
  - The six fixtures under `Tests/Fixtures/MATLAB/`.
  - The `try` at the callers in other targets (part 1).
- **Tests** (`MATLABScriptTests.swift`).
  - Changed:
    - `validNamesAndShapes()`, line 128;
    - `build()`, which gains the four statements;
    - `names(name:)`, which gains 7 arguments;
    - `textInCommandsCannotBreakOutOfItsQuotes()`, extended and now `throws`;
    - `emittedTextEqualsTheGoldenScript()`, which compares with the regenerated golden.
  - New:
    - `aComplexVectorThatLiteralsCannotHoldIsWrittenWithComplex()`;
    - `aShapeWhoseProductOverflowsIsATypedError()` (trap);
    - `anEmptyMatrixKeepsItsShape()`;
    - `reservedWordsAndTheWritersFunctionsAreNotNames()`;
    - `aSubplotOrAxisThatNamesNoPanelIsATypedError()`.
  - Checker: `Scripts/tests/test-matlab-check.sh`, "106 checks, 0 failed".
- **Seen failing: yes.** The fix was undone by 11 exact replacements, then restored.
  - The trap test alone crashed, "Exceeded max restart count of 2", exit 65: "arithmetic overflow" in
    `MATLABScript.matrix(_:values:rows:columns:)`, `MATLABScript.swift:169`.
  - The other tests: "8 tests in 1 suite failed with 65 issues". Among them:
    - `validNamesAndShapes`, line 133 (the literal `1-0i`);
    - `textInCommands…`, lines 145–149 (`axis("tight; quit")` returned `axis tight; quit;`);
    - the complex vector, lines 158–162;
    - the empty matrix, lines 178, 179 and 181;
    - `end = 1;` and `zeros = 1;` accepted;
    - `subplot` and `axis`: line 202 ×4, and lines 208 and 209;
    - `names(name:)`: 42 issues;
    - the golden, line 58.
  - The old checker refused all five of the brief's fixtures. The new one prints the quoted messages.

  After the restore:
  - The trap test alone passed. `MATLABScriptTests` 13 and Core 525 passed.
  - ExportCompleteness 9, Calibration 21, and Analysis's "MATLAB export" 10 passed. Design's four
    `SystemAnalysis*` suites passed 19, and all of Design 339.
  - Golden.
    - `--only matlab_writer` changed exactly the four lines of `script_writer.m`.
    - The three other generators that use `_matlab.py` rewrote their 11 outputs byte for byte.
    - `--check` and `--octave` passed (part 3).
  - An Octave read-back of `q`, `E` and `F` gave every part exactly (1/re(3) = 1/im(4) = −Inf), with `E` 0×3
    and `F` 2×0.
- **Deviation.** The checker's `zeros` branch tests `count > 1e8` before `math.floor(count)`. The brief had the
  floor first, and with that order `zeros(Inf, 2)` ends in an `OverflowError` traceback (*measured* with a copy of
  the checker). The refusals are the same for every finite count and for NaN. A sixth fixture pins it:
  `invalid/zeros-infinite.m`.
- The two readers in other targets (`ScriptLine.parse`, `ScriptReading`) stayed green unchanged.

### D6 — `Frequency` (A-1, gap WP-101 of audit B, A-2, A-3, B-16)

- **Now.**
  - Hertz ↔ radians per sample carry 2π as a double-double, with fused products: one rounding each way. The round
    trip comes back within 1 ulp, over 220 000 pairs at 11 rates in the new test.
  - `radiansPerSample` throws for a result that is not finite.
  - The HTK mel formula uses `log1p` and `expm1`, so it does not cancel below 10 Hz.
  - The identity paths of `midiNote` and `mel` validate the rate and the value.
  - A mel formula of the app's own that gives a value that is not finite is a typed error.
  - `animatableValue` of a NaN frequency is NaN, as documented.
- **Cause.**
  - `value / (2 * .pi) * sampleRate`, and the normalized value times 2π, each rounded twice.
  - `1 + f/700` and `10^(m/2595) − 1` cancel.
  - The identity paths returned the stated value unchecked.
- **Changed.**
  - `Sources/ZTronDSPCore/Units/Frequency.swift`:
    - new: `twoPiHigh`, `twoPiLow`, `radiansFromCycles` and `hertzFromRadians`;
    - changed: `hertz(sampleRate:)`, `radiansPerSample`, `midiNote` and `mel`, and the documentation.
  - `Sources/ZTronDSPCore/Units/MelFormula.swift`: HTK.
- **Tests** (`UnitsTests.swift`, `FrequencyTests`).
  - Changed:
    - `linearUnitsRoundTripToOneUlp()`, line 23, is now `<= ulp(hertz)`; the 2 ulp of the audit's gap is gone;
    - `knownValues()`, line 47, now uses `try`.
  - New:
    - `radiansRoundTripWithinOneUlpOverManyPairs()`;
    - `logarithmicUnitsRoundTripInEveryDecadeFromOneMillihertz()`;
    - `theIdentityPathsValidateTheSampleRate()`;
    - `aMelValueThatIsNotFiniteIsATypedError()`;
    - `theAnimatableValueOfAValueThatIsNotFinite()`, a pin.
- **Seen failing: yes.** Against the old files: "7 tests in 1 suite failed with 32 issues".
  - The 1-ulp line: 12 issues.
  - Radians beyond 1 ulp: 1 011 (hertz) and 144 (angles), as in the brief's table; also "an error was expected
    but none was thrown and "inf" was returned".
  - The worst HTK error: 7.610156191368879e-11.
  - The identity paths: 14 issues.
  - The mel values "nan" and "-inf" were returned.

  Partial mutations reproduced the brief's rows: 534 and 28, then 142 and 632. After: the 7 tests,
  `FrequencyTests` + `MelFormulaTests` 18, Core 530, Analysis's `MelTests` + `StabilityTests` 30, and Metal's
  `FrequencyScaleTests` 7 passed.
- **Other target: `Tests/ZTronDSPDesignTests/ResponseValueTests.swift:92`.**
  - The line expected `0.5 / (2 * .pi) * 48_000` = 3819.7186342054883, the old formula's two roundings.
  - The exact value 12 000/π lies 0.375 ulp above 3819.718634205488, its correctly rounded double, which the new
    code returns. This was checked with exact rationals and π to 60 digits.
  - So the old expectation is 1 ulp high, and the test's side was wrong. The line now expects
    `3_819.718_634_205_488`, still with `==`: a one-line adaptation.
  - Design then passed 339.

### D7 — Decibels (A-4, A-5, B-17)

- **Now.** A ratio beyond `Double` is taken from the difference of the logarithms. Where the ratio is normal, its
  own logarithm is kept, so every golden and every exact `==` keeps its bits. A floor that is not finite means the
  default floor, in the scalar forms, in `decibels(floor:)` and in the vector forms.
- **Changed.** `Sources/ZTronDSPCore/Units/Amplification.swift`.
- **Tests** (`UnitsTests.swift`, `AmplificationTests`): `aRatioBeyondDoubleIsComputedFromTheLogarithms()`,
  `aFloorThatIsNotFiniteIsTheDefaultFloor()`.
- **Seen failing: yes.**
  - Old file: "2 tests in 1 suite failed with 29 issues". Examples: "element 0 is inf where 8000.0 … was
    expected", "value is -10000.0 where -8000.0 was expected", "3.4028234663852886e+38 where -160 was expected".
  - Each of the three `isFinite ? … :` lines, undone alone, fails its part: 7, 3 and 9 issues.

  After: `AmplificationTests` 11, Core 532 and Analysis's `ValueStepTests` 14 passed.

### D8 — `DSPError` (A-12, B-20)

- **Now.** `DSPError` adopts `LocalizedError`, and `errorDescription` is `description`. So
  `localizedDescription` gives the package's text instead of the system's generic sentence.
- **Changed.** `Sources/ZTronDSPCore/Errors/DSPError.swift`.
- **Tests** (`ErrorsAndComplexTests.swift`, `DSPErrorTests`): `everyCaseIsConstructedAndDescribed()` now compares
  every description in full; `theLocalizedDescriptionIsTheDescription()` is new.
- **Seen failing: yes.**
  - Old file: 14 issues, for example "Impossibile completare l’operazione. (Errore ZTronDSPCore.DSPError 0)."
  - The full comparison pins today's 14 texts, so it passes on the old code. B-20's mutation
    (`sessionConfigurationFailed` without its reason) fails it with 1 issue.

  After: `DSPErrorTests` 5 and Core 533 passed.

### D9 — Storage, blocks, frames (A-10, B-2, B-19, A-8, B-29, A-24, A-23)

- **Now.**
  - `AlignedBuffer` is tested for what happens inside its storage. Releasing a buffer frees it: at least two
    allocations, and as many deallocations. A copy into an empty buffer writes nothing (B-19).
  - The block audit has a warm-up, and its comment states the measured reason (B-29).
  - `AudioBlock` and the frame views document their clamps and their `sending` closures (A-8, A-24).
  - A borrowed view is not `Sendable`, which a compile fixture pins (A-23).
- **Changed.**
  - Documentation: `Sources/ZTronDSPCore/Signal/AudioBlock.swift`, `Sources/ZTronDSPCore/Domains/Frames.swift`.
  - Fixture: `Tests/CompileFixtures/invalid/BorrowedViewsAreNotSendable.swift`.
- **Tests** (`StorageAndDomainTests.swift`): the storage test's body; the new `aCopyIntoAnEmptyBufferWritesNothing()`;
  the block audit's warm-up and its `valid` line.
- **Seen failing: yes,** by a mutation of `AlignedBuffer.swift`. It removed `free(base)` and the `min(…, count)`
  of `copy(from:count:)`; it was then restored, with no diff against HEAD.
  - "2 tests … failed with 2 issues": "releasing the buffer frees its storage: 3 allocation(s) of 8000088
    byte(s), 2 deallocation(s)", and `none[0] == 0` (5.0).
  - The fixture's seen-failing is in D10's mutations.
- **Deviation (B-29).** The brief's seen-failing did not reproduce: without the warm-up, the test passed in Debug.
  The brief says removing it gives 1 allocation of 48 bytes.
  - **What allocates.** A scratch experiment, since removed, found it. The first generic call that hands an
    `UnsafeMutableBufferPointer<Float>` to `Benchmark.blackHole` allocates: 2 allocations of 64 bytes the first
    time, then 0. That is the runtime making the type's metadata, not the accessor, and it is what Verifier B's
    probe measured.
  - **What I did.** The brief's two lines are kept. The comment states that reason, and claims no "48 bytes".
  - **Seen failing instead,** by a production mutation: the accessor copies the channel table into an `Array`.
    - The new audit fails: "expected no heap traffic, found 1 allocation(s) of 48 byte(s), 1 deallocation(s)".
    - With the old test body, the same mutation passes, so only the new line sees the accessor.

  After: the three tests, the three suites (22) and Core 534 passed. compile-fixtures printed "7 valid fixtures
  compile, 137 invalid fixtures fail with their sentences".

### D10 — The environment (A-17, B-4, A-18 (2), A-20, B-5 frame and hop, B-22)

- **Now.**
  - **ENV-3, in four compile fixtures (A-17, B-4, A-18 (2)).** A derived value cannot be assigned, and a derived
    key cannot be set by key path or by type ("cannot find 'SampleRateKey' in scope"). Settable and custom keys
    still compile.
  - **The rate factor (A-20).** `changingRate(by:)` counts a factor below 1 as 1, and says so.
  - **The frame and the hop (B-5).** A stage that leaves no frame or no hop is refused by name in
    `PlanCompiler.checkCountable`, where the rate is.
  - **The double rounding (B-22).** The double rounding of a rate change is documented.
- **Changed.**
  - `Sources/ZTronDSPCore/Environment/DSPEnvironment.swift`: the documentation of `init`, `sampleRate` and
    `changingRate`, and the clamp.
  - `Sources/ZTronDSPCore/Compiler/PlanCompiler.swift`: `checkCountable`, its comment and two guards.
  - The fixtures `Tests/CompileFixtures/invalid/ENV-3-AssigningADerivedValue.swift`,
    `…/ENV-3-SettingADerivedKeyByKeyPath.swift`, `…/ENV-3-SettingADerivedKeyByType.swift` and
    `Tests/CompileFixtures/valid/SettableAndCustomEnvironmentKeys.swift`.
- **Tests.**
  - `EnvironmentTests.swift`: `aRateChangeFactorBelowOneCountsAsOne()`.
  - `CountableValueRegressionTests.swift`: `aStageThatLeavesNoFrameOrNoHopIsRefusedByName()`, the `FramedNode`
    it uses, and `aSubsampleFactorBelowOneIsRefusedByName()`, a pin of the public path.
- **Seen failing: yes.**
  - Old code:
    - the frame-and-hop test failed with 5 issues: "not an invalid parameter: nil" four times, because the plan
      compiled;
    - the factor test failed with 4 issues: inf, nan, -32000.0 and 0.0.
  - Mutations:
    - the clamp and the frame guard removed: 7 issues;
    - the hop guard removed: 2 issues;
    - repair round 1 (the check's B1): the kernel's refusal at `StockKernels.swift:76` changed from "4 096" to
      "4 097" (the check's m6). The pin `aSubsampleFactorBelowOneIsRefusedByName()` then fails with 2 issues at
      `:532`, its description line, for 0 and −3. In round 0 that line had an optional chain inside `#expect`, so it
      asserted nothing, and the pin passed under m6. See "Repair round 1".
  - The five fixture mutations at once, D9's `@unchecked Sendable` among them: compile-fixtures exits 1 with five
    FAILs, each naming its fixture.

  After: Core 537 and Analysis 433 passed. compile-fixtures printed "8 valid fixtures compile, 140 invalid fixtures
  fail with their sentences".

### D11 — Custom domain tags (A-21, B-30; CR-036)

- **Now.**
  - `DomainTag.custom(_:sampledSequence:realVector:scalarValued:)` carries a name and three answers.
  - `SignalDomain` has a default `tag`, derived from the type: its full name, and what it adopts. So tier 2 of the
    order rules accepts what tier 1 accepts for a domain of the app's own (ORD-2, CR-036).
  - A row test checks every stock domain's capabilities against the tables of §5.2 (B-30).
  - An O-11 compile fixture makes the verifier's round-5 mutation fail a gate, as well as a test (B-30).
- **Changed.**
  - `Sources/ZTronDSPCore/Domains/SignalDomain.swift`.
  - The new `Tests/ZTronDSPCoreTests/CustomDomainTests.swift`, with `theTagOfADomainOfTheAppsOwnSaysWhatItsTypeSays()`
    and `aPipelineOverADomainOfTheAppsOwnRunsAsItCompiles()`.
  - `SignalDomainTests.everyStockDomainHasTheCapabilitiesOfSection52()`, in `StorageAndDomainTests.swift`.
  - `Tests/CompileFixtures/invalid/O-11-EnvelopeIntoAFloatBinding.swift`.
  - `Docs/Process/changes/CR-036.md`.
- **Seen failing: yes,** by mutation after the fix, since the new file cannot compile against the old code.
  - The custom case of `isRealVector` answering `false`: 2 issues. One is "an error was thrown when none was
    expected: "Emit cannot follow a signal of the domain ZTronDSPCoreTests.AppLoudness (at Emit[1])""; the
    other is the answers line.
  - Verifier B's round 5 (`Envelope: ScalarValuedDomain`, and `.lags` moved):
    - compile-fixtures exits 1, "it is filed as invalid and compiles";
    - the row test fails with 3 issues: "Lags: the tag", "Envelope: the protocols" and "Envelope: the tag".
  - On the old code the row test passes, as a pin of §5.2, and the O-11 fixture fails with its sentence.

  After: the two suites passed 8, Core 540 (61 suites), `ZTronDSPTests` 20 and `OrderMatrixTests` 2.
  compile-fixtures printed "8 valid fixtures compile, 141 invalid fixtures fail with their sentences".
- **Added assertions.** `theTagOfADomainOfTheAppsOwnSaysWhatItsTypeSays()` also asserts the three answers, read
  through the tag, for `AppLoudness` and `AppControl`, as Verifier A's probe does. The brief's list of assertions
  alone cannot fail under the brief's mutation, yet the brief says that mutation fails both tests. No assertion
  was removed.

### D12 — `FeedAxis` (A-26, B-23)

- **Now.** `rowCount` is never negative (`max(count, 0)`), and the figures an axis takes as given are documented.
- **Changed.** `Sources/ZTronDSPCore/Feeds/FeedAxis.swift`.
- **Tests** (`StorageAndDomainTests.swift`, `FeedAxisTests`): `aNegativeCountIsNoRows()`, and
  `degenerateFiguresGiveWhatTheDocumentationSays()` (pins).
- **Seen failing: yes.**
  - Old file: `rowCount` gave -1, -3, -5, -1 and -2 (5 issues).
  - Mutations:
    - `max(count, 0)` removed: the same 5 issues;
    - `max(binsPerOctave, 1)` removed: `value(ofRow: 3)` gave inf.

  After: `FeedAxisTests` 9 and Core 542 passed.
- **Deviation (brief fact).** The brief's paragraph says an axis holding a NaN is not equal to itself. Measured:
  an axis and its copy are equal, because `Array`'s `==` takes one storage as equal to itself before it compares
  elements. Only two axes made apart from the same NaN figures are unequal. The documentation says that instead,
  and the test pins the brief's own line `mel(centers: [.nan]) != mel(centers: [.nan])`.

### D13 — Toolkit benchmark and the disassembly check (A-29, B-6, A-11)

- **Now.**
  - `Tests/ZTronDSPCoreTests/ToolkitBenchmarkTests.swift` holds 25 `@inline(never)` per-element callers and two
    workloads. The callers cover the automatic, native and 8-lane forms of the ten primitives; the workloads are
    `HistoryBuffer.append` and `OverlapAdder.add`.
  - Its tests are `everyCallerGivesTheBitsOfItsPrimitive()` and `theToolkitIsBenchmarked()`. The toolkit suite
    runs in `Scripts/benchmarks.sh`, 52 lines.
  - `Scripts/check-disassembly.sh` builds Release, disassembles the callers, and fails when a call lies inside a
    loop. It is a release-check item (`Scripts/release-check.sh`, the checklist), not a CI gate.
- **Changed / added.**
  - The check: `Scripts/check-disassembly.sh`, `Scripts/lib/disassembly.py`, and
    `Scripts/tests/test-check-disassembly.sh` with `Tests/Fixtures/Disassembly/{clean,dirty,missing,epilogue}/`.
  - `Scripts/ci/benchmark-filters.txt`: one line added.
  - `Scripts/tests/run-all.sh`: SUITES.
  - `Scripts/release-check.sh`, `Scripts/tests/test-release-check.sh` and `Docs/Release/0.1.0-checklist.md`.
- **Tests.** `test-check-disassembly.sh` "14 checks, 0 failed"; `test-release-check.sh` "169 checks, 0 failed";
  `ToolkitBenchmarkTests` "2 tests in 1 suite passed".
- **Seen failing: yes.** I made `perElementCallerNativeScale` call an `@inline(never) func halved` per element.
  - check-disassembly exited 1: "FAIL perElementCallerNativeScale(_:_:_:): the call at 0x30d8a0 (bl
    _$s17ZTronDSPCoreTests6halvedyS2fF) lies inside the loop 0x30d89c…0x30d8ac".
  - Restored, it printed "all checks passed (25 callers, no call inside a loop)".
- **Deviation: the brief's loop definition is wrong on the facts.**
  - **What failed.** The brief's definition takes a loop as the range from a backward branch's target to the
    branch. With it, the real Release build failed twice: `perElementCallerAutomaticMaximum` and `…Minimum`,
    "the call at 0x30d830 (b …maximumSIMD…) lies inside the loop 0x30d7e0…0x30d840".
  - **Why that is no loop.**
    - The listing shows backward branches (`b.eq 0x30d7e0`, `b 0x30d7e0`) to the shared stack-guard epilogue
      of the vDSP path, which ends in `ret`.
    - The tail call runs once.
    - The only cycle, 0x30d848…0x30d858, holds no call.
    - So the brief's own claim holds: no call per element (WP-113).
  - **The refinement.**
    - A loop is a backward branch whose target reaches it again in the function's control flow.
    - It holds the instructions that lead from the target back to the branch: a natural loop, in which an outer
      loop holds its inner ones.
    - A branch to an address where no instruction begins is a new problem.
  - **How it is pinned.** A fixture `epilogue/`, the shape of `AutomaticMaximum`, with two self-test checks.
    - The brief's checker fails it: "the call at 0x1024 (b _perElementCallerFixtureSIMD) lies inside the loop
      0x1014…0x1034".
    - The refined one passes it: "1 loop(s), 2 call(s), none inside a loop".
    - `clean/`, `dirty/` and `missing/` give the same results as before.
    - With the brief's module swapped in, the self-test gives "14 checks, 2 failed".
- **Deviation (brief omission).** `Scripts/tests/test-release-check.sh:297` named `20-ledger-done.log`.
  release-check names each log by the item's position, and the new item moves ledger-done to position 21. The line
  now reads `21-ledger-done.log`.
- **Brief facts.**
  - `Tests/Benchmarks/baseline.json` does not exist, as the brief says (its D13). The verifiers' "committed
    baseline" is `Tests/Fixtures/Benchmarks/baseline.json`, the fixture of the benchmarks self-test (525 bytes,
    2026-11-15). That file exists, although the brief's "Changed against the draft" says it does not.
  - Only `benchmarks.sh --check` prints "there is no baseline". A plain run compares nothing, and prints nothing
    about a baseline.

### D14 — `clip` (A-28, B-7, A-30; CR-037)

- **Now.**
  - The native `clip` is IEEE 754's maximum with `low`, then its minimum with `high`, as `vDSP_vclip` computes:
    - a NaN bound gives NaN;
    - crossed bounds give `high`;
    - −0 and +0 are ordered.
  - Every implementation agrees bit for bit on every number, signed zeros included. A NaN result agrees as a NaN
    (CR-037).
  - The contract is stated in the automatic, native and Accelerated documentation, and on `Vector.Bound`'s `clip`.
- **Changed.**
  - `Sources/ZTronDSPCore/Toolkit/Vector.swift`: the native `clip` loop, the documentation, and the header's
    element-wise sentence.
  - `Docs/Process/changes/CR-037.md`.
- **Tests** (`ToolkitTests.swift`, `VectorElementwiseTests`): `clipAgreesBitForBitInEveryClassOfInput()`,
  `theArithmeticPrimitivesAgreeBitForBitOnSpecialValues()`.
- **Seen failing: yes.**
  - With the old loop the clip test had 13 issues:
    - 47 859 disagreements, the first "clip(-inf, low: -inf, high: nan), length 1: native -inf, vDSP nan";
    - the zero pins;
    - the crossed bounds;
    - the NaN bounds, ×6.
  - The other test passes on the old code: it shows what CR-037 states. `Accelerated.subtract` with its operands
    swapped fails it: "132 disagree; the first: subtract(-inf, -2.0): native -inf, vDSP inf".

  After: the suite 7 and Core 546 passed, and so did check-perf-annotations and check-disassembly.
- **Deviation (brief omission).** The old formula also stood in a fourth place, the documentation of
  `Vector.Bound`'s `clip`. It now reads "`result[i]` is `source[i]` raised to `low`, then lowered to `high`, in
  the bound implementation, as `Vector.clip` states it (SEL-6, CR-037)."
- **Benchmark** (the D13 suite, best of 3 launches, in ns). No budget holds these figures (PERF-1).

  | Workload | Before D14 | After D14 |
  |---|---|---|
  | `toolkit.clip.native.64` | 5.6 | 9.8 |
  | `toolkit.clip.native.4096` | 292.6 | 556.9 |
  | `toolkit.clip.automatic.64` | 6.1 | 10.3 |
  | `toolkit.clip.automatic.4096` (vDSP) | 183.2 | 184.7 |

### D15 — The reductions' bound (A-31, A-32, B-24; CR-028)

- **Now** (documentation and tests; no executable line changes).
  - Two implementations of a reduction agree within max(10⁻⁶, n·2⁻²³) of the sum of the magnitudes of the terms.
    This is CR-028, stated as the first-order bound of two summation orders.
  - Of an extreme of zeros of both signs, either zero may come back.
  - Every lane of the 8-lane extremes is compared.
- **Changed.** `Sources/ZTronDSPCore/Toolkit/Vector.swift`:
  - the header's reductions sentence;
  - "Of zeros of both signs, either may be returned." on ten minimum and maximum docs: the brief's eight, and
    `Vector.Bound`'s two, a brief omission as in D14.
- **Tests** (`VectorReductionTests`).
  - New:
    - `implementationsAgreeWithinTheBoundOfCR028(count:)`, at 4 096, 16 384 and 65 536;
    - `everyLaneOfTheExtremesIsCompared()`;
    - `ofZerosOfBothSignsEitherMayComeBack()`, a pin.
  - Changed: the comment of `implementationsAgreeWithinTenToTheMinusSix()`.
- **Seen failing: yes.**
  - `sumSIMD` stepping by 16: the bound test fails at 4 096 and 16 384, "sum, native against 8-lane, a constant
    0.1, n = 4096: they differ by 204.81529235839844, the bound is 0.20000000298023224".
  - Mutation 114c (`m7 = source[6]` in `minimumSIMD`): 11 issues, every one at position 7.
  - The zeros test is a pin: no line of this cycle can be undone to make it fail.

  After: Debug and Release 6/6; Core 549 passed.
- **Brief fact.** CR-028 also names a root mean square, which the toolkit does not have.

### D16 — Forced choices; the crossover table as data (A-33, B-8, A-35)

- **Now.**
  - A forced implementation the primitive lacks stays automatic (SEL-2): `.accelerate` for the median gives what
    `.automatic` gives.
  - A crossover table that lacks a figure decodes with the shipped value (`init(from:)` with `decodeIfPresent`).
  - A figure below 0 counts as 0.
- **Changed.** `Sources/ZTronDSPCore/Toolkit/Implementation.swift`:
  - `implementation(for:size:requested:)`;
  - the initialiser and its documentation;
  - a private `CodingKeys`, and `public init(from decoder: any Decoder) throws`.
- **Tests** (`CrossoverTableTests`).
  - Changed: the median line of `aForcedChoiceIsHonouredWhereThePrimitiveHasIt()`, now `== .metal`.
  - New: `everyForcedChoiceFollowsSection74()`, `aTableMissingAFigureDecodesWithItsShippedValue()`,
    `aNegativeFigureCountsAsZero()`.
- **Seen failing: yes.**
  - The old code gives exactly the brief's failures:
    - elementwise gives -5;
    - `DecodingError.keyNotFound 'elementwise'`;
    - the median at 2³⁰ with `.accelerate` gives `.native`;
    - ".median at 67108864, requested .accelerate".
  - Mutations, each restored: `decodeIfPresent` → `decode` for `elementwise`, and `max(…, 0)` removed. Each
    fails its test.

  After: the suite 10, Core 552 and Metal's `CalibrationTests` 21 passed.

### D17 — Fast lengths (A-36, A-37, B-25)

- **Now.**
  - `DSP.isFastLength` admits what `vDSP.h` lists for the transform: a power of two from 2 on, or f·2ⁿ with f of
    3, 5 or 15 and n ≥ 4. `nextFastLength(3)` is 4.
  - Above 15·2⁵⁹, `nextFastLength` returns `Int.max`, which is not fast, and its documentation says so.
  - The three functions state their threading contract. They do not allocate: they use nested two-argument
    `min` and `max`.
  - The DCT of the cepstral coefficients keeps "from 16".
- **Changed.**
  - `Sources/ZTronDSPCore/Toolkit/Padding.swift`: the three functions, and the private `firstDoubling` and
    `lastDoubling`.
  - `Sources/ZTronDSPCore/Toolkit/StageValidation.swift`: a comment and the error text.
  - `Sources/ZTronDSPAnalysis/Steps/CepstralCoefficients.swift:56–58`.
  - `Sources/ZTronDSPAnalysis/Transform/FFTBackend.swift`: two comments and the error text.
  - The Python mirrors `Tests/Golden/generators/_rhythm.py` and `constant_q.py`.
- **Tests** (`ToolkitTests.swift`, `PaddingTests`).
  - New helpers: `cosineLengths`, `transformLengths`.
  - Rewritten: `theRuleMatchesTheDocumentedLengthsUpTo4096()`, `theRuleIsArithmeticAndCreatesNothing()`,
    `everyAdmittedLengthHasATransformSetup()`, `nextAndPreviousFastLengths()`.
  - New: `theTopOfTheRangeIsStated()`.
  - Analysis: the brief table's edits in `TransformTests.swift`, `CorrelationTests.swift` and
    `CepstralCoefficientTests.swift` (part 1).
- **Seen failing: yes.**
  - The new tests on the old `Padding.swift`: "7 tests in 1 suite failed with 32 issues".
    - 2, 4 and 8 were refused (6 issues).
    - next and previous: 25 issues.
    - The allocation audit: "expected no heap traffic, found 73449 allocation(s) of 2089216 byte(s)" (B-25 (3)).
  - The old guards restored in `isFastLength`: 14 issues, only in the first and fourth tests, at 2, 4 and 8.
  - `bands >= 16, ` removed: the cepstral test fails for 8 and 4 bands, "Could not allocate a cosine-transform
    setup of 8 points (at CepstralCoefficients[4])".
  - The old Analysis tests with the change: "433 tests in 41 suites failed … with 6 issues". These are the brief's
    six: TransformTests lines 91, 99, 100, 102 and 128, and CorrelationTests line 195.
  - `theTopOfTheRangeIsStated()` and `everyAdmittedLengthHasATransformSetup()` pass on the old code too. The
    saturation already held, and is now stated: a pin of the documentation.

  After: `PaddingTests` 7, Core 553, Analysis 433 and `CepstralCoefficientTests` 11 passed.
- **Golden.** No golden vector changed.
  - `--only tempogram` and `--only constant_q` exit 0. `--check` prints "207 files of 29 generators match the
    manifest".
  - Of the hashes under `Tests/Golden`, only `_rhythm.py`, `constant_q.py` and `manifest.json` changed.
  - In the manifest only `constant_q`'s `sourceSha256` changed; a helper carries no hash.
- **Notes.**
  - `CepstralCoefficients.swift`: the comment above the changed line (line 56) became two lines, saying why the
    DCT takes 16 and up.
  - The brief's `CepstralCoefficientTests.swift:36` is line 37 in the tree.

### D18 — `Ramp` (A-43, gap WP-119 of audit A)

- **Now.**
  - Any two finite ends may be used. Where the distance between them, or a frame's distance from the target,
    overflows `Float`, it is computed in `Double` and rounded once, within the finite range. So every frame is
    finite (NUM-1).
  - A target or a value that is not finite is taken at once, with no move.
  - Every ramp within range keeps the `Float` path and its bits.
- **Changed.** `Sources/ZTronDSPCore/Toolkit/Ramp.swift`:
  - the type's documentation;
  - `setTarget`, its condition and its documentation;
  - `next()` and `advance(by:)`;
  - three internal `@inlinable` statics: `increment(from:to:over:)`, `value(target:increment:remaining:)` and
    `narrowed(_:)`.
- **Tests** (`StatefulToolkitTests.swift`, `RampTests`): `aRampAcrossTheWholeFloatRangeStaysFinite()`,
  `aTargetThatIsNotFiniteIsTakenAtOnce()`.
- **Seen failing: yes.**
  - Old file: "11 tests in 1 suite failed with 20 issues".
    - The frames were `[-inf, -inf, -inf, 3.4028235e+38]`, the auditor's figures: 14 issues.
    - The non-finite target: 6 issues.
    - The nine existing tests passed.
  - Mutations. Each count is the brief's.
    - `value`'s `Double` branch removed: 12 issues, frames `[-inf, 0.0, 1.7014117e+38, 3.4028235e+38]`.
    - `increment`'s `Double` branch removed: 2 issues, frames `[-3.4028235e+38, -3.4028235e+38, -3.4028235e+38,
      3.4028235e+38]`.
    - `!target.isFinite` removed: 5 issues, `ramp.next()` gives 3.4028235e+38.

  After: `RampTests` 11, Core 555, `CZTronDSPTests` 232 (31 suites) and
  `CZTronDSPTests/GainKernelTests/theKernelMatchesTheToolkitsRamp(bound:)` 1 passed.

### D19 — Performance annotations and their list (B-14)

- **Now.**
  - `subsample`, `upsample`, `Ramp.render(into:count:)` and both `flushSmallState` carry
    `@_noAllocation @_noLocks` behind `ZTRONDSP_PERF_ANNOTATIONS`, as `Vector.swift` writes it.
  - `Scripts/ci/perf-annotated.txt` lists the 21 annotated functions, on 20 lines.
  - `Scripts/lib/perf_annotations.py` fails when the sources and the list differ.
  - `Scripts/check-perf-annotations.sh` runs it first, in both modes, as a counted check.
- **Changed / added.**
  - The blocks: `Sources/ZTronDSPCore/Toolkit/RateChange.swift`, `Ramp.swift`.
  - The list and its check: `Scripts/ci/perf-annotated.txt`, `Scripts/lib/perf_annotations.py`, and
    `Scripts/tests/test-check-perf-annotations.sh` with `Tests/Fixtures/PerfAnnotations/static/{good,missing,unlisted}/`.
  - `Scripts/check-perf-annotations.sh`: the header, and the list check.
  - `Scripts/tests/run-all.sh`: SUITES.
  - `Docs/Release/0.1.0-checklist.md`: "in 20 suites".
- **Tests.**
  - `test-check-perf-annotations.sh` "14 checks, 0 failed"; on the tree it prints "perf annotations list: 21
    functions annotated as listed".
  - `check-perf-annotations.sh` "perf annotations: all checks passed", with the package built with the setting on.
- **Seen failing: yes.** With the block removed from `subsample`, `check-perf-annotations.sh` exits 1:
  - "FAIL  the annotated functions differ from Scripts/ci/perf-annotated.txt:";
  - "listed, not annotated: Sources/ZTronDSPCore/Toolkit/RateChange.swift subsample";
  - "perf annotations: 1 check(s) failed".

  Restored, `--fixtures` passes again.

### D20 — `ParameterVector` (A-48, B-28 the zero, gap WP-121 of audit A)

- **Now.** Documentation only; no line of code changed.
  - `zero` says what it is: the identity of the vectors of length 0, and of no other length. For a longer `a`,
    `a + .zero` is `.zero`, `.zero + a` is `a`, and `a − .zero` is a replacement that stands for `a` (ANI-4). It
    names the zero of a given length.
  - The type says its arithmetic is `Double`'s, value by value, and refuses nothing. A NaN or an infinite value
    goes through `+`, `−` and `scaled(by:)` as in `Double`, and `magnitudeSquared` is then NaN or +∞.
  - As the brief asks, nothing is said about the equality of vectors that hold a NaN.
- **Cause.**
  - `zero` was documented as "The vector with no values". It is the identity only at length 0, because a plain sum
    of unequal lengths takes its right-hand side (`:44` before the change, `:53` now).
  - Nothing said what the arithmetic does with a value that is not finite.
- **Changed.** `Sources/ZTronDSPCore/Parameters/ParameterVector.swift`: the type's paragraph (lines 13–16), and
  `zero`'s documentation (lines 36–40).
- **Tests** (`StatefulToolkitTests.swift`, `ParameterVectorTests`, which the brief places at line 303 and is at line
  382 in the tree).
  - `theZeroIsTheVectorOfLengthZero()` (line 430).
  - `valuesThatAreNotFinitePropagateAsInDouble()` (line 441), a pin.
- **Seen failing.**
  - `theZeroIsTheVectorOfLengthZero()`: **yes**. With the length guard of `+` removed
    (`guard lhs.values.count == rhs.values.count else { return rhs }`), it printed "1 test in 1 suite failed … with 1
    issue": `StatefulToolkitTests.swift:434:9`, "Expectation failed: ParameterVector.zero + a == a", with
    `ParameterVector.zero + a → ParameterVector(values: [], isReplacement: false)`. That is the brief's `zip` giving
    `[]`. Restored, `cmp` equal.
  - `valuesThatAreNotFinitePropagateAsInDouble()`: **no, by its nature.** It pins `Double`'s arithmetic, so no
    production line's removal makes it fail. It is the regression test of the documentation, not of a fix.

  After: `ParameterVectorTests` "5 tests in 1 suite passed", and Core "557 tests in 62 suites passed".

### The table: finding, decision, test, seen failing

"Doc" marks a finding the brief settles by documentation alone: no executable line, so there is nothing to undo.
"Pin" marks a test that holds behaviour no line of this cycle changes. Neither can be seen failing by undoing a fix.

| Finding | Package | Decision | Test | Seen failing |
|---|---|---|---|---|
| A-1 | WP-101 | D6 | `radiansRoundTripWithinOneUlpOverManyPairs()`, `linearUnitsRoundTripToOneUlp()` | yes: 1 011 and 144 pairs beyond 1 ulp; 12 issues at 1 ulp |
| A-2 | WP-101 | D6 | `logarithmicUnitsRoundTripInEveryDecadeFromOneMillihertz()` | yes: worst HTK 7.61·10⁻¹¹ |
| A-3 | WP-101 | D6 | `theIdentityPathsValidateTheSampleRate()` | yes: 14 issues |
| B-16 | WP-101 | D6 | `aMelValueThatIsNotFiniteIsATypedError()`; `theAnimatableValueOfAValueThatIsNotFinite()` (pin) | yes: "nan" and "-inf" returned; the pin no |
| gap WP-101 (audit B) | WP-101 | D6 | `linearUnitsRoundTripToOneUlp()` at 1 ulp | yes: 12 issues |
| A-4 | WP-102 | D7 | `aRatioBeyondDoubleIsComputedFromTheLogarithms()` | yes: 5 issues |
| A-5 | WP-102 | D7 | `aFloorThatIsNotFiniteIsTheDefaultFloor()` | yes: 24 issues |
| B-17 | WP-102 | D7 | `aFloorThatIsNotFiniteIsTheDefaultFloor()` | yes (as A-5) |
| A-6 | WP-103 | D3 | `aHugeOrderIsATypedErrorWithoutATrap()` (trap) | yes: the process stopped |
| B-1 | WP-103 | D3 | `aHugeOrderIsATypedErrorWithoutATrap()` (trap) | yes (as A-6) |
| A-7 | WP-103 | D3 | `upAllowsOnePartInAMillionAndNoMore()` | yes: 1 issue |
| A-8 | WP-104 | D9 | doc (the clamps of `AudioBlock`) | doc |
| A-24 | WP-104, 110b | D9 | doc (`sending` closures) | doc |
| B-29 | WP-104 | D9 | the block audit's warm-up and its `valid` line | yes, by a production mutation: 1 allocation of 48 bytes (the brief's seen-failing did not reproduce) |
| A-10 | WP-105 | D9 | the storage test of `AlignedBufferTests` | yes: 3 allocations, 2 deallocations |
| B-2 | WP-105 | D9 | the storage test of `AlignedBufferTests` | yes (as A-10) |
| B-19 | WP-105 | D9 | `aCopyIntoAnEmptyBufferWritesNothing()` | yes: `none[0]` gave 5.0 |
| A-12 | WP-106 | D8 | `theLocalizedDescriptionIsTheDescription()` | yes: 14 issues |
| B-20 | WP-106 | D8 | `everyCaseIsConstructedAndDescribed()` (full comparison) | yes, by B-20's mutation: 1 issue |
| A-14 | WP-107 | D4 | `aPowerOfTheSmallestIntegerIsComputedWithoutATrap()` (trap) | yes: the process stopped |
| B-3 | WP-107 | D4 | the trap test; `theNonFiniteResultsAreTheDocumentedOnes()` | yes: the process stopped; `pow(2 + 2j, −2000)` gave nan |
| A-15 | WP-107 | D4 | `theNonFiniteResultsAreTheDocumentedOnes()` | yes: 2 issues; its other lines are pins |
| A-17 | WP-108 | D10 | the ENV-3 fixtures (3 invalid, 1 valid) | yes: five fixture mutations, five FAILs |
| B-4 | WP-108 | D10 | the ENV-3 fixtures | yes (as A-17) |
| A-18 (2) | WP-108 | D10 | doc (`DSPEnvironment.init` takes the values as given) | doc |
| A-20 | WP-109 | D10 | `aRateChangeFactorBelowOneCountsAsOne()`; `aSubsampleFactorBelowOneIsRefusedByName()` (pin of the public path: the refusal's name and its description) | yes: 4 issues. The pin by mutation, in repair round 1 (B1): with the kernel's message changed (m6, `StockKernels.swift:76`, 4 096 → 4 097), its description line fails twice at `:532` ("Expectation failed: description.contains(…)"), and it passes restored. The test target builds with no warning at that line, in Debug, in Release and from empty derived data |
| B-5 (frame and hop) | WP-109 | D10 | `aStageThatLeavesNoFrameOrNoHopIsRefusedByName()` | yes: 5 issues |
| B-22 | WP-109 | D10 | doc (the double rounding) | doc |
| A-21 | WP-110a | D11 | `CustomDomainTests` (2 tests) | yes, by mutation: 2 issues |
| B-30 | WP-110a | D11 | `everyStockDomainHasTheCapabilitiesOfSection52()`; O-11 fixture | yes, by round 5: 3 issues, and the fixture FAIL |
| A-23 | WP-110b | D9 | fixture `BorrowedViewsAreNotSendable.swift` | yes, in D10's fixture mutations: with `RealFrame` declared `@unchecked Sendable`, "it fails, but not with the sentence: type 'RealFrame' does not conform to the 'Sendable' protocol" |
| A-26 | WP-111 | D12 | `aNegativeCountIsNoRows()`; `degenerateFiguresGiveWhatTheDocumentationSays()` (pins) | yes: 5 issues; `max(binsPerOctave, 1)` removed gave inf |
| B-23 | WP-111 | D12 | as A-26 | yes (as A-26) |
| A-28 | WP-113 | D14 | `clipAgreesBitForBitInEveryClassOfInput()` | yes: 13 issues, 47 859 disagreements |
| B-7 | WP-113 | D14 | `clipAgreesBitForBitInEveryClassOfInput()` | yes (as A-28) |
| A-30 | WP-113 | D14, CR-037 | `theArithmeticPrimitivesAgreeBitForBitOnSpecialValues()` | passes on the old code (it shows what CR-037 states); yes by mutation: 132 disagree |
| A-29 | WP-113 | D13 | `ToolkitBenchmarkTests`; `check-disassembly.sh` and its self-test | yes: "the call at 0x30d8a0 … lies inside the loop" |
| B-6 | WP-113 | D13 | as A-29 | yes (as A-29) |
| A-11 | WP-105, 118 | D13 | the `HistoryBuffer` and `OverlapAdder` workloads (52 benchmark lines) | no: a benchmark, nothing to undo |
| A-31 | WP-114 | D15 | `implementationsAgreeWithinTheBoundOfCR028(count:)` | yes: `sumSIMD` by 16 differs by 204.8, bound 0.2 |
| A-32 | WP-114 | D15 | `ofZerosOfBothSignsEitherMayComeBack()` (pin), doc | pin, doc |
| B-24 | WP-114 | D15 | `everyLaneOfTheExtremesIsCompared()` | yes: mutation 114c, 11 issues at position 7 |
| A-33 | WP-115 | D16 | the median line of `aForcedChoiceIsHonouredWhereThePrimitiveHasIt()`; `everyForcedChoiceFollowsSection74()` | yes: `.native` against `.metal` |
| B-8 | WP-115 | D16 | as A-33 | yes (as A-33) |
| A-35 | WP-115 | D16 | `aTableMissingAFigureDecodesWithItsShippedValue()`, `aNegativeFigureCountsAsZero()` | yes: `keyNotFound`, -5 |
| A-36 | WP-116 | D17 | `theRuleMatchesTheDocumentedLengthsUpTo4096()`, `nextAndPreviousFastLengths()`; Analysis `theTransformIsTheOrthonormalDCTWhateverTheBandCount(bands:)` | yes: 2, 4, 8; the 4 and 8 bands |
| A-37 | WP-116 | D17 | `theTopOfTheRangeIsStated()` (pin of the stated saturation) | pin |
| B-25 | WP-116 | D17 | (1) `theTopOfTheRangeIsStated()`; (2) doc; (3) `theRuleIsArithmeticAndCreatesNothing()` | (3) yes: 73 449 allocations; (1) pin; (2) doc |
| A-38 | WP-117 | D1 | `aHugeFactorIsAValidFactor()` (trap) | yes: the process stopped |
| A-39 | WP-117 | D1 | `thePointerFormStaysInsideItsRoomForAHugeFactor()` | yes: 4 issues |
| A-40 | WP-117 | D1 | `bothFormsWrapAPhaseAlike()` | yes: 170 issues |
| B-9 | WP-117 | D1 | `bothFormsWrapAPhaseAlike()` | yes (as A-40) |
| B-10 | WP-117 | D1 | `aHugeFactorIsAValidFactor()`, `thePointerFormStaysInsideItsRoomForAHugeFactor()` | yes (as A-38, A-39) |
| B-26 | WP-117 | D1 | doc (`upsampled` beyond memory) | doc |
| A-41 | WP-118 | D2 | `aHistoryTooLargeToExistIsATypedError()` (trap) | yes: the process stopped |
| B-11 | WP-118 | D2 | `aHistoryTooLargeToExistIsATypedError()` (trap) | yes (as A-41) |
| A-42 | WP-118 | D2 | `aFloorThatIsNegativeOrNotFiniteIsATypedError()` | yes: 5 issues |
| A-43 | WP-119 | D18 | `aRampAcrossTheWholeFloatRangeStaysFinite()` | yes: 14 issues; mutations 12 and 2 |
| gap WP-119 (audit A) | WP-119 | D18 | `aTargetThatIsNotFiniteIsTakenAtOnce()` | yes: 6 issues; mutation 5 |
| B-14 | WP-117, 119 | D19 | `test-check-perf-annotations.sh`; `check-perf-annotations.sh` | yes: "listed, not annotated: … subsample" |
| A-44 | WP-120 | D5 | `aShapeWhoseProductOverflowsIsATypedError()` (trap) | yes: the process stopped |
| B-13 | WP-120 | D5 | as A-44 | yes (as A-44) |
| A-45 | WP-120 | D5 | `aComplexVectorThatLiteralsCannotHoldIsWrittenWithComplex()`, `validNamesAndShapes()` | yes |
| B-12 | WP-120 | D5 | as A-45 | yes (as A-45) |
| A-46 | WP-120 | D5 | `reservedWordsAndTheWritersFunctionsAreNotNames()`, `textInCommandsCannotBreakOutOfItsQuotes()`, `aSubplotOrAxisThatNamesNoPanelIsATypedError()`, `names(name:)` | yes |
| B-27 | WP-120 | D5 | `anEmptyMatrixKeepsItsShape()` | yes |
| A-48 | WP-121 | D20 | `theZeroIsTheVectorOfLengthZero()` | yes: the length guard of `+` removed, 1 issue, `ParameterVector.zero + a == a` (`zip` gave `[]`) |
| B-28 (the zero) | WP-121 | D20 | `theZeroIsTheVectorOfLengthZero()` | (as A-48) |
| gap WP-121 (audit A) | WP-121 | D20 | `valuesThatAreNotFinitePropagateAsInDouble()` (pin) | pin: it holds `Double`'s arithmetic; no production line's removal makes it fail |

**Already fixed, no decision (evidence seen today, in part 3).**

| Findings | Fixed by | Evidence |
|---|---|---|
| A-9, A-13, A-16, A-19, A-22, A-25, A-27, A-34, A-47, B-15, B-18, B-28 (documentation); gaps WP-104, WP-106, WP-108, WP-110b, WP-111 | m9-docs | `Scripts/docs.sh --audit` (2026-11-29 01:09): "docs: sources: 2679 public declarations, 0 without a comment directly above"; every module "0 without a comment of their own, 0 without a contract"; last line "docs: every public symbol is documented with its threading contract (VIS-2)" |
| A-18 (1) | m9-api | `Tests/CompileFixtures/invalid/ENV-3-SettingADerivedKeyByType.swift` (D10's new fixture) type-checked alone as the harness does (01:11): swiftc exit 1, "ENV-3-SettingADerivedKeyByType.swift:19:29: error: cannot find 'SampleRateKey' in scope", and the same for the eleven other derived keys; `compile-fixtures.sh --build` passes with it (part 3) |
| B-5 (the rate) | brief 17 | `CountableValueRegressionTests.swift:475` (the brief's line 460; D10's tests now sit above it), `aStageThatLeavesNoRateOrNoFiniteDelayIsRefusedByName()`, run alone (01:11): "1 test in 1 suite passed" |
| B-21 | no change needed | `DSPEnvironment.swift` at D21.5, in the changed-files table of `ci.sh --gate 6` (2026-11-29 01:39): "100.00 % (155 of 155 lines), needs 97.50 %: ok". At D0 it was 100.00 % (153 of 153); D10 changed the file (part 3) |

## 3. Gates and totals

Every figure below is the line the run printed. D0 was taken on 2026-11-28 at 22:34–23:05, on the clean tree at
487843f. D21 was taken on 2026-11-29 from 01:08, after the last decision. All logs are in `.build/logs/fix-m1/`.

Repair round 1 ran every gate and test run again after its three changes, from 03:00 to 03:33 on 2026-11-29. Its
lines are in part 3 of the section "Repair round 1" at the end, with its logs in `.build/logs/fix-m1/r1/`. Each one
equals the D21 line below, except where that section says otherwise. Round 1 also read the warnings of two test builds
made from empty derived data. In each, the only Swift compiler warnings in the whole package are two at
`Tests/ZTronDSPCoreTests/BindingTests.swift:259`, a file this cycle did not change. Neither build shows a warning in
`CountableValueRegressionTests.swift`, where round 0 left two at line 529 (B1).

### The tests, per target

"passed / suites", as the run printed it ("Test run with N tests in M suites passed").

| Target | D0 Debug | D0 Release | D21 Debug, first run | D21 Debug, second run | D21 Release |
|---|---:|---:|---:|---:|---:|
| `ZTronDSPUITests` | 278 / 19 | 278 / 19 | 278 / 19 | 278 / 19 | 278 / 19 |
| `ZTronDSPTests` | 20 / 5 | 20 / 5 | 20 / 5 | 20 / 5 | 20 / 5 |
| `ZTronDSPTestingTests` (3 known issues) | 55 / 8 | 55 / 8 | 55 / 8 | 55 / 8 | 55 / 8 |
| `ZTronDSPMetalTests` | 119 / 12 | 119 / 12 | 119 / 12 | 119 / 12 | 119 / 12 |
| `ZTronDSPIOTests` | 134 / 13 | 134 / 13 | 134 / 13 | 134 / 13 | 134 / 13 |
| `ZTronDSPDesignTests` | 339 / 41 | 339 / 41 | 339 / 41 | 339 / 41 | 339 / 41 |
| `ZTronDSPCoreTests` | 511 / 60 | 511 / 60 | 557 / 62 | 557 / 62 | 557 / 62 |
| `ZTronDSPAnalysisTests` | 433 / 41 | 433 / 41 | crash, then 352 / 41 (see "Flaky") | 433 / 41 | 433 / 41 |
| `CZTronDSPTests` | 232 / 31 | 232 / 31 | 232 / 31 | 232 / 31 | 232 / 31 |
| **Total** | **2121** | **2121** | — | **2167** | **2167** |
| Final line | `** TEST EXECUTE SUCCEEDED **` | `** TEST EXECUTE SUCCEEDED **` | `** TEST EXECUTE FAILED **` | `** TEST EXECUTE SUCCEEDED **` | `** TEST EXECUTE SUCCEEDED **` |

The D21 runs: Debug first 01:11:42–01:14:43 (exit 65), Debug second 01:40:42–01:43:57 (exit 0), Release
01:15:22–01:17:37 (exit 0); each is `Scripts/xc.sh test` with no filter, Release with `ZTD_CONFIG=Release`. The
target of each line was read from the order of the log and a suite name in each process.

Every test of D0 still runs. `git diff` removes no `@Test`: the six `@Test` lines it changes are argument lists
(D5's `names(name:)`, and D17's Analysis tests) and `textInCommandsCannotBreakOutOfItsQuotes()`, which now
`throws`. Only `ZTronDSPCoreTests` changed its count, by the 46 new tests below (511 + 46 = 557). D17's edits of
Analysis tests change cases, not tests, so that target stays at 433.

**New Core tests, per decision** (Core's count after each decision's run).

| Decision | New tests | Core after |
|---|---:|---:|
| D0 | — | 511 (60 suites) |
| D1 | 3 | 514 |
| D2 | 2 | 516 |
| D3 | 2 | 518 |
| D4 | 2 | 520 |
| D5 | 5 | 525 |
| D6 | 5 | 530 |
| D7 | 2 | 532 |
| D8 | 1 | 533 |
| D9 | 1 | 534 |
| D10 | 3 | 537 |
| D11 | 3 | 540 (61 suites) |
| D12 | 2 | 542 |
| D13 | 2 | 544 (62 suites) |
| D14 | 2 | 546 |
| D15 | 3 | 549 |
| D16 | 3 | 552 |
| D17 | 1 | 553 |
| D18 | 2 | 555 |
| D19 | 0 (a script self-test: 14 checks) | 555 |
| D20 | 2 | 557 |
| **All** | **46** | **557 (62 suites)** |

### `ZTronDSPCoreTests` three runs in a row (D21.4)

| Configuration | Run 1 (`test`) | Run 2 (`test-only`) | Run 3 (`test-only`) |
|---|---|---|---|
| Debug, 01:14:43–01:15:22 | 557 tests in 62 suites passed | 557 tests in 62 suites passed | 557 tests in 62 suites passed |
| Release, 01:17:37–01:18:03 | 557 tests in 62 suites passed | 557 tests in 62 suites passed | 557 tests in 62 suites passed |

Each run ended `** TEST EXECUTE SUCCEEDED **`. D0 has no such runs: D0 asks for the full runs only, in which Core
passed 511 in 60 suites in each configuration.

### Flaky: one crash in the first D21 Debug run

- **What.** The first D21 Debug run (`Scripts/xc.sh test`, 01:11:42–01:14:43) ended `** TEST EXECUTE FAILED **`,
  exit 65. `ZTronDSPAnalysisTests` printed "Restarting after unexpected exit, crash, or test timeout; summary will
  include totals from previous launches", then "352 tests in 41 suites passed". Every other target passed.
- **The test.** `ZTronDSPAnalysisTests/ConvolveStageTests/aColdStartForgetsTheHistoryOfTheKernel()`, which is
  `ConvolveStageTests.swift:194`.
- **The crash report.** `~/Library/Logs/DiagnosticReports/xctest-2026-11-29-011326.ips`, with a copy in
  `.build/logs/fix-m1/`:
  - `EXC_BAD_ACCESS` (SIGSEGV), "KERN_INVALID_ADDRESS at 0x000000010c000000", "(Data Abort) byte read Translation
    fault";
  - in `libvDSP` (`vDSP_conv`), called from `ztd_partitioned_process`, `Sources/CZTronDSP/ztd_partitioned.c:148`;
  - from `twoPasses`, `Support.swift:218` (the second pass), under `expectAFreshStreamAfterAColdStart`,
    `EngineRig.swift:154` (the pass without a cold start), at `ConvolveStageTests.swift:197`, "a partitioned
    Convolve" with 300 taps.
- **Alone.** Then run alone twice in a row: `Scripts/xc.sh test` (01:39:49–01:40:39) and `Scripts/xc.sh test-only`
  (01:40:39–01:40:42), each with the filter
  `ZTronDSPAnalysisTests/ConvolveStageTests/aColdStartForgetsTheHistoryOfTheKernel()`. Each printed "✔ Test
  aColdStartForgetsTheHistoryOfTheKernel() passed after 0.004 seconds" and "1 test in 1 suite passed", exit 0. It
  failed once and passed twice in a row alone, so it is a flaky test, reported here by name.
- **Again in full.** It passed in every later run of its target:
  - the Release run (01:15:22–01:17:37), `ZTronDSPAnalysisTests` 433 / 41;
  - gate 5 of the coverage run (Debug with coverage, 01:30:28–01:39:07), 433 / 41;
  - a second plain Debug run of every target (`Scripts/xc.sh test`, 01:40:42–01:43:57), which ended
    `** TEST EXECUTE SUCCEEDED **` with 2167 tests (the table above), "✔ Test
    aColdStartForgetsTheHistoryOfTheKernel() passed" among them.
  - No other `xctest` crash report was written: at 01:43:57 the one of 01:13:26 was still the only
    `xctest-2026-11-29-*` file in `~/Library/Logs/DiagnosticReports/`.
- **Why I do not think this cycle caused it.**
  - No file on the crash's stack changed in this cycle: `ztd_partitioned.c`, `ztd_plan.c`, `PlanStructures.swift`,
    `PlanRunner.swift`, `OfflineRunner.swift` and the three test files are as committed. So are the rest of
    `Sources/CZTronDSP/`, Design's `Convolve`, and the partition rule in `StockKernels.swift`, the largest power
    of two a block holds, from 8. That rule does not use `DSP.nextFastLength` (D17). `PlanCompiler.swift`, which
    compiles the plan, changed only in `checkCountable` (D10).
  - The same suite passed whole at D0 (Debug and Release), in D17's two Analysis runs, and in D21's Release run.
- **A reading of the report, not verified by a probe.**
  - The block is 512 frames, so B = 512, and each channel's window is 2B floats (4 096 bytes), allocated with no
    slack (`ztd_partitioned.c:242` and `:212`, `posix_memalign` in `ztd_internal.h:41`).
  - The pass without a cold start begins 440 frames into a partition (3 000 = 5 · 512 + 440). Its first chunk of
    72 frames makes `vDSP_conv` read up to the window's last float.
  - The fault is a read of the first byte after a 64 MiB-aligned address. That fits a read just past the window's
    end, which faults only when the allocation happens to end at unmapped memory.
  - If that is right, the defect lies in the partitioned kernel (WP-214, WP-215), outside this brief's files. It is
    listed in part 4.

### Coverage of the touched files (D21.5)

`ZTD_CI_CHANGED_FILES=.build/logs/fix-m1/touched.txt Scripts/ci.sh --gate 5 --gate 6`, with the list of D0: the
Swift sources this brief lets me touch, 29 files. It holds every Swift source I changed (27), and
`AlignedBuffer.swift` and `WindowAnalysisExport.swift`, which I did not change.

The run (2026-11-29 01:30:28–01:39:07) exited 0, and its summary ends "ci: no gate failed".
- **Gate 5** ran every test target in Debug with coverage on. Each passed with the count of the D21 Debug table,
  `ZTronDSPAnalysisTests` "433 tests in 41 suites passed" among them, and the run ended `** TEST EXECUTE SUCCEEDED **`.
  The gallery's hosted suites passed 24 in 8 suites, and the allocation-audit tests in Release (7 filters) passed.
- **Gate 6** printed "coverage-gate: pass (aggregate, per-target)" and "coverage-gate: pass (changed-files)", each
  with "17 lines marked coverage:ignore (0.07 % of the production lines, below 0.50 %)", as at D0.

The touched files, as gate 6 prints them (D0 from `.build/logs/fix-m1/d0-coverage-table.txt`, D21 from
`d21-coverage-table.txt`):

| File | D0 | D21 |
|---|---:|---:|
| `Sources/ZTronDSPCore/Units/Frequency.swift` | 99.09 % (109 of 110) | 99.30 % (142 of 143) |
| `Sources/ZTronDSPCore/Units/MelFormula.swift` | 100.00 % (32 of 32) | 100.00 % (32 of 32) |
| `Sources/ZTronDSPCore/Units/Amplification.swift` | 100.00 % (147 of 147) | 100.00 % (153 of 153) |
| `Sources/ZTronDSPCore/Units/RollOff.swift` | 100.00 % (69 of 69) | 100.00 % (69 of 69) |
| `Sources/ZTronDSPCore/Math/Complex.swift` | 100.00 % (78 of 78) | 100.00 % (77 of 77) |
| `Sources/ZTronDSPCore/Errors/DSPError.swift` | 100.00 % (69 of 69) | 100.00 % (70 of 70) |
| `Sources/ZTronDSPCore/Signal/AudioBlock.swift` | 100.00 % (94 of 94) | 100.00 % (94 of 94) |
| `Sources/ZTronDSPCore/Domains/SignalDomain.swift` | 100.00 % (76 of 76) | 100.00 % (87 of 87) |
| `Sources/ZTronDSPCore/Domains/Frames.swift` | 100.00 % (89 of 89) | 100.00 % (89 of 89) |
| `Sources/ZTronDSPCore/Environment/DSPEnvironment.swift` | 100.00 % (153 of 153) | 100.00 % (155 of 155) |
| `Sources/ZTronDSPCore/Feeds/FeedAxis.swift` | 100.00 % (42 of 42) | 100.00 % (40 of 40) |
| `Sources/ZTronDSPCore/Export/MATLABScript.swift` | 100.00 % (123 of 123) | 100.00 % (148 of 148) |
| `Sources/ZTronDSPCore/Parameters/ParameterVector.swift` | 100.00 % (32 of 32) | 100.00 % (32 of 32) |
| `Sources/ZTronDSPCore/Toolkit/AlignedBuffer.swift` | 98.18 % (54 of 55) | 98.18 % (54 of 55) |
| `Sources/ZTronDSPCore/Toolkit/HistoryBuffer.swift` | 100.00 % (51 of 51) | 100.00 % (53 of 53) |
| `Sources/ZTronDSPCore/Toolkit/OverlapAdder.swift` | 100.00 % (53 of 53) | 100.00 % (56 of 56) |
| `Sources/ZTronDSPCore/Toolkit/Implementation.swift` | 100.00 % (51 of 51) | 100.00 % (67 of 67) |
| `Sources/ZTronDSPCore/Toolkit/Padding.swift` | 100.00 % (50 of 50) | 100.00 % (50 of 50) |
| `Sources/ZTronDSPCore/Toolkit/Ramp.swift` | 100.00 % (66 of 66) | 100.00 % (79 of 79) |
| `Sources/ZTronDSPCore/Toolkit/RateChange.swift` | 100.00 % (49 of 49) | 100.00 % (54 of 54) |
| `Sources/ZTronDSPCore/Toolkit/Vector.swift` | 100.00 % (326 of 326) | 100.00 % (326 of 326) |
| `Sources/ZTronDSPCore/Toolkit/StageValidation.swift` | 98.21 % (55 of 56) | 98.21 % (55 of 56) |
| `Sources/ZTronDSPCore/Compiler/PlanCompiler.swift` | 99.00 % (398 of 402) | 99.02 % (404 of 408) |
| `Sources/ZTronDSPAnalysis/Transform/FFTBackend.swift` | 100.00 % (23 of 23) | 100.00 % (23 of 23) |
| `Sources/ZTronDSPAnalysis/Steps/CepstralCoefficients.swift` | 100.00 % (59 of 59) | 100.00 % (60 of 60) |
| `Sources/ZTronDSPAnalysis/Export/FrameExports.swift` | 100.00 % (146 of 146) | 100.00 % (146 of 146) |
| `Sources/ZTronDSPAnalysis/Windows/WindowAnalysisExport.swift` | 100.00 % (44 of 44) | 100.00 % (44 of 44) |
| `Sources/ZTronDSPMetal/Calibration/CrossoverMeasurement.swift` | 100.00 % (106 of 106) | 100.00 % (106 of 106) |
| `Sources/ZTronDSPDesign/Systems/SystemAnalysis+MATLAB.swift` | 100.00 % (82 of 82) | 100.00 % (82 of 82) |

- **Every touched file is at or above 97.5 %,** so none needed a test or a list of its uncovered lines.
- **Four files are below 100 %, each with as many uncovered lines as at D0:**
  - `Frequency.swift`, 1 line; D6 added 33 executable lines, all covered;
  - `AlignedBuffer.swift` (unchanged) and `StageValidation.swift` (a comment and an error text, D17), 1 line each,
    with the same counts as at D0;
  - `PlanCompiler.swift`, 4 lines; D10 added 6, all covered.
- **`DSPEnvironment.swift`** is at 100.00 % (155 of 155): the figure B-21 speaks of.

Aggregate and per target (gate 6, COV-2; each needs 95 %, the aggregate 97.5 %):

| | D0, 2026-11-28 | D21, 2026-11-29 |
|---|---:|---:|
| aggregate | 99.55 % (25704 of 25820) | 99.55 % (25824 of 25941) |
| `CZTronDSP` | 99.79 % (2344 of 2349) | 99.79 % (2344 of 2349) |
| `ZTronDSPCore` | 99.68 % (8414 of 8441) | 99.68 % (8534 of 8561) |
| `ZTronDSPDesign` | 98.70 % (4703 of 4765) | 98.70 % (4703 of 4765) |
| `ZTronDSPMetal` | 100.00 % (1434 of 1434) | 100.00 % (1434 of 1434) |
| `ZTronDSPAnalysis` | 99.85 % (5418 of 5426) | 99.83 % (5418 of 5427) |
| `ZTronDSPIO` | 99.48 % (1153 of 1159) | 99.48 % (1153 of 1159) |
| `ZTronDSPUI` | 99.64 % (2238 of 2246) | 99.64 % (2238 of 2246) |

Core gained 120 executable lines, all covered. Analysis has one executable line more, in
`CepstralCoefficients.swift` (59 → 60, covered), and the same number of covered lines. Its four touched files are
each at 100 %, so one line of an Analysis file this cycle did not touch went uncovered in this run. I did not find
which: this run replaced the result bundle of D0 (`.build/ci-results/Debug.xcresult`, made at 01:31:25), so there
is nothing to compare it with line by line.

### `Scripts/docs.sh --audit` (D21.2)

| | D0, 2026-11-28 | D21, 2026-11-29 01:09 |
|---|---|---|
| Sources | "docs: sources: 2676 public declarations, 0 without a comment directly above" | "docs: sources: 2679 public declarations, 0 without a comment directly above" |
| `ZTronDSPCore` | "1169 public symbols, 0 without a comment of their own, 0 without a contract, 4 written by the compiler" | "1171 public symbols, 0 without a comment of their own, 0 without a contract, 3 written by the compiler" |
| Every other module | 0 without a comment of their own, 0 without a contract | the same, with the same counts |
| Last line | "docs: every public symbol is documented with its threading contract (VIS-2)" | "docs: every public symbol is documented with its threading contract (VIS-2)" |

The three new declarations are `DSPError.errorDescription` (D8), the default `SignalDomain.tag` (D11) and
`CrossoverTable.init(from:)` (D16). The last one was written by the compiler before, so Core's count of symbols
written by the compiler fell from 4 to 3.

### The gates (D21.3), with their last lines

Each gate ran once at D21 with `TMPDIR="$PWD/.build/tmp"`, exit 0 unless the row says otherwise.

| Gate | D0, 2026-11-28 | D21, 2026-11-29 |
|---|---|---|
| `Scripts/lint-bans.sh` | "lint-bans: clean (parts 1, 2, 3, 4; 610 files)" | "lint-bans: clean (parts 1, 2, 3, 4; 612 files)" |
| `Scripts/check-dependency-graph.sh` | "check-dependency-graph: the graph equals §4.2 (10 targets, 3 products, sources scanned)" | the same |
| `Scripts/api-digest.sh --check` | "api-digest: ZTronDSPUI references public symbols only" | the same, after `--update` (above) |
| `Scripts/compile-fixtures.sh --build` | "compile-fixtures: 7 valid fixtures compile, 136 invalid fixtures fail with their sentences" | "compile-fixtures: 8 valid fixtures compile, 141 invalid fixtures fail with their sentences" |
| `Scripts/order-matrix.sh --check` | "order-matrix: 57 stages on 21 domains, 142 cells accepted; the committed matrix is current" | the same |
| `Scripts/golden.sh --check` | "golden: 207 files of 29 generators match the manifest"; "golden: 11 golden MATLAB scripts pass the static check (Scripts/lib/matlab_check.py, MAT-2)" | the same two lines |
| `Scripts/golden.sh --octave` | "golden: 11 of 11 golden MATLAB scripts ran under GNU Octave as they draw" | the same |
| `Scripts/check-function-effects.sh` | "function effects: all checks passed" | the same |
| `Scripts/check-perf-annotations.sh` | "perf annotations: all checks passed" | the same, with the list check of D19 first |
| `Scripts/check-disassembly.sh` | did not exist (D13 adds it) | "check-disassembly: all checks passed (25 callers, no call inside a loop)" |
| `Scripts/ledger.sh --check` | "ledger: 293 rows, consistent with §12 and §11" | the same |
| `Scripts/tests/run-all.sh` | "run-all: every self-test passed (1303 checks in 18 suites, 2 skipped: see above)" | "run-all: every self-test passed (1347 checks in 20 suites, 2 skipped: see above)" |
| `Scripts/external-parity.sh` | "external-parity: passed" | the same: rules, guide, build, test, fixtures, release, audits and speed each "passed" (01:28:48–01:30:08) |
| `Examples/ZTronDSPGallery/gallery.sh build` | not run at D0 | "** TEST BUILD SUCCEEDED **" (01:30:08–01:30:28: the application and both test targets, Debug) |

`run-all.sh` (01:20:26–01:28:48) now has 20 suites: D13 added `check-disassembly` (14 checks) and D19 added
`check-perf-annotations` (14 checks). The two skips are the ones of D0, gate 1's real build and the parity tests on
the simulator, both behind `--slow`. In D19's run, before D21's `--update`, `api-digest` and `ci` each failed one check,
because the digest in `Docs/API` still showed the old API. Both pass now (68 and 189 checks).

The compile fixtures grew by D9's one, D10's four (one valid) and D11's one. lint-bans scans the two new test files.

### The digest (D21.1)

`Scripts/xc.sh build`, then `Scripts/api-digest.sh --update` ("api-digest: 10 digests written to Docs/API"). `git diff
--stat Docs/API` shows one file, `Docs/API/ZTronDSPCore.txt`, with 5 lines added and 3 removed. Every line is one this
brief expects:

| Symbol | Change | Decision |
|---|---|---|
| `DSPError : Foundation.LocalizedError` | conformance added | D8 |
| `DSPError.errorDescription` (`var errorDescription: String? { get }`) | added | D8 |
| `DomainTag.custom(_:)` → `DomainTag.custom(_:sampledSequence:realVector:scalarValued:)` | changed: `case custom(String, sampledSequence: Bool = false, realVector: Bool = false, scalarValued: Bool = false)` | D11 (CR-036) |
| `MATLABScript.axis(_:)` | changed: now `throws(DSPError)` | D5 |
| `MATLABScript.subplot(_:_:_:)` | changed: now `throws(DSPError)` | D5 |

Nothing was removed, and no other module's digest changed.

- **The default `tag` of `SignalDomain` (D11)** adds no line, although the brief lists it. I measured why. The
  symbol graph of Core (`swift-symbolgraph-extract`, as `api-digest.sh` runs it) holds two symbols
  `SignalDomain.tag`: the requirement (`requirementOf`) and the default (`defaultImplementationOf`). Both are
  "static var tag: DomainTag { get }", so they render the same line (line 1685 of the digest), and the digest is a
  set of lines. The default is documented, and `docs.sh --audit` counts it (below).
- **D16 and D18** show nothing. `CrossoverTable`'s hand-written `init(from:)` has the synthesised signature, and
  the three `Ramp` helpers are internal.
- **`api-digest.sh --check`** exit 0: "api-digest: 10 digests equal the built modules". Check 3 prints
  "api-digest: Docs/API/spec-map.tsv lists every public symbol of 10 digests in 712 lines (555 at the specification,
  157 at 12 change requests)". No line of `spec-map.tsv` was asked for, and none was added. The last line is
  "api-digest: ZTronDSPUI references public symbols only".

~~~diff
diff --git a/Docs/API/ZTronDSPCore.txt b/Docs/API/ZTronDSPCore.txt
index b2c58d3..6965998 100644
--- a/Docs/API/ZTronDSPCore.txt
+++ b/Docs/API/ZTronDSPCore.txt
@@ -112,6 +112,7 @@ conformance            DSPEnvironment : Swift.Sendable
 conformance            DSPEnvironment : Swift.SendableMetatype
 conformance            DSPEnvironment.SettableKeys : Swift.Sendable
 conformance            DSPEnvironment.SettableKeys : Swift.SendableMetatype
+conformance            DSPError : Foundation.LocalizedError
 conformance            DSPError : Swift.CustomStringConvertible
 conformance            DSPError : Swift.Equatable
 conformance            DSPError : Swift.Error
@@ -671,7 +672,7 @@ swift.enum.case        DomainTag.Values.decibel : case decibel
 swift.enum.case        DomainTag.Values.magnitude : case magnitude
 swift.enum.case        DomainTag.Values.power : case power
 swift.enum.case        DomainTag.chroma : case chroma
-swift.enum.case        DomainTag.custom(_:) : case custom(String)
+swift.enum.case        DomainTag.custom(_:sampledSequence:realVector:scalarValued:) : case custom(String, sampledSequence: Bool = false, realVector: Bool = false, scalarValued: Bool = false)
 swift.enum.case        DomainTag.envelope : case envelope
 swift.enum.case        DomainTag.lags : case lags
 swift.enum.case        DomainTag.melCepstrum : case melCepstrum
@@ -994,7 +995,7 @@ swift.method           LoweringContext.invalid(_:_:) : func invalid(_ parameter:
 swift.method           LoweringContext.structuralStage() : func structuralStage() -> DSPError
 swift.method           MATLABExportable.matlabScript() : func matlabScript() async throws(DSPError) -> String
 swift.method           MATLABScript.appending(_:) : func appending(_ other: MATLABScript) -> MATLABScript
-swift.method           MATLABScript.axis(_:) : func axis(_ keyword: String) -> MATLABScript
+swift.method           MATLABScript.axis(_:) : func axis(_ keyword: String) throws(DSPError) -> MATLABScript
 swift.method           MATLABScript.axis(x:y:) : func axis(x: ClosedRange<Double>, y: ClosedRange<Double>) -> MATLABScript
 swift.method           MATLABScript.colorbar() : func colorbar() -> MATLABScript
 swift.method           MATLABScript.comment(_:) : func comment(_ text: String) -> MATLABScript
@@ -1008,7 +1009,7 @@ swift.method           MATLABScript.plot(_:_:style:) : func plot(_ x: String, _
 swift.method           MATLABScript.scalar(_:_:) : func scalar(_ name: String, _ value: Double) throws(DSPError) -> MATLABScript
 swift.method           MATLABScript.semilogx(_:_:style:) : func semilogx(_ x: String, _ y: String, style: String? = nil) -> MATLABScript
 swift.method           MATLABScript.stem(_:_:style:) : func stem(_ x: String, _ y: String, style: String? = nil) -> MATLABScript
-swift.method           MATLABScript.subplot(_:_:_:) : func subplot(_ rows: Int, _ columns: Int, _ index: Int) -> MATLABScript
+swift.method           MATLABScript.subplot(_:_:_:) : func subplot(_ rows: Int, _ columns: Int, _ index: Int) throws(DSPError) -> MATLABScript
 swift.method           MATLABScript.title(_:) : func title(_ text: String) -> MATLABScript
 swift.method           MATLABScript.vector(_:_:) : func vector(_ name: String, _ values: [Double]) throws(DSPError) -> MATLABScript
 swift.method           MATLABScript.vector(_:_:) : func vector(_ name: String, _ values: [Float]) throws(DSPError) -> MATLABScript
@@ -1206,6 +1207,7 @@ swift.property         DSPEnvironment.resultRate : var resultRate: Double { get
 swift.property         DSPEnvironment.sampleRate : var sampleRate: Double { get }
 swift.property         DSPEnvironment.sourceKind : var sourceKind: SourceKind { get }
 swift.property         DSPError.description : var description: String { get }
+swift.property         DSPError.errorDescription : var errorDescription: String? { get }
 swift.property         DSPError.stage : var stage: StagePath? { get }
 swift.property         DomainRule.name : let name: String
 swift.property         DomainTag.description : var description: String { get }
~~~

### The toolkit benchmark (D21.6)

`ZTD_BENCHMARKS_FILTERS=<a file naming ZTronDSPCoreTests/ToolkitBenchmarkTests> Scripts/benchmarks.sh --launches 3`,
as D13 runs it. Each cell is the best of 3 launches, with the median, as `benchmarks.sh` prints it. The run printed:

~~~
benchmarks: runner "Mac15,5 · Apple M3 · 8 cores"; 1 suites, 3 launch(es) each, Release, one test at a time
benchmarks: 52 workloads, the best of 3 launches
~~~

No budget holds these figures (PERF-1), and no baseline was created (owner's question 14).

- "After D13" is D13's run (00:27), which is also the measurement of D0.4, before D14.
- "After D14" is D14's run (00:38), after its fix.
- "After D21" is this run (2026-11-29 01:39:07–01:39:22, exit 0).

| Workload | after D13 | after D14 | after D21 |
|---|---:|---:|---:|
| `toolkit.add.automatic.4096` | 209.4 ns (median 209.5) | 209.4 ns (median 209.5) | 209.4 ns (median 209.5) |
| `toolkit.add.automatic.64` | 5.9 ns (median 6.0) | 5.9 ns (median 5.9) | 5.7 ns (median 5.8) |
| `toolkit.add.native.4096` | 211.6 ns (median 211.7) | 211.7 ns (median 211.8) | 211.7 ns (median 216.8) |
| `toolkit.add.native.64` | 6.6 ns (median 6.7) | 6.6 ns (median 6.8) | 7.1 ns (median 7.9) |
| `toolkit.clip.automatic.4096` | 183.2 ns (median 187.7) | 184.7 ns (median 187.6) | 179.9 ns (median 188.2) |
| `toolkit.clip.automatic.64` | 6.1 ns (median 6.2) | 10.3 ns (median 10.3) | 10.3 ns (median 10.3) |
| `toolkit.clip.native.4096` | 292.6 ns (median 293.1) | 556.9 ns (median 557.3) | 556.9 ns (median 557.6) |
| `toolkit.clip.native.64` | 5.6 ns (median 5.6) | 9.8 ns (median 9.8) | 9.8 ns (median 9.8) |
| `toolkit.dot.automatic.4096` | 193.8 ns (median 194.6) | 194.0 ns (median 194.6) | 193.8 ns (median 194.5) |
| `toolkit.dot.automatic.64` | 6.6 ns (median 6.7) | 6.6 ns (median 6.6) | 6.8 ns (median 6.8) |
| `toolkit.dot.native.4096` | 2903.6 ns (median 2904.5) | 2896.3 ns (median 2897.2) | 2900.4 ns (median 2901.2) |
| `toolkit.dot.native.64` | 17.2 ns (median 17.2) | 17.2 ns (median 17.2) | 17.2 ns (median 17.2) |
| `toolkit.dot.nativeSIMD.4096` | 1076.0 ns (median 1076.0) | 1076.0 ns (median 1076.0) | 1076.0 ns (median 1076.0) |
| `toolkit.dot.nativeSIMD.64` | 8.2 ns (median 8.2) | 9.5 ns (median 9.5) | 8.2 ns (median 8.2) |
| `toolkit.history.append.256` | 31.4 ns (median 31.5) | 31.4 ns (median 31.5) | 32.0 ns (median 32.0) |
| `toolkit.maximum.automatic.4096` | 98.4 ns (median 100.1) | 98.4 ns (median 100.1) | 99.2 ns (median 100.5) |
| `toolkit.maximum.automatic.64` | 5.3 ns (median 5.3) | 5.3 ns (median 5.3) | 5.3 ns (median 5.3) |
| `toolkit.maximum.native.4096` | 2153.3 ns (median 2153.5) | 2152.0 ns (median 2152.3) | 2153.1 ns (median 2153.3) |
| `toolkit.maximum.native.64` | 24.3 ns (median 24.3) | 24.3 ns (median 24.3) | 24.3 ns (median 24.3) |
| `toolkit.maximum.nativeSIMD.4096` | 613.8 ns (median 613.8) | 546.0 ns (median 546.1) | 546.0 ns (median 546.1) |
| `toolkit.maximum.nativeSIMD.64` | 9.8 ns (median 9.8) | 9.3 ns (median 9.3) | 9.1 ns (median 9.2) |
| `toolkit.meanSquare.automatic.4096` | 127.8 ns (median 127.8) | 127.8 ns (median 127.9) | 127.7 ns (median 127.8) |
| `toolkit.meanSquare.automatic.64` | 5.6 ns (median 5.6) | 5.6 ns (median 5.6) | 5.8 ns (median 5.8) |
| `toolkit.meanSquare.native.4096` | 2823.3 ns (median 2825.2) | 2824.3 ns (median 2825.9) | 2822.4 ns (median 2824.1) |
| `toolkit.meanSquare.native.64` | 16.9 ns (median 16.9) | 16.9 ns (median 16.9) | 16.9 ns (median 16.9) |
| `toolkit.meanSquare.nativeSIMD.4096` | 1076.5 ns (median 1076.5) | 1076.5 ns (median 1076.5) | 1076.5 ns (median 1076.5) |
| `toolkit.meanSquare.nativeSIMD.64` | 8.7 ns (median 8.8) | 9.8 ns (median 9.8) | 8.7 ns (median 8.7) |
| `toolkit.minimum.automatic.4096` | 98.2 ns (median 100.4) | 98.6 ns (median 100.1) | 98.7 ns (median 100.5) |
| `toolkit.minimum.automatic.64` | 4.8 ns (median 4.8) | 4.8 ns (median 4.8) | 4.8 ns (median 4.8) |
| `toolkit.minimum.native.4096` | 2153.0 ns (median 2154.8) | 2153.2 ns (median 2153.5) | 2153.0 ns (median 2153.2) |
| `toolkit.minimum.native.64` | 24.3 ns (median 24.3) | 24.3 ns (median 24.3) | 24.3 ns (median 24.3) |
| `toolkit.minimum.nativeSIMD.4096` | 613.8 ns (median 613.9) | 546.1 ns (median 546.1) | 613.8 ns (median 613.9) |
| `toolkit.minimum.nativeSIMD.64` | 9.9 ns (median 9.9) | 9.1 ns (median 9.1) | 9.9 ns (median 10.1) |
| `toolkit.multiply.automatic.4096` | 209.1 ns (median 209.2) | 209.1 ns (median 209.2) | 209.0 ns (median 209.1) |
| `toolkit.multiply.automatic.64` | 6.9 ns (median 7.2) | 6.7 ns (median 6.8) | 6.7 ns (median 6.8) |
| `toolkit.multiply.native.4096` | 211.8 ns (median 382.6) | 217.1 ns (median 345.5) | 222.9 ns (median 227.9) |
| `toolkit.multiply.native.64` | 6.6 ns (median 6.8) | 6.5 ns (median 6.8) | 6.7 ns (median 6.9) |
| `toolkit.overlapAdd.add.1024-256` | 294.3 ns (median 295.0) | 294.5 ns (median 295.5) | 294.9 ns (median 295.8) |
| `toolkit.scale.automatic.4096` | 172.0 ns (median 172.1) | 172.1 ns (median 172.5) | 171.7 ns (median 172.0) |
| `toolkit.scale.automatic.64` | 4.1 ns (median 4.2) | 4.2 ns (median 4.3) | 4.1 ns (median 4.3) |
| `toolkit.scale.native.4096` | 178.2 ns (median 190.0) | 178.0 ns (median 178.3) | 178.2 ns (median 272.7) |
| `toolkit.scale.native.64` | 4.8 ns (median 4.8) | 4.8 ns (median 4.8) | 4.7 ns (median 4.8) |
| `toolkit.subtract.automatic.4096` | 209.0 ns (median 209.1) | 209.2 ns (median 209.3) | 209.2 ns (median 209.2) |
| `toolkit.subtract.automatic.64` | 6.9 ns (median 7.3) | 6.6 ns (median 6.7) | 7.0 ns (median 7.0) |
| `toolkit.subtract.native.4096` | 208.9 ns (median 209.0) | 217.2 ns (median 217.4) | 214.7 ns (median 219.9) |
| `toolkit.subtract.native.64` | 6.7 ns (median 6.7) | 7.0 ns (median 7.1) | 6.6 ns (median 6.7) |
| `toolkit.sum.automatic.4096` | 97.8 ns (median 98.0) | 97.8 ns (median 98.0) | 97.9 ns (median 97.9) |
| `toolkit.sum.automatic.64` | 5.0 ns (median 5.0) | 5.0 ns (median 5.0) | 5.0 ns (median 5.0) |
| `toolkit.sum.native.4096` | 2840.6 ns (median 2843.2) | 2840.0 ns (median 2842.2) | 2839.2 ns (median 2842.3) |
| `toolkit.sum.native.64` | 15.0 ns (median 15.1) | 15.0 ns (median 15.1) | 14.7 ns (median 14.8) |
| `toolkit.sum.nativeSIMD.4096` | 386.0 ns (median 386.2) | 385.9 ns (median 386.0) | 385.8 ns (median 385.9) |
| `toolkit.sum.nativeSIMD.64` | 6.1 ns (median 6.1) | 6.1 ns (median 6.1) | 6.1 ns (median 6.1) |

- **`toolkit.clip.*` (D14).** The three lines D14 moved stay where D14 left them:
  - `native.64`, 9.8 ns (5.6 after D13);
  - `native.4096`, 556.9 ns (292.6);
  - `automatic.64`, 10.3 ns (6.1). At 64 elements `automatic` is the native loop: the shipped crossover is 512
    (`Vector.swift:31`, and `Implementation.swift:150` takes vDSP from there on).
  - `automatic.4096` is vDSP and does not move: 179.9 ns (183.2).
  - This is the cost of D14's loop, the only change to these lines: it computes IEEE 754's maximum and minimum,
    which keep a NaN and order the zeros (D14, CR-037).
- **Every other line, against D13.** 45 of the 52 lines are within ±5 %.
  - Three lie between 5 and 10 %: `toolkit.add.native.64` 6.6 → 7.1 (×1.08), `toolkit.maximum.nativeSIMD.64`
    9.8 → 9.1 (×0.93) and `toolkit.multiply.native.4096` 211.8 → 222.9 (×1.05).
  - Besides the three clip lines, one moves beyond ±10 %: `toolkit.maximum.nativeSIMD.4096`, 613.8 → 546.0 ns
    (×0.89), the value it had after D14 too.
- **Between D14 and D21,** three lines moved by more than 10 %, and each went back to its D13 value:
  `toolkit.dot.nativeSIMD.64` 9.5 → 8.2, `toolkit.meanSquare.nativeSIMD.64` 9.8 → 8.7, and
  `toolkit.minimum.nativeSIMD.4096` 546.1 → 613.8. The two 8-lane extremes at 4 096 each show one of two values,
  546 or 613.8, from run to run. No executable line of these primitives changed after D13: D15 changed
  documentation and tests only. So I read these moves as the spread between runs, not as a change of the code.

## 4. What is open

**Not done.** Nothing of the brief's "Done means" is left open. Three things did not go as the brief foresaw, and
each is reported where it occurs:
- B-29's seen-failing did not reproduce as the brief describes it (D9). A production mutation shows the new line
  failing instead.
- `theArithmeticPrimitivesAgreeBitForBitOnSpecialValues()` (A-30, D14) passes on the old code by design: it shows
  what CR-037 states. A mutation shows it failing.
- The first full Debug run of D21 crashed once, in a test outside this cycle's files (part 3, "Flaky"). The test
  then passed twice in a row alone, and a second full Debug run passed every target, so D21.4's runs are green in
  Debug and in Release.

**Left to others, as the brief says.**
- The ledger is untouched. The integrator records the cycle; `Scripts/ledger.sh --check` passes (part 3).
- CR-036 and CR-037 are filed as `Proposed`. D11 and D14 are built on their proposed readings, and the owner
  decides (part 5).
- Nothing is committed, and no branch is pushed.

**Seen, not in this cycle.** None of these was changed.
- **`Frequency`'s `normalized(sampleRate:)` and `fractionOfNyquist(sampleRate:)`** (`Sources/ZTronDSPCore/Units/Frequency.swift:103`,
  `:110`) divide the hertz value by the rate, and by half the rate. So the quotient overflows to +∞ for a finite
  hertz value near `Double.greatestFiniteMagnitude` once the rate is below 1 Hz (below 2 Hz for the second). The
  brief measured this for D6, and no finding names it. I read the two lines and did not run a probe of my own.
- **The C gain kernel's increment overflows as the old `Ramp` did.** `Sources/CZTronDSP/ztd_gain.c:111` computes
  `(target - channel->current) / (float)gain->ramp_frames`. `Sources/CZTronDSP/ztd_engine.c:78` computes
  `stage->target - stage->increment * (float)stage->remaining`, and line 48 has the same shape. All of this is
  `float` arithmetic, so the result overflows for ends across the whole range. It belongs to WP-201 (M2).
- **For a domain of the app's own, `FeatureStream.take()` allocates the default tag's name for every frame it reads,
  on the reading thread** (D11). `Sources/ZTronDSPCore/Feeds/FeatureStream.swift:253` reads
  `Domain.tag.frameKind` for each frame. The default `tag` builds `String(reflecting:)` and looks up three
  conformances. The package's own domains state their tags, so they do not allocate.
- **A crash in the partitioned convolution kernel, seen once** (part 3, "Flaky").
  `ConvolveStageTests.aColdStartForgetsTheHistoryOfTheKernel()` crashed in `vDSP_conv`, called from
  `Sources/CZTronDSP/ztd_partitioned.c:148` (the direct head). The read was at an unmapped address just past what
  looks like the end of a window that is allocated with no slack. It did not recur in the five later runs that
  include it: twice alone, the Release run, gate 5 of the coverage run and a second full Debug run. The kernel is
  WP-214 and WP-215, and none of its files is mine. I did not probe it further.
- **`Scripts/lib/matlab_check.py`, the `linspace` branch** (there before this cycle). A script holding
  `x = linspace(0, 1, Inf);` ends in a traceback instead of a refusal, measured today: exit 1, "OverflowError: cannot
  convert float infinity to integer", at line 463 (`count != math.floor(count)` is tested before `count > 1e8`).
  D5's `zeros` branch tests them the other way round (D5, deviation).

**Also to say.**
- **Clean-up (D21.7).** `ztdsp-27` is shut down (`xcrun simctl shutdown ztdsp-27`, 01:47); no simulator is booted.
  I deleted my temporary products under `.build/`, after checking each birth time:
  - `.build/ci`, `.build/ci-gallery` and `.build/xcode-perf` (made by my D0 runs), `.build/gallery` (D21's gallery
    build), `.build/xcode-effects` (which `check-function-effects.sh` deletes and makes again on every run), and
    `.build/ci-results/Debug.xcresult` (D21's coverage run; the folder, older, is kept);
  - the entries my runs left in `.build/tmp` (6 168) and in `.build/external-parity/tmp` (450), all made after
    2026-11-28 22:33;
  - `.build/tmp/fix-m1/`, my scratch folder. Its scripts are kept in `.build/logs/fix-m1/scripts/`.
  - Kept: `.build/xcode`, the folders that were there before me, SwiftPM's lock file `.build/.lock`, and my logs
    in `.build/logs/fix-m1/`.
- **The port of Verifier A's probes** (`Tests/ZTronDSPCoreTests/CustomDomainTests.swift`, the comment at lines 5–6)
  drops the probes' two hand-written `.custom("…")` tags, because under CR-036 a domain of the app's own leaves `tag`
  to the default. So the re-verification should run the port, not the original probes.
- **D20's `valuesThatAreNotFinitePropagateAsInDouble()` pins `Double`'s arithmetic.** No production line's removal
  makes it fail. It is the regression test of the documentation, not of a fix.
- **The benchmark (D21.6).** Only `toolkit.clip.*` (D14) was expected to move; part 3 shows the lines. No other hot
  path of a stock stage changed. The stock gain and rate changers run in C, and no stock stage calls `Ramp` or the
  pointer forms of the rate change. Their Swift loops (D1, D18) gain one comparison per kept sample or per frame,
  and no benchmark was added for them. I checked this with a search of `Sources/`:
  - the stock `subsample` stage is the C kernel that `ztd_subsample_create` makes
    (`Sources/ZTronDSPCore/Compiler/StockKernels.swift:75–77`);
  - nothing outside `Ramp.swift` makes a `Ramp`;
  - only `Sources/ZTronDSPAnalysis/Inversion/RateInversions.swift`, which writes offline reports, calls the array
    forms `subsampled` and `upsampled`.

## 5. Change requests and decisions

Both were filed with status `Proposed`, in the form of `CR-035.md`, after `ls Docs/Process/changes` showed 036 and 037
free. Each text is the brief's, with "Raised on" filled in with the day of filing.

### CR-036, as filed (`Docs/Process/changes/CR-036.md`)

~~~markdown
# CR-036 — The run-time tag of a domain defined outside the package says what its type adopts

| Field | Value |
|---|---|
| Status | Proposed |
| Kind | Specification defect (FIX-4): tier 2 of §5.8.2 reads a domain's capabilities from its tag, and nothing says what the tag of a domain the app defines holds; API addition |
| Raised by | Verifier A of WP-110a (finding A-21, confirmed by the audit of wave 1); filed by fix-m1, fix cycle 1 of M1 |
| Raised on | 2026-11-29 |
| Packages paused | none: WP-110a is fixed on the proposed reading and reworked if the owner decides otherwise |
| Approved by | |
| Approved on | |

## What

Tier 2 of the order rules (§5.8.2) reads a domain's capabilities from its run-time `DomainTag`:
whether it is a sampled sequence (the sequence stages may follow it), a real vector or scalar
valued (the sinks that may follow it), and how its frames are delivered. A domain defined outside
the package may adopt `SampledSequence`, `RealVectorDomain` or `ScalarValuedDomain` (EXT-1,
§5.11.1), and the compiler then accepts what those types allow. The specification does not say what
the tag of such a domain holds. WP-110a's `.custom(String)` holds a name only, so tier 2 refuses what
tier 1 accepts (ORD-2).

**Proposed reading.**

- `DomainTag.custom(_:sampledSequence:realVector:scalarValued:)`: a name and three answers, each
  `false` by default.
- `SignalDomain` gains a default `tag`: `.custom` with the type's full name
  (`String(reflecting:)`) and the answers its conformances give. Every domain of the package states
  its own tag.
- A domain that writes its own tag must give the answers its type gives. One that does not is
  refused at attach time where its type is accepted, and the defect is the domain's.

**Proposed text,** in tier 2 of §5.8.2, after "Every stage description carries a `DomainRule`: …":
"A domain's tag says what its type adopts (`SampledSequence`, `RealVectorDomain`,
`ScalarValuedDomain`), so a rule reads from the tag what the compiler reads from the type. Unless a
domain defined outside the package writes its own tag, its tag is `.custom` with the type's full
name and those three answers. A domain that writes its own tag gives the answers its type gives
(ORD-2)."

**§5.11.1,** a row of the table: "A signal domain | `SignalDomain`, with `SampledSequence`,
`RealVectorDomain` or `ScalarValuedDomain` as the domain is | — | A type with no values. Its run-time
tag is derived from the type unless it writes one (tier 2, ORD-2)".

**§12, row WP-110a,** acceptance: "Tags are distinct; conformances equal the tables of §5.2; the
tag of a domain defined outside the package says what its type adopts (CR-036)".

The other reading, which is the owner's to choose instead: a domain defined outside the package
may not adopt the three protocols. Then `.custom` keeps a name only, `DomainTag.custom(String)` and
the code of WP-110a stay as they were, and the app's domains lose sequence stages and sinks.

## Why

ORD-2: "Tier 1 and tier 2 MUST agree." EXT-1 and §5.11.1 promise that a domain of the app's own has
what a stock domain has. With a tag that holds a name only, a pipeline over an app's real-vector
domain compiles and is refused when it is attached: "Emit cannot follow a signal of the domain
VerifierALoudness (at Emit[1])". A sequence stage after an app's sampled sequence fares the same:
"TestGain cannot follow a signal of the domain VerifierAControl (at TestGain[1])". The generated
order matrix of ORD-2 holds only the stock domains, so it could not see this.

Rejected:

- a metatype in the tag, which makes `DomainTag` neither `Hashable` nor checkably `Sendable`;
- three static requirements on `SignalDomain`, which would break every app's domain at compile time.

## Evidence

- `Docs/Process/reports/WP-110a-A.md` (A-21) and `audit-m1-A.md` (confirmed, blocking): the two
  messages above, from Verifier A's probes.
- The fix design's scratch experiment (2026-11-28), with the case and the default tag:
  - `AppLoudness.tag` is `.custom("ZTronDSPCoreTests.AppLoudness", sampledSequence: false,
    realVector: true, scalarValued: false)`;
  - a pipeline over that domain emits to a heat map;
  - a gain after `AppControl` halves its four values exactly.

  Making the custom case answer `false` again brings back "Emit cannot follow a signal of the domain
  ZTronDSPCoreTests.AppLoudness (at Emit[1])".
- The tree's tests: `Tests/ZTronDSPCoreTests/CustomDomainTests.swift`.

## Sections affected

- Tier 2 of §5.8.2, with ORD-2.
- The table of §5.11.1.
- §12, row WP-110a.

The tables of §5.2 are unchanged: they hold the stock domains, which
`SignalDomainTests.everyStockDomainHasTheCapabilitiesOfSection52()` checks (B-30).

## For a split (§11.7)

Not a split.

| Part | Acceptance checks it takes | Lenses |
|---|---|---|

## Open blocking findings carried (FIX-3)

| Finding | Carried into |
|---|---|
| A-21 (WP-110a, Verifier A, lens A) | fix cycle 1 of M1, on the proposed reading |

## Owner's decision
~~~

### CR-037, as filed (`Docs/Process/changes/CR-037.md`)

~~~markdown
# CR-037 — "Bit for bit" in SEL-6 does not cover the sign and payload of a NaN

| Field | Value |
|---|---|
| Status | Proposed |
| Kind | Specification defect (FIX-4): SEL-6 cannot be met as written where a result is NaN |
| Raised by | Verifier A of WP-113 (finding A-30; A-28 for `clip`); filed by fix-m1, fix cycle 1 of M1 |
| Raised on | 2026-11-29 |
| Packages paused | none: WP-113 is fixed on the proposed reading and reworked if the owner decides otherwise |
| Approved by | |
| Approved on | |

## What

SEL-6: "Implementations of one primitive agree bit for bit where they perform the same operations
in the same order (the element-wise ones)". Where a result is NaN, the native loops and vDSP give
NaNs of different sign or payload. Nothing short of a further pass over the vector makes them equal.

**Proposed wording of SEL-6,** its first sentence (CR-028 proposes the rest): "Implementations of
one primitive agree bit for bit where they perform the same operations in the same order (the
element-wise ones): every result that is a number has the same bits, signed zeros included; where
one result is NaN the other is NaN, of any sign and payload."

**Row 24 of §7.5,** bound: "Bit-exact for element-wise primitives, any NaN counting as equal to any
other NaN; for reductions as SEL-6 states (CR-028)".

The other reading, which is the owner's to choose instead: the bits of a NaN are part of the
contract. Then every native element-wise loop rewrites a NaN result to the one vDSP gives (a
comparison per element, and a table of what vDSP gives per operation and per operand), and the
native `clip` quiets a signalling NaN, as `vDSP_vclip` does.

## Why

- IEEE 754 leaves the sign and payload of a NaN result to the implementation, and vDSP and the
  native arithmetic choose differently: NaN + (−NaN) is 0x7fc00000 from vDSP and 0xffc00000
  natively, one of 16 such cases (A-30). Neither is wrong.
- `vDSP_vclip` quiets a signalling NaN input. The native `clip` (IEEE 754 maximum, then minimum)
  passes it through unchanged.
- NUM-1 keeps NaN out of every stage's output, so a NaN result already marks a defect upstream, and
  its bits mean nothing.

## Evidence

- `Docs/Process/reports/WP-113-A.md`, A-30: results that are NaN in both implementations differ in
  sign or payload in 16 cases, among them NaN + (−NaN) above.
- The fix design's scratch experiment `a28/` (2026-11-28, macOS and the iOS 27.0 simulator):
  `minimum(maximum(x, low), high)` in IEEE 754's sense equals `vDSP_vclip` bit for bit on
  7 801 192 elements. They cover ±0, ±∞, subnormals, quiet NaNs, and equal, crossed and NaN bounds.
  The only exceptions are signalling NaN inputs, which vDSP quiets.
- The tree's tests, in `VectorElementwiseTests`, compare every number bit for bit and every NaN as a
  NaN: `clipAgreesBitForBitInEveryClassOfInput()` and
  `theArithmeticPrimitivesAgreeBitForBitOnSpecialValues()`.

## Sections affected

- §7.4, SEL-6, its first sentence.
- §7.5, row 24, its bound.
- §12, row WP-113: its acceptance "the implementations agree bit for bit" reads as SEL-6 does.

CR-028 changes the second half of SEL-6 and of row 24. The two do not overlap.

## For a split (§11.7)

Not a split.

| Part | Acceptance checks it takes | Lenses |
|---|---|---|

## Open blocking findings carried (FIX-3)

| Finding | Carried into |
|---|---|
| A-28 (WP-113, Verifier A, lens N) and B-7 (WP-113, Verifier B, lens R), for the NaN results of `clip` | fix cycle 1 of M1, on the proposed reading |

## Owner's decision
~~~

### The questions of "For the owner", with what I did

None blocked the work. Each was carried out on the brief's assumption.

1. **CR-028** (the bound of two reductions). Assumed approved as proposed.
   - D15 states the bound in `Vector.swift` as the first-order bound of two summation orders.
   - `implementationsAgreeWithinTheBoundOfCR028(count:)` holds it at 4 096, 16 384 and 65 536.
   - CR-028 also names a root mean square, which the toolkit does not have.
2. **CR-029 item 1** (`.up` within 10⁻⁶ relative). Assumed approved. D3 implements it, with the behaviour change
   named there.
3. **CR-036.** Filed as Proposed (part 5, above). D11 is built on its proposed reading. If the owner chooses the
   other reading, `DomainTag.custom` goes back to a name only, the default `tag` goes, and `CustomDomainTests.swift`
   is withdrawn.
4. **CR-037.** Filed as Proposed. D14 is built on its proposed reading: every number bit for bit, any NaN as a NaN.
5. **`subplot` and `axis(_:)` are `throws(DSPError)`,** and the writer's own function names are refused as
   variable names (D5). This is in the digest (part 3). The callers in Analysis, Metal and Design take `try`.
6. **`DSPError` adopts `LocalizedError`** (D8). This is in the digest.
7. **A `Ramp` given a target that is not finite jumps to it** (D18): implemented and pinned.
8. **The C gain kernel's increment overflow** (`ztd_gain.c:111`, `ztd_engine.c:78`) is left to WP-201 of M2. I
   read both lines: they compute `(target − current) / (float)frames` and `target − increment · (float)remaining`
   in `float`. Not changed.
9. **`upsampled` beyond memory** stops the process, and this is documented (D1).
10. **A NaN frequency's animatable value is NaN** (D6): documented, and pinned by
    `theAnimatableValueOfAValueThatIsNotFinite()`.
11. **A decibel floor that is not finite means the default floor** (D7): implemented and tested.
12. **`radiansPerSample` throws** for a result that is not finite (D6): implemented and tested.
13. **The disassembly check is a release-check item, not a CI gate** (D13). Its loop definition is the refined one
    of D13, not the brief's; see D13.
14. **No benchmark baseline was created** in this cycle (D13, D14, D21).
15. **B-22: no exact rational tracking of rate changes.** The double rounding is documented (D10).
16. **A crossover figure below zero counts as 0** (D16): implemented and tested.

**Asked of the owner beyond the brief.**
- `Scripts/lib/matlab_check.py`, whose `linspace` branch was there before this cycle: `linspace(0, 1, Inf)` ends in a
  traceback, exit 1, instead of a refusal. This is the order of D5's deviation, and I left it unchanged.
- D13's refined loop definition, and B-29's restated reason (D9). Both are deviations from the brief, made because
  the brief's facts did not hold when measured.

## Repair round 1

| | |
|---|---|
| Implementer | fix-m1, alone, in the main tree; repair round 1 of at most 2 |
| The check | `ZTronDSP-handoff/agent-states/check-fix-m1-round0.md`: verdict fail, tree green; one blocking defect (B1) and two notes (N1, N2) |
| When | 2026-11-29 02:53 to 03:40 (Europe/Rome) |
| Base | HEAD 487843f on `handover-chain`, at the start and at the end: nothing staged, stash empty, 78 status lines. No commit appeared, and nothing was committed |
| Logs | `.build/logs/fix-m1/r1/` (one log per step, and `r1-summary.txt`); this round's drivers and backups are in `.build/logs/fix-m1/scripts/r1/` |

**Outcome.**
- B1 is fixed as the check asks. The description line of the A-20 pin now asserts. It failed under the check's
  mutation m6 and passed once m6 was undone. The test target builds with no warning at that line.
- N1 and N2 are fixed.
- Every gate and test run of the check passed again after the three changes. That includes Core three times in a row
  in Debug and in Release, every test target once in each, and COV-3.

### 1. Files changed in this round

- `Tests/ZTronDSPCoreTests/CountableValueRegressionTests.swift:529–532` (B1).
- `Scripts/tests/test-release-check.sh:262` (N1).
- `Tests/Golden/generators/_matlab.py:100` (N2).
- `Docs/Process/reports/fix-cycle-1-WP-101-121.md` (this report):
  - the Outcome;
  - part 1's lines for the three files above;
  - D10's "Seen failing", and the A-20 row of the table in part 2;
  - a paragraph at the head of part 3;
  - this section.

No file was added or deleted, and no public symbol changed. `Sources/ZTronDSPCore/Compiler/StockKernels.swift` was
mutated for the seen-failing runs and then written back from its backup. It is unchanged: SHA-256 d2d3c60b…825f,
`cmp`-equal to the backup, and `git diff --quiet HEAD` holds for it.

### 2. Per defect

**B1 (blocking), `aSubsampleFactorBelowOneIsRefusedByName()`: the description line could not fail. Fixed.**

- **The cause, as the compiler printed it.** The old line was:

  `#expect((error?.description ?? "").contains("a factor lies between 1 and 4 096, not \(factor)"), "\(String(describing: error))")`

  Swift Testing's macro splits a call into its receiver and its argument. It saw the optional chain inside the
  receiver and wrote:

  `Testing.__checkFunctionCall((error?.description ?? "").self, calling: { $0?.contains($1) }, …).__expected()`

  Run s1's build log shows that expansion, with two warnings at `CountableValueRegressionTests.swift:529:141`:
  - "result of call to 'contains' is unused [#NoUsage]";
  - "left side of nil coalescing operator '??' has non-optional type 'String?', so the right side is never used".

  `contains` gave its result to nothing, so nothing was asserted. Only the pin's name check held the refusal, and
  A-20 was not settled as D10 designs it. Round 0's report missed this and gave the pin as not seen failing.
- **The change.** Lines 529–532 now read:

  ```swift
  // Read outside `#expect`: with an optional chain in its receiver the macro calls
  // `contains` through `?.` and asserts nothing.
  let description = error?.description ?? ""
  #expect(description.contains("a factor lies between 1 and 4 096, not \(factor)"), "\(String(describing: error))")
  ```

  - The receiver is now a `String` that is not optional, as the check asks.
  - The check's example, `error.map { String(describing: $0) } ?? ""`, gives the same text, because `DSPError` is
    `CustomStringConvertible`. Run s2 prints both `description` and `String(describing: error)`, with the same words.
  - I kept the property D10 names, "its description". The name check above the line is unchanged.
- **Seen failing.**
  - Each run is `Scripts/xc.sh test 'ZTronDSPCoreTests/CountableValueRegressionTests/aSubsampleFactorBelowOneIsRefusedByName()'`,
    and each ran 1 test.
  - The mutation is the check's m6: the subsample kernel's refusal at `StockKernels.swift:76`, "1 and 4 096" →
    "1 and 4 097".
  - `mutate-m6.py` made it, as an exact replacement of the `case .subsample` pair of lines, which occurs once.

  | Run | Tree | What it printed |
  |---|---|---|
  | s1, 02:55:25–02:56:48 | m6 applied, the old line | Exit 0, "✔ Test run with 1 test in 1 suite passed after 0.004 seconds": B1 reproduced. The build compiled the mutated `StockKernels.swift` and printed the two warnings at `:529:141` |
  | s2, 02:57:39–02:57:48 | m6 applied, the new lines | Exit 65, "✘ Test run with 1 test in 1 suite failed after 0.006 seconds with 2 issues". Both are at `CountableValueRegressionTests.swift:532:13`: "Expectation failed: description.contains("a factor lies between 1 and 4 096, not \(factor)")", with `description → "Invalid parameter factor: a factor lies between 1 and 4 097, not 0 (at TestSubsample[0])"`, and the same for −3 |
  | s3, 02:58:17–02:58:35 | m6 undone (02:58:09), the new lines | Exit 0, "✔ Test run with 1 test in 1 suite passed after 0.005 seconds" |
  | s4, 02:58:35–02:58:40 | the same, `test-only` of D10's two suites | "✔ Test run with 16 tests in 2 suites passed" (`CountableValueRegressionTests` and `PositionalEnvironmentTests`: 16, as at D10) |

- **No warning at that line.** Four builds compiled the file after the change, and I read each one's log. None
  printed a warning in `CountableValueRegressionTests.swift`:
  - run s2 (Debug, incremental): no Swift warning at all;
  - the build of the full Release run;
  - gate 1's test build, in a new `.build/ci` (618 compile jobs);
  - a test build in empty derived data of its own (618 compile jobs, deleted afterwards).

  In the last three, the only Swift compiler warnings are two at `Tests/ZTronDSPCoreTests/BindingTests.swift:259:121`,
  "comparison with '.nan' using '>=' is always false" and the same with '<='. That file is unchanged since HEAD. The
  check saw the same two, beside the two of B1.
- **The only such expectation.** I scanned the 219 `#expect(` and `#require(` calls that this cycle adds: the added
  lines of `git diff HEAD -- Tests`, and the two new test files. With string literals left out, none now has `?.` or
  `??` between its parentheses. This agrees with the check's grep.

**N1 (note).** Fixed: `test-release-check.sh:262` is labelled "… 40 items, all passed"; run alone (02:59:01–03:00:13),
the self-test prints "ok    … 40 items, all passed" and ends "169 checks, 0 failed".

**N2 (note).** Fixed: `_matlab.py:100` reads `parts = [` as at HEAD, with its syntax tree unchanged (`ast.dump`
equal), so no generator writes anything else; `golden.sh --check` and `--octave` pass.

### 3. Gates and totals

One driver, `r1-gates.sh`, ran every step of the check's list after the three changes:
- one step after the other, from 03:00:30 to 03:33:29, with `TMPDIR="$PWD/.build/tmp"`;
- the disk read before each step: 93 GiB free at the start, 88 GiB at the lowest;
- every step exited 0.

| Step | Time | Last line |
|---|---|---|
| `Scripts/xc.sh build` | 03:00:30–03:00:33 | "** TEST BUILD SUCCEEDED **" |
| `Scripts/lint-bans.sh` | 03:00:33–03:00:37 | "lint-bans: clean (parts 1, 2, 3, 4; 612 files)" |
| `Scripts/check-dependency-graph.sh` | 03:00:37–03:00:38 | "check-dependency-graph: the graph equals §4.2 (10 targets, 3 products, sources scanned)" |
| `Scripts/api-digest.sh --check` | 03:00:38–03:01:25 | "api-digest: 10 digests equal the built modules"; the spec-map line "… in 712 lines (555 at the specification, 157 at 12 change requests)"; last "api-digest: ZTronDSPUI references public symbols only" |
| `Scripts/compile-fixtures.sh --build` | 03:01:25–03:01:35 | "compile-fixtures: 8 valid fixtures compile, 141 invalid fixtures fail with their sentences" |
| `Scripts/order-matrix.sh --check` | 03:01:35–03:01:39 | "order-matrix: 57 stages on 21 domains, 142 cells accepted; the committed matrix is current" |
| `Scripts/golden.sh --check` | 03:01:39 | "golden: 207 files of 29 generators match the manifest", then "golden: 11 golden MATLAB scripts pass the static check (Scripts/lib/matlab_check.py, MAT-2)" |
| `Scripts/golden.sh --octave` | 03:01:39–03:01:50 | "golden: 11 of 11 golden MATLAB scripts ran under GNU Octave as they draw" |
| `Scripts/check-function-effects.sh` | 03:01:50–03:02:53 | "function effects: all checks passed" |
| `Scripts/ledger.sh --check` | 03:02:53 | "ledger: 293 rows, consistent with §12 and §11" |
| `Scripts/docs.sh --audit` | 03:02:53–03:02:54 | "docs: sources: 2679 public declarations, 0 without a comment directly above"; Core "1171 public symbols, 0 without a comment of their own, 0 without a contract, 3 written by the compiler"; last "docs: every public symbol is documented with its threading contract (VIS-2)" |
| `Scripts/tests/run-all.sh` | 03:02:54–03:11:14 | "run-all: every self-test passed (1347 checks in 20 suites, 2 skipped: see above)" |
| `Scripts/external-parity.sh` | 03:11:14–03:12:32 | "external-parity: passed" |
| `Scripts/ci.sh --gate 1` | 03:12:32–03:14:47 | "ci: no gate failed" |
| `Scripts/xc.sh test` (Debug, every target) | 03:14:47–03:18:15 | "** TEST EXECUTE SUCCEEDED **" |
| `ZTronDSPCoreTests`, Debug: `test`, then `test-only` twice | 03:18:15–03:18:53 | "✔ Test run with 557 tests in 62 suites passed", each time |
| `ZTD_CONFIG=Release Scripts/xc.sh test` | 03:18:53–03:21:20 | "** TEST EXECUTE SUCCEEDED **" |
| `ZTronDSPCoreTests`, Release, the same three runs | 03:21:20–03:21:46 | "✔ Test run with 557 tests in 62 suites passed", each time |
| `Scripts/check-perf-annotations.sh` | 03:21:46–03:23:42 | "perf annotations: all checks passed" |
| `Scripts/check-disassembly.sh` | 03:23:42–03:23:46 | "check-disassembly: all checks passed (25 callers, no call inside a loop)" |
| `Scripts/benchmarks.sh --launches 3`, toolkit filter | 03:23:46–03:24:02 | "benchmarks: 52 workloads, the best of 3 launches" |
| `Examples/ZTronDSPGallery/gallery.sh build` | 03:24:02–03:24:20 | "** TEST BUILD SUCCEEDED **" |
| `ZTD_CI_CHANGED_FILES=.build/logs/fix-m1/touched.txt Scripts/ci.sh --gate 5 --gate 6` | 03:24:20–03:32:29 | "ci: no gate failed" |
| A test build in empty derived data | 03:32:29–03:33:29 | "** TEST BUILD SUCCEEDED **"; its warnings are given under B1 |

What the rows above summarise:
- **run-all.** Its 20 suites include release-check (169 checks), check-disassembly (14), check-perf-annotations (14),
  ci (189), golden (163), matlab-check (106) and external-parity (152), each with 0 failed. The two skips are the
  `--slow` checks of ci and external-parity.
- **external-parity.** Rules, guide, build, test, fixtures, release, audits and speed each "passed".
- **Gate 1.** Each of its six steps printed "ok": the four builds with warnings as errors, the gallery in Release,
  and the test build with coverage.

**The tests, per target** ("passed / suites"), the same in Debug and in Release:

| Target | Debug | Release |
|---|---:|---:|
| `ZTronDSPUITests` | 278 / 19 | 278 / 19 |
| `ZTronDSPTests` | 20 / 5 | 20 / 5 |
| `ZTronDSPTestingTests` (3 known issues) | 55 / 8 | 55 / 8 |
| `ZTronDSPMetalTests` | 119 / 12 | 119 / 12 |
| `ZTronDSPIOTests` | 134 / 13 | 134 / 13 |
| `ZTronDSPDesignTests` | 339 / 41 | 339 / 41 |
| `ZTronDSPCoreTests` | 557 / 62 | 557 / 62 |
| `ZTronDSPAnalysisTests` | 433 / 41 | 433 / 41 |
| `CZTronDSPTests` | 232 / 31 | 232 / 31 |
| **Total** | **2167** | **2167** |

- This round adds no test and removes none, so the counts equal D21's.
- No full run printed "✘" or "Restarting after".
- No new crash report appeared: the newest is still round 0's `xctest-2026-11-29-011326.ips`.
- The repaired pin printed "✔ Test aSubsampleFactorBelowOneIsRefusedByName() passed" in the Debug run and in the
  Release run.
- `ConvolveStageTests/aColdStartForgetsTheHistoryOfTheKernel()`, which crashed once in round 0 (part 3, "Flaky"),
  passed in both runs. Analysis passed in full in gate 5's run as well.

**Coverage (COV-3).**
- "coverage-gate: pass (aggregate, per-target)": the aggregate is 99.56 % (25826 of 25941 lines), and Core is 99.70 %
  (8535 of 8561).
- "coverage-gate: pass (changed-files)" covers the 29 files of D0's list, at D21's figures:
  - `Frequency.swift` 99.30 % (142 of 143);
  - `AlignedBuffer.swift` 98.18 % (54 of 55);
  - `StageValidation.swift` 98.21 % (55 of 56);
  - `PlanCompiler.swift` 99.02 % (404 of 408);
  - every other file at 100.00 %, `DSPEnvironment.swift` included (155 of 155).
- The aggregate covers two lines more than D21 (25824) over the same 25941 lines. No production line changed in this
  round, and I did not look for the two lines.

**Benchmark.**
- "benchmarks: 52 workloads, the best of 3 launches", runner "Mac15,5 · Apple M3 · 8 cores".
- The four `toolkit.clip.*` lines, with D21's figures in brackets:

  | Line | Round 1 | D21 |
  |---|---:|---:|
  | `native.64` | 9.8 ns | 9.8 ns |
  | `native.4096` | 556.9 ns | 556.9 ns |
  | `automatic.64` | 10.3 ns | 10.3 ns |
  | `automatic.4096` | 183.7 ns | 179.9 ns |

- Against D21, 46 of the 52 lines lie within ±5 %. Three move by more than ±10 %:
  - `dot.nativeSIMD.64`, 8.2 → 9.5 ns;
  - `maximum.nativeSIMD.4096`, 546.0 → 613.8 ns;
  - `meanSquare.nativeSIMD.64`, 8.7 → 9.8 ns.

  Each now reads a value it had at D13 or at D14. Part 3 names all three among the lines that moved between the
  earlier runs with no change to their code, and no production line changed in this round.

### 4. What is open

- Nothing from the check's record: B1, N1 and N2 are done.
- Part 4 above stands as written:
  - "Seen, not in this cycle";
  - the port of Verifier A's probes;
  - D20's pin;
  - the Proposed CR-036 and CR-037;
  - the ledger, which the integrator records.
- Clean-up. I deleted what this round made:
  - every folder born after 02:53: `.build/ci`, `.build/ci-strict`, `.build/ci-gallery`, `.build/ci-gallery-release`,
    `.build/gallery`, `.build/xcode-perf`, `.build/xcode-effects`, and `.build/ci-results/Debug.xcresult` (the folder
    stays);
  - 1 241 entries of `.build/tmp` (1 230 `TemporaryDirectory.*` and 11 SwiftPM lock files);
  - 125 `TemporaryDirectory.*` in `.build/external-parity/tmp`;
  - my scratch `.build/tmp/fix-m1`, whose drivers and backups I copied to `.build/logs/fix-m1/scripts/r1/` first.

  `.build/xcode` and `.build/.lock` are kept. `ztdsp-27`, which my runs booted, was shut down at 03:36:00. No
  simulator is booted, and 92 GiB are free.

### 5. Change requests and decisions

- No new change request. CR-036 and CR-037 stay as filed (Proposed), and the questions of "For the owner" stand as
  part 5 gives them.
- One decision of this round: the description is read through the property D10 names, `error?.description`, instead
  of the check's example `String(describing:)`, which gives the same text.
