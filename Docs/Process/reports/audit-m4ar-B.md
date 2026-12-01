# Audit of Verifier B — re-verification of milestone M4, first half, after fix cycle 1 (WP-401 … WP-421, WP-428a, WP-429, WP-430)

| Field | Value |
|---|---|
| Audited | Verifier B's re-verification of the 25 packages: `Docs/Process/reports/WP-<id>-B.md` and `VerifierB/` |
| Auditor | Claude (agent). Took no part in the verification or the fix cycle. Read nothing Verifier A wrote (no other `v-…` folder, no `WP-4*-A.md`, no `audit-m4a-A.md`) |
| Revision | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c") |
| Simulator | `ztdsp-27-vm4arb` only |
| Date | 2026-12-01 |
| Result | Of the eleven blocking findings, ten are **confirmed, blocking** (B-1, B-2, B-4 … B-11). B-3 is **confirmed in part, blocking**: its +∞ for a valid scheme stands; its claim that the swapped scheme (40 dB, 1 dB) must throw does not. Every finding that a run can show I reproduced myself; B-5 … B-9 by the git log, greps, scan and reading the verifier names. No gap of the three kinds this audit looks for (§2). Five spot checks of `pass` verdicts: the acceptance tests of all five pass; for WP-417 a one-line change of the elliptic order formula passes every test (§3), so under brief item 3 that `pass` does not hold |

## 1. Blocking findings (duty 1)

| Finding | Packages | Verdict | Severity (§11.6) | Reproduced by the auditor | Evidence (details below) |
|---|---|---|---|---|---|
| B-1 — `Polynomial` evaluation, product and construction from roots leave the range | WP-401 | **confirmed** | **blocking**: NUM-1 | yes | `x²−3x+2` at 1e200 → `inf`. At `Complex(1e200, 1e200)` → `(nan, inf)`, although the true real part, −3e200 + 2, is finite. `Polynomial(realRoots: [1e200, 1e200])` → `[1.0, -2e+200, inf]`. `[1e200, 1]·[1e200, 1]` → `[inf, 2e+200, 1.0]`. The verifier's `polynomialEntries`: exit 65 with 20 issues, same as its record |
| B-2 — the closed forms (degree 1 and 2) return roots beyond the range; `TransferFunction` hands them on | WP-402, 403, 428a | **confirmed** | **blocking**: NUM-1 | yes | Roots of `[1e-200, 1e200]` → `[(-inf, 0)]`; of `[1e-200, 1e200, 1]` → `[(-inf, 0), (-1e-200, 0)]`; of `[5e-324, 1, 1]` → `[(-inf, 0), (-1, 0)]`. Degree 3 is refused. TF `zeros` → `[(-inf, 0)]`. `zeroPoleGain()` returns zeros `[(-inf, 0)]` with `isFinite` false. Analog TF `poles` → `[(-inf, 0), (-1e-200, 0)]` |
| B-3 — Butterworth order: the power ratio `pow(10, x) − 1` | WP-415 | **confirmed in part** | **blocking**: NUM-1 | yes | At 1e-17 dB / 40 dB, `fractionalOrder` → `inf` and `naturalFrequency(order: 4)` → `inf`. Finite values exist: 35.94 and 160.22. `minimumOrder` refuses the scheme with "no finite order meets this scheme". **Refuted**: the swapped scheme (40 dB, 1 dB) gives a finite −7.618, and every order meets it, so the `Throws` clause does not apply |
| B-4 — Chebyshev I and II order: the same ratio, and `acosh` below 1 | WP-416 | **confirmed** | **blocking**: NUM-1 | yes | At (40 dB, 1 dB): `nan` from Chebyshev I `fractionalOrder`, and from Chebyshev II `fractionalOrder` and `naturalFrequency`. At (1e-17 dB, 40 dB): `inf` from both `fractionalOrder` and from Chebyshev II's `naturalFrequency`; 19.44 and 301.26 are right. `orderEntries`: 27 issues |
| B-5 — five members of `SecondOrderSections` made throwing without a change request | WP-403 | **confirmed** | **blocking**: VIS-3; public API changed without a change request | yes (git log, grep) | The digest gains `throws(DSPError)` on all five in "Checkpoint: fix-m4a". No change request names them (grep exit 1). The record says "No new change request was filed". The outside package had to add `try` |
| B-6 — `CompanionQRRootFinder.init()` and `.companionQR` state no allocation | WP-402 | **confirmed** | **blocking**: VIS-2 | yes (reading, scan) | PolynomialRootFinder.swift:100–101 and :205–207 say "Usable on any thread." only. The statements that could cover them are scoped to finding roots |
| B-7 — `ZeroPoleGain.init`, `relativeDegree`, `isFinite`; `SecondOrderSections.init` | WP-403 | **confirmed** | **blocking**: VIS-2 | yes (reading, scan) | ZeroPoleGain.swift:27–28, :35–37, :39–40; SecondOrderSections.swift:146–147. Each type's statement covers "its analysis" only |
| B-8 — the `FilterFamily` requirements `orderStrategy` and `fitted`, the default `orderStrategy` and four witnesses | WP-418a | **confirmed** | **blocking**: VIS-2 | yes (reading, scan) | FilterFamily.swift:28–31, :33–37, :41–42, :63–64, :86–87, :118–119, :153–154. The protocol says only "Designing allocates" |
| B-9 — the `LTISystem` requirement `domain` | WP-428a | **confirmed** | **blocking**: VIS-2 | yes (reading) | LTISystem.swift:68–70. The protocol's clause covers "the analysis" |
| B-10 — `TransferFunction` reports the largest finite magnitude away from any pole | WP-429 | **confirmed** | **blocking**: a result is wrong; LTISystem.swift:61–63 | yes | High-pass at 1e155 and 1e200 rad/s: \|H\| = 1.7976931348623157e+308. The zero-pole form and the closed form give 1.0, and the poles are at −0.7071 ± 0.7071j. Digital, v = 1e308: 1.797e308 at 0 rad/sample, where 4/3 is right |
| B-11 — `TransferFunction` reports the group delay `nil` where it is defined, and 0.8 for 0.3 | WP-430 | **confirmed** | **blocking**: a result is wrong; LTISystem.swift:63 | yes | High-pass at 1e155 and 1e200: `nil`; the zero-pole form gives 1.41421356237313e-310 and 0.0. Digital, v = 1e308: `[nil, 0.8]`, where the zero-pole form gives `[0.16666666666666663, 0.30000000000000004]`. v = gfm: `[nil, nil]` |

