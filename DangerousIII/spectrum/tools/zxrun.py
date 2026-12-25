#!/usr/bin/env python3
"""The first game's test harness (../../tools/cpcrun.py), with a Spectrum in it in place of the CPC. The scripts are the
same, and most of them are the CPC's own (../cpc/tests).

  zxrun.py build/rv.bin --sym build/rv.sym --tap build/rv.tap [--48] [--script tests/x.txt] [--out build/shots] ...

A 48K or a 128K: the ULA (screen, border, beeper), the keyboard, a Kempston joystick, the AY, the paging, an
interrupt a frame. There are no waits for the ULA. The ROM is the real one (/usr/share/spectrum-roms/48.rom), and so what
reads the tape is: but where it would start listening for a block, it's just given the next one (--slow: it hears all of it,
pulse by pulse). It starts at the game, with the tape after it.

On a 48K somebody presses SPACE when they're asked to.

What's different in the scripts:
  tape <n>           wind the tape to its nth block after the game (0: the first)
  tape hole <n> <s> <ms>    the nth block is read wrong, whatever the hole's like; and then it's wound back to it
  psg, psgon         the AY's registers, on a 128K
"""
import collections
import os
import struct
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '../../../tools'))
import cpcrun                                                               # noqa: E402
import zxgfx                                                                # noqa: E402

ROM = '/usr/share/spectrum-roms/48.rom'
FRAME_T = 69888
SLICE_T = 1024          # (at the end of each the library forgets how far past it the last instruction went: few, then)
LD_BYTES = 0x0562
KEYS = {'up': (2, 0), 'down': (1, 0), 'left': (5, 1), 'right': (5, 0), 'fire': (7, 0), 'mark': (7, 2), 'lang': (6, 1),
        'music': (1, 1), 'esc': (6, 0), 'caps': (0, 0), 'k5': (3, 4), 'k8': (4, 2),
        'jup': (8, 3), 'jdown': (8, 2), 'jleft': (8, 1), 'jright': (8, 0), 'jfire1': (8, 4), 'jfire2': (8, 5)}
COLOURS = [tuple((255 if n & 8 else 205) * (n >> k & 1) for k in (1, 2, 0)) for n in range(16)]
OPTIONS = dict(tap=None, is_48=False, slow=False)


def blocks(path):
    data, out, i = open(path, 'rb').read(), [], 0
    while i < len(data):
        n = struct.unpack_from('<H', data, i)[0]
        out.append(data[i + 2:i + 2 + n])
        i += 2 + n
    return out


class Tape:
    def __init__(self, data):
        self.blocks = data
        self.records = [1000 * n + 1000 for n in range(len(data))]     # (cpcrun winds to 1000 before one)
        self.at = 0
        self.hole = None

    def move(self, t):
        pass

    def wipe(self, n, after, length):
        self.hole = n

    def next(self):
        """-> the next block, and whether it can be read."""
        n = self.at // 1000
        if n >= len(self.blocks):
            raise RuntimeError("the end of the tape")
        self.at = 1000 * (n + 1)
        if n == self.hole:
            self.hole, self.at = None, 1000 * n
            return self.blocks[n], False
        return self.blocks[n], True


