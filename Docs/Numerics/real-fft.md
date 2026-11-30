Currency check (§7.3), 2026-11-15: the registered source of this row was confirmed from the specification's register (§7.2 row 1, "Real FFT: vDSP DFT, lengths 2ⁿ and f·2ⁿ": Apple vDSP, E-09; alternative: MPSGraph FFT for batches). No literature search was possible offline, so none was made.

Search of §7.3, made afterwards with network access on 2026-11-15: see `currency-2026-11.md`, row 1. Outcome: the selected algorithm is still current; what the search found beside it, if anything, is in `Docs/Process/changes/CR-020.md`.

# Real FFT (WP-502)

Stability register row 1. Code: `Sources/ZTronDSPAnalysis/Nodes/TransformPlans.swift` (`VDSPFFTPlan`, `DoubleDFT`), `Transform/FFTBackend.swift`, `Transform/DFT.swift`; the decibel floor is applied in `Nodes/SpectralValueNode.swift`. Tests: `Tests/ZTronDSPAnalysisTests/TransformTests.swift`, and `StabilityTests.swift` for the figures below. Figures are from the iOS 27.0 simulator on the host of §3, measured in Debug; the tests that bound them pass in Debug and in Release.

## Hazard

1. **Round-off grows with the length.** Each of the log₂ N levels of the transform adds an error of the order of ε times the values it combines. The transform is backward stable: what it returns is the exact spectrum of a slightly different frame. Seen from the spectrum, that is an absolute error of about the same size in every bin, proportional to the frame's largest bin.
2. **A small bin beside a large one.** A bin far below the frame maximum carries that same absolute error, so its relative error has no bound. The logarithm of such a bin, in decibels or in a cepstrum, is the logarithm of noise.
3. **The conventions of the library.** `vDSP_DFT_zrop` takes the even and the odd samples apart, returns twice the DFT with the Nyquist bin in the place of the imaginary part of bin 0, and its inverse returns N times the signal. A factor left in is 6 dB; a bin left where the library puts it is a wrong spectrum. Neither is round-off, and neither shows on a signal without energy at the Nyquist frequency.
4. **Lengths.** A setup asked for a length outside the documented rule may be refused, may crash, or may be granted and wrong (E-09), and a length above 2²⁴ points, `DSP.longestTransformLength`, is refused when the stage is attached. The rule had a lower bound and no upper one: `HPSS(select: .harmonic, frame: 1 << 40, …)` made its window of 2⁴⁰ samples and ended the process (A-24, its root A-NB20), and `STFT(frame: Int.max)` was refused with nearest lengths of which one is not a transform length (A-NB22, BL-14).
5. **The range.** The transform writes values that are not numbers from inputs of 2⁶⁵ on at some lengths (below), far under the top of single precision, and `vDSP_zvabs` gives NaN, not +∞, where the squares of a bin's parts overflow, for parts from about 1.3·10¹⁹ on (measured on the simulator). A-25: `STFT(frame: 256, hop: 64)` and `InverseSTFT()` of noise × 10³⁰ gave NaN for 3 903 of 4 096 samples, though every intermediate of the noise is representable, and a DC of `Float.greatestFiniteMagnitude` gave NaN (the root of A-NB19).

## Bound or measured behaviour

This re-measures the figure of E-30, whose probe was not kept. The worst deviation of the single-precision transform from the double-precision DFT of the same samples, over the nine signals of `StressFixture.signals` (WP-016), relative to the frame's largest bin; and of the forward transform followed by the inverse, relative to the signal's peak:

| Length | Forward | Forward, then inverse |
|---|---|---|
| 16 | 5.0·10⁻⁸ | 1.2·10⁻⁷ |
| 48 | 1.1·10⁻⁷ | 3.6·10⁻⁷ |
| 80 | 1.1·10⁻⁷ | 3.6·10⁻⁷ |
| 240 | 1.2·10⁻⁷ | 3.6·10⁻⁷ |
| 1 024 | 1.2·10⁻⁷ | 4.8·10⁻⁷ |
| 4 096 | 1.4·10⁻⁷ | 6.6·10⁻⁷ |
| 16 384 | 1.7·10⁻⁷ | 6.0·10⁻⁷ |

