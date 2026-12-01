# Audit — Verifier B's re-verification of M5b (WP-513 … WP-516, WP-525 … WP-527, WP-529 … WP-532, WP-539, WP-541, WP-612) after fix cycle 1

| Field | Value |
|---|---|
| Audited | The 15 reports `WP-513-B.md` … `WP-541-B.md` and `WP-612-B.md` of Verifier B (fix cycle 1); the verifier's probes, mutant schemata, fixtures and scripts in `VerifierB/` |
| Brief of the audited work | `briefs/57-verifier-b-m5br.md` |
| Auditor | Claude (agent). Not the implementer, not Verifier A or B, not the integrator. I read nothing Verifier A wrote: no `WP-*-A.md` of these packages, no `audit-*-A.md`, no other `v-…` checkout. |
| Checkout | `checkouts/v-m5br-b/ZTronDSP`, as the verifier left it: its Debug build, and the sources as received in `.build/pristine` |
| Runs | Simulator `ztdsp-27-vm5brb` only. Every build and test went through `Scripts/xc.sh` with `ZTD_DEVICE=ztdsp-27-vm5brb` and `TMPDIR="$PWD/.build/tmp"`, in two background chains. |
| Date | 2026-12-01 |

## The revision

The checkout's `Sources`, `Tests`, `Scripts`, `Package.swift`, `Docs/Specification` and `Docs/Numerics` equal the main tree (`diff -rq` and `cmp`: no difference). `HEAD` is the checkpoint "fix-m5c" (d376bf8, git tree 5952e996802b), the revision the reports name. `git status` lists changes under `Docs/Process/` and the untracked `VerifierB/` only. `Sources` and `Tests` also equal `.build/pristine`, so the verifier left nothing behind in the package.

What this audit wrote is in this file and under `VerifierB/audit-m5br/`:

- `AuditBM5brProbes.swift`: my own probes (suite `AuditBM5brProbes`, output lines "AUD …"). I wrote them from the documentation and the rules, not from the verifier's probes.
- `audit-chain-pristine.sh`, with its results in `pristine/`, ran on the tree as received:
  - It copied my probes and the verifier's `VerifierB612Reference.swift` into `Tests` and built.
  - It ran each probe alone (`Scripts/xc.sh test-only` filtered to one test).
  - It removed both files and compared the trees.
  - The verifier's probes it ran: `r516StageAgainstOneShot`, `r516DirectPartialSums`, `r532ScaledWindow`, `r539Silence`, `r539LatencyWindow`, `r612KernelEnds` and `r612ReferenceEnds`. The last regenerated B-53's data into `pristine/out-612e`, and I ran `python3 -I VerifierB/reference_612e.py` and `ties_612e.py` again on that data.
- `audit-chain-schemata.sh`, with its results in `schemata/`, ran the mutants and then the tree as received:
  - It copied the verifier's schemata (`VerifierB/mutants-src/Sources`) over `Sources`, and `VerifierBReProbes.swift` and my probes into `Tests`, then built.
  - It ran my mutant list `mutants-audit.txt` through the verifier's `run-mutants.sh`, then the witnesses under each value.
  - It ran the verifier's B-43 and B-44 probes under value 0, which is the code as received.
  - It restored `Sources` from `.build/pristine` with `rsync --delete`, removed the probes, rebuilt the tree as received and ran the spot checks on it.
- `perf-compile.sh` → `perf-compile.out`: the verifier's RT-7 fixtures (`VerifierB/perf/*.swift`) compiled again with `ZTRONDSP_PERF_ANNOTATIONS` at `-O` and `-Onone`.
- `vis2-r-audit.txt`: `python3 -I VerifierB/vis2_r.py` run again. It is identical to `VerifierB/out-vis2/vis2-r.txt` (`cmp`).

Where I reran one of the verifier's probes, I compared its output with the verifier's log, either line by line or as sets of "VBR" lines (md5 of the sorted lines). Every one is identical:

