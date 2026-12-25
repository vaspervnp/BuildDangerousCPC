/* A Commodore 64, as far as the tests need one (tools/c64run.py): the 6510's documented instructions, with their cycles; what's
 * in and out of the memory map; the keyboard, a raster interrupt, the lines the VIC takes for itself, and the first CIA's timer.
 * No sprites, no drive: the KERNAL's LOAD is a place to stop. A tape is a row of waves, and how long each is. The whole of it's in a struct that Python can see. */
#include <stdint.h>
#include <string.h>

typedef struct {
    uint8_t ram[65536];
    uint8_t kernal[8192], basic[8192], chargen[4096];
    uint8_t io[4096];
    uint8_t color[1024];
    uint8_t keys[8];                    /* by column, 0 for pressed */
    uint8_t joy1, joy2;
    uint8_t a, x, y, sp, p;
    uint16_t pc;
    uint64_t t;                         /* cycles */
    int32_t line, dot;                  /* where the VIC is: line, and cycle in it */
    int32_t lines, width;
    uint8_t vic_irq, vic_mask, cia_irq, cia_mask;
    uint16_t raster;
    int32_t timer, latch;
    int32_t bad;                        /* an instruction nobody documented: its address */
    uint8_t breaks[65536];
    uint32_t sid_n;
    struct { uint32_t t; uint8_t reg, val; } sid[1 << 20];
    uint8_t profile_on;
    uint32_t profile[65536];
    uint8_t tape_down;                  /* there's a key down on it */
    uint32_t tape_n, tape_at;           /* waves; the next one */
    int32_t tape_left;                  /* cycles to its end */
    uint32_t tape[1 << 20];
} C64;

enum { C = 1, Z = 2, I = 4, D = 8, B = 16, U = 32, V = 64, N = 128 };

static uint8_t io_read(C64 *m, uint16_t a)
{
    uint16_t r = a & 0xfff;
    if (r < 0x400) {
        r &= 0x3f;
        if (r == 0x11) return (m->io[0x11] & 0x7f) | (m->line >> 8 << 7);
        if (r == 0x12) return m->line;
        if (r == 0x19) return m->vic_irq | 0x70 | (m->vic_irq & m->vic_mask ? 0x80 : 0);
        if (r == 0x1a) return m->vic_mask | 0xf0;
        return m->io[r];
    }
    if (r >= 0x800 && r < 0xc00) return m->color[r & 0x3ff] | 0xf0;
    if (r >= 0xc00 && r < 0xd00) {
        r &= 15;
        if (r == 0) return (m->io[0xc00] | ~m->io[0xc02]) & m->joy2;
        if (r == 1) {
            uint8_t cols = (m->io[0xc00] | ~m->io[0xc02]) & m->joy2, v = 0xff;
            for (int i = 0; i < 8; i++) if (!(cols >> i & 1)) v &= m->keys[i];
            return v & m->joy1;
        }
        if (r == 4) return m->timer;
        if (r == 5) return m->timer >> 8;
        if (r == 13) { uint8_t v = m->cia_irq | (m->cia_irq & m->cia_mask ? 0x80 : 0); m->cia_irq = 0; return v; }
        return m->io[0xc00 + r];
    }
    return m->io[r];
}

static void io_write(C64 *m, uint16_t a, uint8_t v)
{
    uint16_t r = a & 0xfff;
    if (r < 0x400) {
        r &= 0x3f;
        if (r == 0x19) { m->vic_irq &= ~v; return; }
        if (r == 0x1a) { m->vic_mask = v & 15; return; }
        if (r == 0x12) m->raster = (m->raster & 0x100) | v;
        if (r == 0x11) m->raster = (m->raster & 0xff) | (v & 0x80) << 1;
        m->io[r] = v;
        return;
    }
    if (r < 0x800) {
        r &= 0x1f;
        m->io[0x400 + r] = v;
        if (m->sid_n < 1 << 20) { m->sid[m->sid_n].t = m->t; m->sid[m->sid_n].reg = r; m->sid[m->sid_n++].val = v; }
        return;
    }
    if (r < 0xc00) { m->color[r & 0x3ff] = v & 15; return; }
    if (r < 0xd00) {
        r &= 15;
        if (r == 13) { if (v & 0x80) m->cia_mask |= v & 0x1f; else m->cia_mask &= ~v; return; }
        if (r == 4) m->latch = (m->latch & 0xff00) | v;
        if (r == 5) { m->latch = (m->latch & 0xff) | v << 8; if (!(m->io[0xc0e] & 1)) m->timer = m->latch; }
        if (r == 14 && v & 0x10) { m->timer = m->latch; v &= ~0x10; }
        m->io[0xc00 + r] = v;
        return;
    }
    m->io[r] = v;
}

