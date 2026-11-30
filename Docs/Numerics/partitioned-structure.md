Currency check (§7.3), 2026-11-15: the registered source of this row was confirmed from the specification's register (§7.2 row 8, "FIR, long: uniformly partitioned frequency-domain delay line": Wefers 2015; Gardner 1995; alternative: non-uniform partitioning). No literature search was possible offline, so none was made.

Search of §7.3, made afterwards with network access on 2026-11-15: see `currency-2026-11.md`, row 8. Outcome: the selected algorithm is still current; what the search found beside it, if anything, is in `Docs/Process/changes/CR-020.md`.

# Partitioned convolution: delay-line structure and kernel spectra (WP-214)

Stability register row 8. Code: `Sources/CZTronDSP/ztd_partitioned.c` (`ztd_partitioned_create`, `ztd_partitioned_spectrum`). Tests: `Tests/CZTronDSPTests/PartitionedKernelTests.swift`, suite `PartitionedStructureTests`. Figures are from the iOS 27.0 simulator on the host of §3, and are the same in Debug and in Release.

## Hazard

1. **The transform floor.** Each partition of the filter is transformed once, in Float32: its spectrum carries an error of about 1e-7 of its largest bin (E-30), which every output of the kernel then inherits.
2. **Conventions.** vDSP's real transform returns twice the transform, does not scale its inverse, and packs a spectrum of 2B real values as B real and B imaginary ones in which index 0 holds two different real bins, bin 0 and bin B. A factor or a bin misplaced here is not a rounding error: it is a wrong filter, and at one bin only it would pass a test on broadband noise.
3. **Transform lengths.** Creating a setup is not a safe test of a length (E-09).
4. **Taps near the top of the range.** A partition's spectrum is up to twice its length times its largest tap (the convention of hazard 2) before the scale of 1/(4N) is folded in: 512 taps of gFM/1 024 have gFM/2 in bin 0 by the definition and twice that by the convention, and the spectra the kernel held for them read NaN and +∞ (B-8; gFM is `Float.greatestFiniteMagnitude`).

## Bound or measured behaviour

The spectra the kernel holds equal the transform of each partition, computed from the definition in double precision, within 1.3e-7 of the largest bin of the partition (the largest error over all the cases tested; tolerance 1e-6): 1, 5, 8 and 9 taps in partitions of 8; 300 and 1 000 in 64; 1 000 in 256; 2 001 in 512. Where the taps make the bins small integers the spectra are exact.

Hazard 4, 2026-11-30 (`PartitionedStructureTests.theSpectraOfLargeTapsAreReportedAsTheyAre`): for 512 taps of gFM/1 024 in a partition of 512 the accessor reports the transform of the taps as given, every bin finite and held within 10⁻⁶ of the largest bin of the definition in double precision; for the taps [±gFM, ±gFM], whose bin 0 is ±2 · gFM, it reports ±gFM there and finite values elsewhere. The output of such taps is measured with the processing (`partitioned-processing.md`, hazard 4).

## Mitigation

- The kernel spectra are computed **once, when the kernel is created**, from the taps as given times a power of two (below); nothing is recomputed or accumulated at run time.
- Hazard 4 (CR-040 item 1): the taps are entered times 2⁻ᵗ, t the least power of two that brings ‖h‖₁, summed in double precision, to at most 2²⁰ (`ZTD_PARTITIONED_TAPS`); t is 0 for taps of a smaller norm and for taps that are all 0, and at most 132, since ‖h‖₁ is at most 2²⁴ · 2¹²⁸. A stored bin is then at most 2²⁰/(4B), and the processing scales its output back by 2ᵗ (`partitioned-processing.md`). For t = 0 the spectra are those of before, bit for bit: the 45 partitioned hashes of the probe of fix cycle 1 of M5b are unchanged.
- The scale that makes the inverse transform of a product the convolution itself, 1 / (4N), is **a power of two** and is folded into the stored spectra: exact. The accessor undoes it, exactly. It also undoes 2⁻ᵗ, in double precision, and reports a bin beyond the range of single precision as ±`Float.greatestFiniteMagnitude` (`ztd_partitioned_reported`).
- The two real bins are handled as what they are, in the spectra, in the products (`ztd_partitioned_convolve`) and in the accessor.
- The partition is **admitted by arithmetic** (a power of two from 8 up, so that the transform length is a documented one); a setup is created only then.

## Stress test

`PartitionedStructureTests.theSpectraOfTheStressSignalsAreExactWhereTheirEnergyIs`: taps taken from the `dc`, `nyquist`, `impulse` and `white-noise` signals of `StressFixture.signals` (WP-016) put the energy of a partition in bin 0, in bin B, evenly in all bins. With bin B left out of what the accessor returns the test fails on `nyquist`, and `theSpectraEqualTheTransformOfEachPartition` fails with it. Checked by making exactly that change, 2026-11-15.

Register audit, 2026-11-21 (WP-905b): the change above made again (it fails as described), and two more, one at a time. Admitting a partition that is not a power of two fails `thePartitionMustBeAPowerOfTwoFromEightUp` (24 is accepted). A scale one step above 1 / (4N) fails `theSpectraOfTheStressSignalsAreExactWhereTheirEnergyIs`: the `dc` and `nyquist` taps no longer read back as exactly 32, nor the impulse as exactly 1. The scale is exact, and the test sees it.

Fix cycle 1 of M5b, 2026-11-30 (finding B-8; CR-040 item 1), to be re-verified: hazard 4 and its mitigation are new, and the accessor reports the transform of the taps as given. The stress test is `PartitionedStructureTests.theSpectraOfLargeTapsAreReportedAsTheyAre`, with those of the processing (`partitioned-processing.md`); each change below was made alone, seen failing and undone, 2026-11-30. Without the exponent of the taps (t = 0), three kernel tests in two suites fail with 23 issues ("error → 1.998046875" for the spectra; "a full-scale sine against 512 taps of gFM/1 024 (B-8), partitions of 512, blocks of 512: 4096 values not finite"), and the stage's `ConvolveStageTests.aFullScaleStreamEqualsTheOneShotConvolution(strategy:)` with 12. With the accessor's power of two left at 1, `theSpectraOfLargeTapsAreReportedAsTheyAre` fails with 4 issues ("error → 1.0").
