#!/usr/bin/env python3
"""Plays a universe by itself, with everybody in it, over and over, to see how hard it is.

  tools/play.py [--games 24] [--universe mansion] [--hands 0.6] [--head 0.6] [--sweep]
                [--level normal|hard|easy] [--set VAR=VALUE ...]

It plays the real program (tools/cpcrun.py) with the keys, from route.py's map of the place and what's on
the screen. It isn't a machine about it: it stops to think, more so in a room it hasn't seen (--head: 0,
hopeless; 1, knows the place by heart, and always takes the nearest trap), and it doesn't always
duck, or swing the handbag, in time (--hands). --set pokes a byte before the game starts.

For each lot of games: how many got out, with how much breath and how many curlers; how many traps the
local Thanos taped up again; and how many times she was hit.
"""
import argparse
import multiprocessing
import os
import random
import statistics
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
os.chdir(os.path.join(HERE, '..'))
sys.path[:0] = [os.path.join(HERE, '../../common/tools')]
from route import Universe                                          # noqa: E402
from convert import UNIVERSES                                              # noqa: E402
sys.path.append(os.path.join(HERE, '../../../tools'))
import cpcmedia                                                            # noqa: E402
import cpcrun                                                              # noqa: E402

LIMIT = 50 * 600
LEVELS = {'normal': lambda b: b, 'hard': lambda b: b - (b >> 3) - (b >> 4), 'easy': lambda b: b + (b >> 2)}  # breath_here


class Player:
    def __init__(self, args, seed):
        self.rng = random.Random(seed)
        self.args = args
        self.syms = cpcrun.load_symbols('build/rv.sym')
        self.c = cpcrun.CPC(open('build/rv.bin', 'rb').read(), self.syms['START'], self.syms)
        self.c.disk = cpcmedia.Disk('build/rv.dsk')
        self.c.m.ix = 0
        self.u = Universe(f'../common/assets/universes/{args.universe}.txt')
        self.c.poke(self.syms['BOOT_UNIVERSE'], UNIVERSES.index(args.universe))
        self.frames = 0
        self.known, self.think, self.goal = set(), 60, None
        self.flat = self.flat_for = 0
        self.seen_thing = None
        self.hits = self.retaped = self.victims = 0
        self.log = []

    def v(self, name, off=0):
        return self.c.peek(self.syms[name] + off)

    def step(self, *keys, n=1):
        for _ in range(n):
            # GP Weird's flat, or not any more: left is right. It takes her up to a second and a half to notice
            self.flat_for = self.flat_for + 1 if self.v('FLAT') == self.flat else 0
            self.flat = self.v('FLAT')
            if self.flat ^ (self.flat_for < 75 * (1.1 - self.args.head)) and (self.flat or self.flat_for < self.frames):
                self.c.set_keys([{'left': 'right', 'right': 'left'}.get(k, k) for k in keys])
            else:
                self.c.set_keys(keys)
            live, patience = self.v('DANGER_LIVE'), self.v('PATIENCE')
            self.c.run_frames(1)
            self.frames += 1
            self.retaped += self.v('DANGER_LIVE') < live
            self.hits += self.v('PATIENCE') < patience and self.v('PL_STATE') != 2

    def tap(self, key):
        self.step()
        self.step(key)
        self.step()

    def taped(self):
        """Traps with their tape on, as route.py has them. (She knows about those in rooms she's seen.)"""
        out = set()
        base = self.syms['UNIVERSE'] + 41 + 4
        i = 0
        for r in range(len(self.u.names)):
            at = self.c.peek(base + 7 * r) | self.c.peek(base + 7 * r + 1) << 8
            for k in range(self.c.peek(at + 1)):
                if self.c.peek(at + 2 + 4 * k + 3) == 0:
                    out.add(self.u.traps[i])
                i += 1
        return out

    def people(self):
        for k in range(4):
            p = [self.v('PEOPLE', 14 * k + i) for i in range(14)]
            if p[0]:
                yield p

    def play(self):
        self.step(n=5)
        self.c.poke(self.syms['RND_SEED'], self.rng.randrange(1, 256))
        self.c.poke(self.syms['RND_SEED'] + 1, self.rng.randrange(256))
        breath = LEVELS[self.args.level](self.u.breath)     # (it's been worked out by now: the menu comes first)
        self.c.poke(self.syms['LEVEL'], list(LEVELS).index(self.args.level))
        for name in ('BREATH_MAX', 'BREATH_LEFT'):
            self.c.poke(self.syms[name], breath & 255)
            self.c.poke(self.syms[name] + 1, breath >> 8)
        for name, value in self.args.set:
            self.c.poke(self.syms[name.upper()], value)
        while self.frames < LIMIT:
            state = self.v('PL_STATE')
            if state == 2:
                out = self.v('CARD_THEN') | self.v('CARD_THEN', 1) << 8
                won = out == self.syms['REPORT_GO']
                why = 'out' if won else 'breath' if self.v('PATIENCE') else 'curlers'
                left = self.v('BREATH_LEFT') | self.v('BREATH_LEFT', 1) << 8
                return dict(why=why, left=0 if self.v('NO_BONUS') else left, second=self.v('NO_BONUS'), patience=self.v('PATIENCE'),
                            retaped=self.retaped, hits=self.hits, seconds=self.frames / 50,
                            live=self.v('DANGER_LIVE'), score=int(''.join(f'{self.v("SCORE", i):02x}' for i in range(3))))
            if state == 3:
                self.phone()
            elif state or self.v('PL_JUMP') or self.v('PL_WAIT') > 6:
                self.step()
            else:
                self.move()
        return dict(why='lost', left=0, second=1, patience=self.v('PATIENCE'), retaped=self.retaped, hits=self.hits,
                    seconds=self.frames / 50, live=self.v('DANGER_LIVE'), score=0)

    def phone(self):
        if self.v('CALL_STATE') != 3:
            return self.step()
        self.step(n=self.rng.randrange(60, 160))
        if self.v('PL_STATE') != 3:
            return
        want = 0 if self.v('UNIVERSE', 31) else 1
        if self.rng.random() > .35 + .6 * self.args.head:
            want ^= 1
        if self.v('CALL_CHOICE') != want:
            self.tap('down')
        self.tap('fire')

    def also(self, taped):
        """What she wants before she goes, open or not. (film.py does.)"""
        return set()

    def move(self):
        x, y, r = self.v('PL_X'), self.v('PL_Y'), self.v('CUR_ROOM')
        left = self.v('PL_DIR')
        # something in the air?
        if self.v('TH_ON') and not self.v('TH_HERS'):
            tx, row = self.v('TH_X'), self.v('TH_ROW')
            ahead = (x - tx if left else tx - x)
            if row in (y, y + 1) and abs(tx - x) < 7 and self.seen_thing is None:
                self.seen_thing = self.rng.random() < self.args.hands
            if self.seen_thing and row in (y, y + 1):
                if 0 < ahead < 6:
                    return self.tap('fire')
                if row == y and abs(tx - x) < 4:
                    return self.step('down', n=3)
        else:
            self.seen_thing = None
        for p in self.people():
            if p[8] >= 2 or abs(p[2] - y) > 1:
                continue
            ahead = (x - p[1] if left else p[1] - x)
            if 0 <= ahead <= 3 and self.rng.random() < self.args.hands * .25:
                return self.tap('fire')
            if p[0] == 1 and 3 < ahead < 16 and self.v('LOOK_LEFT') == 250 and self.rng.random() < self.args.hands * .1:
                return self.tap('mark')
        if self.think:
            self.think -= 1
            return self.step()
        if r not in self.known:                         # a look round
            self.known.add(r)
            self.think = int(self.rng.randrange(40, 160) * (1.3 - self.args.head))
            self.goal = None
            return self.step()
        s = (r, x, y)
        taped = self.taped()
        if not self.u.flags(r, x, y + 2) and not self.u.flags(r, x + 1, y + 2):
            return self.step()                          # falling
        floor = lambda t: not self.u.on_ladder(t) and all(self.u.cell(t[0], t[1] + d, t[2] + 2) in '=#' for d in (0, 1))
        if self.v('PORTAL_OPEN') and (not self.args.sweep or not taped) and not self.also(taped):
            goal = lambda t: t == self.u.portal
            if s == self.u.portal:
                return self.tap('up')
        else:
            here = self.u.in_reach(s, taped) if floor(s) else None
            if here:
                self.step(n=int(self.rng.randrange(5, 30) * (1.3 - self.args.head)) + 1)
                self.goal = None
                self.think = int(self.rng.randrange(10, 60) * (1.3 - self.args.head))
                if self.v('PL_STATE') == 0:
                    self.tap('fire')
                return
            if self.goal not in taped:
                self.goal = None
                if self.rng.random() > self.args.head and taped:
                    self.goal = self.rng.choice(sorted(taped))     # not the nearest: she doesn't know
            want = {self.goal} if self.goal else self.also(taped) or taped
            goal = lambda t: floor(t) and self.u.in_reach(t, want)
        found = self.u.path_to(s, goal)
        if not found or not found[1]:
            return self.step()
        if found[1][0][0] == 'up' and self.u.door(s):
            return self.tap('up')
        self.step(found[1][0][0])


