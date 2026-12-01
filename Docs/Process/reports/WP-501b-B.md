# Verifier report — WP-501b, lens T

| Field | Value |
|---|---|
| Package | WP-501b — `Window`: the package set (rectangular, Blackman–Harris, Kaiser, flat-top, Gaussian), periodic and symmetric |
| Lens | T — tests and coverage (the second lens of the row "N, T" in §12) |
| Verifier | B, an agent; not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` |

## What was received (VER-2)

- [x] The brief (`briefs/55-verifier-b-m5ar.md`), the record of the fix cycle (`fix-cycle-1-WP-501-540.md`), this lens's report of 2026-11-18 (read, then replaced by this one) and the audit of this lens (`audit-m5a-B.md`)
- [x] The specification sections it cites: §6.4 (WIN-1…WIN-3), §9.3, §12 (row WP-501b, STG-2 and the oracle table); CR-012, CR-039 item 5
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m5ar-b/ZTronDSP`, simulator `ztdsp-27-vm5arb`)
- [x] The test, lint and coverage output: produced here (`.build/runs/`)
- [x] Nothing of the other verifier's findings, and nothing of the implementer's reasoning, before this report was filed — with the exception the brief makes: the record of the fix cycle was read (it names the other lens's findings and holds the implementer's account). No `WP-*-A.md` of these packages and no `audit-m5a-A.md` was opened.

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| Golden (oracle `scipy.signal.get_window`, lengths 16, 1 024, 4 096, periodic and symmetric, 10⁻⁶) | `WindowTests.thePackageWindowsMatchTheirOracle`, Debug ×2 and Release ×2: the 140 cases of `Tests/Golden/generators/windows.py`, 4 096 now among them; `Scripts/golden.sh --check` ("207 files of 29 generators match the manifest") and `--reproduce` ("windows reproduces its committed files bit for bit") | pass |
| The same by my own run | probe `coreprobe:vbWindowSamples` (`.build/vbprobe/windows.txt`), then `python3 -I -B VerifierB/check_scipy_windows.py` (`.build/runs/check-scipy-windows.out`) | 78 grid cases, largest deviation 9.09e-14 (Kaiser β 700, symmetric, 4 096); 153 cases at other lengths, 2.07e-14; single precision equal to the oracle rounded; 0 problems |
| NUM-1 grid of the parameters (wave 4, kind 1) | probe `coreprobe:vbWindowNumericGrid` (`.build/vbprobe/window-grid.txt`): Kaiser β and Gaussian σ at 0, ±0, 5e-324, the least normal, 1e±150, 1e±300, ±`greatestFiniteMagnitude` and near β 714, four forms, counts 1, 2, 64, 1 001, both precisions | 2 304 calls: 888 returned, 1 416 refused, 0 non-finite values returned. Kaiser β ≥ 714 is refused with a wrong reason: finding B-19 |
| Traps (kind 3), each in a process of its own | `trap:windowFunctionMax` (`Window.kaiser(beta: 8).samples(count: .max)`), `trap:windowFunctionHalfMax`, `trap:window:rectangular:symmetric:9223372036854775807`; control `trap:windowControl` (Kaiser half 2²² in double precision: 2 097 152 samples) | the process stops: finding B-18 |

## Lens checklist (§11.5)

- **T — tests and coverage.** The acceptance is the golden test (`WindowTests.swift:103`–`:123`). Per expectation,
  the line of `Window.swift` changed and what failed (`.build/runs/gate-summary.txt`, `expectation-coverage.txt`):

  | Expectation | Line changed (gate) | Failed |
  |---|---|---|
  | `:105` the case count, `7 * 2 * (3 + 4 + 3)` | the golden of the checkpoint "fix-m4b" put back (`bash VerifierB/b5-undo.sh`, read-only `git show`) | `:105`: "golden.cases.count == 7 * 2 * (3 + 4 + 3)"; restored, byte for byte, passes again (`.build/runs/b5-undo-test.out`, `b5-restore-test.out`) |
  | `:119` double samples within 10⁻¹² | `:272` Blackman–Harris coefficient (`m501b`), `:288` Gaussian σ × 1.001 (`m501b2`), `:217` the spans swapped (`m501b3`), `:283` Kaiser (`m501b5`), `:275` flat top (`m501b6`), `:270` rectangular (`m501b7`) | `:119` in each |
  | `:120` single = double rounded | `:222`, every single sample one ulp up (`m501b8`) | `:120` |
  | `:121` half = prefix | `:218`, the half keeps `count / 2` (`m501b4`) | `:121` |

  Not acceptance expectations: `packageWindowsHaveTheirShape` (every expectation fails under one of the gates above
  except `:138`), and the one-sample pins of B-8 (`:248`–`:255`, failed by `m501b`, `m501b2`, `m501b6`, `m501b7`,
  `m501a5`; `:248` and `:253` by none).
