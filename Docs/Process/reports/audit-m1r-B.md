# Audit — Verifier B's re-verification of M1 (WP-101 … WP-121) after fix cycle 1

| Field | Value |
|---|---|
| Audited | The 22 reports `WP-101-B.md` … `WP-121-B.md` of Verifier B (fix cycle 1), and the probes and scripts in `VerifierB/` |
| Brief of the audited work | `briefs/49-verifier-b-m1r.md` |
| Auditor | Claude (agent). Not the implementer, not Verifier A or B, not the integrator. Nothing Verifier A wrote was read: no `WP-*-A.md`, no `audit-*-A.md`, no other `v-…` checkout. |
| Checkout | `checkouts/v-m1r-b/ZTronDSP`, as the verifier left it (built in Debug and Release, with its probe file) |
| Runs | Simulator `ztdsp-27-vm1rb` (iOS 27.0), Xcode 27.0; every build and test through `Scripts/xc.sh` with `ZTD_DEVICE=ztdsp-27-vm1rb` and `TMPDIR="$PWD/.build/tmp"`; long runs in the background |
| Date | 2026-12-01 |

## The revision

`Sources`, `Scripts` and `Package.swift` of the checkout equal the main tree (`diff -rq`, `cmp`), whose HEAD tree is
5952e996802b (checkpoint "fix-m5c"), the revision the reports name. `Tests` differs from it only by
`Tests/ZTronDSPCoreTests/VerifierBM1RProbes.swift`, the verifier's probe file. I changed no file of the package; my
drivers, logs and copies of outputs were under `.build/audit/` and were deleted with `.build`.

## 1. The blocking findings

How: my driver ran every probe the findings name, each alone in a test process through the verifier's
`VerifierB/scripts/run-each.sh`, in Debug and then in Release: the observation tests `wp101_extremes`,
`wp102_extremes`, `wp103_extremes`, `wp106_emptyPath`, `wp107_sqrtLog`, `wp111_dump`, `wp118_overlapDump`,
`wp120_dump`, and the crash probes `audioArrayNegative`, `audioArrayMin`, `convolutionUsesFFTMax`,
`convolutionUsesFFTMaxMax`, `convolutionUsesFFTMaxMinusOne` (control), `overlapAdderInfiniteWindow`,
`overlapAdderNegativeInfiniteWindow`, `overlapAdderLargestFiniteWindow` (control). Then `check_wp111.py` and
`check_overlap.py` on the dumps of both configurations, and GNU Octave on `wp120-zeros.m`. Every output file the
findings cite came out byte for byte the same in Debug and in Release, and the same as the verifier's own copy,
which I set aside before my runs. No change request covers any of the fourteen, except where the table says so.

