# Verifier report — WP-501b, lens N

| Field | Value |
|---|---|
| Package | WP-501b — `Window`: the package set (rectangular, Blackman–Harris, Kaiser, flat-top, Gaussian), periodic and symmetric |
| Lens | N (the first lens of the row: N, T) |
| Verifier | A (agent); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` |

## What was received (VER-2)

- [x] The brief (`briefs/54-verifier-a-m5ar.md`)
- [x] The specification sections it cites; CR-012, CR-019, CR-039 and CR-040 (all Proposed)
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m5ar-a`)
- [x] The records of the six fix cycles, my lens's wave-2 report of this package (read before it was replaced) and `audit-m5a-A.md`; the wave-4 reports and audits of M1
- [x] Of the other verifier, only what the record of fix cycle 1 names; no `WP-5xx-B.md` and no `audit-m5a-B.md` was opened

## Acceptance checks run by the verifier (VER-3)

Runs, probes and references as in `WP-501a-A.md` (Debug batch `debug-2`, Release batch `release-1`, gates, NUM-1 grids,
trap probes, Python references; `VerifierA/README.md`).

| Check | How it was run | Result |
|---|---|---|
| Golden (STG-2: `scipy.signal.get_window`, each window, 16, 1 024 and 4 096, periodic and symmetric, 10⁻⁶) | `WindowTests.thePackageWindowsMatchTheirOracle` against `windows.json`; `Scripts/golden.sh --check` | passed in both batches; the vectors now hold 140 cases, 4 096 included (A-1); "golden: 207 files of 29 generators match the manifest" |
| Independent of the golden file | `check_windows.py` on the probe `dumpWindows` (7, 16, 64, 1 000, 1 024, 4 096; periodic and symmetric; both precisions) against `scipy.signal.get_window` | single precision within 2.98·10⁻⁸ (Blackman–Harris, Gaussian σ 0.1, 0.25, 0.4, Kaiser β 2.5, 8.6, 14), 2.97·10⁻⁸ (flat top), 0 (rectangular, Kaiser β 0); double within 2.44·10⁻¹⁵; 0 failures |
| A window of one sample (B-8) | `WindowTests.aWindowOfOneSampleIsItsValueAtZero` | passed: the value at t = 0 (Kaiser 1/I₀(β), Gaussian exp(−1/(8σ²)), …), as documented (`Window.swift:185–190`) and as CR-039 item 5 proposes |

## Lens checklist (§11.5)

- **N — numerical correctness.** Result matches the cited definition and the golden vectors within the stated tolerance. Edge cases: empty, length 1, DC, Nyquist, silence, full scale, non-finite input (NUM-1). Precision choice. `ALG`: the currency record and the stability note, checked against the code. No tolerance loosened to make a test pass.
  - Definition: the closed forms of §6.4.2, evaluated in double precision and rounded once (`Window.swift:220–222`).
  - Edge cases, the count: as WP-501a (0, −1, `Int.min` refused by name; 1 as B-8; `Int.max` stops the process, A-71). DC, Nyquist, silence and full scale do not apply: a window takes no signal.
  - Edge cases, the parameters (`out/num1/wp501-window-parameters.txt`, 404 calls, 328 refused, 0 not finite). Kaiser β: 0, −0, 5·10⁻³²⁴, the least normal, 10⁻³⁰⁰ and 10⁻¹⁵⁰ give the rectangular window; every negative value, NaN and ±∞ are refused by name; 700 and 713 give finite windows; **714 and above are refused for a reason that is false** (A-72). Gaussian σ: 0, −0, negatives, NaN, ±∞ refused by name; 5·10⁻³²⁴ … `greatestFiniteMagnitude` give finite windows (a single 1 at the centre for the tiny σ, all 1 for the huge ones, as exp gives them).
  - Precision: double for the evaluation, single for the samples the steps apply; both are checked (WIN-3, D1). Right for a design quantity (§6.1: design maths in `Double`).
  - First input at which accuracy is lost, by my own search (`python/kaiser_bessel.py`, which runs the package's series `besselI0` beside an exact sum): the series is within 2.8·10⁻¹⁵ relative up to x = 713 (6.705128263670978·10³⁰⁷) and is +∞ from 714; so β = 714 is the first input the window cannot be sampled for, though the true window is finite there. Through β = 713 each sample is a ratio of two such sums, so it is good to about 6·10⁻¹⁵ relative (SciPy's own `i0` is ∞ from 710 and cannot serve there).
  - Not `ALG`. No tolerance was loosened: 10⁻⁶ in the test as in STG-2.
  - Changes by other cycles: none (`Window.swift`: fix cycle 1 of M5a only).

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-71 | §9.3: no stop through invalid input | `Sources/ZTronDSPCore/Toolkit/Window.swift:212–222` (`[Double](repeating: 0, count: length)` at :219) | `Window.kaiser(beta: 8.6).samples(count: .max)` ends the process (trap case `window-kaiser-samples-max`, exit 65, "started"); control at count 1 returns 1 value. As in WP-501a; graded as A-59 of wave 4. Reproduce: `VerifierA/scripts/traps.sh window-kaiser-samples-max window-kaiser-samples-control` | blocking |
| A-72 | A refusal with a wrong reason (the precedent B-34 of wave 4); WIN-3 | `Window.swift:278–284` (`scale = Window.besselI0(beta)`, then `besselI0(…) / scale`), `besselI0` at `:300–311`; documentation `:105–107` gives β no upper bound | `Window.kaiser(beta: 714).samples(count: 64)` is refused with "sample 32 of the window is nan in double precision, which is not a finite number"; β = 720, 800, 1 000, 10¹⁵⁰, 10³⁰⁰ and `greatestFiniteMagnitude` likewise ("sample 28 / 18 / 10 / 1 …"). The true Kaiser window is finite, in [0, 1] and not zero everywhere for every finite β ≥ 0 (`kaiser_bessel.py`: at β = 10¹⁵⁰ it is 1 at the centre); the NaN is the package's own ∞/∞, from its series overflowing at x = 714. So a usable window is refused, and the reason given blames the window. Reproduce: `ZTronDSPAnalysisTests/VerifierAEdges/num1WindowParameters()` (README §1), lines `kaiser(beta: 714.0)…`; `python3 -B VerifierA/python/kaiser_bessel.py` | blocking |

What would resolve them: A-71, a count above a stated limit refused with `invalidParameter` (the function already
throws) and documented. A-72, either the ratio I₀(βr)/I₀(β) computed without overflow (an exponentially scaled
series, e^(−β)·I₀(x) summed in the same way), or β above the series' reach refused by name ("a Kaiser β above 713 is
not supported") and documented on `kaiser(beta:)`.

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-1 (no golden case of 4 096) | yes | fixed | with `windows.json` as before the fix (`git show HEAD~3:…`, 120 cases) `thePackageWindowsMatchTheirOracle` fails: "golden.cases.count == 7 * 2 * (3 + 4 + 3)", "golden.cases.count → 120" (`runs/undo-UA-1.log`); restored, compared byte for byte, `git diff --stat` empty |
| B-5 (the defect of A-1) | no (B) | fixed with A-1; nothing broken in lens N's domain | 4 096 is now checked against SciPy at 10⁻⁶ |
| B-8 (one sample) | no (B) | nothing broken in lens N's domain | documented; the values are those of t = 0; CR-039 item 5 describes them accurately |

## Change requests filed (FIX-4)

None: A-72 needs no change of the specification (§6.4.2 defines the Kaiser window for every β ≥ 0).