- **COV-3:** `Window.swift` 100.00 % (160 of 160 lines; shared with WP-501a and WP-501c).
- Deterministic, no sleep. Negative paths: Kaiser β −1 and ∞, Gaussian σ 0 and NaN, count −3
  (`aWindowThatCannotBeUsedIsATypedError`); not β ≥ 714 (B-19) and not `Int.max` (B-18).

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| B-18 | §9.3; wave 4, kind 3 | `Sources/ZTronDSPCore/Toolkit/Window.swift:196`, `:207`; the stop at the allocation `:219` | `bash VerifierB/run-gates.sh trap:windowFunctionMax`, `trap:windowFunctionHalfMax` and `trap:window:rectangular:symmetric:9223372036854775807`: each process stops after "started" (exit 65, "Restarting after unexpected exit, crash"). Control `trap:windowControl`: 2²⁴ samples returned, 0, −1 and `Int.min` refused by name. No limit documented, no change request. The same finding as in WP-501a | blocking |
| B-19 | wave 4, kind 1: "a wrong reason in the refusal is a finding"; NUM-1; a result is wrong | `Window.swift:280` (`let scale = Window.besselI0(beta)`), `:283` (`besselI0(beta * …) / scale`); the documentation `:105`–`:107` names no limit on β | I₀(β) overflows `Double` from β ≈ 713.9, so every sample is ∞/∞ = NaN or x/∞ = 0. `.kaiser(beta: 714).samples(count: 64)` is refused "sample 32 of the window is nan in double precision", although the true sample 32 is 1 and every true sample is finite; `.kaiser(beta: 714).symmetric.samples(count: 64)` is refused "the window is zero everywhere in double precision", although its true largest sample is 0.914; at count 1 the refusal names double precision, where the true value is 5.5e-309, not zero (it is zero in single precision). Control β 713.5: count 64 returns, largest sample 1.0 (symmetric 0.91409). `window-grid.txt` lines 134–170; the same for every β up to `greatestFiniteMagnitude`. Reproduce: `bash VerifierB/run-gates.sh coreprobe:vbWindowNumericGrid`. Resolve: form the ratio I₀(βr)/I₀(β) without overflow (for example scaled by e^−β, or as the exponential of the difference of logarithms), or refuse β by name with a stated limit | blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| B-5 (the golden grid lacked 4 096) | yes | fixed; undone, the test fails | `bash VerifierB/b5-undo.sh`: with the golden of "fix-m4b", `thePackageWindowsMatchTheirOracle` fails at `:105`; the file put back equals `.build/pristine` byte for byte and the suite passes |
| B-8 (a package window of one sample is w(0), where `get_window` gives 1) | yes (non-blocking) | resolved by documentation and CR-039 item 5: `Window.swift:184`–`:189` states the values, and `aWindowOfOneSampleIsItsValueAtZero` pins them; my run confirms the stated values (Blackman–Harris 6.0e-05, flat top −4.21e-04, Gaussian σ 0.25 0.1353, Kaiser β 0 1.0) | `.build/runs/check-scipy-windows.out` |
| A-1 (the same as B-5), A-2 / B-1 (D1) | A-1 no; B-1 yes (WP-501c) | nothing broken in this lens's domain: D1 adds the single-precision check, and the golden of this row passes with it | the runs above |
| Other cycles (kind 4) | — | no other cycle changed `Window.swift`, `WindowTests.swift` or `windows.py` | section 1 of the records of M1, M4a, M4b, M5b, M5c |

## Change requests filed (FIX-4)

None. B-18 and B-19 are defects of the code; the specification is clear (§9.3, NUM-1, WIN-3).
