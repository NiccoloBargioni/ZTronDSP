# Verifier report — WP-501c, lens N

| Field | Value |
|---|---|
| Package | WP-501c — `.custom { t in … }`: sampling, equality by probe values, the checks of WIN-3 |
| Lens | N — numerical correctness (the second lens of the row "A, N" in §12) |
| Verifier | B, an agent; not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` |

## What was received (VER-2)

- [x] The brief (`briefs/55-verifier-b-m5ar.md`), the record of the fix cycle (`fix-cycle-1-WP-501-540.md`), this lens's report of 2026-11-18 (read, then replaced by this one) and the audit of this lens (`audit-m5a-B.md`)
- [x] The specification sections it cites: §6.4 (WIN-2, WIN-3), §6.1 (NUM-1), §9.3, §12 (row WP-501c); CR-012, CR-039 item 5
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m5ar-b/ZTronDSP`, simulator `ztdsp-27-vm5arb`)
- [x] The test, lint and coverage output: produced here (`.build/runs/`)
- [x] Nothing of the other verifier's findings, and nothing of the implementer's reasoning, before this report was filed — with the exception the brief makes: the record of the fix cycle was read (it names the other lens's findings and holds the implementer's account). No `WP-*-A.md` of these packages and no `audit-m5a-A.md` was opened.

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| Equal closures give equal descriptions | `WindowTests.customWindowsCompareByTheirProbeValues`, Debug ×2, Release ×2; my probe `coreprobe:vbCustomEquality` (`.build/vbprobe/custom-equality.txt`) | pass. Two Hann closures written apart: equal, equal hashes, one element in a `Set`, equal descriptions; `t − 0.5` against `−(0.5 − t)`: equal (B-9); three NaN closures (NaN, −NaN, payload 7): equal and equal hashes; `{ 0 }` against `{ −0 }`: equal; `a != a.symmetric`, `a.half == b.half`, `a.logged() == b.logged()` |
| A non-finite or all-zero window is a typed error | `WindowTests.aWindowThatCannotBeUsedIsATypedError`; my probes `coreprobe:vbCustomNegativeInfinity` (`custom-negative-infinity.txt`) and `coreprobe:vbWindowNumericGrid` (`window-grid.txt`) | pass. Non-finite probe: 7 closures (−∞, +∞ and NaN everywhere or from t = ½ on, and −`Double.greatestFiniteMagnitude` from t = ½) × periodic, symmetric, half × counts 1, 2, 64, both precisions: 126 calls, 86 refused by name ("sample 32 of the window is -inf in double precision, which is not a finite number"; for −gFM: "is -inf in single precision"), 40 returned, every returned value finite. The grid's custom rows (constants and c·Hann for c in 0, ±0, ±5e-324, ±least normal, ±1e±20, ±1e±150, ±1e±300, ±`Float` and `Double` `greatestFiniteMagnitude`, four forms, counts 1, 2, 64, 1 001): every refusal names the true cause; of 2 304 grid calls, 0 non-finite values were returned |
| Sampling (WIN-2), against the definition | `python3 -I -B VerifierB/lensN/check_custom_501c.py` on the probe `coreprobe:vbWindowSamples` (`windows.txt`): a custom Hann and a ramp `t + 0.5`, four forms, ten counts 1 … 4 096 | 37 332 samples: the ramp equal bit for bit to t = n/N (n/(N−1) symmetric) plus ½ formed in one rounding each; the Hann equal to this script's double computation (0 ulp); every single-precision sample the double rounded to nearest; the 7 refused rows are exactly those zero everywhere in a precision; 0 problems |
| Traps (wave 4, kind 3), each in a process of its own | `trap:window:custom:periodic:9223372036854775807`, `trap:window:custom:half:9223372036854775807`, `trap:window:custom:periodic:1152921504606846976` (2⁶⁰); controls `trap:window:custom:periodic:16777216` (returns 16 777 216) and `…:half:16777216` (8 388 608) | the process stops: finding B-18 |

## Lens checklist (§11.5)

