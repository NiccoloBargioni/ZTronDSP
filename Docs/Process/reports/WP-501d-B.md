# Verifier report — WP-501d, lens T

| Field | Value |
|---|---|
| Package | WP-501d — `WindowAnalysis`, part 1: gains, noise bandwidth, symmetry, edge values, the tail limit (WIN-4) |
| Lens | T — tests and coverage (the second lens of the row "N, T" in §12) |
| Verifier | B, an agent; not the implementer, not Verifier A, not the integrator |
| Revision reviewed | main tree of 2026-11-30 after fix cycle 1 of M1, M4a, M4b, M5a, M5b and M5c (git tree 5952e996802b, checkpoint "fix-m5c"; the sources are unchanged since; the ledger and the reports of wave 4, the re-verification of M1 and M4a, are added) |
| Fix cycle | 1 |
| Verdict | `blocking` |

## What was received (VER-2)

- [x] The brief (`briefs/55-verifier-b-m5ar.md`), the record of the fix cycle (`fix-cycle-1-WP-501-540.md`), this lens's report of 2026-11-18 (read, then replaced by this one) and the audit of this lens (`audit-m5a-B.md`)
- [x] The specification sections it cites: §6.4 (WIN-4, WIN-6), §9.3, §12 (row WP-501d); CR-039 item 1
- [x] The revision under review, as a checkout that can be run and modified (`checkouts/v-m5ar-b/ZTronDSP`, simulator `ztdsp-27-vm5arb`)
- [x] The test, lint and coverage output: produced here (`.build/runs/`)
- [x] Nothing of the other verifier's findings, and nothing of the implementer's reasoning, before this report was filed — with the exception the brief makes: the record of the fix cycle was read (it names the other lens's findings and holds the implementer's account). No `WP-*-A.md` of these packages and no `audit-m5a-A.md` was opened.

## Acceptance checks run by the verifier (VER-3)

| Check | How it was run | Result |
|---|---|---|
| Reference values for the stock windows | `WindowAnalysisTests.theFiguresOfTheStockWindowsEqualTheReference(name:)` (the `window_analysis` golden: peak, coherent gain, noise gain, noise bandwidth, both normalisation factors within 10⁻¹²) and `shapeAndEdgesOfTheStockWindows`, Debug ×2 and Release ×2 (Analysis 247 tests in 17 suites passed each time) | pass |
| The right verdict for closures that do not decay, diverge, or return NaN far out | `theTailOfACustomWindowIsFollowedWhenItsFunctionIsGiven`, the same runs; my probe `bash VerifierB/run-gates.sh probe:vbTailVerdicts` (`.build/vbprobe/tail-verdicts-none.txt`: eight closures) | the test passes and the untouched code gives the right verdicts on my eight closures (four symmetric oscillating closures `.undefined`, the decaying control `.zero`, `1 + 1/(1 + |t − ½|)` `.value(1.000001)`); but one line the verdict rests on can be removed with every test still passing: finding B-37 |
| Traps (kind 3) | probe `probe:vbSafeRange` (`.build/vbprobe/safe-range.txt`): `analysis(frame:)` and `hop:` at `Int.min`, −1, 0, `Int.max` | refused by name ("a window is analysed on a frame of 1 to 2²² samples, not 9223372036854775807"); `hop: Int.max` returns. No stop |

## Lens checklist (§11.5)

