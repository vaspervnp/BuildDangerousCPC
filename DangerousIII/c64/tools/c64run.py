#!/usr/bin/env python3
"""The first game's test harness (../../tools/cpcrun.py), with a Commodore 64 in it in place of the CPC. The scripts are the
same, and most of them are the CPC's own (../cpc/tests).

  c64run.py build/rv.bin --sym build/rv.sym [--script tests/x.txt] [--out build/shots] [--ntsc] [--profile] [--tape 1.05] ...

The machine's tools/c64.c, compiled when it has to be. The ROMs are VICE's. It starts at the game, with the disk (build/disk) in the
drive; the KERNAL's LOAD isn't run: the file's just there, as long after as it would have been.

With --tape it came from the tape (tools/mktape.py), which is that much too fast, and PLAY is down; the title's the next thing on it.

What's different in the scripts:
  disk bad <n>       the next n files can't be read; and somebody presses SPACE when they're asked to
  tape <n>           wind it to its nth block after the game (0: the title)
  tape hole <n> <s> <ms>    the nth block has a hole in it, s seconds from its start; it's mended when it's wound back
  tape up, tape down        the key on it
  load <n>           if nothing's come in 25 seconds, somebody winds the tape to the nth block, and presses PLAY (and there's
                     a picture of what the screen said until then, load<n>.png)
  psgon 8/9/10       the SID's three voices: is it on?
"""
import ctypes as ct
import os
import subprocess
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, '../../../tools'), HERE, os.path.join(HERE, '../../spectrum/tools')]
import cpcrun                                                               # noqa: E402
import c64gfx                                                               # noqa: E402
import zxgfx                                                                # noqa: E402

ROMS = [os.path.expanduser('~/.local/share/vice/C64'), '/usr/share/vice/C64']
FRAME_T = 312 * 63
LOAD = 0xFFD5
# (column, row) of the keyboard; 'j' for a joystick in port 2
KEYS = {'up': (7, 6), 'down': (1, 2), 'left': (4, 6), 'right': (5, 1), 'fire': (7, 4), 'mark': (4, 4), 'lang': (5, 2),
        'music': (1, 5), 'esc': (7, 7), 'crsr_ud': (0, 7), 'crsr_lr': (0, 2), 'shift': (1, 7),
        'jup': ('j', 0), 'jdown': ('j', 1), 'jleft': ('j', 2), 'jright': ('j', 3), 'jfire1': ('j', 4), 'jup1': ('J', 0), 'jfire11': ('J', 4)}
# Pepto's
COLOURS = [(0, 0, 0), (255, 255, 255), (0x68, 0x37, 0x2B), (0x70, 0xA4, 0xB2), (0x6F, 0x3D, 0x86), (0x58, 0x8D, 0x43), (0x35, 0x28, 0x79),
           (0xB8, 0xC7, 0x6F), (0x6F, 0x4F, 0x25), (0x43, 0x39, 0x00), (0x9A, 0x67, 0x59), (0x44, 0x44, 0x44), (0x6C, 0x6C, 0x6C),
           (0x9A, 0xD2, 0x84), (0x6C, 0x5E, 0xB5), (0x95, 0x95, 0x95)]
DISK = os.path.join(HERE, '../build/disk')
OPTIONS = dict(disk=DISK, ntsc=False, profile=False, tape=None)


class Write(ct.Structure):
    _fields_ = [('t', ct.c_uint32), ('reg', ct.c_uint8), ('val', ct.c_uint8)]


