#!/usr/bin/env python3
"""Headless Amstrad CPC harness for Build Dangerous.

Runs the game binary on a bare Z80 (no firmware/ROM), emulating only the hardware the
game touches: Gate Array (inks, mode), CRTC registers, PPI + PSG keyboard matrix and the
VSYNC bit. Drives it from a script and saves Mode 1 screenshots / checks variables.

  cpcrun.py build/bd.bin --sym build/bd.sym --script tests/smoke.txt --out build/shots

Script lines (';' starts a comment):
  run <frames> [key+key...]     hold keys (or none) for N frames
  shot <name>                   save <out>/<name>.png
  expect <addr> <value>         assert byte at addr == value (decimal or #hex)
  poke <addr> <value>           write a byte
  pokew <addr> <value>          write a word; value may be a symbol (e.g. a building to boot)
  until <addr> <value> [keys] [max]   run frames (holding keys, or - for none) until the
                                byte equals value; fails after max frames (default 3000)
  goto <room> <x> <y> [keys] [max]    hold keys until Thanos is in that room at x, y
                                (cur_room, pl_x, pl_y); fails after max frames (default 1000)
  print <addr> [count]          print bytes (hex), e.g. the clock left at the end of a run
  psg <reg> <value>             assert a PSG (AY) register's current value
  psgon <reg>                   assert a PSG volume register is non-zero (something plays)
  same <addr> <file>            assert the bytes at addr are the file's
  shown <sheet.png> <n> <col> <row> [mirror]   assert the nth picture (as square as the sheet is
                                high) of the sheet is on the screen, its top left at that cell (what's see-through may be anything)
  disk out <s> | bad <n>        take the disk out, put it back in s seconds, and press SPACE; or have
                                the next n reads fail
  tape <n>                      wind the tape to its nth record (0: the first)
  tape hole <n> <s> <ms>        wipe so many ms of the nth record, s seconds into it; when that's
                                over it's mended, and the tape is wound back to where the record starts

--wav <file> renders everything the PSG played to a WAV (a simple AY model: square tones,
LFSR noise, logarithmic volumes; no envelopes, which the game doesn't use).

--disk <file.dsk>, --tape <file.cdt>: for a game that reads them by itself (tools/cpcmedia.py).
With --tape IXL is 1 at the start, otherwise IX is 0. --tape-speed 1.05: a deck that's 5% fast.

--video <file.mp4> records the run at 50 frames a second of emulated time (a frame each
time the beam would start one, so slow frames and room switches play at their real
speed), 960x600, with the sound when --wav is given too. Needs ffmpeg.
--autophone answers Tasha like a player would: about a second after her question, Fire
(the top answer, right or wrong). For scripts that play with her calls on.
--autododge jumps like a player would: straight up (direction keys let go until he lands,
so a goto still ends where it should) when a worker's tool is three cells off on his row,
and once, over Bambis, when walking at him with room to land beyond him.

<addr> is SYMBOL, SYMBOL+N, or *SYMBOL+N (N bytes past the pointer stored at SYMBOL).

Keys: up down left right fire mark lang music esc (keyboard) and jup jdown jleft jright jfire1 jfire2.
"""
import argparse
import os
import subprocess
import sys

import z80
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cpcmedia                                                             # noqa: E402

FRAME_T = 79872         # 19968 us/frame at 4 T-states/us (ignores CPC wait-state stretching)
VSYNC_T = 2048          # 8 scanlines
SLICE_T = 64
IRQS = 6                # interrupts a frame, the first two lines into the sync
IRQ_LATE = 2 * 256

KEYS = {
    'up': (0, 0), 'right': (0, 1), 'down': (0, 2), 'left': (1, 0),
    'fire': (5, 7), 'mark': (4, 6), 'lang': (4, 4), 'music': (7, 4), 'esc': (8, 2),
    'jup': (9, 0), 'jdown': (9, 1), 'jleft': (9, 2), 'jright': (9, 3),
    'jfire2': (9, 4), 'jfire1': (9, 5),
}

# Gate array hardware colour (0-31) -> RGB
# A Mode 1 byte -> its four pens (bit 7/3 = pixel 0, bit 6/2 = pixel 1, ...)
PIXELS = [bytes(((b >> (7 - n)) & 1) | (((b >> (3 - n)) & 1) << 1) for n in range(4))
          for b in range(256)]