- `r515CoefficientFloorZero`, `r515GridStep` and `r526TempogramFloorZero`, which ran under value 0;
- the `VerifierB612Reference` probes listed above;
- `out-612e.txt` and `out-612ties.txt`, regenerated from fresh data (`cmp`).

## 1. The blocking findings

For each finding I read the rule in the specification and searched `Docs/Process/changes/` (CR-001 … CR-041). The files each finding names equal the main tree (see above). Every finding in the table was reproduced by my own run. The rules and change requests behind each verdict are in the notes after the table.

| Finding | Packages | Verdict | Severity | Evidence (my runs) |
|---|---|---|---|---|
| B-48 | WP-514 | confirmed | blocking | **Mutants** (`schemata/mutants/summary.tsv`), each run over `CorrelationTests` and `ConvolutionTests`:<br>• control (value 0): 28 tests pass;<br>• **5149** (`denominator >= floor`): 28 tests pass, exit 0;<br>• positive control 5150: killed (`silenceGivesZeros()`, and `anOperandThatIsZeroEverywhereGivesZerosAndNoTransform` for all four strategies), so the switch reaches the test process.<br>**Witness** (my `aud514SilenceAtFloorZero`): `.coefficient` of 230 values of silence.<br>• Value 0: 230 zeros of 230 at floors +0, −0 and 1e-20, every strategy.<br>• Under 5149: NaN 230 of 230 at ±0, every strategy.<br>The verifier's `r514r515GridFloor` agrees: "silence: NONFINITE n=230 NaN=230" under 5149, "finite … NaN=0" under 0.<br>**Rule:** the row's check "silence gives zeros" passes with the floor comparison broken. |
| B-43 | WP-515 | confirmed | blocking | **Verifier's `r515CoefficientFloorZero`**, value 0, identical to its log:<br>• k = 67: 252 of 256 not finite (+∞ 135, −∞ 117), with energy 1.1e-39 > floor 0;<br>• k = 76: NaN 242;<br>• k = 78: all zeros, deviation 1.0;<br>• an impulse of 2⁻⁶⁵ gives lags [1, nan, nan, nan].<br>**Verifier's `r515GridStep`** at floor +0 on 2⁻⁷⁰·noise: NaN 6, +∞ 1 854, −∞ 1 983 of 3 904.<br>**My `aud515CoefficientScale`** (tree as received, 7 frames, 448 values):<br>• k ≤ 66: within 2.3e-7;<br>• k = 67: +∞ 220, −∞ 221;<br>• k = 76: NaN 425;<br>• k ≥ 78: 448 zeros where the coefficients are those of k = 0. |
| B-7 | WP-516 | confirmed | blocking | `Convolve.swift`:<br>• :69–70, on the type: "An immutable value, usable on any thread. `lower(_:)` runs on the control context and may allocate."<br>• :79–85, on the initialiser: "Usable on any thread." and its parameters, with nothing on allocation.<br>The type's allocation sentence speaks of `lower(_:)` only, so it covers no other member, even under CR-033. I reran `vis2_r.py` and got the same listing. |
| B-2 of WP-432c | WP-516 (WP-432c, WP-434) | confirmed | blocking | **Verifier's `r516StageAgainstOneShot` and `r516DirectPartialSums`** (tree as received), identical to its logs: 4 094 of 4 096 differ; stage[100] +∞, one-shot 2.5521175e38.<br>**My `aud516StageAtTheTop`**: `Convolve(kernel: [-1, 1, 1])` on 2 048 samples of 0.75·gFM.<br>• `.direct` and `.automatic`: +∞ at 2 046 of 2 048 samples; 2 046 differ from `DSP.convolve` by more than 1e-6·gFM.<br>• `.partitioned`: 0 differ.<br>The true value 2.5521176e38 lies inside the range, so CR-040 item 1's note ("return ±∞ where their true output exceeds the range") misdescribes the code. |
| B-9 | WP-525 | confirmed | blocking | `OnsetStrength.swift`:<br>• :34–35, on the type: "An immutable value, usable on any thread; `lower(_:)` runs on the control context and may allocate."<br>• :47–49, on the initialiser: it says only what the initialiser does, with no context and no allocation.<br>The allocation half is missing, as in B-7. `vis2_r.py` rerun: identical. |
| B-45 | WP-525 | confirmed | blocking | `OnsetStrengthNode.swift:76–79` and `:82–85` are pure-Swift loops over bands with no call inside, and are not annotated. `perf-annotated.txt` lists only `meanOfRises` for this file. My recompile (`perf-compile.out`) shows the attributes are enforced and accept the loop:<br>• `OnsetReflectLeaf` (the two loops as a leaf): built at -O and -Onone;<br>• the control `AllocatingLeaf`: refused at both ("reference counting"). |
| B-44 | WP-526 | confirmed | blocking | **Verifier's `r526TempogramFloorZero`**, value 0, identical to its log. The transform at floor 0:<br>• k = 66: NaN 3, +∞ 20, −∞ 21 of 44 (energy 1.6e-39);<br>• k = 76: NaN 44;<br>• k = 80: zeros where the rows reach 0.1309.<br>The step at floor 0:<br>• k = 66: NaN 3 259, +∞ 18 505, −∞ 20 520 of 42 284;<br>• k = 74: NaN 41 151.<br>**My `aud526TempogramScale`** (537 columns, 23 628 values):<br>• k = 66: NaN 1 860, +∞ 9 850, −∞ 11 918;<br>• k = 74: NaN 23 298;<br>• k ≥ 76: all 0 where the largest row of k = 0 is 0.2515. |
| B-46 | WP-526 | confirmed | blocking | `TempogramNodes.swift:175–178` is a pure-Swift loop over the rows, with no call inside. It is not annotated, and `perf-annotated.txt` has 0 `TempogramNodes` entries. `TempogramRowsLeaf` built at -O and -Onone. |
| B-47 | WP-529 | confirmed | blocking | `MedianKernels.swift:163–167` is a pure-Swift loop that writes the reflected edges. Its one call, to `reflectedIndex`, is static and `@inline(__always)`, which E-05 accepts. It is not annotated, and `perf-annotated.txt` has 0 `MedianKernels` entries. `FrequencyReflectLeaf`, with the same helper, built at -O and -Onone. |
| B-39 of WP-118 | WP-532 (WP-118) | confirmed | blocking | **Verifier's `r532ScaledWindow`** (tree as received), identical to its log: at c = 1e38 not finite at 7 488 of 7 488.<br>**My `aud532ScaledWindow`**: the HPSS recipe with c·Hann on noise of peak 1, at c = 1e38:<br>• NaN in 17 856 of 18 432 component values;<br>• NaN in 5 952 of 6 144 sums.<br>WIN-3 admits the window: its samples are finite and not zero everywhere. CR-040 item 1's caveat promises a finite resynthesis even for a spectrum beyond the range. |
| B-40 of WP-118 | WP-532 (WP-118) | confirmed | blocking | **Verifier's `r532ScaledWindow`**, identical to its log:<br>• c = 1.8e19, 1e20, 1e30: SNR 0 dB, 7 488 zeros;<br>• c = 1e18: 140.17 dB.<br>**My probe:**<br>• c = 1.8e19, 1e20, 1e30: all 18 432 component values 0, where 5 952 of 6 144 sums are not 0 at c = 1;<br>• c = 1e18: none off the c = 1 components by more than 1e-5.<br>The true output is the signal, whose samples are normal floats. |
| B-22 of WP-504 | WP-532 (WP-504) | confirmed | blocking | `Framer.swift:117–121` is a per-sample pure-Swift loop. It is not annotated, and `perf-annotated.txt` has 0 `Framer` entries. `FramerReflectLeaf` built at -O and -Onone. This is the same verdict as audit-m5ar-B. |
| B-23 of WP-505 | WP-532 (WP-505) | confirmed | blocking | `OverlapAdder.swift:88–93` is the normalising loop. It is not annotated, and `perf-annotated.txt` has 0 `OverlapAdder` entries. `OverlapAddLeaf` built at -O and -Onone. This is the same verdict as audit-m5ar-B. |
| B-49 | WP-539 | confirmed | blocking | **Mutants**, over `InversionTests` and `DecimateInversionTests`:<br>• control: 40 tests pass;<br>• **5395** (`2 + rho` → `1 + rho`): 40 tests pass, exit 0;<br>• positive control 5396: killed at `InversionTests.swift:583`, `relative <= predicted` on "transition-band".<br>**Witnesses under 5395:**<br>• verifier's: subsample-2 step predicted 0.3588, measured 0.5000, ratio 1.394, "BOUND FAILS";<br>• mine: subsample-2 click predicted 0.6004, measured 0.6279, ratio 1.046, "BOUND FAILS".<br>Under value 0, every ratio is below 1 (step 0.782, click 0.571). |
| B-50 | WP-539 | confirmed | blocking | **5397** (the whole signal's peak for the compared range's): 40 tests pass, exit 0.<br>**Witnesses under 5397:**<br>• verifier's: pulse-then-tone predicted 0.0726, measured 1.998, ratio 27.5;<br>• mine: a half sine of peak 50 over the first 256 samples, then a tone of 0.5 at 0.31 cycles per sample. It predicted 0.0639, measured 2.000, ratio 31.3.<br>Under 0 the ratios are 0.248 and 0.313. |
| B-51 | WP-539 | confirmed | blocking | **Verifier's `r539Silence`**, identical to its log.<br>**My `aud539Silence`**, on 4 096 zeros:<br>• `ofSubsampling` by 2: predicted 1.2806e-5;<br>• `ofUpsampling` by 2: predicted 0;<br>• `Subsample(by: 3)`: predicted 1.3913e-5;<br>• `Decimate(by: 2)`: predicted 1.2806e-5.<br>Every measured relative error is 0 (SNR +∞, largest error 0). CR-040 item 8 says +∞ for both, so it misdescribes the code. |
| B-52 | WP-539 | confirmed | blocking | **Verifier's `r539LatencyWindow`**, identical to its log. Rates refused, naming `latency`, up to:<br>• 2.8925960160593618e-307 for subsampling by 2;<br>• 2.314e-306 by 16;<br>• 5.785e-307 for `Decimate` by 2;<br>• 4.628e-306 by 16.<br>**My `aud539TinyRates`:**<br>• 1e-307 and 2.8e-307: refused by both forms ("the stage leaves a delay of inf s, which is not a finite time");<br>• 2.9e-307: subsampling is made, `Decimate` refused;<br>• 1e-306: both made.<br>Every Throws list admits these rates, and no entry has an argument `latency`. |
| B-53 | WP-612, WP-530 | confirmed | blocking | **Regenerated data:** `r612ReferenceEnds` wrote fresh data, and both scripts reproduced `out-612e.txt` and `out-612ties.txt` byte for byte. That covers:<br>• the first power past 1e-6: 48 near ties, 64 for noise;<br>• 0.99742794 against ½ at 1e8;<br>• at gFM, 200 of the 769 ties give 1 and 1.<br>**My `aud612Ties`:**<br>• `vDSP_vdiv(x, x)` is below 1 for 25 921 of 100 000 values in [0.5, 1), and never above.<br>• Tie H = P = 0.5004039, each mask: 0.5000007 at power 48, 0.50097656 at 65 536, 0.99742794 at 1e8, and 1 (sum 2) at gFM.<br>• CPU and GPU agree. Ties of 0.5 and 0.7 give ½ at every power. |
| B-54 | WP-612 | confirmed | blocking | **Verifier's `r612KernelEnds`**, identical to its log.<br>**My `aud612OddKernels`**, both entries:<br>• 255 × 3: accepted;<br>• 257 × 3, 3 × 257 and 1001 × 3: refused, naming `timeKernel` or `frequencyKernel`, with "a median is taken over an odd number of values from 1 to 255, not 257".<br>The entries document "odd" only (`OfflineSeparation.swift:26–27`), their Throws list says "a kernel that is not odd" (`:43–47`), and §6.10 says "Kernels are odd". |