### How the reproductions were run

**Sources are pristine.**
- Before anything ran, I compared the checkout with `/Users/admin/Documents/ZTronDSP`:
  - `diff -r` of `Sources/`, `Tests/`, `Scripts/`, `Docs/API/`, `Docs/Specification/`, `Docs/Process/changes/` and `ExternalParity/` (without `.build` and `.swiftpm`);
  - `cmp Package.swift`.

  No difference anywhere.
- `Sources/` and `Tests/` also equal the verifier's `.build/pristine`. `git status` shows only the ledger, the 25 reports and the untracked `VerifierB/`.

**Build.**
- One build, into a derived-data folder of my own: `ZTD_DEVICE=ztdsp-27-vm4arb ZTD_DERIVED=$ROOT/.build/xcode-audit ZTD_XCARGS="-only-testing:ZTronDSPDesignTests -only-testing:ZTronDSPCoreTests" Scripts/xc.sh build`.
- Two files were copied into `Tests/ZTronDSPDesignTests/` for the runs:
  - the verifier's `VerifierB/probes/VerifierBExtremeProbes.swift` (a `cmp`-identical copy);
  - my own `AuditBReproductions.swift` (Appendix A).
- Result: TEST BUILD SUCCEEDED.

**Runs.** Each test ran in a process of its own: `Scripts/xc.sh test-only "ZTronDSPDesignTests/<Suite>/<test>()"`, with the same device and derived data.
- The verifier's eleven probe tests gave exactly the results recorded in `VerifierB/probe-results/*.probes.txt`:

  | Probe test | Exit | Issues | Probes | Refused | Finite | Not finite |
  |---|---|---|---|---|---|---|
  | `polynomialEntries` | 65 | 20 | 150 | 6 | 88 | 56 |
  | `rootFinderEntries` | 65 | 2 | 162 | 57 | 103 | 2 |
  | `representationEntries` | 65 | 2 | 260 | 88 | 170 | 2 |
  | `prototypeEntries` | 0 | 0 | 183 | 165 | 18 | 0 |
  | `bilinearEntries` | 0 | 0 | 80 | 52 | 28 | 0 |
  | `orderEntries` | 65 | 27 | 704 | 557 | 120 | 27 |
  | `cookbookEntries` | 0 | 0 | 120 | 93 | 27 | 0 |
  | `responseEntries` | 65 | 2 | 530 | 138 | 384 | 8 |
  | `ordinaryInputBeyondRange` | 65 | 17 | 26 | 2 | 7 | 17 |
  | `transferFunctionResponseBeyondRange` | 65 | 6 | 11 lines | — | — | — |
  | `transferFunctionGroupDelayBeyondRange` | 65 | 6 | 8 lines | — | — | — |

  For each of the eleven tests, the set of `PROBE` lines (deduplicated, in order) has the same SHA as the verifier's `.all-probes.txt`.
- My four tests state each claim of a finding as an `#expect`, so a test that passes means the claim was reproduced. The four are `b1PolynomialBeyondRange`, `b2RootsBeyondRange`, `b3b4OrderStrategies` and `b10b11TransferFunctionBeyondRange`. All four passed (exit 0). The `AUDIT` lines they printed are quoted below.

**Afterwards.**
- The two files were removed.
- `Sources/` and `Tests/` are identical to `.build/pristine` and to the main tree (`diff -r`, exit 0).

### B-1 (WP-401): confirmed, blocking

- **Rule.** NUM-1 (§6.1, line 1005): "No NaN, no infinity. Every division states its result for a zero or sub-floor denominator, …". Brief item 6 adds "NUM-1 no NaN and no infinity out".
- **Change requests.** None covers `Polynomial`. A grep of CR-001 … CR-041 for `Horner`, `evaluate(at`, "beyond the range" and `greatestFiniteMagnitude` matches CR-013, 014, 018, 038, 040 and 041, all on other subjects:
  - CR-014 item 7 is the root polish in double-double;
  - CR-040 item 1 (Proposed) concerns results beyond single precision in the analysis target.
