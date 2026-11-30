Currency check (§7.3), 2026-11-15: the registered source of this row was confirmed from the specification's register (§7.2 row 8, "FIR, long: uniformly partitioned frequency-domain delay line": Wefers 2015; Gardner 1995; alternative: non-uniform partitioning). No literature search was possible offline, so none was made.

Search of §7.3, made afterwards with network access on 2026-11-15: see `currency-2026-11.md`, row 8. Outcome: the selected algorithm is still current; what the search found beside it, if anything, is in `Docs/Process/changes/CR-020.md`.

# Partitioned convolution: processing (WP-215)

Stability register row 8. Code: `Sources/CZTronDSP/ztd_partitioned.c` (`ztd_partitioned_process`). Tests: `Tests/CZTronDSPTests/PartitionedKernelTests.swift`, suite `PartitionedKernelTests`. Figures are from the iOS 27.0 simulator on the host of §3, and are the same in Debug and in Release.

## Hazard

1. **The transform floor in each partition.** Every block of output is the inverse transform of a sum of spectral products: its error is that of Float32 transforms of length 2B, relative to the largest values that went into them. Where the filter removes most of the signal (a tone in its stop band) the floor is that of the input, not of the output.
2. **Accumulation.** A structure that carried spectra or partial sums from block to block would let that floor grow with time.
3. **Two paths.** A block that is not whole partitions is computed from the first B taps convolved directly plus the rest of the filter from the delay line. The two paths round differently, so the output depends on the block sizes at the level of the floor.
4. **Input and taps near the top of the range.** A window's spectrum (up to twice the transform length times its largest sample), its products with the kernel spectra and their sum over the partitions leave the range of single precision long before the output does, and the transform writes values that are not numbers from inputs of 2⁶⁵ on at some lengths (`real-fft.md`, hazard 5). B-8: a full-scale sine against 512 taps of gFM/1 024 through `Convolve` gave NaN for 4 096 of its 4 096 values, where the convolution is finite (A-8, B-8; gFM is `Float.greatestFiniteMagnitude`).

## Bound or measured behaviour

Against the direct kernel on 7 000 frames of full-scale noise, the largest deviation over nine ways of cutting the input (whole partitions, several, halves, a partition and a frame, frame by frame, 7, two irregular ones, everything at once), relative to the output's peak (acceptance: −100 dB):

| Taps | Partition | Largest deviation |
|---|---|---|
| 2 001 | 512 | −120.8 dB |
| 2 001 | 64 | −120.5 dB |
| 1 000 | 256 | −124.3 dB |
| 300 | 8 | −129.8 dB |
| 100 | 128 | −130.0 dB |
| 65 | 64 | −130.1 dB |
| 64 | 64 | −134.1 dB |
| 1 | 16 | −129.5 dB |

The register has −139 dB; that figure is not reached here for long filters. No latency is added for any block size: an impulse through a 2 001-tap linear-phase filter peaks at the frame the stated latency names, for all nine cuts.

After 110 000 frames of a full-scale square wave the deviation from the direct kernel is still below −100 dB. Silence and subnormal input give exact zeros; after a burst the output is exactly zero once the filter has run out.

Hazard 4, measured 2026-11-30 (`PartitionedKernelTests.fullScaleInputIsConvolvedWithoutOverflow(partition:block:)`, printed as "measured D5 (A-8, B-8)"): six inputs at the top of the range at partitions and blocks of (8, 8), (8, 441), (64, 64), (64, 441), (512, 512), (512, 441) and (2²⁰, 2²⁰), the last on 2²¹ samples against 16 taps: an impulse of gFM against an average, noise × gFM, noise × 10³⁰ and noise × 2⁷⁰ against a windowed sinc, and noise whose level rises from 1 to 2¹²⁷, or falls from it, against the same sinc. Against the direct convolution in double precision, held to the range, the largest distance is 1.16·10⁻⁷ of max|x| · ‖h‖₁ at partitions of 8, 7.88·10⁻⁸ at 64, 8.85·10⁻⁸ and 1.36·10⁻⁷ at 512 (blocks of 512 and of 441) and 2.82·10⁻⁷ at 2²⁰, against a bound of 10⁻⁶; for taps at the top of the range, 4.32·10⁻⁷ (`fullScaleTapsAreConvolvedWithoutOverflow`). Of noise × gFM against 8 taps of 1, 2 230 of the 4 096 true values lie beyond the range, and each comes out as ±gFM at partitions of 8 and 64 and blocks of 8, 64 and 441, as does every output against [gFM] (`aResultBeyondTheRangeIsTheLargestFloat`). Through the stage, B-8's sine against 512 taps of gFM/1 024 gives no value that is not finite among 13 821, within 8.75·10⁻⁷ of the largest value of `DSP.convolve` by `.direct`, against 10⁻⁵ (`ConvolveStageTests.aFullScaleStreamEqualsTheOneShotConvolution(strategy:)`, "measured D5 (B-8)").

## Mitigation