### Notes: the rule read and the change requests searched

**B-48.**
- The rules:
  - §11.5 T (line 1799): "Every acceptance check exists as a test and fails when the implementation is broken".
  - The row of WP-514: "Golden; silence gives zeros".
  - §6.7 (line 1235): "A `.coefficient` normalisation whose denominator is below the floor gives zeros (NUM-1)".
  - `Correlation.swift:13`: "Where the denominator does not exceed the floor, every value is 0".
- The brief's lens-T rule makes a check that still passes with the implementation broken blocking.
- The mutant is not equivalent: it turns silence at floor ±0 into NaN.
- No change request covers it.

**B-43, B-44.**
- The rules:
  - NUM-1 (line 1005).
  - §6.7 (line 1235).
  - The documented rule of the step: `Autocorrelation.swift:24–25`, and `Tempogram.swift:52–53` for the tempogram.
- Floor 0 is documented as valid (`Autocorrelation.swift:48–50` and the guard at `:111`; `Tempogram.swift:58–60`).
- CR-040 item 1 names WP-515 and WP-526: "Where its arithmetic would leave the range of single precision, it computes … on a frame, times a power of two, and scales the result back". The code does not keep it:
  - `WienerKhinchin.swift:66–72` scales only a large frame;
  - `AutocorrelationNode.swift:103–110` and `TempogramNodes.swift:169–173` divide by the single-precision energy at lag 0.