- **Reproduction.** My `b1PolynomialBeyondRange` passed; its values are in the table. The verifier's `polynomialEntries` and `ordinaryInputBeyondRange` give the same values as its report.
- **One point the finding understates.** At `Complex(1e200, 1e200)` the true real part, −3e200 + 2, lies well inside the range. Yet `evaluate(at: Complex)` returns NaN for it: Polynomial.swift:80, `real·z.real − imaginary·z.imaginary`, is ∞ − ∞.
  - So this is a wrong result whatever value one chooses to return beyond the range.
  - The fix cycle applied NUM-1 to the other forms ("a value that no double holds is refused, never returned as NaN or infinity", SecondOrderSections.swift:30–31), but not to this one.

### B-2 (WP-402, 403, 428a): confirmed, blocking

- **Rule.** NUM-1, second sentence: a division by a zero or sub-floor denominator states its result. Two places divide by a leading coefficient of 5e-324 or 1e-200 and return ±∞ without stating anything:
  - degree 1: `-coefficients[1] / coefficients[0]` (PolynomialRootFinder.swift:141);
  - degree 2: `q / a` (QuadraticRoots.swift:36, reached from PolynomialRootFinder.swift:143).

  At degree 3 and above, the companion path refuses the same case (:159–161).
- **Change requests.** None covers the root finder or `TransferFunction`.
  - CR-038 item 8 (Proposed, M4b) refuses a zero or a pole beyond the range for a difference equation only.
  - The M4b record says "Mine: unchecked roots … I did not run that case on `TransferFunction` itself" (fix-cycle-1-WP-418c-440.md:991–994).
- **Reproduction.** My `b2RootsBeyondRange` passed; its values are in the table. Degree 3 is refused: "Invalid parameter polynomial: the coefficients are too far apart in size to be divided by the leading one".
  - `TransferFunction.zeroPoleGain()` returns a value whose own `isFinite` is false, a value that `ZeroPoleGain`'s analysis is documented to refuse (ZeroPoleGain.swift:15).
  - The verifier's `rootFinderEntries`, `representationEntries` and `responseEntries` each reproduced their 2 issues.
- **Attribution.**
  - WP-402: the finder.
  - WP-403: `TransferFunction.zeros`, `poles` and `zeroPoleGain()`.
  - WP-428a: the same values reached through `some LTISystem`, whose documentation promises "Values that do not exist are stated, never NaN".

### B-3 (WP-415): confirmed in part, blocking

**Rule.**
- NUM-1: a division by a zero power ratio states no result, and `log10` has no floor.
- The requirement's documentation: "Throws: `DSPError.invalidParameter` when no order can meet the three values" (FilterOrderStrategy.swift:42).

**Change requests.** None. CR-038 item 8 refuses "a maximum loss whose ripple rounds to zero" in the FIR length search only.

**Confirmed: +∞ for a valid scheme.**
- python3 gives `pow(10, 0.1·1e-17) − 1 = 0.0`.
- Computed with `expm1`, the same scheme at selectivity 2 has the finite order 35.9395 and the natural frequency 160.2223 at order 4.
- My run printed:
  - `ButterworthOrderStrategy().fractionalOrder(selectivity: 2, maximumLoss: 1e-17 dB, minimumAttenuation: 40.0 dB) -> inf`;
  - `naturalFrequency(order: 4, …) -> inf`;
  - for comparison, the elliptic strategy, which uses `expm1`, gives 13.087 for the same scheme.
- Through the composite entry, `minimumOrder(passband: .lowPass(cutoff: 1), stopband: .lowPass(cutoff: 2), maximumLoss: 1e-17 dB, minimumAttenuation: 40 dB, domain: .analog)` is refused: "Invalid parameter stopband: no finite order meets this scheme". That statement is false: order 36 meets the scheme, and the elliptic strategy designs order 14 for it. This is the verifier's B-NB3, which it had by reading only; it is now run.

**Refuted: "A scheme whose loss exceeds its attenuation (40 dB, 1 dB) is not refused … where the protocol says it throws".**
- The requirement throws only "when no order can meet the three values". Every order meets a scheme that allows 40 dB of loss and asks for 1 dB of attenuation. An order-1 Butterworth with its edge at 1 rad/s loses 3.01 dB at 1 rad/s and attenuates 6.99 dB at 2 rad/s (python3).
- The value my run printed, −7.61847981734055, is finite, so NUM-1 is not touched.
- `minimumOrder`, whose documentation does promise this refusal (:76–78), refuses the scheme: "the minimum attenuation (1.0 dB) must exceed the maximum loss (40.0 dB)".
- The elliptic strategy refuses the same scheme in `fractionalOrder` (:342–343). That is a difference between conformers, not a breach by this one.
- At most this is a documentation point, about what a negative fractional order means, and it is non-blocking.

The confirmed part alone keeps B-3 blocking.

### B-4 (WP-416): confirmed, blocking

**Rule.** NUM-1: NaN never leaves an entry, and a division by zero states its result.

**Reproduction.** My `b3b4OrderStrategies` passed. It printed:

| Strategy | Call | Scheme | Result |
|---|---|---|---|
| Chebyshev I | `fractionalOrder` | 40 dB, 1 dB | `nan` |
| Chebyshev II | `fractionalOrder` | 40 dB, 1 dB | `nan` |
| Chebyshev II | `naturalFrequency(order: 4)` | 40 dB, 1 dB | `nan` |
| Chebyshev I | `fractionalOrder` | 1e-17 dB, 40 dB | `inf` |
| Chebyshev II | `fractionalOrder` | 1e-17 dB, 40 dB | `inf` |
| Chebyshev II | `naturalFrequency(order: 4)` | 1e-17 dB, 40 dB | `inf` |