| Finding | Package, lens | Verdict | Severity (§11.6) | Evidence |
|---|---|---|---|---|
| B-31 | WP-101, A | Confirmed in part | Blocking | `wp101-extremes-flagged.txt`: 166 lines in both configurations, 145 "NONFINITE" for finite input and 21 "NEGATIVE" (B-32). 134 of the 145 are in WP-101's code: `fractionOfNyquist` 75, `normalized` 31, `midiNote` 28 (Frequency.swift:103, :109-110, :146-149), for instance `Frequency.hertz(1)` normalized at a rate of 5e-324 = +∞, `.hertz(440)` as a fraction of Nyquist at 5e-324 = +∞, `.radiansPerSample(1)` as a fraction of Nyquist at 5e-324 = NaN, `.normalized(1e308)` as a fraction of Nyquist at 0.5 = +∞, `.hertz(5e-324).midiNote` at 48 000 = −∞ (34 of the 134 are mel values resolved by the same three functions). `radiansPerSample` throws for the same inputs (its finiteness check, :133); the other three have none. NUM-1 holds no exception for them, and no CR describes them. **Not WP-101's:** the other 11 lines are `DSP.hertz(fromMel:)` and `DSP.mel(fromHertz:)` (MelFormula.swift:43, :60, :66), for instance `DSP.hertz(fromMel: 1e300)` = +∞ under both formulas, `DSP.mel(fromHertz: -700, formula: .htk)` = −∞, `DSP.mel(fromHertz: -1000, formula: .htk)` = NaN. They are real NUM-1 violations, but the mel formulas and hertz ↔ mel are the row of WP-508 (§12: "Mel formulas (Slaney, HTK), hertz ↔ mel, `Frequency.mel`, …"), so that part belongs to WP-508 and should be carried there, not resolved under WP-101. |
| B-32 | WP-101, A | Confirmed | Blocking | The 21 "NEGATIVE" lines, both configurations: a negative frequency resolves to a negative result instead of the typed error the row's acceptance ("a negative or non-finite value is a typed error") and the documentation (Frequency.swift:7-8, :71-72) promise, for instance `.fractionOfNyquist(-1)` at a rate of 5e-324 gives fraction −1.0, normalized −0.5, radians per sample −π; `.radiansPerSample(-1)` at 5e-324 gives −1.0; `.normalized(-5e-324)` at 0.5 gives −5e-324. The sign is checked on the converted hertz only (:93, `hertz >= 0`), which rounds to −0 and passes, and the other units return the stated value (:167-170). No CR. |
| B-33 | WP-102, A | Confirmed | Blocking | `wp102-extremes-flagged.txt`: 147 lines, both configurations: `DSP.amplitude(fromDecibels: 7_000)` = +∞; with reference 0, NaN; with reference −1, −∞; `DSP.amplitude(fromDecibels: 1, reference: .greatestFiniteMagnitude)` = +∞; `Amplification.linear(1e300).powerRatio` = +∞; `replacing(animatableValue: 7_000)` gives +∞; the vector form +∞ at 800 dB and NaN at reference 0; with a reference of +∞ the vector conversions to decibels give NaN (16 of 16) at a floor of −`Float.greatestFiniteMagnitude` (Amplification.swift:182). Lines :38-43, :59-62, :72-81, :130-138, :195-223; the inverses document a formula only, while the other direction promises NUM-1. No CR. |
| B-34 | WP-103, A | Confirmed | Blocking | `wp103-extremes.txt` line 5, both configurations: "order 4096: dB/oct 24660.37724479334, dB/dec 81920.0, orders 4096.0; exact throws invalidParameter(rollOff), nearest throws …, up throws …", the reason "order 4096 asks for an order above 4 096". RollOff.swift:220 (`guard orders < 4_096`) refuses the top of the range the public documentation states (:9-10, :195-199: "above 4 096", "an order lies in 1 … 4 096"; only the internal comment at :210 says "below"). A wrong result against the documentation. No CR. |
| B-35 | WP-103, A | Confirmed | Blocking | Same run: `RollOff.decibelsPerOctave(±.greatestFiniteMagnitude).decibelsPerDecade` = ±∞ (:174, `value * 20` overflows before the division; the exact value, ≈ 5.97·10³⁰⁸, is beyond `Double`, so the defect there is an infinity with no stated saturation) and `RollOff.decibelsPerDecade(.greatestFiniteMagnitude).decibelsPerOctave` = +∞ (:166), where the exact value, ≈ 5.41·10³⁰⁷, is a finite double: a wrong result. NUM-1. No CR. |
| B-36 | WP-104, R | Confirmed | Blocking | `audioArrayNegative` (`array(ofChannel: 0, frameCount: -1)`): exit 65, marker "started", in Debug ("Swift/UnsafeBufferPointer.swift:1550: Fatal error: UnsafeBufferPointer with negative count") and in Release; `audioArrayMin` (`frameCount: .min`): exit 65 in Debug, returns `[]` in Release. AudioBlock.swift:174 clamps from above only, though the type clamps every other frame count to `0 … capacity`. §9.3. No CR. |
| B-37 | WP-111, N | Confirmed | Blocking | `check_wp111.py` on both dumps (identical): exit 1, "48 rows not finite although the exact value is a finite double", all linear axes at a Nyquist figure of 10³⁰⁸ or `greatestFiniteMagnitude` (for instance 1 025 bins at `greatestFiniteMagnitude`, row 2: +∞); ordinary rows are right (linear within 0.002 ulp, lags and quefrency 0.501, constant-Q 1.656). `wp111-ends.txt` (identical): "8632 axes whose first row is not 0, whose last row is not the Nyquist frequency, …"; of these, the axes at 10³⁰⁰ end 1 ulp off, a precision matter; the blocking part is the +∞ rows. FeedAxis.swift:78 multiplies before dividing; the documentation (:6-11) allows non-finite values only for non-finite figures or rows beyond `Double`. NUM-1. No CR. |
| B-38 | WP-115, R | Confirmed | Blocking | `convolutionUsesFFTMax` (`(.max, 1)`) and `convolutionUsesFFTMaxMax` (`(.max, .max)`): exit 65, marker "started", in Debug and in Release; the control `(.max − 1, 1)` finishes "false" in both. The verifier's crash reports (`xctest-2026-11-30-225544.ips`, `-230818.ips`) name an arithmetic overflow in `convolutionUsesFFT`, Implementation.swift:185 (`Double(n + k)` after a guard of positivity only). §9.3; the method documents no precondition. No CR. |
| B-39 | WP-118, N | Confirmed (one detail corrected) | Blocking | `check_overlap.py` on both dumps (identical): `gfmWindow4hop2` and `negativeGfmWindow4hop2`, 18 of 18 outputs NaN where the definition gives about 10⁻³⁹ (for instance 2.18·10⁻³⁹). Correction to the mechanism: the head-room is 130, not 129, and `held` is 2⁻¹³⁰ ≈ 7.3·10⁻⁴⁰, not 0; the NaN is the quotient by the unscaled Σw² (+∞), which is 0, times `restore` = +∞ (OverlapAdder.swift:69-73, :91, :113). NUM-1, and the type's documentation (:15-17); CR-040 item 1 (Proposed) promises the opposite, so it does not cover this. |
| B-40 | WP-118, N | Confirmed | Blocking | Same check: 84 outputs ±0 whose exact value is a normal float: `window2e19hop2` 18, `window1e18single` 24, `window1e18hop2` 18, `window1e9hop2` 16, `hugeWindow4hop2` 8 (for instance −0.0 against −1.95·10⁻³⁸). For the windows of 10¹⁸ and 10⁹ the head-room scaling itself moves the outputs, which contradicts the documentation (:15-17) and CR-040 item 1 ("changes no value that single precision holds as a normal number"): a CR that misdescribes the code does not make the deviation non-blocking. For 2·10¹⁹ and 3·10³⁷ the unscaled Σw² overflows. A wrong result. |
| B-41 | WP-118, N | Confirmed | Blocking | `overlapAdderInfiniteWindow` (`[∞, 1]`) and `overlapAdderNegativeInfiniteWindow` (`[1, −∞]`): exit 65, marker "started", in Debug and in Release; the control `[gfm, −gfm]` finishes ("ok, frame 2"). No crash report was written for my runs; the source gives the cause: OverlapAdder.swift:69, the `exponent` of an infinite cover sum is `Int.max`, and `+ 1` overflows. The initialiser documents `invalidParameter` for what does not fit. §9.3. No CR. |
| B-42 | WP-120, N | Confirmed | Blocking | `wp120-zeros.m` (identical in both configurations) through GNU Octave: `zeros(9223372036854775807, 0)` gives "error: out of memory or dimension too large for Octave's index type" and the script stops (exit 1); `zeros(0, 9223372036854775807)` reads back as 0 × 9.223372036854776·10¹⁸; `zeros(9007199254740993, 0)` as 9007199254740992 × 0; the controls `zeros(3, 0)` and `zeros(9007199254740992, 0)` read back as written. MATLABScript.swift:181-186 accepts any dimension, against its documentation (:177-178, "so its shape reads back"), MAT-2 and the row's "numbers read back exactly". No CR. |
| B-47 | WP-107, T | Confirmed | Blocking | `wp107-sqrt-log.txt` (identical in both configurations): 11 of 21 square roots infinite where the root is a finite double (for instance `sqrt(greatestFiniteMagnitude + 0j)` = +∞ + 0j against 1.34·10¹⁵⁴; `sqrt(0 + 5e-324j)` = 0 + ∞j against 1.57·10⁻¹⁶²·(1 + j)), and 3 logarithms with a real part of +∞ where ln\|z\| = 710.129…; the references checked independently with Python's `cmath`. Complex.swift:130-135 (`(magnitude ± real) / 2` overflows or underflows to 0, then a division by `2t` = 0) and :123 (`hypot` beyond `Double`). Fix cycle 1 (D4) documented the non-finite results of `/`, `reciprocal`, `exp`, `pow` and the logarithm of zero, not these. NUM-1; a wrong result. No CR. |
| B-48 | WP-106, T | Confirmed | Blocking | `wp106-empty-path.txt` (identical in both configurations): the five cases with a trailing path (`unsupportedConfiguration`, `unstableDesign`, `numericalFailure`, `backendUnavailable`, `resourceAllocationFailed`) given `StagePath.none` keep the empty path, read "… (at (no stage))", and `inStage(Tap[3] › MelScale[2])` leaves all five unattributed; given `nil`, and for `invalidParameter` and `invalidStageOrder` given `StagePath.none`, the path is filled in. DSPError.swift:50-53 against :49, against the documentation (:6-8, :60-61; StagePath.swift:34-36) and §9.3 ("an error raised by a stage carries the stage's path"). CR-003 does not describe it. Reach: the package's own throws pass `nil` (a `.none` in a `StagePath?` position is `Optional.none`), so only a stage that passes `StagePath.none` explicitly, or an empty path it holds, loses its location; a wrong result against the documentation is blocking all the same. |

