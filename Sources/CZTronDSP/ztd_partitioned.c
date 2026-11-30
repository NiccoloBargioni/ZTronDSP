#include <float.h>
#include <math.h>

#include "ztd_internal.h"
#include "ztd_vdsp.h"

/* Partitioned convolution (WP-214, WP-215): a long FIR as a uniformly partitioned
   frequency-domain delay line (Wefers 2015, ch. 5; Gardner 1995 for the direct head).

   The filter is cut into P partitions of B taps. With N = 2B, partition i is zero-padded to N
   and transformed once, when the kernel is created: its spectrum H_i. The input is cut into
   partitions of B frames on a grid counted from the kernel's first frame. When partition t is
   complete, the window made of partitions t - 1 and t is transformed: X_t, kept in a delay line
   of the last P such spectra. Then

       Y_t = sum over i of H_i * X_(t - i)

   and the last B frames of its inverse transform are the B outputs of partition t (overlap-save:
   the first B frames are the wrapped part of the circular convolution and are dropped).

   The kernel adds no latency, for any block size. A block that brings a whole partition on the
   grid takes the path above: two transforms and P spectral products for B frames. Frames that
   arrive as part of a partition cannot wait for the rest of it, so they are computed as

       y[n] = (first B taps, convolved directly with the input)  +  tail[n]

   where the tail, the contribution of partitions 1 … P - 1 of the filter, depends only on input
   partitions that are already complete: it is one inverse transform of
   sum over i >= 1 of H_i * X_(t - i), computed the first time a partition needs it.

   vDSP's real transform (vDSP_DFT_zrop) packs a spectrum of N real values as B real and B
   imaginary values, with the two purely real bins sharing index 0: real[0] is bin 0 and
   imaginary[0] is bin B. Forward it returns twice the transform; inverse it is not scaled. The
   kernel spectra are therefore stored scaled by 1 / (4N), an exact power of two, so that the
   inverse of a product is the convolution itself.

   The range (CR-040 item 1). The transform computes in single precision, and returns values
   that are not numbers for inputs far below the largest float (from 2^65 at some lengths of
   the simulator's, D0.6 of fix cycle 1 of M5b); the products and the sums of the delay line
   reach the largest input times the taps' l1 norm ||h||. Nothing large enters a computation as
   it is given:
     - the taps enter the head and the partitions times 2^-t, the power of two t >= 0, fixed at
       creation, that brings ||h|| to at most 2^ZTD_PARTITIONED_TAPS;
     - a window whose largest magnitude reaches 2^(ZTD_PARTITIONED_INPUT + 1) is transformed
       times 2^-s, s = e - ZTD_PARTITIONED_INPUT with 2^e <= max |x| < 2^(e + 1), so that it stays
       below 2^(ZTD_PARTITIONED_INPUT + 1); the slot of the delay line keeps its s. One exponent
       for the whole line would push every quiet window after a loud one down for P partitions,
       where the flush and the subnormal range erase it: each window keeps its own;
     - the sum over the partitions is taken in units of 2^r, r the largest s of the slots it
       reads: a slot of a smaller s enters times 2^(s - r), and not at all below 2^-126, where
       its share is below 2^-126 of the sum. The output is then in units of 2^(r + t), and is
       scaled up once, each value beyond the range of a float set to +-FLT_MAX;
     - the direct head convolves the region it reads scaled the same way, and the tail is added
       in the larger of the two units before the output is scaled up.
   The numbers, with B from 8 to 2^20 and N = 2B: the forward transform's input is below 2^31,
   its output (twice the transform) at most 2 · N · 2^31 <= 2^53; a stored kernel spectrum is at
   most 2 · 2^20 / (4N), a product at most 2^53 · 2^20 / (4B) <= 2^51; the sum over the
   partitions, the input of the inverse, is at most the largest input times ||h||, 2^31 · 2^20 =
   2^51, and the inverse's intermediates at most N times that, 2^72, which is finite. So every
   transform takes inputs of at most 2^51, below the 2^60 that the test
   theTransformHoldsInputsOfTwoToTheSixtyAtEveryLength pins on every OS it runs on. s is at most
   127 - 30 = 97, so 2^-s is one normal float; t is at most 132 (||h|| <= 2^24 · 2^128), so
   r + t is at most 229, which the output takes in steps of 2^127.
   For windows below 2^31 and taps whose ||h|| is at most 2^20 every exponent is 0, and the
   kernel computes what it computed before these exponents, value for value.

   State (RT-6). The window holds the input as given, cleaned as it enters (ztd_flush_state). A
   slot of the delay line and the tail hold values in units of a power of two, 2^k: they are
   flushed at the floor of the true value, which is ZTD_STATE_FLOOR · 2^-k in those units, and
   FLT_MIN from k = 60 on, where that would be subnormal (ztd_flush_scaled). No stored value is
   subnormal, and none is below the floor of what it stands for. */