class ZX(cpcrun.CPC):
    def __init__(self, binary, org, syms):
        super().__init__(binary, org, syms)
        self.m.set_memory_block(0, open(ROM, 'rb').read())
        self.syms = syms
        self.is_48 = OPTIONS['is_48']
        self.slow = OPTIONS['slow']
        self.matrix = self.script_matrix = [0xFF] * 10
        self.banks = [bytearray(16384) for _ in range(8)]
        self.bank = 0
        self.border = 0
        self.speaker, self.clicks = 0, []       # (T-state, level)
        self.tape = Tape(blocks(OPTIONS['tap'])[6:] if OPTIONS['tap'] else [])
        self.edges = None                       # --slow: when the tape's level changes
        self.irq, self.next_irq_t = False, 0
        self.asked = 0
        self.m.set_breakpoint(LD_BYTES)
        self.log_reads = []

    # ------------------------------------------------ the machine
    def now(self):
        return self.t + SLICE_T - self.m.ticks_to_stop

    def on_out(self, addr, val):
        if not addr & 1:
            self.border = val & 7
            if (val >> 4 & 1) != self.speaker:
                self.speaker = val >> 4 & 1
                self.clicks.append((self.now(), self.speaker))
        if self.is_48:
            return
        if not addr & 0x8002 and val & 7 != self.bank:
            mem = self.m.memory
            self.banks[self.bank][:] = mem[0xC000:0x10000]
            self.bank = val & 7
            assert val & 0x10, "that's the 128K's own ROM"
            self.m.set_memory_block(0xC000, bytes(self.banks[self.bank]))
        if addr & 0xC002 == 0xC000:
            self.psg_reg = val & 15
        elif addr & 0xC002 == 0x8000:
            self.psg[self.psg_reg] = val
            self.psg_log.append((self.now(), self.psg_reg, val))

    def on_in(self, addr):
        if not addr & 1:
            v = 0x1F
            for line in range(8):
                if not addr >> (8 + line) & 1:
                    v &= self.matrix[line]
            return v & 0x1F | 0xA0 | (self.ear() << 6)
        if addr & 0xE0 == 0:
            return ~self.matrix[8] & 0x3F
        return 0xFF

    def ear(self):
        if not self.edges:
            return 0
        t = self.now()
        while self.edges and self.edges[0] <= t:
            self.edges.popleft()
            self.level ^= 1
        return self.level

    def listen(self):
        """The ROM's about to read a block: A' = the first byte it wants, carry' for loading, IX and DE where to and how many."""
        m = self.m
        data, whole = self.tape.next()
        want = m._Z80State__alt_af[1]          # (the library has no name for it)
        self.log_reads.append((want, data[0]))
        good = data[0] == want
        if self.slow:
            t, self.edges, self.level = self.now() + 700000, collections.deque(), 0
            for n, length in ((8063 if data[0] < 128 else 3223, 2168), (1, 667), (1, 735)):
                for _ in range(n):
                    t += length
                    self.edges.append(t)
            for b in data:
                for bit in range(7, -1, -1):
                    for _ in (0, 1):
                        t += 1710 if b >> bit & 1 else 855
                        self.edges.append(t)
            self.edges.append(t + 3000)
            return
        if good:
            n = min(m.de, len(data) - 2)
            if not whole:
                n //= 2
                good = False
            self.m.set_memory_block(m.ix, data[1:1 + n])
            m.ix += n
            self.t += 8063 * 2168 + sum(16 * 855 + 1710 * bin(b).count('1') for b in data)
        sp = m.sp                                               # and RET
        m.pc = m.memory[sp] | m.memory[sp + 1] << 8
        m.sp = sp + 2
        m.af = (m.af & 0xFF00) | (1 if good else 0)
        m.ticks_to_stop = 1

    def set_keys(self, names):
        self.matrix = [0xFF] * 10
        for n in names:
            line, bit = KEYS[n]
            self.matrix[line] &= ~(1 << bit) & 0xFF
        self.script_matrix = self.matrix

    def run_frames(self, n):
        loops = 0
        halfway = self.t
        while loops < n:
            if self.m.pc in (self.wait_vbl, LD_BYTES) and self.at_wait:
                at = self.m.pc
                self.m.clear_breakpoint(at)
                self.m.ticks_to_stop = 1
                self.m.run()
                self.t += 4
                self.m.set_breakpoint(at)
                self.at_wait = False
            self.m.ticks_to_stop = SLICE_T
            events = self.m.run()
            self.t += SLICE_T - self.m.ticks_to_stop
            if self.t >= self.next_irq_t:
                self.irq = self.t                               # (it doesn't wait for ever: 32 T, on the real one)
                while self.next_irq_t <= self.t:
                    self.next_irq_t += FRAME_T
            if self.irq is not False:
                if self.m.pc != self.wait_vbl and self.m.on_handle_active_int():
                    self.irq = False
                    self.t += 19
                elif self.t - self.irq > 2 * SLICE_T:
                    self.irq = False
            while self.video and self.t >= self.next_frame_t:
                self.video.write(self.frame_rgb())
                self.next_frame_t += FRAME_T
            pc = self.m.pc
            hit = events & cpcrun.z80.Z80Machine._BREAKPOINT_HIT
            if hit and pc == LD_BYTES:
                self.at_wait = self.slow
                self.listen()
                halfway = self.t
                continue
            if self.t - halfway > 180 * FRAME_T * 50:                   # (a long block's nearly two minutes)
                raise RuntimeError(f"nothing's happened for three minutes: PC #{pc:04X}")
            if self.is_48 and self.peek(self.syms['IRQ_QUIET']) and not self.peek(self.syms['TAPE_ON']):
                self.asked += 1                                 # "SPACE": so somebody does
                self.matrix = self.with_keys(self.script_matrix, ['fire']) if self.asked > 20000 * 64 // SLICE_T else self.script_matrix
            elif self.asked:
                self.asked, self.matrix = 0, self.script_matrix
            if pc == self.wait_vbl and hit:
                halfway = self.t
                self.at_wait = True
                if not self.booted:                             # first arrival = end of boot, not a game loop
                    self.booted = True
                    continue
                loops += 1
                if self.frame_started is not None:
                    self.busy.append((self.frame_no, self.t - self.frame_started))
                # the next one starts with the next interrupt, unless that's been and gone
                self.frame_started = self.t if self.peek(self.syms['FRAME_NEW']) else self.next_irq_t
                self.frame_no += 1

    frame_started = None

    @staticmethod
    def with_keys(matrix, names):
        m = list(matrix)
        for n in names:
            line, bit = KEYS[n]
            m[line] &= ~(1 << bit) & 0xFF
        return m

    # ------------------------------------------------ what's seen
    def picture(self):
        mem = self.m.memory
        out = bytearray()
        for y in range(192):
            row = 0x4000 | (y & 0xC0) << 5 | (y & 7) << 8 | (y & 0x38) << 2
            attrs = 0x5800 + (y >> 3) * 32
            for x in range(32):
                b, a = mem[row + x], mem[attrs + x]
                ink, paper = COLOURS[a & 7 | a >> 3 & 8], COLOURS[a >> 3 & 15]
                for bit in range(7, -1, -1):
                    out += bytes(ink if b >> bit & 1 else paper)
        return Image.frombytes('RGB', (256, 192), bytes(out))

    def framed(self):
        im = Image.new('RGB', (320, 240), COLOURS[self.border])
        im.paste(self.picture(), (32, 24))
        return im

    def frame_rgb(self):
        return self.framed().tobytes()

    def screenshot(self, path):
        self.framed().resize((640, 480), Image.NEAREST).save(path)

    def not_shown(self, sheet, n, col, row, mirror=False):
        """As cpcrun's, but for the pictures as zxgfx.py makes them."""
        px = zxgfx.load(sheet)
        size = len(px)
        pic = [r[n * size:n * size + size] for r in px]
        if mirror:
            pic = [r[::-1] for r in pic]
        data = zxgfx.trap_cell(pic, n) if os.path.basename(sheet) == 'traps.png' else zxgfx.sprites(pic, size)
        wrong, mem = 0, self.m.memory
        for k in range((size // 8) ** 2):
            y, x = row + k // (size // 8), col + k % (size // 8)
            c = data[17 * k:17 * k + 17]
            at = 0x4000 | (y & 0x18) << 8 | (y & 7) << 5 | x
            for line in range(8):
                wrong += bin((mem[at + 256 * line] ^ c[2 * line + 1]) & ~c[2 * line] & 0xFF).count('1')
            if c[16] != 0xFF:
                wrong += mem[self.syms['PENMAP_CELLS'] + 32 * y + x] != c[16]
        return wrong


def beeper_wav(cpc, path, rate=22050):
    """What came out of the speaker: the beeper's level, a little rounded."""
    import array
    import wave
    out, i, level, acc, dc = array.array('h'), 0, 0, 0.0, 0.0
    step = 3_500_000 / rate / 8
    for n in range(int(cpc.t / 3_500_000 * rate)):
        total = 0
        for k in range(8):
            t = (n * 8 + k) * step
            while i < len(cpc.clicks) and cpc.clicks[i][0] <= t:
                level = cpc.clicks[i][1]
                i += 1
            total += level
        acc += (total / 8 - acc) * .6
        dc += (acc - dc) * .002
        out.append(int((acc - dc) * 14000))
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(out.tobytes())


def use(tap, is_48=False, slow=False):
    """From now on cpcrun.CPC is a Spectrum: for other tools."""
    OPTIONS.update(tap=tap, is_48=is_48, slow=slow)
    cpcrun.CPC, cpcrun.KEYS, cpcrun.FRAME_T = ZX, KEYS, FRAME_T


def main():
    args, tap, is_48, slow, wav = sys.argv[1:], 'build/rv.tap', False, False, None
    rest = []
    while args:
        a = args.pop(0)
        if a == '--tap':
            tap = args.pop(0)
        elif a == '--48':
            is_48 = True
        elif a == '--slow':
            slow = True
        elif a == '--wav' and is_48:
            wav = args.pop(0)
        else:
            rest.append(a)
    use(tap, is_48, slow)
    made = []

    class Mine(ZX):
        def __init__(self, *a):
            super().__init__(*a)
            made.append(self)
    cpcrun.CPC = Mine
    sys.argv = [sys.argv[0]] + rest
    try:
        cpcrun.main()
    finally:
        if wav and made:
            beeper_wav(made[0], wav)
            print(f"wav {wav}")


if __name__ == '__main__':
    main()
