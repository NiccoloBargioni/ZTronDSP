# Verifier report — WP-501g, lens A

| Field | Value |
|---|---|
| Package | WP-501g — Window diagnostics at attach: `.logged()`; MATLAB export of the analysis |
| Lens | A (the first lens of the row: A, T) |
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

Runs, probes and references as in `WP-501a-A.md`.

| Check | How it was run | Result |
|---|---|---|
| The report is logged once per attachment when asked and never otherwise | `WindowAnalysisTests.aLoggedWindowIsReportedOncePerAttachmentAndNeverOtherwise`, `aLoggedSynthesisWindowIsReportedOncePerAttachment`, `aLoggedAndAnUnloggedInverseAreDifferentSteps`, `theConstantQStepsAndTheTempogramReportALoggedWindow` (both batches); my probe `recheckA6ALoggedWindowGivenToAnInverseSTFTIsReported` (5 pipelines: a logged analysis window, a logged synthesis window, `STFT.inverse`, both logged, neither); my probe `aLoggedWindowOnALongFrame` (`STFT(frame:hop:window: .hann.logged()); InverseSTFT()` at 2²⁰, 3·2¹⁹, 2²¹ and 2²³ samples, `runs/followups-5.log`) | passed at the frames of the package's tests and of `recheckA6` (1, 1, 1, 2 and 0 reports; `runs/probes-1.log`); **failed above 2²⁰ samples (A-91)**: 1 report at 1 048 576 ("window hann: 1048576 samples, hop 262144"), 0 at 1 572 864, 2 097 152 and 8 388 608, with the pipeline attached and run |
| Golden script | `ExportTests.aWindowAnalysisIsTheWindowAndItsSpectrumWithMarkers` against `script_window-analysis.m` at 10⁻⁹ (both batches); `Scripts/golden.sh --check` and `--octave`; my `check_matlab.py` (statements, variables, axes, labels) | passed: "207 files of 29 generators match the manifest", "11 of 11 golden MATLAB scripts ran under GNU Octave"; "golden window-analysis: 33 statements, 14 variables, 2 axes drawn [sample / amplitude; frequency (bins) / level (dB)]; NaN 0" (`runs/python-2.txt`) |

## Lens checklist (§11.5)

- **A — API, architecture, platform.** Names and shapes per §4–§8. Strategy and Decorator conformance. DEP, EXT and VIS rules. Immutability and no configuration objects (IMM, API-6). Sendable, concurrency and background rules (§9.2). Availability (PLAT-1). UIKit boundary (§8.6). Approval-gated API (§9.5). Typed errors. Public API documented with its threading contract.
  - Names and shapes: `Window.logged()`, `WindowAnalysis.lines`, `description`, `matlabScript()` as §6.4.2 (WIN-5) and §6.14 give them; the api digests equal the built modules (`gates.out`).
  - §5.3, for this package: no catalogue row; the logger (`WindowDiagnostics`) is internal and not a strategy. Conforms.
  - Decorator: `.logged()` returns a `Window` with the shape kept and `isLogged` set, composable with `.symmetric` and `.half` (`Window.swift:131–146`). Conforms.
  - VIS-1: not applicable: no extension point; a client's window is a `.custom` value (WP-501c, checked from outside there). The WIN-5 checks need the internal recorder (`WindowDiagnostics.$recorder`), so they are run inside the package.
  - API-6, IMM: no options object; the report is an immutable value.
  - §9.2: the analysis behind a log runs on the control context when the node is made (`WindowDiagnostics.swift:15–17`); `matlabScript()` runs on the background executor (BG-1). Typed errors: `throws(DSPError)`.
  - PLAT-1: `os.Logger`, iOS 14; nothing above iOS 15. §8.6, §9.5: `lint-bans.sh` clean.
  - VIS-2, both halves on every member (`python/vis2_strict.py`): `WindowDiagnostics.swift` 2 public declarations, `WindowAnalysisExport.swift` 1, 0 without a context and an allocation statement (A-8's lines are at `WindowDiagnostics.swift:29–30` and `:70`).
  - Changes by other cycles to files of this package: D6 of this milestone's cycle added the call to `InverseSTFT`, `ConstantQ`, `ConstantQScale` and `Tempogram` (the last three are M5c's steps, which no later record names). Through lens A: no public signature changed; the inverse's key gained an internal `logs`, so `STFT(window: w.logged()).inverse != InverseSTFT(window: w.logged())`, which CR-039 item 6 states; `logged()`'s documentation names the five steps. The constant-Q steps log with the first atom's length and no hop, as the test reads ("window hann: 7339 samples"). Conforms.

## Findings (VER-4)

| # | Checklist item | Location | Evidence | Severity |
|---|---|---|---|---|
| A-91 | The row's acceptance ("the report is logged once per attachment when asked"); WIN-5 | `Sources/ZTronDSPAnalysis/Windows/WindowDiagnostics.swift:19–21`: `guard let analysis = try? WindowAnalysis(…) else { return }`, under the comment "The window was sampled when its step was lowered, so the analysis exists; a window that cannot be analysed has nothing to log" | A window that the step samples and the analysis refuses is not logged, and nothing says so. `STFT(frame: 1_572_864 / 2_097_152 / 8_388_608, hop: frame / 4, window: .hann.logged()); InverseSTFT()` attaches and runs, and the recorder hears 0 reports; at 1 048 576 it hears 1. The transform takes frames to 2²⁴; the analysis refuses frames above 2²⁰ for a wrong reason (A-90, WP-501f) and above 2²² by its own guard, and `try?` drops both errors. The comment's premise is false for these frames. Reproduce: `VerifierAFollowUps/aLoggedWindowOnALongFrame()` (README §1) | blocking |

What would resolve it: a logged window whose analysis cannot be run writes one line that says so and why ("window hann:
2097152 samples: not analysed: …"), to the logger and the recorder; or the analysis takes every frame a step takes (with
A-90's resolution, up to 2²⁴), documented on `logged()`. The test extended with a frame above 2²⁰.

## Re-verification (FIX-1), from fix cycle 1 on

| Finding | Raised by this lens? | Fix confirmed, or "nothing broken in this lens's domain" | Evidence |
|---|---|---|---|
| A-6 (a logged synthesis window not reported) | yes | fixed (D6), up to 2²⁰ samples (A-91 above) | with the call in the inverse's closure disabled (group UB), `aLoggedSynthesisWindowIsReportedOncePerAttachment` fails with 2 issues ("once.count == 1") and `aLoggedAndAnUnloggedInverseAreDifferentSteps` with 1 (`runs/undo-UB-1.out`); restored, compared byte for byte, `git diff` empty; `recheckA6…` passes |
| A-8 (`lines` and `description` without a threading contract) | yes | fixed (m9-docs) | `WindowDiagnostics.swift:29–30`, `:70`; `vis2_strict.py`: 0 missing |
| GA-3 (the golden scripts never run under Octave) | yes (my audit) | fixed (WP-910) | `golden.sh --octave`: 11 of 11 (`runs/gates.out`) |
| GB-2 (coverage of `STFT.swift`) | no (B) | nothing broken in lens A's domain | no public API changed; the record measures 100.00 % (55 of 55) |

## Change requests filed (FIX-4)

None: A-91 needs no change of the specification.