/* The binary exponent at or above which a window is scaled down before its transform: a window's
   largest magnitude then stays below 2^(ZTD_PARTITIONED_INPUT + 1). See the derivation above. */
#define ZTD_PARTITIONED_INPUT 30
/* The bound on the scaled taps' l1 norm: 2^ZTD_PARTITIONED_TAPS. */
#define ZTD_PARTITIONED_TAPS 20

typedef struct ztd_partitioned {
    uint32_t channels;
    uint32_t count;      /* taps */
    uint32_t partition;  /* B */
    uint32_t partitions; /* P */
    uint32_t head_count; /* taps of the direct head: min(count, B) */
    uint32_t fill;       /* frames of the current input partition already in: 0 ..< B */
    uint32_t newest;     /* slot of the delay line that holds the latest complete window */
    bool tail_ready;     /* `tail` holds the tail of the current partition */
    int32_t taps_exponent; /* t: the taps enter the head and the spectra times 2^-t */
    vDSP_DFT_Setup forward, inverse;
    float *head;         /* the first head_count taps times 2^-t, reversed for vDSP_conv */
    float *spectra;      /* P spectra: B real then B imaginary each, scaled by 1 / (4N) */
    float **window;      /* per channel: the previous partition, then the current one (2B) */
    float **line;        /* per channel: the delay line, P slots of 2B */
    int32_t *exponents;  /* channels × P: the s of the window each slot of each delay line holds */
    float **tail;        /* per channel: B frames */
    int32_t *tail_exponent; /* per channel: the tail is held in units of 2^tail_exponent */
    float *even, *odd;   /* B each: a window split for the forward transform */
    float *sum_real, *sum_imaginary; /* B each: the accumulated product */
    float *time_even, *time_odd;     /* B each: the inverse transform */
    float *scratch;      /* 2B: the scaled copy of the region a direct head reads */
} ztd_partitioned_t;

/* 2^e as a float, for e in -126 ... 127: built from its bits. */
static float ztd_power_of_two(int32_t e) ZTD_NONBLOCKING {
    const uint32_t bits = (uint32_t)(e + 127) << 23;
    float value;
    memcpy(&value, &bits, sizeof value);
    return value;
}

/* 2^e, or 0 below 2^-126: the factor of a share too small to count. */
static float ztd_power_of_two_or_zero(int32_t e) ZTD_NONBLOCKING {
    return e < -126 ? 0.0f : ztd_power_of_two(e);
}

/* The shift of a run whose largest magnitude has the bits `largest` (sign cleared):
   max(0, e - ZTD_PARTITIONED_INPUT) with 2^e <= |v| < 2^(e + 1); 0 for zeros and subnormals. */
static int32_t ztd_partitioned_shift_of(uint32_t largest) ZTD_NONBLOCKING {
    const int32_t exponent = (int32_t)(largest >> 23) - 127;
    return exponent > ZTD_PARTITIONED_INPUT ? exponent - ZTD_PARTITIONED_INPUT : 0;
}

/* The power of two a run of `count` values is scaled down by: max(0, e - ZTD_PARTITIONED_INPUT),
   where 2^e is the exponent of the largest magnitude, found as the largest of
   (bits & 0x7fffffff); 0 for a run of zeros or subnormals. */
static int32_t ztd_partitioned_shift(const float *values, uint32_t count) ZTD_NONBLOCKING {
    uint32_t largest = 0;
    for (uint32_t index = 0; index < count; index++) {
        uint32_t bits;
        memcpy(&bits, values + index, sizeof bits);
        bits &= 0x7fffffffu;
        if (bits > largest) largest = bits;
    }
    return ztd_partitioned_shift_of(largest);
}

/* values · 2^k for k > 0, in steps of at most 2^127 with vDSP_vsmul, then every value beyond the
   range set to +-FLT_MAX by a C loop (CR-040 item 1). */