- **N — numerical correctness.** Edge cases, each at `samples(count:)` and `doubleSamples(count:)`:
  - empty: count 0, −1, `Int.min` refused by name ("a window has at least one sample, not 0");
  - length 1: the value at t = 0 in every form (CR-039 item 5); `{ t < 0.5 ? 1 : −∞ }` of one sample is `[1]`, since
    only t = 0 is sampled, and that is WIN-2;
  - DC: `{ 1 }` returns ones, in every form and count;
  - Nyquist: not an input of this package; a window is a function of t on 0 … 1 and takes no frequency;
  - silence: `{ 0 }` and `{ −0 }` refused, "the window is zero everywhere in double precision"; `{ 5e-324 }` and
    `{ 1e-300 }` refused, "… in single precision" (true: they round to 0 there, and D1 refuses in both precisions);
  - full scale: `{ Float.greatestFiniteMagnitude }` returns 3.4028235e38 in single precision; `{ Double.greatestFiniteMagnitude }`
    is refused "sample 0 of the window is inf in single precision" (true);
  - NaN, +∞, −∞: refused by name in every form, at every count that samples them (126 calls above).
- Precision: the closure is evaluated in `Double` and rounded once to `Float` for the steps' tapers (WIN-2), and both
  are checked (D1): right for a window whose analyses read double and whose taper is applied in single precision.
- First input at which accuracy is lost, by my own search (`python3 -I -B VerifierB/lensN/first_loss_501c_scan.py`, a
  0.01 % downward scan of c in c·Hann(64) from 1e-35): c = 4.804478e-36, where the least sample, 1.1567e-38, falls
  below `Float.leastNormalMagnitude` (1.1755e-38) and the worst relative error of a single-precision sample is
  6.0032e-08, above 2⁻²⁴ = 5.9605e-08. This is `Float`'s gradual underflow, not a defect: the samples stay finite, and
  at c = 1e-45 a window with 41 of 64 samples at 0 is still returned (it is not zero everywhere). Upwards the samples are
  exact until a sample exceeds `Float.greatestFiniteMagnitude`, where the window is refused by name (c = 1e300 at 64
  samples: "sample 1 of the window is inf in single precision").
- No tolerance loosened: the suite's comparisons are exact (`==` on bit patterns) or 10⁻⁶ against vDSP's Hann. Not
  an `ALG` row.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| B-18 | §9.3; wave 4, kind 3 | `Sources/ZTronDSPCore/Toolkit/Window.swift:196`, `:207`; the stop at `:219` (`[Double](repeating: 0, count: length)`) | `bash VerifierB/run-gates.sh trap:window:custom:periodic:9223372036854775807`, `…:half:9223372036854775807`: each process stops after "started"; at 2⁶⁰: "Fatal error: failed to allocate 9223372036854775840 bytes of memory with alignment 8" (`.build/vbmut/trap-window-custom-periodic-1152921504606846976.out`). Controls at 2²⁴ return 16 777 216 and 8 388 608 samples. No limit documented, no change request. The same finding as in WP-501a and WP-501b | blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| B-1 (the single-precision window not checked) | yes | fixed; undone, the tests fail | `u501c1` (D1's single-precision check undone, `Window.swift:242`): 5 tests fail, `WindowTests.swift:214` ("reason?.contains("in single precision") == true"), `:230`, `:74`, `STFTTests.swift:232` (`anUnusableWindowIsRefusedAtAttach`); restored byte for byte. My probe `probe:vbAnSTFTWhoseSinglePrecisionWindowIsNotFiniteOrZeroIsRefusedAtAttach` (`.build/vbprobe/stft-window-precision.txt`): `STFT` and `InverseSTFT` with `.custom { _ in 1e39 }` and `{ _ in 1e-50 }` are refused at attach by name ("sample 0 of the window is inf in single precision"; "the window is zero everywhere in single precision") |
| B-2 (equality not exercised) | yes | fixed; undone, the test fails | `m501c` (equality by storage identity, `Window.swift:57`): `customWindowsCompareByTheirProbeValues` fails at `:155` ("a == b && a.hashValue == b.hashValue && Set([a, b]).count == 1"); restored |
| B-9 (+0 and −0 at a probe point unequal) | yes (non-blocking) | fixed; undone, the test fails | `u501c2` (bit-pattern equality again, `:57`, `:63`): fails at `:168`; my probe reads `t - 0.5 against -(0.5 - t): equal true` |
| A-2 (one sampler, both precisions), A-7 (equality) | no | nothing broken in this lens's domain: the sampled values are those of WIN-2 to the bit (37 332 samples above), and a NaN window still equals itself | `check_custom_501c.py`; `custom-equality.txt` |
| Other cycles (kind 4) | — | no other cycle changed `Window.swift` | section 1 of the records of M1, M4a, M4b, M5b, M5c |

## Change requests filed (FIX-4)

None.