## 2. The reports against §12 and the lenses

Every package has its report; each states a verdict, runs each acceptance check of its row personally (how, with
what result) and carries out its lens's checklist. No M1 row carries the tag `ALG`, so no currency record or
stability note was due under lens N.

| Package | Lens | Verdict | Acceptance checks shown run | Lens duties | Gap |
|---|---|---|---|---|---|
| WP-101 | A | blocking | 3 of 3 | Complete | — |
| WP-102 | A | blocking | 1 of 1, and the extremes | Complete | — |
| WP-103 | A | blocking | 2 of 2, and the extremes | Complete | — |
| WP-104 | R | blocking | 2 of 2, and the allocation audit with a bite | Complete | — |
| WP-105 | T | pass | 3 of 3, each with a line changed and the test that then failed | COV-3 98.18 %, determinism, negative paths | — |
| WP-106 | T | blocking | 1 of 1 (T106a, T106c, T106d) | COV-3 100 % on both files | — |
| WP-107 | T | blocking | 2 of 2 (T107a, T107b) | COV-3 100 %, seeds | — |
| WP-108 | T | pass | 4 of 4 run; "value semantics" not seen failing | COV-3 100 % | **Gap 1** |
| WP-109 | N | pass | 2 of 2, and NUM-1 on the path | Complete | — |
| WP-110a | T | pass | 2 of 2 (T110a1, T110a3, U-B30), and T110a2 for CR-036 | COV-3 100 % | — |
| WP-110b | R | pass | 2 of 2, and the allocation audit with a bite | Complete | — |
| WP-111 | N | blocking | 2 of 2 | Complete | — |
| WP-112 | R | pass | 3 of 3, and two compile fixtures of its own | Complete | — |
| WP-113 | R | pass | 3 of 3, with bites and U-B6 | Complete | — |
| WP-114 | R | pass | 3 of 3; beyond the row's lengths the bound of CR-028 (Proposed) | Complete | — |
| WP-115 | R | blocking | 3 of 3 | Complete | — |
| WP-116 | R | pass | 3 of 3 | Complete, but see the grading of B-45 | **Gap 2** |
| WP-117 | R | pass | 2 of 2, and the allocation audit with bites | Complete | — |
| WP-118 | N | blocking | 3 of 3 | Complete | — |
| WP-119 | R | pass | 3 of 3 | Complete | — |
| WP-120 | N | blocking | 3 of 3 | Complete | — |
| WP-121 | A | pass | 2 of 2 | Complete | — |