static void ztd_scale_up_saturating(float *values, uint32_t count, int32_t k) ZTD_NONBLOCKING {
    while (k > 0) {
        const int32_t step = k > 127 ? 127 : k;
        const float factor = ztd_power_of_two(step);
        vDSP_vsmul(values, 1, &factor, values, 1, count);
        k -= step;
    }
    for (uint32_t index = 0; index < count; index++) {
        const float value = values[index];
        if (value > FLT_MAX) values[index] = FLT_MAX;
        if (value < -FLT_MAX) values[index] = -FLT_MAX;
    }
}

/* RT-6 for a value stored in units of 2^k: k <= 0 is ztd_flush_state; for k > 0 a value below
   ZTD_STATE_FLOOR · 2^-k in magnitude (FLT_MIN from k = 60 on, where that floor would be
   subnormal) is set to 0, so that the floor stays one of the true value and no stored value is
   subnormal. */
static void ztd_flush_scaled(float *values, uint32_t count, int32_t k) ZTD_NONBLOCKING {
    if (k <= 0) {
        ztd_flush_state(values, count);
        return;
    }
    const float floor = k >= 60 ? FLT_MIN : (float)ZTD_STATE_FLOOR * ztd_power_of_two(-k);
    for (uint32_t index = 0; index < count; index++) {
        const float value = values[index];
        if (value < floor && value > -floor) values[index] = 0.0f;
    }
}

/* Transforms channel `channel`'s window into slot `slot` of its delay line. A window whose largest
   magnitude reaches 2^(ZTD_PARTITIONED_INPUT + 1) is transformed times 2^-s; the slot keeps s,
   and its spectrum is flushed at the floor of the true value. */
static void ztd_partitioned_transform(ztd_partitioned_t *p, uint32_t channel, uint32_t slot) ZTD_NONBLOCKING {
    const uint32_t size = p->partition;
    const float *restrict window = p->window[channel];
    float *restrict even = p->even, *restrict odd = p->odd;
    uint32_t largest = 0;
    for (uint32_t index = 0; index < size; index++) {
        const float first = window[2 * index], second = window[2 * index + 1];
        even[index] = first;
        odd[index] = second;
        uint32_t a, b;
        memcpy(&a, &first, sizeof a);
        memcpy(&b, &second, sizeof b);
        a &= 0x7fffffffu;
        b &= 0x7fffffffu;
        if (a > largest) largest = a;
        if (b > largest) largest = b;
    }
    const int32_t shift = ztd_partitioned_shift_of(largest);
    if (shift > 0) {
        const float factor = ztd_power_of_two(-shift);
        vDSP_vsmul(even, 1, &factor, even, 1, size);
        vDSP_vsmul(odd, 1, &factor, odd, 1, size);
    }
    float *spectrum = p->line[channel] + (size_t)slot * 2 * size;
    vDSP_DFT_Execute(p->forward, even, odd, spectrum, spectrum + size);
    p->exponents[(size_t)channel * p->partitions + slot] = shift;
    ztd_flush_scaled(spectrum, 2 * size, shift);
}

/* sum over i in first ..< P of H_i * X_(latest - i), inverse-transformed; the last B frames go
   to `out`. `latest` is the slot of the newest window that takes part. The sum is taken in units
   of 2^r, r the largest s of the slots it reads, which it returns: the values written are the
   output in units of 2^(r + t). */