static inline uint8_t rd(C64 *m, uint16_t a)
{
    uint8_t port = m->ram[1] | ~m->ram[0];
    if (a >= 0xa000) {
        if (a < 0xc000) { if ((port & 3) == 3) return m->basic[a - 0xa000]; }
        else if (a >= 0xe000) { if (port & 2) return m->kernal[a - 0xe000]; }
        else if (a >= 0xd000 && port & 3) return port & 4 ? io_read(m, a) : m->chargen[a - 0xd000];
    }
    if (a == 1) return (m->ram[1] & ~0x10) | (m->tape_down ? 0 : 0x10);
    return m->ram[a];
}

static inline void wr(C64 *m, uint16_t a, uint8_t v)
{
    if (a >= 0xd000 && a < 0xe000) {
        uint8_t port = m->ram[1] | ~m->ram[0];
        if (port & 3 && port & 4) { io_write(m, a, v); return; }
    }
    m->ram[a] = v;
}

static const uint8_t cycles[256] = {
    7,6,0,0,0,3,5,0,3,2,2,0,0,4,6,0, 2,5,0,0,0,4,6,0,2,4,0,0,0,4,7,0,
    6,6,0,0,3,3,5,0,4,2,2,0,4,4,6,0, 2,5,0,0,0,4,6,0,2,4,0,0,0,4,7,0,
    6,6,0,0,0,3,5,0,3,2,2,0,3,4,6,0, 2,5,0,0,0,4,6,0,2,4,0,0,0,4,7,0,
    6,6,0,0,0,3,5,0,4,2,2,0,5,4,6,0, 2,5,0,0,0,4,6,0,2,4,0,0,0,4,7,0,
    0,6,0,0,3,3,3,0,2,0,2,0,4,4,4,0, 2,6,0,0,4,4,4,0,2,5,2,0,0,5,0,0,
    2,6,2,0,3,3,3,0,2,2,2,0,4,4,4,0, 2,5,0,0,4,4,4,0,2,4,2,0,4,4,4,0,
    2,6,0,0,3,3,5,0,2,2,2,0,4,4,6,0, 2,5,0,0,0,4,6,0,2,4,0,0,0,4,7,0,
    2,6,0,0,3,3,5,0,2,2,2,0,4,4,6,0, 2,5,0,0,0,4,6,0,2,4,0,0,0,4,7,0 };

static inline void nz(C64 *m, uint8_t v) { m->p = (m->p & ~(N | Z)) | (v & N) | (v ? 0 : Z); }
static inline void push(C64 *m, uint8_t v) { m->ram[0x100 + m->sp--] = v; }
static inline uint8_t pull(C64 *m) { return m->ram[0x100 + ++m->sp]; }

static void adc(C64 *m, uint8_t v)
{
    unsigned c = m->p & C, s = m->a + v + c;
    if (m->p & D) {
        unsigned lo = (m->a & 15) + (v & 15) + c, hi = (m->a >> 4) + (v >> 4);
        if (lo > 9) { lo += 6; hi++; }
        m->p = (m->p & ~(N | V | Z | C)) | ((s & 255) ? 0 : Z) | (hi << 4 & N) | (~(m->a ^ v) & (m->a ^ hi << 4) & 0x80 ? V : 0);
        if (hi > 9) hi += 6;
        if (hi > 15) m->p |= C;
        m->a = hi << 4 | (lo & 15);
        return;
    }
    m->p = (m->p & ~(V | C)) | (~(m->a ^ v) & (m->a ^ s) & 0x80 ? V : 0) | (s > 255 ? C : 0);
    nz(m, m->a = s);
}

static void sbc(C64 *m, uint8_t v)
{
    if (m->p & D) { m->bad = m->pc; }           /* (nobody does) */
    adc(m, ~v);
}

static void cmp(C64 *m, uint8_t r, uint8_t v) { m->p = (m->p & ~C) | (r >= v ? C : 0); nz(m, r - v); }