- No change request describes the deviation.

**B-7, B-9.**
- VIS-2 (line 961) has two halves.
- Rule 1 of the first wave makes the allocation half blocking. A statement on the type counts only when it says it covers the members.
- CR-033 (Proposed): "A type's statement of context and allocation covers its members". Neither type states allocation except for `lower(_:)`, so neither initialiser is covered, as written or as proposed.

**B-2 of WP-432c.**
- The rules: NUM-1, and the row's "≡ one-shot convolution".
- CR-040 item 1's note on the M2 kernels is the only change request on the point, and it misdescribes the code: here the true output is inside the range and +∞ comes back.
- The same verdict as audit-m4br-B.

**B-39, B-40 of WP-118.**
- The rules: NUM-1; WIN-3 (line 1189); the row's "SNR ≥ 100 dB"; and §6.10's reconstruction at SNR ≥ 100 dB.
- CR-040 item 1 says the scaling "changes no value that single precision holds as a normal number". Its caveat covers only a spectrum beyond single precision, and promises a finite resynthesis even then. No other change request applies.
- The same verdict as audit-m1r-B.

**B-45, B-46, B-47, B-22 of WP-504, B-23 of WP-505.**
- The rules: RT-7, layer 2 (line 708), "`@_noAllocation @_noLocks` on pure-Swift leaf loops"; E-05 (line 156), under which the attributes accept static calls and reject external C calls.
- I compared each fixture with the loop it copies, and each is the loop as written in the source.
- CR-002, CR-025 and CR-032 mention RT-7 for other matters (layer 3 in Debug, EXT-3, the test product). No change request exempts these loops.
- The same verdict as audit-m5ar-B gave B-22 and B-23.