static int32_t ztd_partitioned_convolve(ztd_partitioned_t *p, uint32_t channel, uint32_t first, uint32_t latest,
                                        float *out) ZTD_NONBLOCKING {
    const uint32_t size = p->partition;
    const int32_t *restrict exponents = p->exponents + (size_t)channel * p->partitions;
    int32_t reference = 0;
    for (uint32_t index = first; index < p->partitions; index++) {
        const uint32_t slot = (latest + p->partitions - (index - first)) % p->partitions;
        if (exponents[slot] > reference) reference = exponents[slot];
    }
    float *restrict sum_real = p->sum_real, *restrict sum_imaginary = p->sum_imaginary;
    memset(sum_real, 0, (size_t)size * sizeof(float));
    memset(sum_imaginary, 0, (size_t)size * sizeof(float));
    for (uint32_t index = first; index < p->partitions; index++) {
        const uint32_t slot = (latest + p->partitions - (index - first)) % p->partitions;
        const int32_t difference = exponents[slot] - reference;
        if (difference < -126) continue; /* a share below 2^-126 of the sum */
        const float *restrict h_real = p->spectra + (size_t)index * 2 * size;
        const float *restrict h_imaginary = h_real + size;
        const float *restrict x_real = p->line[channel] + (size_t)slot * 2 * size;
        const float *restrict x_imaginary = x_real + size;
        if (difference == 0) {
            /* Index 0 holds two real bins, not one complex one. */
            sum_real[0] += h_real[0] * x_real[0];
            sum_imaginary[0] += h_imaginary[0] * x_imaginary[0];
            for (uint32_t bin = 1; bin < 4; bin++) {
                sum_real[bin] += h_real[bin] * x_real[bin] - h_imaginary[bin] * x_imaginary[bin];
                sum_imaginary[bin] += h_real[bin] * x_imaginary[bin] + h_imaginary[bin] * x_real[bin];
            }
            /* The rest, four bins at a time (see ztd_float4): this is where the kernel spends its
               time. The partition is a power of two from 8 up, so nothing is left over. */
            for (uint32_t bin = 4; bin < size; bin += 4) {
                const ztd_float4 hr = ztd_load4(h_real + bin), hi = ztd_load4(h_imaginary + bin);
                const ztd_float4 xr = ztd_load4(x_real + bin), xi = ztd_load4(x_imaginary + bin);
                ztd_store4(sum_real + bin, ztd_load4(sum_real + bin) + (hr * xr - hi * xi));
                ztd_store4(sum_imaginary + bin, ztd_load4(sum_imaginary + bin) + (hr * xi + hi * xr));
            }
        } else {
            /* The same products, in the units of the sum. */
            const float factor = ztd_power_of_two(difference);
            const ztd_float4 lanes = {factor, factor, factor, factor};
            sum_real[0] += h_real[0] * x_real[0] * factor;
            sum_imaginary[0] += h_imaginary[0] * x_imaginary[0] * factor;
            for (uint32_t bin = 1; bin < 4; bin++) {
                sum_real[bin] += (h_real[bin] * x_real[bin] - h_imaginary[bin] * x_imaginary[bin]) * factor;
                sum_imaginary[bin] += (h_real[bin] * x_imaginary[bin] + h_imaginary[bin] * x_real[bin]) * factor;
            }
            for (uint32_t bin = 4; bin < size; bin += 4) {
                const ztd_float4 hr = ztd_load4(h_real + bin), hi = ztd_load4(h_imaginary + bin);
                const ztd_float4 xr = ztd_load4(x_real + bin), xi = ztd_load4(x_imaginary + bin);
                ztd_store4(sum_real + bin, ztd_load4(sum_real + bin) + (hr * xr - hi * xi) * lanes);
                ztd_store4(sum_imaginary + bin, ztd_load4(sum_imaginary + bin) + (hr * xi + hi * xr) * lanes);
            }
        }
    }
    float *restrict time_even = p->time_even, *restrict time_odd = p->time_odd;
    vDSP_DFT_Execute(p->inverse, sum_real, sum_imaginary, time_even, time_odd);
    /* Frame 2j of the result is time_even[j], frame 2j + 1 is time_odd[j]; frames B ..< 2B. */
    const uint32_t half = size / 2;
    float *restrict result = out;
    for (uint32_t index = 0; index < half; index++) {
        result[2 * index] = time_even[half + index];
        result[2 * index + 1] = time_odd[half + index];
    }
    return reference;
}