The register has "about 8·10⁻⁸"; the floor measured here is of that order and up to twice the figure at the long lengths. The tests hold it to 2.5·10⁻⁷ and the round trip to 1.5·10⁻⁶. `silence`, `impulse` and `denormal` transform exactly at every length, the last one in the subnormal range; `dc` and `nyquist` do at every length but 240, where they are off by 7·10⁻⁹.

Hazard 2, on a Hann-windowed full-scale sine of 4 096 points (the `full-scale-sine` signal): the largest error of a bin relative to the bin itself, by how far the bin lies below the frame maximum.

| Below the maximum | Error of the bin, of itself |
|---|---|
| 0 to 60 dB | 3.7·10⁻⁶ |
| 60 to 80 dB | 5.7·10⁻⁵ |
| 80 to 100 dB | 4.1·10⁻⁴ |
| 100 to 120 dB | 1.0 % |
| 120 to 140 dB | 14 % |
| 140 to 160 dB | 58 % |
| beyond 160 dB | 14 to 67 times the bin |

So a bin 100 dB below the peak is known to a per cent, as §6.1 says, and one 140 dB below it is not known at all.

In decibels: on amplitude-normalised Hann frames of 1 024 samples of every stress signal, with a floor 80 dB under full scale, single precision is within 7.3·10⁻⁴ dB of the definition computed in double precision (test bound: 0.05 dB). With the default floor of −160 dB every value is finite and at or above the floor, and what lies between about −137 dB under the frame maximum and the floor is the noise of the transform.

Hazard 5, measured 2026-11-30 on `ztdsp-27` (iOS 27.0), in Debug and in Release with the same figures: the least e from 50 to 127 at which `VDSPFFTPlan` writes a value that is not finite, at 63 lengths (2ⁿ, 3 · 2ⁿ, 5 · 2ⁿ and 15 · 2ⁿ from n = 4 up to 2²¹). Forward, seeded noise in ±1, a constant of 1 and an impulse of 1, each times 2ᵉ; inverse, a spectrum of seeded noise times 2ᵉ. A cell reads noise / constant / impulse / inverse, and "–" where no e up to 127 gives such a value.

| n | 2ⁿ | 3 · 2ⁿ | 5 · 2ⁿ | 15 · 2ⁿ |
|---|---|---|---|---|
| n = 4 | 127/124/–/126 | 126/123/–/125 | 125/122/–/124 | 124/121/–/123 |
| n = 5 | 75/123/–/72 | 124/122/–/124 | 124/121/–/123 | 124/120/–/123 |
| n = 6 | 74/122/–/72 | 124/121/–/123 | 124/120/–/123 | 123/119/–/122 |
| n = 7 | 75/121/–/71 | 74/120/76/72 | 73/119/76/71 | 72/118/76/70 |
| n = 8 | 73/120/–/70 | 73/119/76/71 | 72/118/76/71 | 72/117/76/69 |
| n = 9 | 75/119/–/70 | 72/118/76/70 | 72/117/76/70 | 71/116/76/69 |
| n = 10 | 73/118/–/70 | 72/117/76/70 | 71/116/76/70 | 71/115/76/69 |
| n = 11 | 72/117/–/70 | 71/116/76/70 | 71/115/76/69 | 70/114/76/68 |
| n = 12 | 71/116/–/70 | 71/115/76/69 | 71/114/76/69 | 69/113/76/68 |
| n = 13 | 71/115/–/69 | 70/114/76/69 | 70/113/76/68 | 69/112/76/67 |
| n = 14 | 71/114/–/69 | 70/113/76/68 | 69/112/76/67 | 68/111/76/66 |
| n = 15 | 70/113/–/68 | 69/112/76/68 | 69/111/76/67 | 68/110/76/66 |
| n = 16 | 70/112/–/69 | 69/111/76/67 | 69/110/76/66 | 67/109/76/66 |
| n = 17 | 70/111/–/67 | 68/110/76/67 | 68/109/76/66 | 67/108/76/65 |
| n = 18 | 70/110/–/68 | 68/109/76/66 | 68/108/76/65 |  |
| n = 19 | 69/109/–/67 | 68/108/76/66 |  |  |
| n = 20 | 68/108/–/67 |  |  |  |
| n = 21 | 68/107/–/66 |  |  |  |