**B-49, B-50.**
- The bound comes from CR-040 item 9, which names WP-539 and amends §6.13: "The predicted error bounds the largest error of the round trip relative to the peak of the signal". The `Subsample`/`Decimate` row counts "the band lost with its alias".
- The row of WP-539 itself reads "A band-limited fixture passes; an aliasing fixture fails within 1 dB". The bound is therefore an acceptance statement of §6.13 as amended, not of the row's own words.
- The package checks it with the expectation `relative <= predicted` in `theRateReportsBoundWhatTheyMeasure(fixture:)`.
- Under the brief's lens-T rule (the unit is the expectation; a check that still passes with the implementation broken is blocking), a mutant that breaks the bound and survives is blocking. My witnesses show that both mutants break it, so neither is equivalent.

**B-51.**
- CR-040 item 8 (INV-5): "A relative error, measured or predicted, held against a signal that is zero everywhere is +∞". The code returns 0 measured, and a finite or zero prediction.
- The code follows its own documentation of `relativeError` (`InversionReport.swift:87–91`: 0 when the original and the error are both zero everywhere). `predictedError`'s "+∞ … or a signal held against its own silence" (`:161–166`) can be read either way, so the finding rests on item 8.
- A change request that misdescribes the code is blocking by the duty's own rule. CR-VB-539-1 (`WP-539-B.md`, FIX-4) proposes wording that describes the code. It is not filed under `Docs/Process/changes/` and waits for the owner.