static void tick(C64 *m, int n)
{
    m->t += n;
    if (m->io[0xc0e] & 1) {
        m->timer -= n;
        if (m->timer < 0) {
            m->timer += m->latch + 1;
            m->cia_irq |= 1;
            if (m->timer < 0) m->timer = m->latch;
            if (m->io[0xc0e] & 8) { m->io[0xc0e] &= ~1; m->timer = m->latch; }     /* once */
        }
    }
    if (m->tape_down && !(m->ram[1] & 0x20) && m->tape_at < m->tape_n) {
        m->tape_left -= n;
        while (m->tape_left <= 0) {
            m->cia_irq |= 0x10;
            if (++m->tape_at == m->tape_n) break;
            m->tape_left += m->tape[m->tape_at];
        }
    }
    m->dot += n;
    while (m->dot >= m->width) {
        m->dot -= m->width;
        if (++m->line == m->lines) m->line = 0;
        if (m->line == (m->raster & 0x1ff)) m->vic_irq |= 1;
        if (m->io[0x11] & 0x10 && m->line >= 0x30 && m->line <= 0xf7 && (m->line & 7) == (m->io[0x11] & 7)) {
            m->dot += 41;                       /* it fetches the colours, and nobody else moves */
            m->t += 41;
        }
    }
}

static void interrupt(C64 *m, uint16_t vector, int brk)
{
    push(m, m->pc >> 8);
    push(m, m->pc);
    push(m, (m->p & ~B) | U | (brk ? B : 0));
    m->p |= I;
    m->pc = rd(m, vector) | rd(m, vector + 1) << 8;
}