- The NaN is `acosh` of √(0.2589/9999) = 0.00509, which is below 1 (python3).
- For the 1e-17 dB scheme, the right values are 19.4422 and 301.2634 (python3, `expm1`).
- `minimumOrder` refuses the 1e-17 dB scheme with the same false reason as in B-3.
- The swapped scheme is refused by `minimumOrder`. But `fractionalOrder` and `naturalFrequency` are public requirements with public stock witnesses, and NaN may not leave them.

**Change requests.** None.

### B-5 (WP-403): confirmed, blocking

- **Rule.** VIS-3 (§5.11): "The public surface is recorded in a committed API digest (WP-013). Changing it is a change request." Also §11.9, and §11.6: public API changed without a change request.
- **Change requests.** `grep -lE 'SecondOrderSections[^|]*(\.zeros|\.poles|\.gain|stabilityMargin|zeroPoleGain)' Docs/Process/changes/*.md` finds no file (exit 1).
  - The record says "No new change request was filed, so CR-038 stays free. Two existing ones were changed" (fix-cycle-1-WP-401-430.md:1281).
  - Those two are CR-029 and CR-030, and neither is about these members.
- **Reproduction.** I ran the verifier's `git log -p -S'zeroPoleGain() throws(DSPError) -> ZeroPoleGain' -- Docs/API/ZTronDSPDesign.txt`.
  - In the commit "Checkpoint: fix-m4a — check passed (round 0)", the digest lines of `zeros`, `poles`, `gain` and `stabilityMargin` change from `{ get }` to `{ get throws(DSPError) }`, and `zeroPoleGain()` changes from `-> ZeroPoleGain` to `throws(DSPError) -> ZeroPoleGain`.
  - The five lines were added without `throws` in "Initial commit".
- **The change breaks callers' source.**
  - `git log -L117,117:ExternalParity/Sources/ExternalStages/Kernels/ExternalLowPass.swift` shows `let margin = sections.stabilityMargin` → `let margin = try sections.stabilityMargin` in the same checkpoint.
  - In the package, Realization.swift:109 and :250, SystemElements.swift:603 and EqualizerDesign.swift:187 carry the `try`.
- The verifier wrote out the change request in full (FIX-4) in WP-403-B.md.

### B-6 … B-9 (WP-402, 403, 418a, 428a): confirmed, blocking

**Rule.** VIS-2 (§5.11): "Every public symbol is documented with its threading contract: which context may call it, and whether it may allocate". Brief item 1: "a statement on the type that says it covers the members counts".

**Reproduction.**
- I read the cited lines.
- `python3 -I VerifierB/vis2_scan.py --gaps` over ZeroPoleGain.swift, SecondOrderSections.swift, PolynomialRootFinder.swift, FilterFamily.swift and LTISystem.swift reports "90 public declarations, 44 without a comment that states both halves itself". It lists every declaration of B-6, B-7 and B-8. The two requirements of B-8 and the one of B-9 are read in the source, as the verifier says.
- Each comment says "Usable on any thread." and nothing about allocation. The statement that could cover each is scoped:

| Finding | Members (file:line) | The statement that could cover them |
|---|---|---|
| B-6 | `init()` (PolynomialRootFinder.swift:100–101) and `companionQR` (:205–207) | The type: "Finding roots allocates" (:91–92). The protocol: "finding roots allocates" (:8–9) |
| B-7 | ZeroPoleGain.swift:27–28 (`init`), :35–37 (`relativeDegree`), :39–40 (`isFinite`) | "its analysis allocates (see `LTISystem`)" (:15–16) |
| B-7 | SecondOrderSections.swift:146–147 (`init`) | The same clause (:31–32) |
| B-8 | FilterFamily.swift: the requirements :28–31 and :33–37, the default :41–42, the witnesses :63–64, :86–87, :118–119, :153–154 | The protocol: "Designing allocates" (:17–18). The default `fitted` (:44–46) does say "It does not allocate." |
| B-9 | LTISystem.swift:68–70 | "The analysis allocates its results" (:65–66) |

**Change requests.** CR-033 (Proposed) would let "a type's statement of context and allocation" cover its members, and give a witness "the requirement's contract, which the protocol documents".
- Here each statement is scoped to a group of members, and the requirements state no allocation at all. So CR-033 as worded does not describe these four as covered.
- If the owner reads a scoped clause as a statement for every member, all four fall away together, and so does B-NB4. That is the owner's call.
- The docs gate passes them because its `[no contract]` check skips members of the module's own types (B-NB5). A gate pass is therefore no evidence here.

**Context.**
- These comments were last changed in "Initial commit" (`git log -L` on each range), so the fix cycle did not cause them.
- Wave 1 passed them: the first audit's scan reported `SystemKind` only.
- The grading now follows brief item 1 as written, the same way for all four and for B-NB4, which was passed to WP-428b. No similar omission is graded non-blocking anywhere in the 25 reports.

### B-10 (WP-429): confirmed, blocking

