/* The sound of a run (tools/play.py's .psg) through an AY-3-8912, at the rate the chip itself
   counts: a mono WAV on stdout. ffmpeg does the rest.    cc -O2 -o ay ay.c -lm
   Another machine's:  -DAY_HZ=1773400 -DFRAME_T=69888, its clock and how many of the .psg's T-states a frame has. */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#ifndef FRAME_T
#define AY_HZ 998400                    /* it's 1 MHz, but the video runs at 50 frames a second and a CPC at 50.08 */
#define FRAME_T 79872
#endif
#define RATE (AY_HZ / 8)
#define SAMPLE_T (FRAME_T * 50.0 / RATE)        /* 32, on a CPC */

int main(int argc, char **argv) {
    FILE *f = argc > 1 ? fopen(argv[1], "rb") : NULL;
    if (!f) { fprintf(stderr, "usage: ay RUN.psg > RUN.wav\n"); return 1; }
    uint8_t regs[16] = {0}, rec[10], h[44];
    int count[3] = {0}, high[3] = {0}, noise = 0, half = 0, more;
    uint32_t lfsr = 1;
    float vol[16], dc = 0;
    uint64_t t;
    regs[7] = 0x3f;
    vol[0] = 0;
    for (int v = 1; v < 16; v++) vol[v] = powf(2, (v - 15) / 2.0f);
    fseek(f, -10, SEEK_END);            /* the last record: when it ends */
    fread(rec, 10, 1, f);
    rewind(f);
    memcpy(&t, rec, 8);
    uint64_t samples = t / SAMPLE_T;
    uint32_t bytes = samples * 2, x;
    memcpy(h, "RIFF....WAVEfmt ", 16);
    memcpy(h + 36, "data", 4);
    x = bytes + 36; memcpy(h + 4, &x, 4);
    x = 16; memcpy(h + 16, &x, 4);
    x = 1 | 1 << 16; memcpy(h + 20, &x, 4);         /* PCM, mono */
    x = RATE; memcpy(h + 24, &x, 4);
    x = RATE * 2; memcpy(h + 28, &x, 4);
    x = 2 | 16 << 16; memcpy(h + 32, &x, 4);
    memcpy(h + 40, &bytes, 4);
    fwrite(h, 44, 1, stdout);
    more = fread(rec, 10, 1, f);
    for (uint64_t n = 0; n < samples; n++) {
        for (; more; more = fread(rec, 10, 1, f)) {
            memcpy(&t, rec, 8);
            if (t > n * SAMPLE_T || rec[8] > 15) break;
            regs[rec[8]] = rec[9];
        }
        half ^= 1;
        if (half && ++noise >= (regs[6] & 31)) {
            noise = 0;
            lfsr = lfsr >> 1 | ((lfsr ^ lfsr >> 3) & 1) << 16;
        }
        float out = 0;
        for (int c = 0; c < 3; c++) {
            int period = regs[2 * c] | (regs[2 * c + 1] & 15) << 8;
            if (++count[c] >= period) { count[c] = 0; high[c] ^= 1; }
            int tone = regs[7] >> c & 1, hiss = regs[7] >> (c + 3) & 1;
            if ((high[c] | tone) & ((lfsr & 1) | hiss) && !(tone && hiss)) out += vol[regs[8 + c] & 15];
        }
        dc += (out - dc) * 0.0003f;
        int16_t s = (out - dc) * 10000;
        fwrite(&s, 2, 1, stdout);
    }
    return 0;
}