The least, q, is 65: the inverse at 1 310 720 and 1 966 080 points. Forward noise first fails at 2⁶⁷ (983 040 and 1 966 080 points), a constant at 2¹⁰⁷ to 2¹²⁴, and an impulse at 2⁷⁶ at the lengths f · 2ⁿ from 384 on, never at a power of two. A setup of 2²⁴ points was granted. The probe that measured this, `TransformOnsetProbe`, was deleted after fix cycle 1 of M5b used it, as its brief asks; what the frame nodes rely on is pinned by `TransformTests.theTransformHoldsInputsOfTwoToTheSixtyAtEveryLength`: inputs of 2⁶⁰, forward and inverse, at the 63 lengths, every value finite. At 2⁶⁶ that test fails for the inverse at 12 lengths, from 327 680 to 2 097 152 points, so it is not vacuous.

## Mitigation

- **Tolerances are relative to the frame maximum** wherever a spectrum is held against a reference: in the acceptance tests (`complexDeviation`, `Tolerance.relativeToMaximum`), and in the product in `InversionMeasurement`, which holds the error of a frame against the largest value of that frame (§6.13).
- **Decibel floors.** `Decibels(reference:floor:)` clamps in the linear domain before the logarithm (Core's `DSP.decibels`, called from `SpectralValueNode` with the step's floor), so a bin the transform cannot resolve reads the floor at worst and never −∞ (NUM-1). `Cepstrum(floor:)` does the same for its logarithm (`cepstrum.md`). A floor, or a display range, that ends 80 dB or less under the frame maximum hides the floor of the transform altogether.
- **The library's conventions are absorbed in one place**, `VDSPFFTPlan`: the signal is halved while it is split (exact, but for the last bit of a subnormal), the Nyquist bin is moved to its place, the inverse is scaled by 1/N. `TransformTests.theForwardTransformIsTheUnscaledDFT` holds the result against the definition, and `aConstantAndTheNyquistSignalLandInTheirBins` against the two bins a factor or a misplaced bin would spoil.
- **Lengths are admitted by arithmetic** (`TransformLength.admit`); no setup is created for a length the rule refuses (`anIllegalLengthIsATypedErrorAndNoSetupIsCreatedForIt`). The rule ends at 2²⁴ points (`DSP.longestTransformLength`, CR-040 item 3) in `StageValidation.transformLength`, `TransformLength.admit` and `VDSPFFTBackend.supports`: a longer frame is refused when the stage is attached, before any buffer is made (`TransformTests.theBackendAndThePlansTakeAtMostTwoToTheTwentyFour`, `StageValidationRangeTests.theLongestTransformIsTwoToTheTwentyFour` in `Tests/ZTronDSPCoreTests/ToolkitTests.swift`, `HPSSTests.aFrameLongerThanATransformIsRefusedWhenAttached`).
- **Hazard 5: a band for the frame nodes** (CR-040 item 1). A frame whose largest binary exponent, times its window, is at most 40 (`FloatScaling.band`) is transformed as it is: the transform's input stays below 2⁴², 23 octaves under the q of 65 measured above, and its bins below 2⁶⁶. Above it `STFT` transforms the frame times 2^−e and scales the bins back by 2ᵉ, saturating at ±`Float.greatestFiniteMagnitude`, and `InverseSTFT` does the same with the largest exponent of a spectrum's parts. `Magnitude` and `Power` take the magnitudes of `vDSP_zvabs` and, where their sum is not finite, form every magnitude that is not finite again in double precision (`FloatScaling.magnitudes`); `Power` is clipped to [0, `Float.greatestFiniteMagnitude`]. `OverlapAdder` holds the window divided by a head-room 2ᶜ, c = ⌈log₂ S₁⌉ + 1 with S₁ the largest sum of |w| over the frames that cover a sample, so that the sum of the frames stays below gFM · S₁/2ᶜ ≤ gFM/2 (gFM is `Float.greatestFiniteMagnitude`), and writes ±gFM beyond the range. A product by a power of two is exact for normal values: of the 411 hashes of the probe of fix cycle 1 of M5b only `stft-inverse-denormal` moved (624d6e138d45be5a to 279c66bd00bb8e05), a fixture of 2⁻¹⁴³ whose products with the window held times 2⁻ᶜ are subnormal; with the head-room forced to 0 that hash is the old one again.
- **Double precision where figures are derived**, not displayed: the window analysis, the cepstral steps and the inversion analysis use `DoubleDFT`, whose floor is nine orders lower.

## Stress test

