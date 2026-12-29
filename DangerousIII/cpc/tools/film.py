#!/usr/bin/env python3
"""Plays the whole game, from the title to the seven of them in a row, and films it: tools/play.py's player,
one universe after another, postcards and all. For the videos (tools/video.py).

  tools/film.py <out> [--on cpc|spectrum|c64] [--lang en|gr] [--seeds N,N,...] [--no-video]

--seeds: one for each universe: another game. The same seeds are the same game in either language, step by
step, as far as the trebles in Star Trip; it can go another way from there. On another machine it's another
game altogether. --on spectrum is a 128K. After make, in that machine's directory. Writes
  <out>.mkv       every frame, 384x216 (the machine's screen and a bit of its border), no sound
  <out>.psg       what went to the sound chip (../../DangerousII/tools/ay.c plays it, or c64/tools/sid.cc)
  <out>.steps     for each turn of the game's loop, which frame it began at (4 bytes each)
  <out>.events    step number, what happened
"""
import argparse
import ctypes
import os
import struct
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import play                                                                 # noqa: E402  (it goes to cpc/)
from bonus import Bonus                                                     # noqa: E402
from convert import FONT_CHARS, UNIVERSES                                   # noqa: E402
from cpcrun import CPC                                                      # noqa: E402

VIEW_W, VIEW_H = 384, 216
WATCHED = ('LEVEL', 'CUR_ROOM', 'PL_STATE', 'DANGER_LIVE', 'PATIENCE', 'PORTAL_OPEN', 'PL_ACT', 'CALL_CHOICE', 'DARK', 'FLAT', 'LT_GLOVE',
           'TREBLES', 'FOLLOWERS', 'CARDS', 'NO_BONUS', 'BONUS_ON', 'LINE_AT', 'END_PAGE')
CARD, LETTER = 13, 14


class Screen(CPC):
    """The CPC, with some border round its picture."""
    def frame_rgb(self):
        inner, row = super().frame_rgb(), 320 * 3
        edge, side = bytes(VIEW_W * 3 * 8), bytes(32 * 3)
        return edge + b''.join(side + inner[y * row:y * row + row] + side for y in range(200)) + edge


def cells(memory, at, colours, table):
    """8 pixels in two colours, for each of a screen's bytes."""
    out = []
    for byte, colour in zip(memory, at):
        key = byte << 8 | colour
        if key not in table:
            two = colours(colour)
            table[key] = b''.join(bytes(two[byte >> bit & 1]) for bit in range(7, -1, -1))
        out.append(table[key])
    return b''.join(out)