def game(job):
    args, seed = job
    return Player(args, seed).play()


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--games', type=int, default=24)
    ap.add_argument('--universe', default='mansion', choices=[u for u in UNIVERSES if u not in ('ending', 'title')])
    ap.add_argument('--hands', type=float, default=.6)
    ap.add_argument('--head', type=float, default=.6)
    ap.add_argument('--sweep', action='store_true', help="doesn't leave until everything's live")
    ap.add_argument('--level', default='normal', choices=LEVELS)
    ap.add_argument('--seed', type=int, default=1)
    ap.add_argument('--set', action='append', default=[], type=lambda s: (s.split('=')[0], int(s.split('=')[1])))
    args = ap.parse_args()
    with multiprocessing.Pool() as pool:
        got = pool.map(game, [(args, args.seed + i) for i in range(args.games)], chunksize=1)
    out = [g for g in got if g['why'] == 'out']
    mean = lambda k, of=got: statistics.mean(g[k] for g in of) if of else 0
    whys = {w: sum(g['why'] == w for g in got) for w in ('out', 'breath', 'curlers', 'lost')}
    print(f"{args.universe}, {args.level}, hands {args.hands}, head {args.head}: {whys['out']} of {len(got)} got out "
          f"({sum(g['second'] for g in out)} on a second breath); {whys['breath']} out of breath, {whys['curlers']} of curlers, {whys['lost']} lost")
    print(f"  those who did: {mean('seconds', out):.0f} s, breath left {mean('left', out):.0f}, curlers {mean('patience', out) / 2:.1f}, "
          f"score {mean('score', out):.0f}")
    swept = sum(g['live'] == max(h['live'] for h in got) for g in out)
    if args.sweep:
        print(f"  {swept} left nothing safe")
    print(f"  taped up again {mean('retaped'):.1f} times, hit {mean('hits'):.1f} times")


if __name__ == '__main__':
    main()
