// The sound of a filmed game (../cpc/tools/film.py's .psg) through a SID, a 6581: a mono WAV on stdout. The SID is reSID,
// Dag Lem's, out of VICE's source (tools/buildsid.sh). A second's 50 frames of the video, which a C64 does in a bit less.
#include "sid.h"
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <vector>

const int RATE = 48000, CLOCK = 312 * 63 * 50;
const float LEVEL = .42f;           // as loud as ay.c's: the video's made louder afterwards

int main(int argc, char **argv)
{
    FILE *f = argc > 1 ? fopen(argv[1], "rb") : nullptr;
    if (!f) { fprintf(stderr, "usage: sid RUN.psg > RUN.wav\n"); return 1; }
    reSID::SID sid;
    sid.set_chip_model(reSID::MOS6581);
    if (!sid.set_sampling_parameters(CLOCK, reSID::SAMPLE_RESAMPLE, RATE)) { fprintf(stderr, "reSID won't\n"); return 1; }
    std::vector<int16_t> out;
    uint8_t rec[10];
    uint64_t now = 0, t;
    int16_t buf[4096];
    while (fread(rec, 10, 1, f)) {
        memcpy(&t, rec, 8);
        while (now < t) {
            reSID::cycle_count left = t - now > 20000 ? 20000 : t - now, had = left;
            int n = sid.clock(left, buf, 4096);
            for (int i = 0; i < n; i++) out.push_back(buf[i] * LEVEL);
            now += had - left;
        }
        if (rec[8] < 32) sid.write(rec[8], rec[9]);
    }
    uint32_t bytes = out.size() * 2, x;
    uint8_t h[44];
    memcpy(h, "RIFF....WAVEfmt ", 16);
    memcpy(h + 36, "data", 4);
    x = bytes + 36; memcpy(h + 4, &x, 4);
    x = 16; memcpy(h + 16, &x, 4);
    x = 1 | 1 << 16; memcpy(h + 20, &x, 4);
    x = RATE; memcpy(h + 24, &x, 4);
    x = RATE * 2; memcpy(h + 28, &x, 4);
    x = 2 | 16 << 16; memcpy(h + 32, &x, 4);
    memcpy(h + 40, &bytes, 4);
    fwrite(h, 44, 1, stdout);
    fwrite(out.data(), 2, out.size(), stdout);
    return 0;
}