**Gap 1 — WP-108 (T): the "value semantics" check was never seen failing.** The report cites T108c
(DSPEnvironment.swift:84, an override never read) for it, but the record of that run,
`.build/vb/undo/T108c.Debug.log` (under `.build`, so deleted with it at the end of this audit; its lines are quoted
here), shows `settableKeysAreOverriddenByValue()` failing only at
EnvironmentTests.swift:55 and :59-63, the reads of a value just set. None of the test's value-semantics
expectations failed: :56 (the original is unchanged), :57 (`forced != base`), :64 (the two spellings give equal
environments), :65 (equal environments hash alike). The report says that no other line was changed and argues
that no single line can make two copies share state; that argument stands in for the one-line check lens T asks
for (§11.5). (B-43, recorded non-blocking, also bears on this check: an environment whose result rate is NaN is not
equal to its own copy.)

**Gap 2 — WP-116 (R): the pass rests on grading B-45 non-blocking.** `zeroPadded(_:to:placement:)` stops the
process for `to: .max` (crash probe `zeroPaddedMax`; reproduced, section 3). Its documentation
(Padding.swift:74-76) says only that it allocates. §9.3 allows no trap reachable from public API through invalid
input, and §11.6 makes a violated statement of §4–§10 blocking, as the verifier itself graded the traps B-36, B-38
and B-41. The report's ground, "the same kind of stop in `upsampled` was settled by documentation in this cycle
(B-26)", supports documenting this stop, not passing it undocumented: B-26 was carried through fix cycle 1 (the fix
record's D1, and its table row "B-26 … doc") and closed only once `upsampled` stated the stop
(RateChange.swift:23-24), a choice the record puts to the owner (question 9 of "For the owner"). Until `zeroPadded`
states it the same way, or the owner rules, the pass is not supported.