static uint32_t ztd_partitioned_process(void *state, const float *const *in, float *const *out,
                                        uint32_t channels, uint32_t frames) ZTD_NONBLOCKING {
    ztd_partitioned_t *p = (ztd_partitioned_t *)state;
    const uint32_t count = ztd_min_u32(channels, p->channels);
    const uint32_t size = p->partition;
    uint32_t done = 0;
    while (done < frames) {
        const uint32_t chunk = ztd_min_u32(frames - done, size - p->fill);
        const uint32_t next = (p->newest + 1) % p->partitions;
        if (chunk == size) {
            /* A whole partition on the grid: the frequency-domain path. */
            for (uint32_t channel = 0; channel < count; channel++) {
                float *window = p->window[channel];
                memcpy(window + size, in[channel] + done, (size_t)size * sizeof(float));
                ztd_flush_state(window + size, size);
                ztd_partitioned_transform(p, channel, next);
                /* The output in units of 2^k, scaled up once. */
                const int32_t k = ztd_partitioned_convolve(p, channel, 0, next, out[channel] + done) + p->taps_exponent;
                if (k > 0) ztd_scale_up_saturating(out[channel] + done, size, k);
                memcpy(window, window + size, (size_t)size * sizeof(float));
            }
            p->newest = next;
            p->tail_ready = false;
        } else {
            /* Part of a partition: the head directly, the tail from the delay line. */
            if (!p->tail_ready) {
                for (uint32_t channel = 0; channel < count; channel++) {
                    if (p->partitions > 1) {
                        const int32_t k = ztd_partitioned_convolve(p, channel, 1, p->newest, p->tail[channel]) + p->taps_exponent;
                        p->tail_exponent[channel] = k;
                        ztd_flush_scaled(p->tail[channel], size, k);
                    } else {
                        memset(p->tail[channel], 0, (size_t)size * sizeof(float));
                        p->tail_exponent[channel] = 0;
                    }
                }
                p->tail_ready = true;
            }
            for (uint32_t channel = 0; channel < count; channel++) {
                float *slot = p->window[channel] + size + p->fill;
                memcpy(slot, in[channel] + done, (size_t)chunk * sizeof(float));
                ztd_flush_state(slot, chunk);
                float *restrict destination = out[channel] + done;
                /* The head reads the head_count - 1 frames before the chunk and the chunk: a region
                   that reaches 2^(ZTD_PARTITIONED_INPUT + 1) is convolved times 2^-s, from the scratch. */
                const float *region = slot - (p->head_count - 1);
                const uint32_t span = p->head_count - 1 + chunk;
                const int32_t shift = ztd_partitioned_shift(region, span);
                if (shift > 0) {
                    const float factor = ztd_power_of_two(-shift);
                    vDSP_vsmul(region, 1, &factor, p->scratch, 1, span);
                    vDSP_conv(p->scratch, 1, p->head, 1, destination, 1, chunk, p->head_count);
                } else {
                    vDSP_conv(region, 1, p->head, 1, destination, 1, chunk, p->head_count);
                }
                const float *restrict tail = p->tail[channel] + p->fill;
                const int32_t head_exponent = shift + p->taps_exponent, tail_exponent = p->tail_exponent[channel];
                if (head_exponent == 0 && tail_exponent == 0) {
                    for (uint32_t frame = 0; frame < chunk; frame++) destination[frame] += tail[frame];
                } else {
                    /* The head and the tail in the larger of their units, then the output scaled up once. */
                    const int32_t k = head_exponent > tail_exponent ? head_exponent : tail_exponent;
                    if (head_exponent < k) {
                        const float factor = ztd_power_of_two_or_zero(head_exponent - k);
                        vDSP_vsmul(destination, 1, &factor, destination, 1, chunk);
                    }
                    const float factor = ztd_power_of_two_or_zero(tail_exponent - k);
                    for (uint32_t frame = 0; frame < chunk; frame++) destination[frame] += tail[frame] * factor;
                    ztd_scale_up_saturating(destination, chunk, k);
                }
            }
            p->fill += chunk;
            if (p->fill == size) {
                /* The partition is complete: its window joins the delay line. */
                for (uint32_t channel = 0; channel < count; channel++) {
                    float *window = p->window[channel];
                    ztd_partitioned_transform(p, channel, next);
                    memcpy(window, window + size, (size_t)size * sizeof(float));
                }
                p->newest = next;
                p->fill = 0;
                p->tail_ready = false;
            }
        }
        done += chunk;
    }
    return frames;
}

static void ztd_partitioned_reset(void *state) ZTD_NONBLOCKING {
    ztd_partitioned_t *p = (ztd_partitioned_t *)state;
    const size_t size = p->partition;
    for (uint32_t channel = 0; channel < p->channels; channel++) {
        memset(p->window[channel], 0, 2 * size * sizeof(float));
        memset(p->line[channel], 0, (size_t)p->partitions * 2 * size * sizeof(float));
        memset(p->tail[channel], 0, size * sizeof(float));
    }
    memset(p->exponents, 0, (size_t)p->channels * p->partitions * sizeof(int32_t));
    memset(p->tail_exponent, 0, (size_t)p->channels * sizeof(int32_t));
    p->fill = 0;
    p->newest = p->partitions - 1;
    p->tail_ready = false;
}