HW_RGB = [
    (128, 128, 128), (128, 128, 128), (0, 255, 128), (255, 255, 128),
    (0, 0, 128), (255, 0, 128), (0, 128, 128), (255, 128, 128),
    (255, 0, 128), (255, 255, 128), (255, 255, 0), (255, 255, 255),
    (255, 0, 0), (255, 0, 255), (255, 128, 0), (255, 128, 255),
    (0, 0, 128), (0, 255, 128), (0, 255, 0), (0, 255, 255),
    (0, 0, 0), (0, 0, 255), (0, 128, 0), (0, 128, 255),
    (128, 0, 128), (128, 255, 128), (128, 255, 0), (128, 255, 255),
    (128, 0, 0), (128, 0, 255), (128, 128, 0), (128, 128, 255),
]


def load_symbols(path):
    syms = {}
    if path:
        for line in open(path):
            parts = line.split()
            if len(parts) >= 2 and parts[1].startswith('#'):
                syms[parts[0].upper()] = int(parts[1][1:], 16)
    return syms


class CPC:
    def __init__(self, binary, org, syms):
        self.m = z80.Z80Machine()
        self.m.set_memory_block(org, binary)
        self.m.pc = org
        self.m.sp = 0xBFF0
        self.org, self.end = org, org + len(binary)
        self.t = 0
        self.inks = [0x14] * 17
        self.pen = 0
        self.mode = 1
        self.crtc_sel = 0
        self.crtc = [0] * 32
        self.ppi_a = 0xFF
        self.ppi_c = 0
        self.psg_reg = 0
        self.psg = [0] * 16
        self.psg_log = []       # (T-state, register, value)
        self.matrix = [0xFF] * 10
        self.busy = []          # (loop no, T-states of work from vsync start to next wait_vbl)
        self.frame_no = 0
        self.at_wait = False
        self.booted = False
        self.wait_vbl = syms.get('WAIT_VBL')
        # Dangerous III's bonuses have programs of their own, where a universe goes
        self.uni = syms.get('UNIVERSE', 0) if 'BONUS_ON' in syms else 0
        self.uni_end = syms['VARS_START'] if self.uni else 0
        # Only a game that does something in its interrupt gets any: it calls that SOUND_IRQ. (For
        # the others the handler's EI : RET, and they run without.)
        self.irqs = 'SOUND_IRQ' in syms
        self.irq_at = range(syms.get('SOUND_IRQ', 0), syms.get('SOUND_IRQ', 0) + 12)
        self.irq = False        # one's waiting for EI
        self.next_irq_t = IRQ_LATE
        self.vsync_start_t = None
        self.last_vsync_read = 1
        self.video = None       # ffmpeg's stdin while recording
        self.next_frame_t = 0
        self.script_matrix = self.matrix
        self.phone = None       # (pl_state, call_state) addresses with --autophone
        self.choosing = 0
        self.dodge = None       # symbol addresses with --autododge
        self.jump = None        # None, or 'tool' / 'nephew' while a jump plays out
        self.jump_frames = 0
        self.nephew_jumped = False
        self.goto_x = None      # the x a goto is heading for (same room)
        self.log = []
        self.disk = self.tape = None
        self.m.set_output_callback(self.on_out)
        self.m.set_input_callback(self.on_in)
        if self.wait_vbl is not None:
            self.m.set_breakpoint(self.wait_vbl)

    def vsync(self):
        return (self.t % FRAME_T) < VSYNC_T

    def now(self):
        return self.t + SLICE_T - self.m.ticks_to_stop

    def on_out(self, addr, val):
        if self.disk and not addr & 0x0480:
            if addr & 0x0100:
                if addr & 1:
                    self.disk.put(val, self.now())
            else:
                self.disk.motor(val & 1, self.now())
        if not addr & 0x8000 and addr & 0x4000:             # Gate Array
            f = val >> 6
            if f == 0:
                self.pen = 16 if val & 0x10 else val & 0x0F
            elif f == 1:
                self.inks[self.pen] = val & 0x1F
            elif f == 2:
                self.mode = val & 3
        if not addr & 0x4000:                                # CRTC
            sub = (addr >> 8) & 3
            if sub == 0:
                self.crtc_sel = val & 31
            elif sub == 1:
                self.crtc[self.crtc_sel] = val
        if not addr & 0x0800:                                # PPI 8255
            port = (addr >> 8) & 3
            if port == 0:
                self.ppi_a = val
            elif port == 2:
                if self.tape and (val ^ self.ppi_c) & 0x10:
                    self.tape.motor(val & 0x10, self.now())
                self.ppi_c = val
                if (val >> 6) == 3:
                    self.psg_reg = self.ppi_a & 0x0F
                elif (val >> 6) == 2:
                    self.psg[self.psg_reg] = self.ppi_a
                    self.psg_log.append((self.t + SLICE_T - self.m.ticks_to_stop, self.psg_reg, self.ppi_a))

    def on_in(self, addr):
        if self.disk and not addr & 0x0480 and addr & 0x0100:
            return self.disk.get(self.now()) if addr & 1 else self.disk.status(self.now())
        if not addr & 0x0800:
            port = (addr >> 8) & 3
            if port == 1:
                v = 1 if self.vsync() else 0
                if self.m.pc not in self.irq_at:        # (that's not the game waiting)
                    if v and not self.last_vsync_read:  # the rising edge wait_vbl waits for
                        self.vsync_start_t = self.t
                    self.last_vsync_read = v
                if self.tape and self.tape.level(self.now()):
                    v |= 0x80
                return 0x1E | v
            if port == 0 and (self.ppi_c >> 6) == 1 and self.psg_reg == 14:
                line = self.ppi_c & 0x0F
                if self.disk and self.disk.missed and line == 5:
                    return self.matrix[5] & 0x7F if self.disk.space(self.now()) else self.matrix[5] | 0x80
                return self.matrix[line] if line < 10 else 0xFF
        return 0xFF

    def set_keys(self, names):
        self.matrix = [0xFF] * 10
        for n in names:
            line, bit = KEYS[n]
            self.matrix[line] &= ~(1 << bit) & 0xFF
        self.script_matrix = self.matrix

    def reflexes(self):
        """Once a game loop: the player's own reactions (--autophone, --autododge) on top of
        the keys the script holds."""
        self.matrix = self.script_matrix
        if self.phone:
            pl_state, call_state = self.phone
            if self.peek(pl_state) == 3 and self.peek(call_state) == 3:
                self.choosing += 1
                if self.choosing == 45:         # ~1 s to read, then Fire
                    self.matrix = self.with_keys(self.script_matrix, ['fire'])
                    return
            else:
                self.choosing = 0
        if self.dodge:
            self.dodge_reflex()

    @staticmethod
    def with_keys(matrix, names):
        m = list(matrix)
        for n in names:
            line, bit = KEYS[n]
            m[line] &= ~(1 << bit) & 0xFF
        return m

    def held(self, name):
        line, bit = KEYS[name]
        return not (self.script_matrix[line] >> bit) & 1

    def dodge_reflex(self):
        v = {k: self.peek(a) for k, a in self.dodge.items()}
        if self.jump == 'retreat':              # back up the stairs until the tool is gone
            self.jump_frames += 1
            if (v['wk_pose'] == 0 and v['pj_on'] == 0) or self.jump_frames > 150:
                self.jump = None
            else:
                self.matrix = self.with_keys([0xFF] * 10, ['up'])
            return
        if self.jump:                           # a jump under way
            self.jump_frames += 1
            if v['pl_jump'] == 0 and self.jump_frames > 1:
                if self.jump_frames > 8 or self.jump == 'nephew':
                    self.jump = None            # landed (or never took off): back to the script
                    return
            if v['pl_jump'] == 0:               # not off the ground yet: Up
                keys = ['up'] + ([d for d in ('left', 'right') if self.held(d)]
                                 if self.jump == 'nephew' else [])
                self.matrix = self.with_keys([0xFF] * 10, keys)
            elif self.jump == 'tool':           # in the air: straight up and down
                self.matrix = [0xFF] * 10
            return
        if v['pl_state'] or v['pl_jump'] or v['pl_onladder']:
            return
        x, y = v['pl_x'], v['pl_y']
        if v['pl_stair']:
            # no jumping on stairs: coming down them at a worker winding up, go back up
            near = v['wk_x'] - 1 - (x + 1) if x < v['wk_x'] else x - (v['wk_x'] + 2)
            if v['wk_pose'] == 1 and 0 <= v['wk_y'] - y <= 3 and near <= 5:
                self.jump, self.jump_frames = 'retreat', 0
                self.matrix = self.with_keys([0xFF] * 10, ['up'])
                self.log.append(f"frame {self.frame_no}: backs up the stairs from a worker")
            return
        # A tool in the air on his rows: take off so he is high enough when it gets there
        # (head height: two rows up, five cells off; feet: one row, four cells off).
        # Standing close to a worker the tool would appear on top of him, so there he
        # goes on the wind-up instead, 10 frames before the throw (or as soon after as
        # he is off the stairs).
        tool = None
        if v['pj_on'] and v['pj_row'] in (y, y + 1):
            dist = x - v['pj_x'] if v['pj_dx'] == 1 else v['pj_x'] - (x + 1)
            if 1 <= dist <= (5 if v['pj_row'] == y else 4):
                tool = 'a thrown tool'
        elif v['wk_pose'] == 1 and v['wk_y'] == y and 3 <= v['wk_timer'] <= 10:
            near = v['wk_x'] - 1 - (x + 1) if x < v['wk_x'] else x - (v['wk_x'] + 2)
            if near <= 5:
                tool = 'a tool about to be thrown'
        if tool:
            self.jump, self.jump_frames = 'tool', 0
            self.matrix = self.with_keys([0xFF] * 10, ['up'])
            self.log.append(f"frame {self.frame_no}: jumps {tool}")
            return
        if (not self.nephew_jumped and v['npc_on'] and v['npc_y'] == y and not v['npc_done']
                and self.goto_x is not None):
            for d, sign in (('right', 1), ('left', -1)):
                gap = (v['npc_x'] - x) * sign
                if self.held(d) and 3 <= gap <= 5 and (self.goto_x - x) * sign >= 7:
                    self.jump, self.jump_frames = 'nephew', 0
                    self.nephew_jumped = True
                    self.matrix = self.with_keys([0xFF] * 10, ['up', d])
                    self.log.append(f"frame {self.frame_no}: jumps over Bambis")
                    return

    def frame_rgb(self):
        """The Mode 1 screen as 320x200 RGB bytes (what the CRTC shows from its start)."""
        base = ((self.crtc[12] & 0x30) << 10) | ((self.crtc[12] & 0x03) << 9) | (self.crtc[13] << 1)
        page, mem = base & 0xC000, self.m.memory
        out = []
        for y in range(200):
            off = (base + (y >> 3) * 80) & 0x7FF
            row = page | ((y & 7) << 11)
            if off + 80 <= 0x800:
                data = bytes(mem[row + off:row + off + 80])
            else:                               # the 2K block wraps mid-line
                data = bytes(mem[row + off:row + 0x800]) + bytes(mem[row:row + off + 80 - 0x800])
            out.append(b''.join(map(PIXELS.__getitem__, data)))
        img = Image.frombytes('P', (320, 200), b''.join(out))
        img.putpalette([c for pen in range(4) for c in HW_RGB[self.inks[pen]]])
        return img.convert('RGB').tobytes()

    def run_frames(self, n):
        """Run n game-loop iterations: stop when the game enters wait_vbl for the n-th time,
        so every frame's work is complete when a script inspects memory. Without a
        wait_vbl symbol, falls back to n * FRAME_T T-states."""
        target = self.t + n * FRAME_T
        loops = 0
        while (loops < n) if self.wait_vbl is not None else (self.t < target):
            if self.m.pc == self.wait_vbl and self.at_wait:
                self.m.clear_breakpoint(self.wait_vbl)      # step past the breakpoint
                self.m.ticks_to_stop = 1
                self.m.run()
                self.t += 4
                self.m.set_breakpoint(self.wait_vbl)
                self.at_wait = False
            self.m.ticks_to_stop = SLICE_T
            events = self.m.run()
            self.t += SLICE_T - self.m.ticks_to_stop
            if self.irqs:
                if self.t >= self.next_irq_t:
                    self.irq = True
                    self.next_irq_t += FRAME_T // IRQS
                if self.irq and self.m.pc != self.wait_vbl and self.m.on_handle_active_int():
                    self.irq = False
                    self.t += 13
            while self.video and self.t >= self.next_frame_t:
                self.video.write(self.frame_rgb())
                self.next_frame_t += FRAME_T
            pc = self.m.pc
            if pc == self.wait_vbl and events & z80.Z80Machine._BREAKPOINT_HIT:
                self.at_wait = True
                if not self.booted:     # first arrival = end of boot, not a game loop
                    self.booted = True
                    continue
                loops += 1
                if self.phone or self.dodge:
                    self.reflexes()
                if self.vsync_start_t is not None:
                    self.busy.append((self.frame_no, self.t - self.vsync_start_t))
                    self.vsync_start_t = None
                self.frame_no += 1
            if not (self.org <= pc < self.end or pc in (0x38, 0x39) or self.uni <= pc < self.uni_end):
                raise RuntimeError(f"PC escaped the program: #{pc:04X}")

    def peek(self, addr):
        return self.m.memory[addr]

    def poke(self, addr, value):
        self.m.memory[addr] = value

    def resolve(self, expr, syms):
        deref = expr.startswith('*')
        name, _, off = expr.lstrip('*').partition('+')
        addr = int(name[1:], 16) if name.startswith('#') else syms[name.upper()]
        if deref:
            addr = self.peek(addr) | (self.peek(addr + 1) << 8)
        return addr + (int(off) if off else 0)

    def screenshot(self, path):
        base = ((self.crtc[12] & 0x30) << 10) | ((self.crtc[12] & 0x03) << 9) | (self.crtc[13] << 1)
        img = Image.new('RGB', (640, 400))
        px = img.load()
        mem = self.m.memory
        for y in range(200):
            for xb in range(80):
                addr = (base & 0xC000) | ((base + (y >> 3) * 80 + xb) & 0x7FF) | ((y & 7) << 11)
                b = mem[addr]
                for n in range(4):
                    pen = ((b >> (7 - n)) & 1) | (((b >> (3 - n)) & 1) << 1)
                    rgb = HW_RGB[self.inks[pen]]
                    x = (xb * 4 + n) * 2
                    for dy in (0, 1):
                        px[x, y * 2 + dy] = rgb
                        px[x + 1, y * 2 + dy] = rgb
        img.save(path)

    def not_shown(self, sheet, n, col, row, mirror=False):
        """How many of a picture's pixels aren't on the screen at this cell, by pen: the sheets
        are drawn in black, orange, blue and white, pens 0 to 3."""
        pens = {(0, 0, 0): 0, (255, 128, 0): 1, (0, 128, 255): 2, (255, 255, 255): 3}
        pic = Image.open(sheet).convert('RGBA')
        size = pic.height
        pic = pic.crop((n * size, 0, n * size + size, size))
        if mirror:
            pic = pic.transpose(Image.FLIP_LEFT_RIGHT)
        base = ((self.crtc[12] & 0x30) << 10) | ((self.crtc[12] & 0x03) << 9) | (self.crtc[13] << 1)
        wrong = 0
        for y in range(size):
            for x in range(size):
                *rgb, alpha = pic.getpixel((x, y))
                if alpha:
                    sy, sx = row * 8 + y, col * 8 + x
                    b = self.m.memory[(base & 0xC000) | ((base + (sy >> 3) * 80 + (sx >> 2)) & 0x7FF) | ((sy & 7) << 11)]
                    wrong += PIXELS[b][sx & 3] != pens[tuple(rgb)]
        return wrong