- **Rule.** §11.6, "a result is wrong", and the documented contract of `LTISystem` (LTISystem.swift:61–63): the largest finite magnitude is reported "at a frequency that coincides with a pole".
  - The high-pass s²/(s² + √2·s + 1) has its poles at (−0.7071067811865476, ±0.7071067811865475), as my run printed. No pole is anywhere near ω = 1e155.
- **Change requests.** None.
  - The record lists the behaviour under "Seen, not in this cycle" (fix-cycle-1-WP-401-430.md:1265–1267) and answers question 13 of "For the owner" with "The coefficient form's Horner evaluation is left as it is" (:1376).
  - That is a decision put to the owner, not a change request (§11.9). `TransferFunction`'s documentation (TransferFunction.swift:3–25, :186–192) does not state the limit either.
- **Reproduction.** My `b10b11TransferFunctionBeyondRange` passed, and the verifier's probe reproduced its 6 issues.

  | Point | `TransferFunction` | Zero-pole form | Closed form (python3) |
  |---|---|---|---|
  | High-pass, 1e3 rad/s | 0.9999999999995 | 0.9999999999995 | 0.9999999999995 |
  | High-pass, 1e154 rad/s | 1.0 | 1.0 | 1.0 |
  | High-pass, 1e155 rad/s | 1.7976931348623157e+308 | 1.0 | 1.0 |
  | High-pass, 1e200 rad/s | 1.7976931348623157e+308 | 1.0 | 1.0 |
  | (v·z + v)/(v·z + v/2), v = 1, at [0, π/2] | [1.3333333333333333, 1.2649110640673518] | the same | [4/3, 1.2649] |
  | v = 1e308 | [1.7976931348623157e+308, 1.2649110640673518] | [1.3333333333333333, 1.2649110640673518] | [4/3, 1.2649] |
  | v = 1.7976931348623157e+308 | [1.7976931348623157e+308, 1.7976931348623157e+308] | [1.3333333333333333, 1.2649110640673518] | [4/3, 1.2649] |

### B-11 (WP-430): confirmed, blocking

- **Rule.** §11.6, and LTISystem.swift:63: "the group delay is `nil` where it is undefined".
- **Change requests.** None (as for B-10).
- **Reproduction.** The same test and probe as B-10.

  | Point | `TransferFunction` | Zero-pole form | Closed form (python3) |
  |---|---|---|---|
  | High-pass, 1e3 rad/s | 1.414214976585243e-06 | 1.4142149765852433e-06 | 1.4142149765852435e-06 |
  | High-pass, 1e154 rad/s | 1.4142135623730955e-308 | 1.4142135623730955e-308 | 1.414213562373095e-308 |
  | High-pass, 1e155 rad/s | `nil` | 1.41421356237313e-310 | 1.4142135623731e-310 |
  | High-pass, 1e200 rad/s | `nil` | 0.0 | 0.0 |
  | (v·z + v)/(v·z + v/2), v = 1, at [0, π/2] | [0.16666666666666663, 0.30000000000000004] | the same | [1/6, 0.3] |
  | v = 1e308 | [`nil`, 0.8] | [0.16666666666666663, 0.30000000000000004] | [1/6, 0.3] |
  | v = 1.7976931348623157e+308 | [`nil`, `nil`] | [0.16666666666666663, 0.30000000000000004] | [1/6, 0.3] |

## 2. Gaps in the verification (duty 2)

I found none of the three kinds:
- no `pass` without evidence for an acceptance check;
- no missing report file;
- no lens duty passed over in silence.

What I checked:

**Files.**
- All 25 report files exist.
- Each uses the second lens of its row: T for 20 packages, and A for WP-403, 418a, 418b, 419 and 428a.
- Each carries the brief's revision label and a verdict:
  - blocking: 401, 402, 403, 415, 416, 418a, 428a, 429, 430;
  - pass: the other 16.

**Lens T, all 20 reports, checked by script and by reading 405, 406, 407, 417, 429 and 430 in full.**
- Every acceptance row names its tests, the runs (D1, D3, R3, post-runs 1–5) and "lines changed". No row lacks them.
- The table of changed lines gives the tests that failed and their issue counts.
- Each report has:
  - COV-3 per file (BFULL, `VerifierB/coverage/gate-BFULL.txt`);
  - the determinism grep;
  - negative paths;
  - audit item 6 with the probes;
  - the FIX-1 table;
  - the section "Change requests filed".

**Lens A, all 5 reports.** Each covers:
- names and shapes, with `api-digest.sh --check`;
- Strategy conformance and VIS-1;
- Decorator conformance, stated as not applicable, with the reason;
- DEP and EXT;
- IMM, API-6, `Sendable`, typed errors, §8.6 and §9.5, by greps whose patterns each first matched a positive control;
- PLAT-1;
- VIS-2, with its reading stated;
- VIS-3;
- audit item 6;
- COV-3 as information.

**The first audit's gaps and observations are closed.**
- G-1: WP-419 says "G-1 is closed: `RollOffRounding` is a `public protocol`".
- G-2: WP-428a's FIX-1 table has "Audit G-2: API-6 and Decorator conformance not named | Closed", and Decorator conformance is stated in all five lens-A reports.
- Observation 1: WP-414 records that B-BL-2 is now named by CR-018 item 11 (`spec-map.tsv:601`).
- Observation 3: the `OBS-3` change now fails `anAnalogSystemIsJudgedByTheHalfPlane`.
- Observation 4: `VerifierB/README.md` says the quoted logs are copied into `final-runs/`.