- **T — tests and coverage.** Per expectation (`Tests/ZTronDSPAnalysisTests/WindowAnalysisTests.swift`), the line of
  `Sources/ZTronDSPAnalysis/Windows/WindowAnalysis.swift` changed and what failed (`.build/runs/gate-summary.txt`,
  `expectation-coverage.txt`):

  | Expectation | Line changed (gate) | Failed |
  |---|---|---|
  | `:37` peak | `:228`, peak × 1.01 (`m501d11`) | `:37` |
  | `:38` coherent gain | `:232`, divided by N + 1 (`m501d2`) | `:38` |
  | `:39` noise gain | `:233` (`m501d6`) | `:39` |
  | `:40` noise bandwidth | `:235` (`m501d3`) | `:40` |
  | `:41` amplitude normalisation | `:236`, 2.01 for 2 (`m501d4`) | `:41` |
  | `:42` power normalisation | `:237` (`m501d5`) | `:42` |
  | `:97` Hann symmetric, non-negative, edges 0 | `:238`, the symmetry test inverted (`m501d16`); `:246`, the trailing edge one sample in (`m501d17`) | `:97` |
  | `:98` a stock window's tail is `.zero` | `:255` (`m501d19`) | `:98` |
  | `:101`, `:103`, `:105` Hamming edges, flat top, ramp | `m501d16`, `m501d17`, `m501a` | `:101`, `:103`, `:105` |
  | `:107` no sum to normalise by | `:234` (`m501d18`) | `:107` |
  | `:109` a half window analysed as its samples | `:222` (`m501d22`) | `:109` |
  | `:117` Gaussian `.zero` | `:359` (`m501d8`) | `:117` |
  | `:119`, `:123`, `:126` constant `.value(1)`, raised cosine 0.08 | `:368`, `.zero` for a value (`m501d14`), the value × 1.01 (`m501d21`) | `:119`, `:123`, `:126` |
  | `:128`, `:137` growth is `.unbounded` | `:361`, `.undefined` for growth (`m501d`) | `:128`, `:137` |
  | `:130` an infinity far out | `:354` (`m501d13`) | `:130` |
  | `:140` NaN far out | `:353` (`m501d12`); `:374`, an undefined side combined to `.zero` (`m501d23`) | `:140` |
  | `:142` the test's oscillating closure | `m501d23` | `:142` |
  | `:144` 0 on one side, 1 on the other | `:378`, the default of the combination `.zero` (`m501d24`) | `:144` |
  | `:147`, `:150` 1 + 1/\|t\| tends to 1 | `:365`, the closing-in test tightened (`m501d10`); `m501d21` | `:147`, `:150` |
  | `:153`, `:155` 1/\|t\| and 1/(1 + t²) | `:367`, `.value` for a fall (`m501d20`) | `:153`, `:155` |
  | **the settle check that makes an oscillating tail `.undefined`** | `:366`, `guard hasSettled \|\| isClosingIn else { return .undefined }` removed (`m501d15`) | **nothing: every test passes** (B-37) |

  One expectation of the shape test is not part of this row's acceptance and no gate fails it: `:99` (the overlap
  fields are `nil` without a hop, WP-501f's).
- **COV-3:** `WindowAnalysis.swift` 100.00 % (472 of 472 lines; shared with WP-501e and WP-501f).
- Deterministic: no random input, no sleep; the background test checks `BackgroundWork.isCurrent` inside the closure.
  Negative paths: `whatCannotBeAnalysedIsATypedError`, cancellation; my `Int` probes above.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| B-37 | Lens T: "every acceptance check … fails when the implementation is broken"; the brief: "A check that still passes with the implementation broken is blocking"; wave 4, kind 6 (the unit is the expectation) | `Sources/ZTronDSPAnalysis/Windows/WindowAnalysis.swift:366`; `Tests/ZTronDSPAnalysisTests/WindowAnalysisTests.swift:141`–`:142` | With the settle check of `:366` removed, a tail that keeps oscillating is read as the value of its last probe. The test's oscillating closure (`$0 >= 0 && $0 <= 1 ? 1 : sin($0)`) is not symmetric about t = ½, so its two sides read different values and the combination (`:377`) still gives `.undefined`: the expectation `:142` passes. `bash VerifierB/run-gates.sh m501d15`: exit 0, every test of `WindowAnalysisTests` passes (`.build/vbmut/m501d15.out`). `bash VerifierB/run-gates.sh gprobe:m501d15:vbTailVerdicts` against `probe:vbTailVerdicts`: with the line removed, `cos(3(t − ½))` reads `.value(-0.807)`, `1 + cos(3(t − ½))/2` `.value(0.596)`, `cos((t − ½)²)` `.value(-0.536)`, `cos(t − ½) + 2` `.value(2.670)`; untouched, all four read `.undefined` (`.build/vbprobe/tail-verdicts-m501d15.txt`, `tail-verdicts-none.txt`). So "the right verdict for closures that do not decay" rests on a line no test pins. Resolve: add to the tail test a closure symmetric about t = ½ that oscillates without decaying, for example `{ cos(3 * ($0 - 0.5)) }`, expecting `.undefined` | blocking |

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| — (no finding of this lens in WP-501d in wave 2) | — | — | — |
| A-3, B-10, GA-2, GB-5 (D5: a jump placed between the frame's samples; CR-039 item 1) | B-10 yes (WP-501e) | nothing broken in this lens's domain: the golden figures and the tail verdicts of this row pass with D5, and every gate above is caught except `m501d15`, which D5 did not touch | the runs above |
| A-4, GA-4, B-11 (D4: the first null; the threshold pinned) | B-11 yes (WP-501f) | nothing broken in this lens's domain: the gains of this row do not read the spectrum | `m501d2` … `m501d6`, `m501d11` |
| Other cycles (kind 4) | — | no other cycle changed `WindowAnalysis.swift` or `WindowAnalysisTests.swift` | section 1 of the records of M1, M4a, M4b, M5b, M5c |

## Change requests filed (FIX-4)

None. CR-039 item 1 already records the grids of WIN-4 against WIN-6; B-37 is a missing test, not a defect of the
specification.