def framed(rows, height, border):
    """Those, in the middle of the view."""
    width = len(rows) // height
    side = bytes(border) * ((VIEW_W - width // 3) // 2)
    edge = bytes(border) * VIEW_W * ((VIEW_H - height) // 2)
    return edge + b''.join(side + rows[y * width:y * width + width] + side for y in range(height)) + edge


def spectrum():
    """-> a 128K with the tape in, that films."""
    import zxrun
    zxrun.use(tap='build/rv.tap')
    table = {}
    lines = [((y & 0xC0) << 5 | (y & 7) << 8 | (y & 0x38) << 2, 0x1800 + (y >> 3) * 32) for y in range(192)]

    class Screen(zxrun.ZX):
        def frame_rgb(self):
            mem = bytes(self.m.memory[0x4000:0x5B00])
            rows = cells(b''.join(mem[a:a + 32] for a, _ in lines), b''.join(mem[c:c + 32] for _, c in lines),
                         lambda c: (zxrun.COLOURS[c >> 3 & 15], zxrun.COLOURS[c & 7 | c >> 3 & 8]), table)
            return framed(rows, 192, zxrun.COLOURS[self.border])
    return Screen, lambda: None


def c64():
    """-> a C64 with the disk in, that films, and remembers everything the SID's told."""
    import c64run
    c64run.use(disk=os.path.abspath('build/disk'))
    table = {}

    class Screen(c64run.C64):
        psg_log = None

        def __init__(self, *a):
            super().__init__(*a)
            self.psg_log = []
            self.next_frame_t = 249 * self.m.width              # just before the interrupt: everything's been drawn

        def run_frames(self, n):
            super().run_frames(n)
            assert self.m.sid_n < len(self.m.sid)
            self.psg_log += [(w.t, w.reg, w.val) for w in self.m.sid[:self.m.sid_n]]
            self.m.sid_n = 0

        def frame_rgb(self):
            at = ctypes.addressof(self.m.ram)
            bits, colour = ctypes.string_at(at + 0xE000, 8000), ctypes.string_at(at + 0xC000, 1000)
            rows = cells(b''.join(bits[320 * (y >> 3) + (y & 7):320 * (y >> 3) + 320:8] for y in range(200)),
                         b''.join(colour[40 * (y >> 3):40 * (y >> 3) + 40] for y in range(200)),
                         lambda c: (c64run.COLOURS[c & 15], c64run.COLOURS[c >> 4]), table)
            return framed(rows, 200, c64run.COLOURS[self.m.io[0x20] & 15])
    return Screen, c64run.Disk


class Film(play.Player):
    def __init__(self, args):
        args.sweep, args.set, args.universe, args.level = False, [], 'mansion', 'normal'
        screen, disk = Screen, lambda: play.cpcmedia.Disk('build/rv.dsk')
        if args.on != 'cpc':
            os.chdir('../' + args.on)
            sys.path.insert(0, os.path.abspath('tools'))
            screen, disk = globals()[args.on]()
            play.cpcmedia.Disk = lambda *_: None
        super().__init__(args, 1)
        self.c = screen(open('build/rv.bin', 'rb').read(), self.syms['START'], self.syms)
        self.c.disk, self.c.m.ix = disk(), 0
        self.steps, self.before, self.said = [], {}, ''
        self.events = open(args.out + '.events', 'w')

    def note(self, what):
        line = f'{len(self.steps)} {self.args.universe} {what}'
        self.events.write(line + '\n')
        self.events.flush()

    def step(self, *keys, n=1):
        for _ in range(n):
            self.steps.append(self.c.t // play.cpcrun.FRAME_T)
            super().step(*keys)
            for name in WATCHED:
                v = self.v(name)
                if self.before.get(name, v) != v:
                    self.note(f'{name.lower()} {self.before[name]} -> {v}')
                self.before[name] = v
            for k, p in enumerate(self.people()):
                if self.before.get(('how', p[0]), 0) != p[8] and p[8]:
                    self.note(f'kind {p[0]} {("", "busy", "looked at", "bagged", "caught")[p[8]]}')
                self.before['how', p[0]] = p[8]
            text = ''.join(FONT_CHARS[g] if g < len(FONT_CHARS) else '~' for g in (self.v('CAPTION_BUF', i) for i in range(32))).strip()
            if text != self.said:
                self.said = text
                self.note('"' + text + '"')

    def also(self, taped):
        return {t for t in taped if t[3] in (CARD, LETTER)}

    def until(self, what, most=3000):
        for _ in range(most):
            if what():
                return
            self.step()
        sys.exit(f'step {len(self.steps)}: waited too long')

    def film(self):
        where = lambda: self.v('UNIVERSE')
        self.until(lambda: self.v('END_PAGE') == 4)
        self.step(n=40)
        self.tap('lang') if self.args.lang == 'gr' else self.step(n=3)
        self.step(n=60)
        for key, wait in ('up', 9), ('up', 25), ('fire', 45), ('fire', 45), ('fire', 45), ('down', 9), ('down', 40):
            self.tap(key)                                       # hard, easy, and back to normal
            self.step(n=wait)
        assert self.v('LEVEL') == 0 and self.v('MENU_AT') == 0
        self.tap('fire')
        reading = 0
        while where() != 0 or self.v('END_ON'):                 # how it all began
            reading = reading + 1 if self.v('END_PAGE') == 1 else 0
            self.tap('fire') if reading == 120 else self.step()
        for n, seed in enumerate(self.args.seeds):
            self.args.universe = UNIVERSES[n]
            self.u = play.Universe(f'../common/assets/universes/{UNIVERSES[n]}.txt')
            while True:
                self.known, self.think, self.goal, self.frames = set(), 60, None, 0
                self.flat = self.flat_for = 0
                self.rng.seed(seed)
                self.note('here we go')
                got = self.play()
                self.note(str(got))
                print(UNIVERSES[n], got, flush=True)
                self.step(n=180)
                self.tap('fire')
                if got['why'] == 'out':
                    break
                seed += 100
            self.until(lambda: self.v('BONUS_ON') or where() == n + 1)
            if self.v('BONUS_ON'):
                self.note('a bonus')
                got = Bonus(self, self.args.hands).play()
                self.note(f'bonus {got}')
                print('  a bonus', got, flush=True)
                self.until(lambda: where() == n + 1 and not self.v('BONUS_ON'))
        self.args.universe = 'ending'
        self.step(n=150)
        whose = [self.v('LINE_WHO', i) for i in range(7)]
        self.note(f'the line: {whose}')
        for k in range(7):
            while self.v('PL_X') < 4 * k + 2:
                self.step('right')
            self.step(n=25)
            self.tap('mark')
            self.step(n=150 if whose[k] == 0 else 90)
            if whose[k] == 0:
                break
        self.note('end')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('out')
    ap.add_argument('--on', choices=('cpc', 'spectrum', 'c64'), default='cpc')
    ap.add_argument('--lang', choices=('en', 'gr'), default='en')
    ap.add_argument('--seeds', type=lambda s: [int(n) for n in s.split(',')], default=[1] * 8)
    ap.add_argument('--hands', type=float, default=.8)
    ap.add_argument('--head', type=float, default=.8)
    ap.add_argument('--no-video', action='store_true')
    args = ap.parse_args()
    args.out = os.path.abspath(args.out)
    f = Film(args)
    ff = None
    if not args.no_video:
        ff = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24',
                               '-s', f'{VIEW_W}x{VIEW_H}', '-r', '50', '-i', '-', '-c:v', 'libx264rgb', '-qp', '0',
                               '-preset', 'veryfast', '-g', '50', args.out + '.mkv'], stdin=subprocess.PIPE)
        f.c.video = ff.stdin
    f.film()
    with open(args.out + '.steps', 'wb') as o:
        o.write(struct.pack(f'<{len(f.steps)}I', *f.steps))
    with open(args.out + '.psg', 'wb') as o:
        for t, reg, val in f.c.psg_log:
            o.write(struct.pack('<QBB', t, reg, val))
        o.write(struct.pack('<QBB', f.c.t, 255, 0))
    if ff:
        ff.stdin.close()
        ff.wait()


if __name__ == '__main__':
    main()