def render_wav(log, end_t, path, rate=22050):
    """Play back PSG register writes through a simple AY-3-8912 model."""
    import array
    import wave
    cpu_hz, ay_hz = 4_000_000, 1_000_000
    vol = [0.0] + [2 ** ((v - 15) / 2) for v in range(1, 16)]
    regs = [0] * 16
    regs[7] = 0x3F
    phase = [0.0, 0.0, 0.0]
    noise_phase, lfsr, noise_bit = 0.0, 1, 1
    out = array.array('h')
    i, n_samples = 0, int(end_t / cpu_hz * rate)
    dc = 0.0
    for n in range(n_samples):
        t = n * cpu_hz / rate
        while i < len(log) and log[i][0] <= t:
            regs[log[i][1]] = log[i][2]
            i += 1
        np_ = (regs[6] & 31) or 1
        noise_phase += ay_hz / (16 * np_) / rate
        while noise_phase >= 1:
            noise_phase -= 1
            bit = (lfsr ^ (lfsr >> 3)) & 1
            lfsr = (lfsr >> 1) | (bit << 16)
            noise_bit = lfsr & 1
        acc = 0.0
        for ch in range(3):
            p = (regs[2 * ch] | (regs[2 * ch + 1] & 15) << 8) or 1
            phase[ch] = (phase[ch] + ay_hz / (16 * p) / rate) % 1.0
            tone_on = not (regs[7] >> ch) & 1
            noise_on = not (regs[7] >> (3 + ch)) & 1
            level = ((phase[ch] < 0.5) or not tone_on) and (noise_bit or not noise_on)
            if level and (tone_on or noise_on):
                acc += vol[regs[8 + ch] & 15]
        dc += (acc - dc) * 0.002            # take the DC offset out
        out.append(max(-32767, min(32767, int((acc - dc) * 12000))))
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(out.tobytes())