`StabilityTests.theErrorOfASinglePrecisionTransformIsAFloorUnderTheFrameMaximum` (the floor, on every signal of `StressFixture.signals`, seven lengths), `aBinFarBelowTheFrameMaximumIsKnownToAFloorOnly` (hazard 2, on `full-scale-sine`) and `decibelsOfEveryStressSignalAreNumbersAtOrAboveTheirFloor` (the mitigation, on every signal). With the floor of the conversion removed (`SpectralValueNode` passing −∞ in place of the floor it was given) the last one fails for eight of the nine signals: values as low as −379 dB where a floor of −160 dB or of −80 dB was asked for, up to 299 dB from what double precision reads. So do `ValueStepTests.silenceIsTheFloorAndNeverMinusInfinity`, `aFullScaleSineReadsZeroDecibelsWithEitherValue`, `aSpectrogramFillsItsFeedAndLeavesTheSamplesAlone` and `InversionTests.decibelsInvertWhereNoValueIsAtTheFloor`. With the Nyquist bin left where the library puts it (hazard 3) the first one fails as well, with twenty other tests. Both checked by making exactly that change, 2026-11-15.

Fix cycle 1 of M5b, 2026-11-30 (findings A-24, A-25, A-NB20, A-NB22 and BL-14, and the root of A-NB19; CR-040 items 1 and 3), to be re-verified: hazard 4 has an upper end, and hazard 5, its table and its band are new. The stress tests are `TransformTests.theTransformHoldsInputsOfTwoToTheSixtyAtEveryLength`, `STFTTests.theBinsFollowAPowerOfTwoOfTheSignalExactly(j:)` (j = 50, 80 and 100: the bins of noise times 2ʲ are those of the noise times 2ʲ, bit for bit) and `OverlapAdderTests.fullScaleFramesAreOverlapAddedWithoutOverflow` (`Tests/ZTronDSPCoreTests/StatefulToolkitTests.swift`), with `STFTTests.aFullScaleSignalGivesFiniteBins`, `ValueStepTests.aLargeSpectrumHasFiniteMagnitudesAndPowers`, `InverseSTFTTests.aRoundTripOfALargeSignalIsTheScaledRoundTrip(scale:)`, `InverseSTFTTests.aSpectrumBeyondTheRangeGivesFiniteSamples` and `RhythmSeparationStabilityTests.theFrameNodesHoldTheStressSignalsAtTheTopOfTheRange`. Measured ("measured D6 (A-25)"): `STFT(frame: 256, hop: 64)` and `InverseSTFT` of noise × 10²⁰ and × 10³⁰ give no sample that is not finite, and from sample 448 on lie within 3.52·10⁻⁷ and 3.02·10⁻⁷ of the peak of the round trip times the scale, against 10⁻⁶; at 2¹⁰⁰ the round trip is the scaled one, bit for bit. The stress fixtures times 2⁶⁰ through the frame nodes lie within 1.17·10⁻⁷ of their own outputs times the factor, and their 72 outputs times gFM are finite ("measured D6 (NUMS-2)"). Each change below was made alone, seen failing and undone, 2026-11-30. Without `STFT`'s scaling four tests fail with 140 issues ("a DC of greatestFiniteMagnitude: 9984 bins not finite", "noise × 2^80: 3944 bins not finite"); without the clip of the bins scaled back, three with 33; without `InverseSTFT`'s scaling, three with 12. Without the head-room of the overlap-add, `fullScaleFramesAreOverlapAddedWithoutOverflow` fails (frames of 1.5 · 2¹²⁷); without its clamp, `OverlapAdderTests.anOutputBeyondTheRangeIsTheLargestFloat` (2 issues) and two tests of the frame nodes (6). Without the clip of `Power`, `aLargeSpectrumHasFiniteMagnitudesAndPowers` fails (1 issue). Without the magnitudes formed again, five tests fail with 154 issues; they fail the same when the magnitudes are formed again only for a +∞, which `vDSP_zvabs` does not give on the simulator. Without the upper end of the rule, `StageValidationRangeTests.theLongestTransformIsTwoToTheTwentyFour` fails with 8 issues (Int.max "the nearest are 8646911284551352320 and 9223372036854775807", BL-14's message), and without the backend's bound, `TransformTests.theBackendAndThePlansTakeAtMostTwoToTheTwentyFour` with 3. `HPSSTests.aFrameLongerThanATransformIsRefusedWhenAttached` on the code as it was made the window of 2⁴⁰ samples, 8.8 GB resident within 17 s, and was stopped after 49 s.