**B-52.**
- Rule 3 of the fifth wave: valid input that is refused is blocking.
- The Throws lists refuse only a rate that is not positive and finite, or that leaves no Nyquist frequency:
  - `RateInversions.swift:39–41` and `:87–88`;
  - `DecimateInversion.swift:49–51`;
  - `InversionReport.swift:309–311`.
- `RateReport.check` (`RateInversions.swift:229–240`) admits these rates. The refusal comes from `PlanCompiler.swift:272–275`.
- CR-024 item 11 ("A stage leaves a positive, finite rate and a finite latency behind it, or is refused where the pipeline is lowered") describes the compiler, not these entries. Rule 2 of the fifth wave says "A function the item does not name is not covered by it", and the entries do not document the bound.

**B-53.**
- The rules:
  - §6.10 (lines 1260–1267): M_H = H^p/(H^p+(m_H·P)^p), and the components reconstruct the input.
  - `MaskStrategy.swift:68–71`: the two masks add up to 1 with margins of 1.
  - `MaskStrategy.swift:108–111`: ½ to each side at a tie.
  - `OfflineSeparation.swift:62–63`.
  - `Docs/Numerics/separation-masks.md:20`.
- The power's documented range runs to `Float.greatestFiniteMagnitude` (`MaskStrategy.swift:80–81`).
- None of CR-040's items covers the loss: item 2 admits the power's range, item 4 concerns the mask function, item 12 the floor. Neither does any other change request.
- The result is wrong within the documented range.

**B-54.**
- Rule 3: valid input refused.
- CR-040 item 7 states the bound "from 1 to 255" for "An offline median filter", and bounds "The offline separation" only in its bins (2²⁴). Rule 2 says "A function the item does not name is not covered by it".
- The counter-reading: the refusal is typed, names the right argument and gives the true reason, so the defect would be one of documentation. Rule 3 makes such a refusal a pass only "at a bound the documentation states", and these entries' documentation does not state it. The finding stands as blocking.

## 2. The reports against §12 and the lenses

All 15 packages have a report in `Docs/Process/reports/`: WP-513 … WP-516, WP-525 … WP-527, WP-529, WP-530, WP-531a, WP-531b, WP-532, WP-539, WP-541 and WP-612. I read each row of §12 (lines 2090–2120 and 2140) against its report.

### Gaps