**Not applicable.** The currency record and the stability note of the ALG rows (402, 404, 418a, 418b, 421) are lens N's duty, and this verifier holds only T and A.

**Stated, so not gaps.**
- PLAT-1: the iOS 15–17 runtimes were not run, because the brief allows one simulator.
- B-NB3 was by reading only. I ran it, and it holds (B-3 above).

## 3. Spot checks: five `pass` verdicts, where the evidence was thinnest

**Choice.**
- WP-405, 407 and 417 rest on one changed line each, the fewest of the T rows. WP-406 also has only one; 405 and 407 stand for the prototypes.
- WP-418b and 419 are lens-A passes whose evidence is the test runs alone.

**Method.** The build of §1, one `xc.sh test-only` process per package, with the named tests as filters (`Target/Suite/test()`).

| Package (lens, verdict) | What I ran | Result |
|---|---|---|
| WP-417 (T, pass) | `FilterOrderTests/ellipticOrdersMatchTheOracleForAllFourResponses()`, `theDesignFromASchemeMatchesTheOraclesDesign()`, `theDesignFromASchemeMeetsItsScheme()` | 3 tests passed. **But a line the verifier did not change is not caught** (below) |
| WP-405 (T, pass) | `AnalogPrototypeTests/butterworthMatchesTheOracleForOrdersOneToTwenty()`, `theButterworthPrototypeMatchesButtap()`, `butterworthIsThreeDecibelsDownAtOneRadianPerSecondAndStable()`, `stressButterworthPolesAreClosedFormNotRootsOfAPolynomial()` | 4 tests passed. Holds |
| WP-407 (T, pass) | `AnalogPrototypeTests/chebyshev2MatchesTheOracleOverTheGrid()`, `chebyshev2ReachesItsAttenuationAtTheEdgeAndNeverRisesAboveIt()`, `rootsAreExactlyConjugateSymmetric()`, `stressTheHighestOrderIsStillRepresentable()` | 4 tests passed. Holds |
| WP-418b (A, pass) | The seven `IIRDesignTests` the report names (digital golden in three forms, the edge, a sample rate of one, the edges of the band); `GainRangeTests/aDigitalLowPassKeepsItsGainToOrder512()`, `aDigitalHighPassKeepsItsGainToOrder512()`; `ExtremeInputTests/aDigitalDesignRefusesOrDesigns()` | 10 tests in 3 suites passed. Holds |
| WP-419 (A, pass) | The design target's `RollOffTests` and `RollOffRoundingTests`, `ExtremeInputTests/aRollOffInEveryUnitRefusesOrNamesAnOrder()`, and Core's `ZTronDSPCoreTests/RollOffTests` | 15 tests in 3 suites and 11 tests in 1 suite passed. Each of the 18 tests the report names passed. Holds |

