# Verifier report — WP-418c, lens N

| Field | Value |
|---|---|
| Package | WP-418c — Order from a tolerance scheme: the `passband:stopband:maximumLoss:minimumAttenuation:` initialisers (§6.3.2) |
| Lens | N (the first lens of "N, A") |
| Verifier | A, re-verification of M4b (agent, Opus 5.5); not the implementer, not Verifier B, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` (A-13; A-8 of wave 4 reaches this package's initialisers) |

## What was received (VER-2)

- [x] The brief (`briefs/52-verifier-a-m4br.md`)
- [x] The specification sections it cites, and CR-018, CR-024, CR-029, CR-030, CR-038 and CR-040
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m4br-a`)
- [x] The test and lint output, produced here by running them (coverage is lens T's and was not measured)
- [x] Nothing of Verifier B; of the implementer, only the fix record `fix-cycle-1-WP-418c-440.md`, which the brief asks to be read; `audit-m4b-A.md`; my wave-2 report, read before this one replaced it

## Acceptance checks run by the verifier (VER-3)

All runs were made by me on this revision, on the simulator `ztdsp-27-vm4bra` only. Scripts, probes and oracles:
`VerifierA/` (its README says how to run each); logs `.build/tmp/logs/`, records `.build/va-out/`, oracle output
`.build/va-py/`.

- Whole targets (`VerifierA/run-baseline.sh`): `ZTronDSPDesignTests` in Debug with `-test-iterations 3`, 437 tests in
  47 suites passed in every repetition; in Release, 437 passed; `CZTronDSPTests`, 15 passed in both.
- Gates (`VerifierA/run-gates.sh`, each exit 0): lint-bans clean; dependency graph equals §4.2; `api-digest.sh --check
  --build`, ten digests equal; `docs.sh --audit`, 2 704 public declarations, none without a comment; compile-fixtures, 8
  valid compile, 142 invalid fail with their sentences; `order-matrix.sh --check` current; `golden.sh --check`, 207
  files of 29 generators; `golden.sh --octave`, 11 of 11; `api-digest.sh --spec-map`, 723 lines; `ledger.sh --check`.

The acceptance (§12): "Golden; the resulting filter meets its scheme".

| Check | How it was run | Result |
|---|---|---|
| Golden: `buttord`, `cheb1ord`, `cheb2ord`, `ellipord` | `FilterOrderTests` in the runs above. Off the golden grid: probe `VerifierAProbes/p418c()` (`VerifierA/run-probes.sh`), 640 schemes: four families, four responses, analog and digital at 44.1 kHz, transition ratios 1.25 to 2.2, four loss/attenuation pairs; `python3 -I -B VerifierA/wp418c_schemes.py` against SciPy 1.15.3 | Order equal in 640 of 640; natural frequency within 1.643·10⁻¹⁵ relative (bound 10⁻⁹); none refused |
| The resulting filter meets its scheme | Same script: each design's zeros, poles and gain on a dense grid of its pass and stop bands; `theDesignFromASchemeMeetsItsScheme` (`FilterOrderTests.swift:153`) in the runs above | Worst pass-band excess over the loss 2.29·10⁻¹² dB, worst stop-band shortfall −5.97·10⁻¹³ dB: all 640 met |
| The natural edges of a band scheme against decimal arithmetic (wave 4's kind 7) | `VAProbes3/naturalEdgesAsTheBandWidens()`, `VAProbes4/digitalBandPassSchemes()`; `python3 -I -B VerifierA/py/search3.py`, `search4.py` | **Fails: A-13** |
| NUM-1 grid (kind 1) | `VAGridProbes/g418c()`: every edge, the loss and the attenuation (in dB and linear) and the sample rate set to NaN, ±∞, ±gfm, ±10³⁰⁰, ±10¹⁵⁰, ±10⁻¹⁵⁰, ±10⁻³⁰⁰, ±least normal, ±5·10⁻³²⁴ and ±0, four families × four responses × two domains; `VerifierA/py/grid_report.py` | 4 332 calls: 4 144 refused by name, 188 designs, 0 non-finite values. Wrong reasons: the false refusals of A-13 and of A-8 (below) |

## Lens checklist (§11.5): N — numerical correctness

| Case | Fed | Came back |
|---|---|---|
| Empty, length 1 | — | no array parameter: a response has one or two edges |
| DC | an edge at 0 Hz or 0 rad/s | refused by name: "a digital edge must lie strictly between 0 Hz and the Nyquist frequency", "an analog edge must be a positive, finite angular frequency" |
| Nyquist | an edge at fs/2, a sample rate of 5·10⁻³²⁴ | refused by name (the same sentence); a sample rate of gfm with kHz edges: "order: the gain of the design … lies below the smallest positive double", a true reason |
| Silence, full scale | — / an edge or a loss of ±gfm | no signal / refused by name ("at most 1 000" dB) |
| NaN, ±∞ | every number of the entry | refused by name in every case |
| Subnormal, ±0 | edges, loss, attenuation | refused by name, except a loss of 10⁻¹⁵⁰ … 5·10⁻³²⁴ dB: A-8, below |
| `Int` | — | none: the order is computed |
| Band edges far apart | pass 1 … P rad/s (band-pass, band-stop), digital 0.001 … 23 999.999 Hz | A-13 |

**Precision.** `Double` throughout; the order from the strategies of WP-415…417, the edges pre-warped with
`tan(π·f/fs)`. The natural edges of a band scheme are computed in a form that cancels (A-13).

**First input where accuracy is lost** (independent computation in decimal arithmetic, `search3.py`, `search4.py`): the
natural lower edge of a band-pass at ratio 1.0881 errs by 2.2·10⁻⁹ from an upper edge of 5.6·10⁷ (lower edge 1), by
10⁻⁶ from 1.8·10¹⁰, by 10⁻³ from 10¹³ and by more than 100 % from 1.8·10¹⁶. No tolerance was loosened; not an `ALG` row.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-13 | A result is wrong, and a refusal is false where a finite result exists (§11.6; wave 4's precedents A-12 and A-8) | `Sources/ZTronDSPDesign/IIR/FilterOrderStrategy.swift:233` (band-pass: `abs(-ratio * width / 2 + radical)`) and `:236–237` (band-stop: `(width - radical) / (2 * ratio)`), both in `naturalEdges` (`:223`); the refusal it leads to at `IIR/IIRDesign.swift:196–198` | The lower natural edge is the difference of two nearly equal numbers. Butterworth band-pass through the public initialiser, pass 1 … P rad/s, stop 0.5 … 2P, 1/40 dB: relative error 5.03·10⁻⁹ at P = 10⁸ (bound of the golden test 10⁻⁹), 5.31·10⁻⁶ at 10¹¹; from P = 10¹⁷ refused "response: an analog edge must be a positive, finite angular frequency, not [0.0, 1.0881194736627366e+17]" (the edges given are positive and finite). Band-stop: 284 of 300 schemes refused from P = 10¹⁷; the edges become ∞ at 1.778·10¹⁵⁴. Digital at 48 kHz, order 8: 1 … 23 999 Hz 7.39·10⁻⁹; 0.1 … 23 999.9 Hz 5.95·10⁻⁷; 0.01 … 23 999.99 Hz 2.32·10⁻⁴; 0.001 … 23 999.999 Hz 6.43·10⁻³. SciPy's `buttord` has the same formula, so the golden comparison cannot see it. The upper edge stays within 2.5·10⁻¹⁶ | **Blocking** |
| A-8 (wave 4, WP-415, 416) | as A-8 | `IIR/FilterOrderStrategy.swift:245` (`pow(10, 0.1 * loss) - 1`), reached through this package's initialisers (`minimumOrder`, `:80`) | What this package adds: a loss of 10⁻¹⁵⁰ dB (either sign, read by its size as `AnalogPrototype.swift:216–217` documents) is refused "stopband: no finite order meets this scheme" for Butterworth and both Chebyshev families (24 entries per value), where order 257 meets the Butterworth scheme (`VerifierA/py/ellip_order.py`, a closed form in logarithms); the elliptic strategy designs it (the closed form gives order 90), but at 5·10⁻³²⁴ dB refuses "minimumAttenuation: the minimum attenuation must exceed the maximum loss" (`:341–343`, `expm1` underflows), where order 189 meets it | **Blocking** (A-8's grade) |

What would resolve A-13: the stable forms of the same roots, lower = p₀p₁ / (ratio·width/2 + radical) for the band-pass
and lower = 2·ratio·p₀p₁ / (width + radical) for the band-stop (the product of the roots is known), and a refusal only
where no finite edge exists. A-8: `expm1`, as the elliptic strategy and `AnalogPrototype.powerRatioMinusOne` already use.

Backlog: none of this package's own. The FIR roll-off's false reasons are WP-424's (A-NB23).

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-B5 (wave 2, non-blocking): the golden loop asserted no minimality | Yes | Fixed for the low- and high-pass schemes; the band schemes rely on the order equal to the oracle's | `theDesignFromASchemeMeetsItsScheme` passes in Debug ×3 and Release; it asserts (order − 1, order] for the fractional order and a miss of the attenuation by one order less (`FilterOrderTests.swift:201–224`) |
| I-4: no selectivity refused as "selectivity" | No | Fixed: named `stopband` | `aSchemeThatGivesNoSelectivityIsRefusedAsTheStopband` passes; grid: 8 + 4 entries "the edges … are too close to 0 or to each other" |
| Other cycles' changes in this package's files | No | None to judge: `git log` names only the checkpoints m9-docs and fix-m4b for `FilterOrderStrategy.swift`; fix-m4b's change is I-4's `fractional` guard (`:99–107`) | The 640 schemes and the grid above, on that file |

## Change requests filed (FIX-4)

None: A-13 and A-8 are defects of the code, not of the specification.