1. **WP-530 (R), pass: the verdict is not reconciled with B-53.**
   - `WP-530-B.md:59` says that B-53 "lies in this package's `SoftMaskFunction` (`MaskStrategy.swift:173–188`)", and then calls B-53 "outside lens R", so that it "does not change this report's verdict".
   - B-53 lists WP-530 among its packages, and it is a wrong result in this package's code, within the documented range. §11.6 makes "a result is wrong" blocking, and rule 1 of the first wave says a violated rule is blocking "whatever lens you hold".
   - The same verifier, under the same lens R, carried wrong results as blocking in WP-516 (B-2 of WP-432c) and WP-532 (B-39 and B-40 of WP-118).
   - The row's own tolerance is lost within the range too. On the near-tie data (`out-612e.txt`), the soft masks are within 1.1·10⁻⁴ of their definition at power 4 096, and 1.68·10⁻³ off at 65 536, against the row's 10⁻³.
   - The fixtures' check itself passes (spot check below). It is the verdict that has no support.
2. **WP-531a (R), pass: the same refusal is graded two ways.**
   - `WP-531a-B.md:28` lists the step's refusal of a kernel of 257 among the correct refusals ("Refusals name the argument with the true reason").
   - The step documents only "odd" (`HarmonicPercussive.swift:17`, `:59`, `:61`). `WP-612-B.md` grades the identical refusal, from the same guard `HarmonicPercussive.check` (`:126–128`), blocking as B-54, and adds that the step's entries "were not run under this lens".
   - The first wave's rule 1 forbids this: "Do not grade the same omission blocking in one package and non-blocking in another".
   - B-54 is confirmed above. WP-531a's pass therefore rests on a grading the verifier itself contradicts, and the step needs B-54's verdict as well. The recipe `HPSS` (WP-532) hands its kernels to the step and states no bound of its own.
3. **WP-527 (R), pass: it rests on grading B-NB10 non-blocking.**
   - My run of `r526TempogramFloorZero` at value 0 shows the Fourier tempogram of the curve × 2⁻⁸⁰ is 0 in all 10 571 values ("step fourier k 80: … maxFinite=0.0").
   - The true largest value, 3.7561622·2⁻⁸⁰ ≈ 3.1·10⁻²⁴, is a normal float. At k = 74 the largest value is 1.4 % high.
   - Kind 1 of the fourth wave names "NaN, ±∞ or 0 comes back" for a finite true result as the NUM-1 finding.
   - CR-040 item 1 names WP-527 and promises a scaling that "changes no value that single precision holds as a normal number".
   - The verifier grades the same outcome, zeros where the true output is a normal float, blocking in B-40 of WP-118, B-43 and B-44.
   - The grounds given for B-NB10 (finite values, an absolute error below 10⁻²⁰, an output that is not normalised) are not ones §11.6 or the brief admits. The first wave's rule 1 forbids grading the same omission blocking in one package and non-blocking in another.
4. **WP-531b (R), pass, minor: no benchmark of the package's own path.**
   - Lens R asks that "A benchmark is recorded". `WP-531b-B.md:46` and `:64` record the causal live step and the offline separation.
   - They state that "no row runs the live step centred, and none is needed", by an argument from the code.
   - The centred live step, which is this package's path, has no recorded benchmark.

### What the reports do carry

The other duties are stated and supported:
- STG-1 tables for the step packages;
- RT-7 inventories of the loops, with compile fixtures and a control;
- allocation audits with planted allocations;
- benchmarks;
- the mutated line and the test that failed, per expectation, for the T packages, with COV-3 per file;
- the edge-case table where lens N was held (WP-612, a row without ALG).

The RT-2 evidence on other threads is measured on the simulator only, and every report says so.

### Observations (not gaps)

- B-43's evidence names "window 64, hop 16" for `r515CoefficientFloorZero`. That probe uses hop 64 (`VerifierBReProbes.swift:167`: 4 frames, 256 values); hop 16 is `r515GridStep` (`:293–295`). The results are unaffected.
- The reproductions of B-43 and B-44, as written, copy `VerifierBReProbes.swift` into the tree as received.
  - That file calls `ztd_vb_thread_count()` at its lines 861 and 867. Only the schemata's C helper (`VerifierB/mutants-src/Sources/CZTronDSP/ztd_vb_mutant.c`) declares it, and `Sources` has no reference to it. By reading, then, the build would fail as written.
  - I ran those probes on the schemata build at value 0, which is the code as received.
