#!/usr/bin/env python3
"""Plays the whole game, from the title to the seven of them in a row, and films it: tools/play.py's player,
one universe after another, postcards and all. For the videos (tools/video.py).

  tools/film.py <out> [--lang en|gr] [--seeds N,N,...] [--no-video]

--seeds: one for each universe: another game. The same seeds are the same game in either language, step by
step, as far as the trebles in Star Trip; it can go another way from there. After make. Writes
  <out>.mkv       every frame, 384x216 (the CPC's screen and a bit of its border), no sound
  <out>.psg       what went to the sound chip (../../DangerousII/tools/ay.c plays it)
  <out>.steps     for each turn of the game's loop, which frame it began at (4 bytes each)
  <out>.events    step number, what happened
"""
import argparse
import os
import struct
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import play                                                                 # noqa: E402  (it goes to cpc/)
from bonus import Bonus                                                     # noqa: E402
from convert import FONT_CHARS, UNIVERSES                                   # noqa: E402
from cpcrun import CPC, FRAME_T                                             # noqa: E402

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


class Film(play.Player):
    def __init__(self, args):
        args.sweep, args.set, args.universe, args.level = False, [], 'mansion', 'normal'
        super().__init__(args, 1)
        disk = self.c.disk
        self.c = Screen(open('build/rv.bin', 'rb').read(), self.syms['START'], self.syms)
        self.c.disk, self.c.m.ix = disk, 0
        self.steps, self.before, self.said = [], {}, ''
        self.events = open(args.out + '.events', 'w')

    def note(self, what):
        line = f'{len(self.steps)} {self.args.universe} {what}'
        self.events.write(line + '\n')
        self.events.flush()

    def step(self, *keys, n=1):
        for _ in range(n):
            self.steps.append(self.c.t // FRAME_T)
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