## 3. Spot checks of pass verdicts

Five of the thinnest `pass` verdicts, by running their acceptance checks myself in Debug and in Release:
`Scripts/xc.sh test` on `BackgroundWorkTests` (6 tests, WP-112), `FrameTests` (8, WP-110b), `ParameterVectorTests`
(5, WP-121), `DSPEnvironmentTests` (5, WP-108) and `PaddingTests` (7, WP-116): "Test run with 31 tests in 5 suites
passed" in Debug and in Release.

| Package (lens) | What I ran besides the suite | Result |
|---|---|---|
| WP-108 (T) | `DSPEnvironmentTests`; the verifier's record of T108c, read | 5 of 5 pass in both configurations. The record shows which expectations T108c broke: Gap 1. |
| WP-110b (R) | `FrameTests` (`aViewReadsItsStorageWithoutCopying`, `readingAFrameAllocatesNothing`, …) | 8 of 8 pass in both configurations. Agrees with the report. |
| WP-112 (R) | `BackgroundWorkTests`; the verifier's compile fixtures, `Scripts/compile-fixtures.sh --valid VerifierB/fixtures/valid --invalid VerifierB/fixtures/invalid` against the Debug and the Release build | 6 of 6 pass in both configurations; "compile-fixtures: 1 valid fixtures compile, 1 invalid fixtures fail with their sentences" against both builds (the invalid one with "does not conform to the 'Sendable' protocol"). Agrees with the report. |
| WP-116 (R) | `PaddingTests`; the crash probe `zeroPaddedMax` alone in its process (`run-each.sh`), Debug and Release | 7 of 7 pass in both configurations. `zeroPadded([Float(1), 2], to: .max)` stops the process in both (exit 65, marker "started"), as B-45 says: Gap 2. |
| WP-121 (A) | `ParameterVectorTests` (`vectorSpaceIdentities`, `vectorsOfUnequalLengthAreNotInterpolated`, …) | 5 of 5 pass in both configurations. Agrees with the report. |

The verdicts of the five agree with what I ran, with the two reservations of section 2 (WP-108's value semantics,
WP-116's grading of B-45).

## 4. Other observations (not gaps)

- B-31 is reported under WP-101, but 11 of its lines are in the code of WP-508's row (section 1). Whoever fixes
  B-31 for WP-101 should not count those as fixed or as WP-101's; they need a finding of their own under WP-508.
- B-43 (WP-108) and B-44 (WP-115): a value with a NaN figure is not equal to itself. Both are graded non-blocking as
  outside the rows' acceptance; WP-111's `FeedAxis` documents the same behaviour (FeedAxis.swift:9-10),
  `DSPEnvironment` and `CrossoverTable` do not. The owner may want them weighed with Gap 1.
- WP-121 accepts `[gfm, 1] + itself = [+∞, 2]` under NUM-1 because the type states that its arithmetic is
  `Double`'s and refuses nothing (ParameterVector.swift:13-16). That reading is applied consistently with the
  reports' other documented non-finite results; I record it, I do not dispute it.
- The six full suite runs, the coverage figures and the gates the reports cite were not repeated by me; the
  outputs I did repeat (section 1) were identical to the verifier's.