/* Until t reaches `until`, or something with a break on it is next (not the first): 1 then. */
int run(C64 *m, uint64_t until, int skip)
{
    while (m->t < until && !m->bad) {
        if (!(m->p & I) && (m->vic_irq & m->vic_mask || m->cia_irq & m->cia_mask)) {
            interrupt(m, 0xfffe, 0);
            tick(m, 7);
        }
        if (m->breaks[m->pc] && !skip) return 1;
        skip = 0;
        uint16_t at = m->pc, a = 0;
        uint8_t op = rd(m, m->pc++), v = 0;
        int n = cycles[op], page = 0;
        if (!n) { m->bad = at ? at : 1; return 0; }
        uint8_t lo = op & 0x1f;
        /* addressing */
        if (op == 0x20 || (op & 0x1f) == 0x10 || op == 0x4c || op == 0x6c || op == 0x00 || op == 0x40 || op == 0x60) ;
        else if (lo == 0x09 || op == 0xa0 || op == 0xa2 || op == 0xc0 || op == 0xe0) a = m->pc++;
        else if (lo == 0x05 || lo == 0x06 || lo == 0x04) a = rd(m, m->pc++);
        else if (lo == 0x15 || lo == 0x14) a = (uint8_t)(rd(m, m->pc++) + m->x);
        else if (lo == 0x16) a = (uint8_t)(rd(m, m->pc++) + (op == 0x96 || op == 0xb6 ? m->y : m->x));
        else if (lo == 0x0d || lo == 0x0e || lo == 0x0c) { a = rd(m, m->pc) | rd(m, m->pc + 1) << 8; m->pc += 2; }
        else if (lo == 0x1d || lo == 0x1c || lo == 0x19 || lo == 0x1e) {
            uint8_t i = lo == 0x19 || op == 0xbe ? m->y : m->x;
            a = rd(m, m->pc) | rd(m, m->pc + 1) << 8;
            m->pc += 2;
            page = (a & 255) + i > 255;
            a += i;
        }
        else if (lo == 0x01) { uint8_t z = rd(m, m->pc++) + m->x; a = m->ram[z] | m->ram[(uint8_t)(z + 1)] << 8; }
        else if (lo == 0x11) {
            uint8_t z = rd(m, m->pc++);
            a = m->ram[z] | m->ram[(uint8_t)(z + 1)] << 8;
            page = (a & 255) + m->y > 255;
            a += m->y;
        }
        if ((op & 3) == 1) {
            if ((op & 0xe0) != 0x80) { v = rd(m, a); n += page; }
            switch (op >> 5) {
            case 0: nz(m, m->a |= v); break;
            case 1: nz(m, m->a &= v); break;
            case 2: nz(m, m->a ^= v); break;
            case 3: adc(m, v); break;
            case 4: wr(m, a, m->a); break;
            case 5: nz(m, m->a = v); break;
            case 6: cmp(m, m->a, v); break;
            case 7: sbc(m, v); break;
            }
        } else if ((op & 0x1f) == 0x10) {
            static const uint8_t flag[4] = { N, V, C, Z };
            int8_t d = rd(m, m->pc++);
            if (!!(m->p & flag[op >> 6]) == (op >> 5 & 1)) { n += 1 + ((m->pc ^ (uint16_t)(m->pc + d)) >> 8 != 0); m->pc += d; }
        } else switch (op) {
        case 0x0a: m->p = (m->p & ~C) | m->a >> 7; nz(m, m->a <<= 1); break;
        case 0x2a: { uint8_t c = m->p & C; m->p = (m->p & ~C) | m->a >> 7; nz(m, m->a = m->a << 1 | c); break; }
        case 0x4a: m->p = (m->p & ~C) | (m->a & 1); nz(m, m->a >>= 1); break;
        case 0x6a: { uint8_t c = m->p & C; m->p = (m->p & ~C) | (m->a & 1); nz(m, m->a = m->a >> 1 | c << 7); break; }
        case 0x06: case 0x16: case 0x0e: case 0x1e: v = rd(m, a); m->p = (m->p & ~C) | v >> 7; nz(m, v <<= 1); wr(m, a, v); break;
        case 0x26: case 0x36: case 0x2e: case 0x3e: { uint8_t c = m->p & C; v = rd(m, a); m->p = (m->p & ~C) | v >> 7; nz(m, v = v << 1 | c); wr(m, a, v); break; }
        case 0x46: case 0x56: case 0x4e: case 0x5e: v = rd(m, a); m->p = (m->p & ~C) | (v & 1); nz(m, v >>= 1); wr(m, a, v); break;
        case 0x66: case 0x76: case 0x6e: case 0x7e: { uint8_t c = m->p & C; v = rd(m, a); m->p = (m->p & ~C) | (v & 1); nz(m, v = v >> 1 | c << 7); wr(m, a, v); break; }
        case 0xc6: case 0xd6: case 0xce: case 0xde: v = rd(m, a) - 1; nz(m, v); wr(m, a, v); break;
        case 0xe6: case 0xf6: case 0xee: case 0xfe: v = rd(m, a) + 1; nz(m, v); wr(m, a, v); break;
        case 0x86: case 0x96: case 0x8e: wr(m, a, m->x); break;
        case 0x84: case 0x94: case 0x8c: wr(m, a, m->y); break;
        case 0xa2: case 0xa6: case 0xb6: case 0xae: case 0xbe: nz(m, m->x = rd(m, a)); n += page; break;
        case 0xa0: case 0xa4: case 0xb4: case 0xac: case 0xbc: nz(m, m->y = rd(m, a)); n += page; break;
        case 0xc0: case 0xc4: case 0xcc: cmp(m, m->y, rd(m, a)); break;
        case 0xe0: case 0xe4: case 0xec: cmp(m, m->x, rd(m, a)); break;
        case 0x24: case 0x2c: v = rd(m, a); m->p = (m->p & ~(N | V | Z)) | (v & (N | V)) | (v & m->a ? 0 : Z); break;
        case 0xaa: nz(m, m->x = m->a); break;
        case 0x8a: nz(m, m->a = m->x); break;
        case 0xa8: nz(m, m->y = m->a); break;
        case 0x98: nz(m, m->a = m->y); break;
        case 0xba: nz(m, m->x = m->sp); break;
        case 0x9a: m->sp = m->x; break;
        case 0xe8: nz(m, ++m->x); break;
        case 0xca: nz(m, --m->x); break;
        case 0xc8: nz(m, ++m->y); break;
        case 0x88: nz(m, --m->y); break;
        case 0x18: m->p &= ~C; break;
        case 0x38: m->p |= C; break;
        case 0x58: m->p &= ~I; break;
        case 0x78: m->p |= I; break;
        case 0xb8: m->p &= ~V; break;
        case 0xd8: m->p &= ~D; break;
        case 0xf8: m->p |= D; break;
        case 0x48: push(m, m->a); break;
        case 0x68: nz(m, m->a = pull(m)); break;
        case 0x08: push(m, m->p | B | U); break;
        case 0x28: m->p = pull(m); break;
        case 0xea: break;
        case 0x20: a = rd(m, m->pc) | rd(m, m->pc + 1) << 8; m->pc++; push(m, m->pc >> 8); push(m, m->pc); m->pc = a; break;
        case 0x60: m->pc = pull(m); m->pc |= pull(m) << 8; m->pc++; break;
        case 0x40: m->p = pull(m); m->pc = pull(m); m->pc |= pull(m) << 8; break;
        case 0x4c: m->pc = rd(m, m->pc) | rd(m, m->pc + 1) << 8; break;
        case 0x6c: a = rd(m, m->pc) | rd(m, m->pc + 1) << 8; m->pc = rd(m, a) | rd(m, (a & 0xff00) | ((a + 1) & 255)) << 8; break;
        case 0x00: m->bad = at; break;          /* (a BRK's always somebody lost) */
        default: m->bad = at;
        }
        if (m->profile_on) m->profile[at] += n;
        tick(m, n);
    }
    return 0;
}

int size(void) { return sizeof(C64); }