**WP-417: the pass does not hold under lens T.**
- **The change.** I changed one line that the acceptance depends on and that the verifier did not change: FilterOrderStrategy.swift:341, the discrimination k₁², `powerRatioMinusOne(loss)` → `powerRatioMinusOne(loss / 2)`.
- **What the tests did.** I built it and ran `ZTronDSPDesignTests/FilterOrderTests`, and all 15 tests passed. I did it again in a second build with a temporary test that prints the elliptic order (Appendix B), and 16 tests in 2 suites passed. WP-417's three acceptance tests passed both times.
- **Yet the orders are wrong.** The same runs printed:

  | Scheme (selectivity, loss, attenuation) | Fractional order, as coded → changed | `minimumOrder`, as coded → changed |
  |---|---|---|
  | 2, 1 dB, 40 dB | 3.3178 → 3.5050 | 4 → 4 |
  | 1.219, 1 dB, 40 dB | 4.9982 → 5.2802 | 5 → 6 |
  | 1.516, 1 dB, 40 dB | 3.9989 → 4.2245 | 4 → 5 |

  The degree equation in python3, with K by the arithmetic-geometric mean, gives 4.9982 and 3.9989, so the minimum orders are 5 and 4, as coded. The changed line gives orders one higher, which are not minimal. (SciPy's `scipy.special` fails to import in this environment, so I did not run `ellipord` itself.)
- **Why the tests miss it.**
  - The oracle gives whole orders, and for the elliptic family a natural frequency equal to the edge. A factor of the degree equation can therefore be 6 % off and still match all 24 golden schemes.
  - No test compares the elliptic fractional order with the degree equation. `theStockStrategiesAnswerForTheNormalisedLowPass` checks Butterworth and Chebyshev to 1e-15 but the elliptic only as `elliptic < first`.
- **The verifier's evidence.** Its line (:346, `k * k` → `k`) does fail the tests, so the report's evidence holds for that line.
- **Severity.** By brief item 3, "A check that still passes with the implementation broken is blocking". This is a new blocking result for WP-417, for the integrator to hand back to lens T.
- **What would resolve it.** A test of `EllipticOrderStrategy.fractionalOrder` against the degree equation, or golden schemes placed just below a whole order.
- **Restore.** Both times I restored the file from a copy. `cmp` shows it identical to `.build/pristine` and to the main tree (SHA-256 `329978ff…` before and after).

**Control.** With the file restored and the temporary test files removed, I rebuilt and ran the whole design test target: "Test run with 437 tests in 47 suites passed", the verifier's D1 count. The second run, made to print the orders, was restored the same way. Afterwards `diff -r` shows `Sources/` and `Tests/` identical to `.build/pristine` and to the main tree.

## 4. Observations for the integrator (not gaps)

1. **B-NB3 is B-3 and B-4 seen through `minimumOrder`.**
   - The run shows Butterworth, Chebyshev I and Chebyshev II refusing (1e-17 dB, 40 dB) as "no finite order meets this scheme". The elliptic strategy gives order 14 for it.
   - The verifier passes this to WP-418c's verifiers. `minimumOrder` is declared in FilterOrderStrategy.swift with the strategies, and fixing B-3 and B-4 removes it, so it changes no verdict.
2. **CR-033 decides B-6 … B-9 and B-NB4 together** (§1). Until the owner rules, VIS-2 as written and brief item 1 make them blocking.
3. **A record entry is not a change request.** The record's §5 item 13 ("left as it is") and its "Seen, not in this cycle" put B-10 and B-11's behaviour to the owner. They do not suspend the finding (§11.9).
4. **Evidence held only under `.build`.** My harness and outputs (`.build/audit/`, `.build/xcode-audit/`) are removed with `.build`. The two test files are below, and the values they printed are quoted in §1 and §3.

## Appendix A: `AuditBReproductions.swift` (temporary, removed after the runs)

```swift
import Foundation
import Testing
import ZTronDSPCore
import ZTronDSPDesign

@Suite("Audit B: reproductions of Verifier B's findings")
struct AuditBReproductions {
    static func show(_ values: [Double]) -> String { values.map { "\($0)" }.joined(separator: ", ") }
    static func show(_ values: [Complex]) -> String { values.map { "(\($0.real), \($0.imaginary))" }.joined(separator: ", ") }
    static func show(_ values: [Double?]) -> String { values.map { $0.map { "\($0)" } ?? "nil" }.joined(separator: ", ") }
    static func allFinite(_ values: [Complex]) -> Bool { values.allSatisfy { $0.real.isFinite && $0.imaginary.isFinite } }

    @Test func b1PolynomialBeyondRange() {
        let p = Polynomial([1, -3, 2])
        #expect(p.evaluate(at: 3) == 2)   // control
        let real = p.evaluate(at: 1e200)
        #expect(!real.isFinite)
        let complex = p.evaluate(at: Complex(1e200, 1e200))
        #expect(complex.real.isNaN)
        let fromRoots = Polynomial(realRoots: [1e200, 1e200]).coefficients
        #expect(fromRoots.contains { !$0.isFinite })
        let product = (Polynomial([1e200, 1]) * Polynomial([1e200, 1])).coefficients
        #expect(product.contains { !$0.isFinite })
        // (each value is also printed on a line beginning AUDIT)
    }

    @Test func b2RootsBeyondRange() throws {
        let finder = CompanionQRRootFinder()
        for coefficients in [[1e-200, 1e200], [1e-200, 1e200, 1], [5e-324, 1, 1]] {
            do {
                let roots = try finder.roots(of: Polynomial(coefficients))
                #expect(!Self.allFinite(roots))
            } catch {
                Issue.record("roots(of: \(coefficients)) was refused; the finding says a root comes back not finite")
            }
        }
        do {
            _ = try finder.roots(of: Polynomial([1e-200, 1e200, 1, 1]))
            Issue.record("the companion path was expected to refuse")
        } catch {}
        let digital = TransferFunction(numerator: [1e-200, 1e200], denominator: [1, 0.5], domain: .digital)
        #expect(!Self.allFinite(try digital.zeros))
        #expect(!Self.allFinite(try digital.zeroPoleGain().zeros))
        let analog = TransferFunction(numerator: [1], denominator: [1e-200, 1e200, 1], domain: .analog)
        #expect(!Self.allFinite(try analog.poles))
    }

    // fractional / natural / minimum: call the strategy, print the value or the refusal, return the value or nil
    @Test func b3b4OrderStrategies() {
        let butterworth = ButterworthOrderStrategy(), chebyshev1 = Chebyshev1OrderStrategy()
        let chebyshev2 = Chebyshev2OrderStrategy(), elliptic = EllipticOrderStrategy()
        #expect(Self.fractional(butterworth, 1e-17, 40) == Double.infinity)
        #expect(Self.natural(butterworth, 1e-17, 40) == Double.infinity)
        #expect(Self.fractional(butterworth, 40, 1).map { $0.isFinite } == true)
        #expect(Self.fractional(chebyshev1, 40, 1)?.isNaN == true)
        #expect(Self.fractional(chebyshev1, 1e-17, 40) == Double.infinity)
        #expect(Self.fractional(chebyshev2, 40, 1)?.isNaN == true)
        #expect(Self.natural(chebyshev2, 40, 1)?.isNaN == true)
        #expect(Self.fractional(chebyshev2, 1e-17, 40) == Double.infinity)
        #expect(Self.natural(chebyshev2, 1e-17, 40) == Double.infinity)
        #expect(Self.fractional(elliptic, 40, 1) == nil)
        #expect(Self.fractional(elliptic, 1e-17, 40).map { $0.isFinite } == true)
        for strategy in [butterworth, chebyshev1, chebyshev2, elliptic] as [any FilterOrderStrategy] {
            #expect(Self.fractional(strategy, 1, 40).map { $0.isFinite && $0 > 0 } == true)
            Self.minimum(strategy, 1e-17, 40)   // minimumOrder(pass .lowPass(cutoff: 1), stop .lowPass(cutoff: 2), .analog)
            Self.minimum(strategy, 40, 1)
            Self.minimum(strategy, 1, 40)
        }
    }

    @Test func b10b11TransferFunctionBeyondRange() throws {
        let highPass = TransferFunction(numerator: [1, 0, 0], denominator: [1, 2.0.squareRoot(), 1], domain: .analog)
        let highPassZPK = try highPass.zeroPoleGain()
        for omega in [1e3, 1e154, 1e155, 1e200] {
            let magnitude = try highPass.magnitudeResponse(at: [omega], in: .linear)[0]
            let magnitudeZPK = try highPassZPK.magnitudeResponse(at: [omega], in: .linear)[0]
            let delay = try highPass.groupDelay(at: [omega])[0]
            let delayZPK = try highPassZPK.groupDelay(at: [omega])[0]
            #expect(abs(magnitudeZPK - 1) < 1e-9)
            #expect(delayZPK != nil)
            if omega >= 1e155 {
                #expect(magnitude == .greatestFiniteMagnitude)   // B-10
                #expect(delay == nil)                            // B-11
            } else {
                #expect(abs(magnitude - 1) < 1e-9)
                #expect(delay != nil)
            }
        }
        for v in [1.0, 1e308, Double.greatestFiniteMagnitude] {
            let digital = TransferFunction(numerator: [v, v], denominator: [v, v / 2], domain: .digital)
            let digitalZPK = try digital.zeroPoleGain()
            let magnitudes = try digital.magnitudeResponse(at: [0, .pi / 2], in: .linear)
            let magnitudesZPK = try digitalZPK.magnitudeResponse(at: [0, .pi / 2], in: .linear)
            let delays = try digital.groupDelay(at: [0, .pi / 2])
            let delaysZPK = try digitalZPK.groupDelay(at: [0, .pi / 2])
            #expect(abs(magnitudesZPK[0] - 4.0 / 3.0) < 1e-9)
            #expect(abs(magnitudesZPK[1] - (2.0 / 1.25).squareRoot()) < 1e-9)
            #expect(abs((delaysZPK[0] ?? .nan) - 1.0 / 6.0) < 1e-9)
            #expect(abs((delaysZPK[1] ?? .nan) - 0.3) < 1e-9)
            switch v {
            case 1:
                #expect(abs(magnitudes[0] - 4.0 / 3.0) < 1e-9)
                #expect(abs((delays[1] ?? .nan) - 0.3) < 1e-9)
            case 1e308:
                #expect(magnitudes[0] == .greatestFiniteMagnitude)    // B-10
                #expect(delays[0] == nil)                            // B-11
                #expect(abs((delays[1] ?? .nan) - 0.8) < 1e-9)       // B-11
            default:
                #expect(magnitudes == [.greatestFiniteMagnitude, .greatestFiniteMagnitude])   // B-10
                #expect(delays[0] == nil && delays[1] == nil)                                 // B-11
            }
        }
    }
}
```

The file that ran also printed every value on a line beginning `AUDIT`. Its helpers `fractional`, `natural` and `minimum` call `fractionalOrder(selectivity: 2, …)`, `naturalFrequency(order: 4, …)` and `minimumOrder(…)` in a `do`/`catch`, print the value or the refusal, and return the value, or `nil` for a refusal. The listing above leaves out the prints and the bodies of the three helpers.

## Appendix B: the WP-417 check (temporary, removed after the runs)

- **The changed line.** FilterOrderStrategy.swift:341, `let discrimination = AnalogPrototype.powerRatioMinusOne(loss) / …` → `… powerRatioMinusOne(loss / 2) / …`.
- **How it was applied.** The changed file was copied over the original, and the original was restored from a copy kept in `.build/audit/`.
- **The test file.** `Tests/ZTronDSPDesignTests/AuditBMutantCheck.swift`:

```swift
@Suite("Audit B: the elliptic order of three schemes")
struct AuditBMutantCheck {
    @Test func ellipticOrders() throws {
        for selectivity in [2.0, 1.219, 1.516] {
            let fractional = try EllipticOrderStrategy().fractionalOrder(
                selectivity: selectivity, maximumLoss: .decibels(1), minimumAttenuation: .decibels(40))
            let estimate = try EllipticOrderStrategy().minimumOrder(
                passband: .lowPass(cutoff: 1), stopband: .lowPass(cutoff: selectivity),
                maximumLoss: .decibels(1), minimumAttenuation: .decibels(40), domain: .analog)
            print("AUDIT WP-417 elliptic, selectivity \(selectivity), 1 dB, 40 dB: fractional order \(fractional), minimumOrder \(estimate.order)")
        }
    }
}
```

- **Runs.**
  - The tree as it is: `Scripts/xc.sh test-only "ZTronDSPDesignTests/AuditBMutantCheck/ellipticOrders()"`.
  - With the line changed: the same filter plus `ZTronDSPDesignTests/FilterOrderTests`, which gave 16 tests in 2 suites, all passed.