- `vis2_r.py` marks `Convolve.init` and `OnsetStrength.init` as fine by keyword. B-7 and B-9 rest on the verifier's reading by hand, which mine agrees with.

## 3. Spot checks of pass verdicts

I picked the five pass verdicts whose evidence rests most on runs I could repeat. Each was run on the tree as received, rebuilt after the schemata were removed (`schemata/build-final.out`, exit 0), with `Scripts/xc.sh test-only` in Debug. Outputs are in `schemata/spot-*.out` and `spot-*.log`.

| Package | What I ran | Result | Against the report |
|---|---|---|---|
| WP-527 (R) | `ZTronDSPAnalysisTests/TempogramTests` | 16 tests pass, exit 0:<br>• least frame-wise cosine similarity 0.99999999997 or more, against a tolerance of 0.99;<br>• largest difference at most 6.4·10⁻⁷ of the largest value;<br>• `silenceAndACurveThatDoesNotMoveGiveZeros()` and `theNodesRunWithoutAllocating()` pass. | Agrees with its acceptance rows; its pass rests on B-NB10 (gap 3) |
| WP-530 (R) | `ZTronDSPAnalysisTests/SeparationMaskTests` | 15 tests pass:<br>• soft masks within 5.507·10⁻⁵ (speech, 17 and 31), 1.407·10⁻⁵ (music, 31 and 31) and 7.45·10⁻⁶ (music with margins) of the reference;<br>• hard masks agree on 100.0 % of 85 454 bins. | The same figures as `WP-530-B.md:24–25` (5.51·10⁻⁵, 1.41·10⁻⁵, 7.45·10⁻⁶, 100 %) |
| WP-531a (R) | `ZTronDSPAnalysisTests/HarmonicPercussiveTests` | 16 tests in 2 suites pass: 69 (speech, 17 and 17) and 56 (music, 31 and 31) interior frames of 513 bins equal the offline medians exactly. | The same as `WP-531a-B.md:24` |
| WP-531b (R) | the same run, plus `HPSSTests/theLatencyIsOneFrameLessAHopPlusTheLookAhead()` | The centred step equals the offline separation exactly on 71, 84 and 77 frames of 513 bins. `theLookAheadIsLatencyAndFramesKeepTheirTimes()` and the recipe's latency test pass. | The same as `WP-531b-B.md:24–25` |
| WP-541 (T) | `ZTronDSPAnalysisTests/FullAnalysisAuditTests`, `FullAnalysisRetirementTests` | 3 tests pass: "10 000 blocks of 512 frames … 0 allocation(s) of 0 byte(s), 0 deallocation(s)". The paced run and the retirement test pass. | The same as `WP-541-B.md:26` |

Every acceptance figure I reran matches the report. I ran Debug only; the verifier also ran Release.

## 4. Restoring and clean-up

- **The checks:** the files `pristine/before.txt`, `pristine/after.txt`, `schemata/before.txt`, `schemata/restored.txt` and `schemata/after.txt` each read `pristine-sources=0 pristine-tests=0 owner-sources=0 owner-tests=0 git-porcelain-lines=0`. The checks behind those values:
  - `diff -rq` of `Sources` and `Tests` against `.build/pristine`;
  - the same against the main tree;
  - `git status --porcelain -- Sources Tests`.
- **The package:** no file of it is left changed, and the main tree and the simulator `ztdsp-27-vm5bra` were not touched.
- **What follows this file:**
  - the rsync of `Docs/Process/reports/` and `VerifierB/` to `worktrees/v-m5br-b/`;
  - `xcrun simctl shutdown ztdsp-27-vm5brb`;
  - the removal of `.build`.

  Their outcome is in the structured result of this audit, not in this file.