class Machine(ct.Structure):
    _fields_ = [('ram', ct.c_uint8 * 65536), ('kernal', ct.c_uint8 * 8192), ('basic', ct.c_uint8 * 8192), ('chargen', ct.c_uint8 * 4096),
                ('io', ct.c_uint8 * 4096), ('color', ct.c_uint8 * 1024), ('keys', ct.c_uint8 * 8), ('joy1', ct.c_uint8), ('joy2', ct.c_uint8),
                ('a', ct.c_uint8), ('x', ct.c_uint8), ('y', ct.c_uint8), ('sp', ct.c_uint8), ('p', ct.c_uint8), ('pc', ct.c_uint16),
                ('t', ct.c_uint64), ('line', ct.c_int32), ('dot', ct.c_int32), ('lines', ct.c_int32), ('width', ct.c_int32),
                ('vic_irq', ct.c_uint8), ('vic_mask', ct.c_uint8), ('cia_irq', ct.c_uint8), ('cia_mask', ct.c_uint8), ('raster', ct.c_uint16),
                ('timer', ct.c_int32), ('latch', ct.c_int32), ('bad', ct.c_int32), ('breaks', ct.c_uint8 * 65536), ('sid_n', ct.c_uint32),
                ('sid', Write * (1 << 20)), ('profile_on', ct.c_uint8), ('profile', ct.c_uint32 * 65536),
                ('tape_down', ct.c_uint8), ('tape_n', ct.c_uint32), ('tape_at', ct.c_uint32), ('tape_left', ct.c_int32),
                ('tape', ct.c_uint32 * (1 << 20))]

    @property
    def memory(self):
        return self.ram


def library():
    src, out = os.path.join(HERE, 'c64.c'), os.path.join(HERE, '../build/c64.so')
    if not os.path.exists(out) or os.path.getmtime(out) < os.path.getmtime(src):
        os.makedirs(os.path.dirname(out), exist_ok=True)
        subprocess.run(['cc', '-O2', '-shared', '-fPIC', '-o', out + f'.{os.getpid()}', src], check=True)
        os.replace(out + f'.{os.getpid()}', out)
    lib = ct.CDLL(os.path.abspath(out))
    lib.run.argtypes = [ct.POINTER(Machine), ct.c_uint64, ct.c_int]
    assert lib.size() == ct.sizeof(Machine)
    return lib


class Disk:
    broken = 0
    back = 0


class Tape:
    """What's on it after the game; for cpcrun's scripts."""
    def __init__(self, m, speed, build):
        import mktape
        self.m, self.starts, waves = m, [], []
        for what, block in mktape.tape(build)[4:]:
            self.starts.append(len(waves))
            waves += [int((w[1] if isinstance(w, tuple) else w * 8) / speed) for w in block]
        m.tape[:len(waves)] = waves
        m.tape_n, m.tape_at, m.tape_left, m.tape_down = len(waves), 0, waves[0], 1
        self.hole = self.again = None

    def move(self, t):
        pass

    records = property(lambda self: [s + 1000 for s in self.starts])        # (it winds to 1000 before one)

    @property
    def at(self):
        return self.m.tape_at

    @at.setter
    def at(self, n):
        if self.hole:
            self.m.tape[self.hole[0]:self.hole[0] + len(self.hole[1])] = self.hole[1]
            self.hole = None
        self.m.tape_at, self.m.tape_left = n, self.m.tape[n]

    def key(self, down):
        self.m.tape_down = down

    def wipe(self, n, after, length):
        i, t = self.starts[n], after * 985248 / 4e6
        while t > 0:
            t -= self.m.tape[i]
            i += 1
        k = max(1, int(length * 985248 / 4e6 / 360))
        self.hole = i, list(self.m.tape[i:i + k])
        for j in range(i, i + k):
            self.m.tape[j] = 800