def parse_value(v, cpc, syms):
    """#hex, decimal, or a symbol (its address)."""
    if v.startswith('#'):
        return int(v[1:], 16)
    if v.lstrip('-').isdigit():
        return int(v)
    return cpc.resolve(v, syms)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('binary')
    ap.add_argument('--org', help='load address (hex); default: the START symbol, else 1000')
    ap.add_argument('--sym')
    ap.add_argument('--script')
    ap.add_argument('--out', default='build/shots')
    ap.add_argument('--frames', type=int, default=50, help='frames to run when no script')
    ap.add_argument('--wav', help='render what the PSG played to this WAV file')
    ap.add_argument('--video', help='record the run to this video file (needs ffmpeg)')
    ap.add_argument('--disk')
    ap.add_argument('--tape')
    ap.add_argument('--tape-speed', type=float, default=1.0)
    ap.add_argument('--autophone', action='store_true', help="answer Tasha's calls with Fire")
    ap.add_argument('--autododge', action='store_true',
                    help="jump thrown tools, and once over Bambis")
    args = ap.parse_args()

    syms = load_symbols(args.sym)
    org = int(args.org, 16) if args.org else syms.get('START', 0x1000)
    cpc = CPC(open(args.binary, 'rb').read(), org, syms)
    os.makedirs(args.out, exist_ok=True)
    if args.disk:
        cpc.disk = cpcmedia.Disk(args.disk)
    if args.tape:
        cpc.tape = cpcmedia.Tape(args.tape, args.tape_speed)
    cpc.m.ix = 1 if args.tape else 0
    if args.autophone:
        cpc.phone = (syms['PL_STATE'], syms['CALL_STATE'])
    if args.autododge:
        cpc.dodge = {k: syms[k.upper()] for k in (
            'pl_state', 'pl_jump', 'pl_onladder', 'pl_stair', 'pl_x', 'pl_y', 'pj_on', 'pj_x',
            'pj_row', 'pj_dx', 'npc_on', 'npc_x', 'npc_y', 'npc_done', 'wk_pose', 'wk_x',
            'wk_y', 'wk_timer')}
    silent = None
    if args.video:
        silent = args.video + '.silent.mp4' if args.wav else args.video
        ff = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo',
                               '-pix_fmt', 'rgb24', '-s', '320x200', '-r', '50', '-i', '-',
                               '-vf', 'scale=960:600:flags=neighbor', '-c:v', 'libx264',
                               '-pix_fmt', 'yuv420p', '-crf', '20', silent],
                              stdin=subprocess.PIPE)
        cpc.video = ff.stdin

    steps = []
    if args.script:
        for raw in open(args.script):
            line = raw.split(';', 1)[0].strip()
            if line:
                steps.append(line.split())
    else:
        steps = [['run', str(args.frames)], ['shot', 'final']]

    failures = 0
    for st in steps:
        cmd = st[0]
        if cmd == 'run':
            keys = st[2].split('+') if len(st) > 2 and st[2] != '-' else []
            cpc.set_keys(keys)
            cpc.run_frames(int(st[1]))
        elif cmd == 'shot':
            path = os.path.join(args.out, st[1] + '.png')
            cpc.screenshot(path)
            print(f"shot {path}")
        elif cmd in ('until', 'goto'):
            if cmd == 'until':
                addrs = [cpc.resolve(st[1], syms)]
                want = [parse_value(st[2], cpc, syms)]
                rest = st[3:]
                limit = 3000
            else:
                addrs = [syms['CUR_ROOM'], syms['PL_X'], syms['PL_Y']]
                want = [int(v) for v in st[1:4]]
                rest = st[4:]
                limit = 1000
            keys = rest[0].split('+') if rest and rest[0] != '-' else []
            if len(rest) > 1:
                limit = int(rest[1])
            cpc.set_keys(keys)
            cpc.goto_x = want[1] if cmd == 'goto' and want[0] == cpc.peek(syms['CUR_ROOM']) else None
            n = 0
            while [cpc.peek(a) for a in addrs] != want and n < limit:
                cpc.run_frames(1)
                n += 1
            cpc.goto_x = None
            if [cpc.peek(a) for a in addrs] != want:
                failures += 1
                print(f"FAIL {' '.join(st)}: got {[cpc.peek(a) for a in addrs]} after {n} frames")
                break               # the rest of a route makes no sense from the wrong place
        elif cmd in ('psg', 'psgon'):
            reg = int(st[1])
            got = cpc.psg[reg]
            ok = got == int(st[2]) if cmd == 'psg' else (got & 15) != 0
            failures += not ok
            print(f"{'ok  ' if ok else 'FAIL'} psg {reg} = {got}" + (f" (expected {st[2]})" if cmd == 'psg' else " (expected sound)"))
        elif cmd == 'same':
            addr, want = cpc.resolve(st[1], syms), open(st[2], 'rb').read()
            got = bytes(cpc.m.memory[addr:addr + len(want)])
            wrong = [i for i in range(len(want)) if got[i] != want[i]]
            failures += bool(wrong)
            print(f"ok   {st[1]} = {st[2]}, {len(want)} bytes" if not wrong else
                  f"FAIL {st[1]} isn't {st[2]}: {len(wrong)} bytes differ, from +{wrong[0]}")
        elif cmd == 'shown':
            wrong = cpc.not_shown(st[1], int(st[2]), int(st[3]), int(st[4]), 'mirror' in st[5:])
            failures += bool(wrong)
            print(f"{'FAIL' if wrong else 'ok  '} {' '.join(st)}" + (f": {wrong} pixels aren't" if wrong else ''))
        elif cmd == 'disk':
            if st[1] == 'bad':
                cpc.disk.broken = int(st[2])
            else:
                cpc.disk.back = cpc.now() + int(float(st[2]) * 4e6)
        elif cmd == 'tape' and st[1] == 'hole':
            cpc.tape.wipe(int(st[2]), int(float(st[3]) * 4e6), int(st[4]) * 4000)
        elif cmd == 'load':
            cpc.tape.again = int(st[1])
        elif cmd == 'tape' and st[1] in ('up', 'down'):
            cpc.tape.key(st[1] == 'down')
        elif cmd == 'tape':
            cpc.tape.move(cpc.now())
            cpc.tape.at = max(0, cpc.tape.records[int(st[1])] - 1000)
        elif cmd == 'print':
            addr = cpc.resolve(st[1], syms)
            count = int(st[2]) if len(st) > 2 else 1
            print(f"{st[1]}: " + ' '.join(f"{cpc.peek(addr + i):02x}" for i in range(count)))
        elif cmd in ('expect', 'poke', 'pokew'):
            value = parse_value(st[2], cpc, syms)
            addr = cpc.resolve(st[1], syms)
            if cmd == 'poke':
                cpc.poke(addr, value)
                continue
            if cmd == 'pokew':
                cpc.poke(addr, value & 0xFF)
                cpc.poke(addr + 1, value >> 8)
                continue
            got = cpc.peek(addr)
            ok = got == value
            failures += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {st[1]} = {got} (expected {value})")
        else:
            sys.exit(f"unknown script command: {cmd}")

    for line in cpc.log:
        print(line)
    if args.wav:
        render_wav(cpc.psg_log, cpc.t, args.wav)
        print(f"wav {args.wav}: {cpc.t / 4e6:.1f} s, {len(cpc.psg_log)} PSG writes")
    if args.video:
        cpc.video.close()
        ff.wait()
        if args.wav:
            subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', silent, '-i', args.wav,
                            '-c:v', 'copy', '-c:a', 'aac', '-b:a', '128k', '-shortest',
                            args.video], check=True)
            os.remove(silent)
        print(f"video {args.video}: {cpc.t / FRAME_T / 50:.1f} s")
    if cpc.busy:
        frame, worst = max(cpc.busy, key=lambda b: b[1])
        over = [f for f, t in cpc.busy if t > FRAME_T]
        print(f"frames: {len(cpc.busy)}, worst per-frame work: {worst} T in loop {frame} "
              f"({100 * worst / FRAME_T:.0f}% of a 50Hz frame, before wait states)"
              + (f"; over budget in loops {over}" if over else ""))
    if failures:
        sys.exit(f"{failures} expectation(s) failed")


if __name__ == '__main__':
    main()