static void ztd_partitioned_free_lanes(float **lanes, uint32_t channels) {
    if (!lanes) return;
    for (uint32_t channel = 0; channel < channels; channel++) free(lanes[channel]);
    free(lanes);
}

static void ztd_partitioned_destroy(void *state) {
    ztd_partitioned_t *p = (ztd_partitioned_t *)state;
    if (!p) return;
    if (p->forward) vDSP_DFT_DestroySetup(p->forward);
    if (p->inverse) vDSP_DFT_DestroySetup(p->inverse);
    ztd_partitioned_free_lanes(p->window, p->channels);
    ztd_partitioned_free_lanes(p->line, p->channels);
    ztd_partitioned_free_lanes(p->tail, p->channels);
    free(p->exponents);
    free(p->tail_exponent);
    free(p->head);
    free(p->spectra);
    free(p->even);
    free(p->odd);
    free(p->sum_real);
    free(p->sum_imaginary);
    free(p->time_even);
    free(p->time_odd);
    free(p->scratch);
    free(p);
}

static float **ztd_partitioned_lanes(uint32_t channels, size_t frames) {
    float **lanes = (float **)ztd_allocate(channels, sizeof(float *));
    if (!lanes) return NULL;
    for (uint32_t channel = 0; channel < channels; channel++) {
        lanes[channel] = (float *)ztd_allocate(frames, sizeof(float));
        if (!lanes[channel]) {
            ztd_partitioned_free_lanes(lanes, channels);
            return NULL;
        }
    }
    return lanes;
}

/* The transform of the taps as given, from a stored value times 2N: times 2^t in double precision,
   and +-FLT_MAX where that lies beyond the range of a float. */
static float ztd_partitioned_reported(float value, double power) {
    const double reported = (double)value * power;
    return (float)(reported > FLT_MAX ? FLT_MAX : (reported < -FLT_MAX ? -FLT_MAX : reported));
}