class C64(cpcrun.CPC):
    def __init__(self, binary, org, syms):
        self.lib = library()
        self.m = m = Machine()
        m.ram[org:org + len(binary)] = binary
        roms = next((d for d in ROMS if os.path.exists(d + '/kernal-901227-03.bin')), None)
        if not roms:
            sys.exit("needs a C64's ROMs, as VICE has them: kernal-901227-03.bin, basic-901226-01.bin, chargen-901225-01.bin")
        for name, to in (('kernal-901227-03', m.kernal), ('basic-901226-01', m.basic), ('chargen-901225-01', m.chargen)):
            to[:] = open(f'{roms}/{name}.bin', 'rb').read()
        m.ram[0], m.ram[1] = 0x2F, 0x37
        m.ram[0xBA] = 8
        m.pc, m.sp, m.p = org, 0xF0, 0x24
        m.lines, m.width = (263, 65) if OPTIONS['ntsc'] else (312, 63)
        m.keys[:] = [255] * 8
        m.joy1 = m.joy2 = 255
        m.io[0xD00] = 3
        m.io[0xC02] = 0xFF
        m.profile_on = OPTIONS['profile']
        self.org, self.end, self.syms = org, org + len(binary), syms
        self.wait_vbl = syms.get('WAIT_VBL')
        m.breaks[self.wait_vbl] = m.breaks[LOAD] = 1
        self.booted, self.at_wait = False, False
        self.log, self.busy, self.frame_no = [], [], 0
        self.video, self.next_frame_t = None, 0
        self.phone = self.dodge = self.goto_x = None
        self.disk = Disk()
        if OPTIONS['tape']:
            m.ram[0xBA] = 1
            self.tape = Tape(m, OPTIONS['tape'], os.path.join(OPTIONS['disk'], '..'))
        self.frame_started = None
        self.loads, self.asked = [], 0          # asked: since when it's been waiting for somebody to press SPACE

    # what the shared part of the harness asks after
    t = property(lambda self: self.m.t)
    psg_log = ()

    def now(self):
        return self.m.t * 4e6 / 985248

    @property
    def psg(self):
        out = [0] * 16
        for v in range(3):
            out[8 + v] = 15 if self.m.io[0x404 + 7 * v] & 1 else 0
        return out

    def set_keys(self, names):
        self.m.keys[:] = [255] * 8
        self.m.joy1 = self.m.joy2 = 255
        for n in names:
            col, row = KEYS[n]
            if col == 'j':
                self.m.joy2 &= ~(1 << row) & 255
            elif col == 'J':
                self.m.joy1 &= ~(1 << row) & 255
            else:
                self.m.keys[col] &= ~(1 << row) & 255

    def load(self):
        """The KERNAL's LOAD, without the drive."""
        m = self.m
        name = bytes(m.ram[(m.ram[0xBB] | m.ram[0xBC] << 8) + i] for i in range(m.ram[0xB7])).decode()
        self.loads.append(name)
        path = os.path.join(OPTIONS['disk'], str(int(name, 16)))            # (tools/mkdisk.py calls the tenth A)
        ok = os.path.exists(path) and not self.disk.broken and m.t >= self.disk.back * 985248 / 4e6       # (its clock's a CPC's)
        if ok:
            data = open(path, 'rb').read()[2:]
            at = m.x | m.y << 8
            m.ram[at:at + len(data)] = data
            m.t += len(data) * 2500
            m.p &= ~1
        else:
            self.disk.broken = max(0, self.disk.broken - 1)
            m.a, m.p = 4, m.p | 1
            m.t += 2000000
            self.asked = m.t
            self.set_keys([])
        lo, hi = m.ram[0x100 + (m.sp + 1 & 255)], m.ram[0x100 + (m.sp + 2 & 255)]
        m.sp = m.sp + 2 & 255
        m.pc = (lo | hi << 8) + 1

    def run_frames(self, n):
        m, loops, last = self.m, 0, self.m.t
        while loops < n:
            stop = self.lib.run(ct.byref(m), min(m.t + 20000, self.next_frame_t if self.video else 1 << 62), self.at_wait)
            self.at_wait = False
            if m.bad:
                raise RuntimeError(f"it's lost: ${m.bad:04X}, stack " + ' '.join(f'{m.ram[0x100 + i]:02x}' for i in range(m.sp + 1, 256)))
            while self.video and m.t >= self.next_frame_t:
                self.video.write(self.frame_rgb())
                self.next_frame_t += FRAME_T
            if m.t - last > 60 * 985248:
                raise RuntimeError(f"nothing's happened for a minute: ${m.pc:04X}")
            if OPTIONS['tape'] and self.tape.again is not None and m.t - last > 25 * 985248:
                n, self.tape.again = self.tape.again, None
                self.screenshot(f"{OPTIONS['disk']}/../shots/load{n}.png")
                self.tape.at, m.tape_down = self.tape.starts[n], 1
            if self.asked and m.t > self.asked + 500000:        # so somebody does
                m.keys[7] &= ~0x10 & 255
            if not stop:
                continue
            if m.pc == LOAD:
                if self.asked:
                    self.asked = 0
                self.load()
                continue
            last = m.t
            self.at_wait = True
            if not self.booted:                                 # first arrival = end of boot, not a game loop
                self.booted = True
                continue
            loops += 1
            if self.frame_started is not None:
                self.busy.append((self.frame_no, m.t - self.frame_started))
            left = (250 - m.line) % m.lines * m.width           # the next one starts with the next interrupt, unless that's been and gone
            self.frame_started = m.t if self.peek(self.syms['FRAME_NEW']) else m.t + left
            self.frame_no += 1

    # ------------------------------------------------ what's seen
    def picture(self):
        ram, out = self.m.ram, bytearray()
        for y in range(200):
            for x in range(40):
                b, c = ram[0xE000 + (y >> 3) * 320 + x * 8 + (y & 7)], ram[0xC000 + (y >> 3) * 40 + x]
                ink, paper = COLOURS[c >> 4], COLOURS[c & 15]
                for bit in range(7, -1, -1):
                    out += bytes(ink if b >> bit & 1 else paper)
        return Image.frombytes('RGB', (320, 200), bytes(out))

    def frame_rgb(self):
        return self.picture().tobytes()

    def screenshot(self, path):
        self.picture().resize((640, 400), Image.NEAREST).save(path)

    def not_shown(self, sheet, n, col, row, mirror=False):
        """As cpcrun's, but for the pictures as c64gfx.py makes them."""
        px = zxgfx.load(sheet)
        size = len(px)
        pic = c64gfx.part(px, n * size, size)
        if mirror:
            pic = [r[::-1] for r in pic]
        data = c64gfx.sprite(sheet, pic, n)
        wrong, ram = 0, self.m.ram
        for k in range((size // 8) ** 2):
            y, x = row + k // (size // 8), col + k % (size // 8)
            c = c64gfx.small(data[17 * k:17 * k + 17], c64gfx.change_for(sheet, n))
            for line in range(8):
                wrong += bin((ram[0xE000 + y * 320 + x * 8 + line] ^ c[8 + line]) & ~c[line] & 0xFF).count('1')
            if c[16] != 0xFF:
                wrong += ram[self.syms['PENMAP_CELLS'] + 40 * y + x] != c[16]
        return wrong


def use(disk=DISK, ntsc=False, profile=False, tape=None):
    """From now on cpcrun.CPC is a C64: for other tools."""
    OPTIONS.update(disk=disk, ntsc=ntsc, profile=profile, tape=tape)
    cpcrun.CPC, cpcrun.KEYS, cpcrun.FRAME_T = C64, KEYS, FRAME_T


def main():
    args = sys.argv[1:]
    tape = None
    if '--tape' in args:
        i = args.index('--tape')
        tape = float(args[i + 1])
        del args[i:i + 2]
    use(ntsc='--ntsc' in args, profile='--profile' in args, tape=tape)
    made = []

    class Mine(C64):
        def __init__(self, *a):
            super().__init__(*a)
            made.append(self)
    cpcrun.CPC = Mine
    sys.argv = [sys.argv[0]] + [a for a in args if a not in ('--ntsc', '--profile')]
    try:
        cpcrun.main()
    finally:
        if OPTIONS['profile'] and made:
            show_profile(made[0])


def show_profile(c, n=40):
    names = sorted((v, k) for k, v in c.syms.items() if '__' not in k and ':' not in k and v < 0xA800 and k not in ('Z_BITS',))
    total, sums, i = sum(c.m.profile), {}, 0
    for a in range(65536):
        while i + 1 < len(names) and names[i + 1][0] <= a:
            i += 1
        if c.m.profile[a]:
            who = names[i][1] if a < 0xA800 else 'ROM'
            sums[who] = sums.get(who, 0) + c.m.profile[a]
    for who, t in sorted(sums.items(), key=lambda s: -s[1])[:n]:
        print(f'{100 * t / total:5.1f}% {who}')


if __name__ == '__main__':
    main()