- **Overlap-save, without feedback**: each partition of output is recomputed from the last P input windows, whose spectra are computed once each from the input history. Nothing computed for one block is added to anything computed for another, so nothing accumulates.
- The sum of products is **cleared before every use**.
- Input is cleaned as it enters (RT-6), and the spectra in the delay line and the tail taken from it are flushed when they are made, so a silent input gives an exactly silent output. A slot or a tail held in units of 2^k (below) is flushed at the floor of its true value, 10⁻²⁰ · 2⁻ᵏ, which is `FLT_MIN` from k = 60 on (`ztd_flush_scaled`).
- Hazard 3 is bounded, not removed: both paths are held to −100 dB of the direct kernel, and the kernel header says that different block sizes agree within that, not bit for bit.
- Hazard 4 (CR-040 item 1): the taps are entered times 2⁻ᵗ, t the least power of two that brings ‖h‖₁ to at most 2²⁰ (`partitioned-structure.md`). Each window of input is transformed times 2^−σ, σ = max(0, e − 30) where 2ᵉ is the power of two of its largest magnitude, and σ is held per slot of the delay line, so each window keeps its own. The sum over the partitions is taken in the units 2^σ_ref of the largest window it reads, a product whose units lie more than 2¹²⁶ below being skipped; the output is scaled up once, by 2^(σ_ref + t) in steps of at most 2¹²⁷, and saturates at ±`Float.greatestFiniteMagnitude`. A block that is not whole partitions convolves a scaled copy of the head's samples directly and adds it to the tail in the larger of the two units. With B the partition (8 … 2²⁰) and N = 2B: a scaled window lies below 2³¹, the forward transform's output at most 2 · N · 2³¹ ≤ 2⁵³, a stored kernel spectrum at most 2²⁰/(4B), a product and the sum over the partitions at most 2⁵¹, and the inverse's own intermediates at most N times that, 2⁷²: every transform input stays at most 2⁵¹, under the 2⁶⁰ that `TransformTests.theTransformHoldsInputsOfTwoToTheSixtyAtEveryLength` pins (`real-fft.md`). σ is at most 97 and t at most 132. A window below 2³¹ and taps of ‖h‖₁ at most 2²⁰ make every exponent 0, and the ordinary path is the one before, bit for bit: the 45 partitioned hashes of the probe of fix cycle 1 of M5b are those taken before it.

## Stress test

`PartitionedKernelTests.theStressSignalsStayWithinMinus100dBAndSilenceStaysSilent`, on every signal of `StressFixture.signals` (WP-016) and on a long full-scale passage. With the clearing of the sum removed (so that every partition's output carries the ones before it) the test fails, as do `theOutputIsWithinMinus100dBOfTheDirectKernel` and `noLatencyIsAddedWhateverTheBlockSize`. Checked by making exactly that change, 2026-11-15.

Register audit, 2026-11-21 (WP-905b): the change above made again (it fails as described, and `aResetIsAColdStart` with it). Two more mitigations, one at a time:

- Without the cleaning of the input, the tests above all passed. The filter of the stress test has its smallest taps in its head, and a product of them with the `denormal` signal is already zero. `subnormalInputGivesExactZerosOnBothPaths` was added, with a filter whose largest taps are in its head (255 taps, partitions of 128). Without the cleaning it fails for the three ways of cutting that take the direct head, where a subnormal value comes out and the `denormal` signal no longer gives zeros. Whole partitions still give zeros, because their spectra are flushed.
- Without the flush of the spectra in the delay line and of the tail, every test passes, and no test can tell. The input is already cleaned, so no window holds a value below 10⁻²⁰. A bin or a value of the tail is below it only by the round-off of values above it, and no subnormal value is made from it. What the flush removes lies far under the −100 dB the kernel is held to. The flush keeps the state clean (RT-6); it does not change the output. Recorded as equivalent.

Fix cycle 1 of M5b, 2026-11-30 (findings A-8 and B-8; CR-040 item 1), to be re-verified: hazard 4 and its mitigation are new, and a scaled slot is flushed at the floor of its true value. The stress tests are `PartitionedKernelTests.fullScaleInputIsConvolvedWithoutOverflow(partition:block:)`, `fullScaleTapsAreConvolvedWithoutOverflow` and `aResultBeyondTheRangeIsTheLargestFloat`, with the stage's `ConvolveStageTests.aFullScaleStreamEqualsTheOneShotConvolution(strategy:)`; `PartitionedKernelTests.processingIsAllocationFree` also runs a loud rig (a 2 001-tap sinc on input of 2⁷⁰) and one at the top ([gFM] on input of gFM), lines of that test changed in this cycle. Each change below was made alone, seen failing and undone, 2026-11-30. The kernel as it was fails four kernel tests with 93 issues ("noise × gFM against a windowed sinc, partitions of 8, blocks of 8: 4096 values not finite") and the stage's test with 12 ("4096 values not finite", B-8). Without the window's exponent (σ = 0), `fullScaleInputIsConvolvedWithoutOverflow` and `aResultBeyondTheRangeIsTheLargestFloat` fail with 74 issues. Without the scaling of the head only `aResultBeyondTheRangeIsTheLargestFloat` fails, at blocks of 441 (6 issues: 58 and 490 values not finite): no other case takes the head's sums past the range. Without the saturation, `aResultBeyondTheRangeIsTheLargestFloat` fails with 16 issues (2 230 values ±∞). With every slot summed in its own units, `fullScaleInputIsConvolvedWithoutOverflow` fails with 8 issues, on the rising and falling noise only ("element 4056 is 4.925302767934038e+37 where 1.594187344138601e+36"); without the head's units, with 1 (falling noise, partitions of 64, blocks of 441). The flush at the floor of the true value taken as the plain flush changes no output, and every test passes: what it removes lies far below the resolution of the sum. It is recorded as equivalent, as the flush of the register audit above is.