ztd_kernel_t ztd_partitioned_create(uint32_t channels, const float *taps, uint32_t count, uint32_t partition,
                                    uint32_t latency_frames) {
    /* The transform length 2 * partition must be one vDSP documents: a power of two from 16 up
       (E-09). The length is admitted by arithmetic; a setup is created only for an admitted one. */
    const bool admitted = partition >= 8 && partition <= ((uint32_t)1 << 20) && (partition & (partition - 1)) == 0;
    if (channels == 0 || channels > ZTD_LIMIT || !admitted || !ztd_taps_are_valid(taps, count)) {
        return ztd_kernel_null();
    }
    ztd_partitioned_t *p = (ztd_partitioned_t *)ztd_allocate(1, sizeof(ztd_partitioned_t));
    if (!p) return ztd_kernel_null();
    const size_t size = partition;
    p->channels = channels;
    p->count = count;
    p->partition = partition;
    p->partitions = (count + partition - 1) / partition;
    p->head_count = count < partition ? count : partition;
    p->newest = p->partitions - 1;
    p->forward = ztd_may_allocate() ? vDSP_DFT_zrop_CreateSetup(NULL, 2 * size, vDSP_DFT_FORWARD) : NULL;
    p->inverse = p->forward && ztd_may_allocate() ? vDSP_DFT_zrop_CreateSetup(p->forward, 2 * size, vDSP_DFT_INVERSE) : NULL;
    p->head = (float *)ztd_allocate(p->head_count, sizeof(float));
    p->spectra = (float *)ztd_allocate((size_t)p->partitions * 2 * size, sizeof(float));
    p->window = ztd_partitioned_lanes(channels, 2 * size);
    p->line = ztd_partitioned_lanes(channels, (size_t)p->partitions * 2 * size);
    p->tail = ztd_partitioned_lanes(channels, size);
    p->even = (float *)ztd_allocate(size, sizeof(float));
    p->odd = (float *)ztd_allocate(size, sizeof(float));
    p->sum_real = (float *)ztd_allocate(size, sizeof(float));
    p->sum_imaginary = (float *)ztd_allocate(size, sizeof(float));
    p->time_even = (float *)ztd_allocate(size, sizeof(float));
    p->time_odd = (float *)ztd_allocate(size, sizeof(float));
    p->exponents = (int32_t *)ztd_allocate((size_t)channels * p->partitions, sizeof(int32_t));
    p->tail_exponent = (int32_t *)ztd_allocate(channels, sizeof(int32_t));
    p->scratch = (float *)ztd_allocate(2 * size, sizeof(float));
    if (!p->forward || !p->inverse || !p->head || !p->spectra || !p->window || !p->line || !p->tail || !p->even ||
        !p->odd || !p->sum_real || !p->sum_imaginary || !p->time_even || !p->time_odd || !p->exponents ||
        !p->tail_exponent || !p->scratch) {
        ztd_partitioned_destroy(p);
        return ztd_kernel_null();
    }

    /* t: ||h|| <= 2^ceiling, and the taps enter times 2^-t so that their l1 norm is at most
       2^ZTD_PARTITIONED_TAPS; 0 for taps of a smaller norm, and for taps that are all 0. */
    double norm = 0;
    for (uint32_t tap = 0; tap < count; tap++) norm += fabs((double)taps[tap]);
    int exponent = 0;
    const double fraction = frexp(norm, &exponent);
    const int32_t ceiling = fraction == 0.5 ? exponent - 1 : exponent;
    const int32_t shift = ceiling > ZTD_PARTITIONED_TAPS ? ceiling - ZTD_PARTITIONED_TAPS : 0;
    p->taps_exponent = shift;

    for (uint32_t tap = 0; tap < p->head_count; tap++) p->head[p->head_count - 1 - tap] = ldexpf(taps[tap], -shift);

    /* The kernel spectra: partition i, zero-padded to 2B, transformed, scaled by 1 / (4N). */
    const float scale = 1.0f / (4.0f * (float)(2 * size));
    for (uint32_t index = 0; index < p->partitions; index++) {
        memset(p->even, 0, size * sizeof(float));
        memset(p->odd, 0, size * sizeof(float));
        for (uint32_t tap = 0; tap < partition; tap++) {
            const uint64_t source = (uint64_t)index * partition + tap;
            if (source >= count) break;
            /* Sample `tap` of the padded partition: even samples in one array, odd in the other. */
            if (tap % 2 == 0) p->even[tap / 2] = ldexpf(taps[source], -shift);
            else p->odd[tap / 2] = ldexpf(taps[source], -shift);
        }
        float *spectrum = p->spectra + (size_t)index * 2 * size;
        vDSP_DFT_Execute(p->forward, p->even, p->odd, spectrum, spectrum + size);
        for (size_t bin = 0; bin < 2 * size; bin++) spectrum[bin] *= scale;
    }
    memset(p->even, 0, size * sizeof(float));
    memset(p->odd, 0, size * sizeof(float));

    ztd_kernel_t kernel = {
        .process = ztd_partitioned_process,
        .command = NULL,
        .reset = ztd_partitioned_reset,
        .destroy = ztd_partitioned_destroy,
        .state = p,
        .latency_frames = latency_frames,
        .settling_frames = count - 1,
    };
    return kernel;
}

uint32_t ztd_partitioned_spectrum(const ztd_kernel_t *kernel, uint32_t index, float *real, float *imaginary) {
    /* Only a kernel made by ztd_partitioned_create has such spectra. */
    if (!kernel || kernel->process != ztd_partitioned_process || !kernel->state) return 0;
    const ztd_partitioned_t *p = (const ztd_partitioned_t *)kernel->state;
    if (index >= p->partitions || !real || !imaginary) return p->partitions;
    const size_t size = p->partition;
    const float *stored = p->spectra + (size_t)index * 2 * size;
    /* Stored: twice the transform (vDSP's convention) times 1 / (4N), which is the transform over
       2N. Undoing it is a multiplication by a power of two, which is exact. The taps entered times
       2^-t: the transform of the taps as given is that times 2^t, which is exact as well, and
       +-FLT_MAX where it lies beyond the range of a float (CR-040 item 1). */
    const float scale = 2.0f * (float)(2 * size);
    const double power = ldexp(1.0, p->taps_exponent);
    real[0] = ztd_partitioned_reported(stored[0] * scale, power);
    imaginary[0] = 0.0f;
    for (size_t bin = 1; bin < size; bin++) {
        real[bin] = ztd_partitioned_reported(stored[bin] * scale, power);
        imaginary[bin] = ztd_partitioned_reported(stored[size + bin] * scale, power);
    }
    real[size] = ztd_partitioned_reported(stored[size] * scale, power); /* bin B, purely real, travels in imaginary[0] */
    imaginary[size] = 0.0f;
    return p->partitions;
}
