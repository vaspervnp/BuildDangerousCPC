#!/usr/bin/env python3
"""Plays the bonuses (../common/rules/bonus*.asm) by itself. For film.py, which plays the whole game; and to see how hard they are:

  tools/bonus.py [--games 8] [--hands 0.8] [--after 0] [--shots DIR]     --after: the universe she's just left, 0 to 6

--hands: 1, and it never misses; less, and it's sometimes late, or doesn't see one coming.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
FALL_X, PLATES_X = (6, 24), 15


class Bonus:
    """p is a play.Player: v(symbol, offset), step(*keys, n=1), tap(key), rng."""
    def __init__(self, p, hands, look=lambda name: None):
        self.p, self.hands, self.look = p, hands, look

    def own(self, off):
        return self.p.v('BACK_BUF', 10 + off)

    def play(self):
        """From the first frame of it to the first of the next universe. -> (got, of, points, perfect)"""
        p = self.p
        kind = p.v('UNIVERSE')
        if p.v('BONUS_ON') == 1:
            self.look('how')
            p.step(n=60)
            p.tap('fire')
        self.look('start')
        game = {10: self.plates, 11: self.cups, 12: self.flight}.get(kind, self.fall)
        turns = 0
        self.memo = {}
        while p.v('BACK_BUF') == 1:
            game()
            turns += 1
            if turns % 150 == 0:
                self.look(f'{turns // 150}')
            assert turns < 20000, 'it never ends'
        out = (p.v('BACK_BUF', 2), p.v('BACK_BUF', 3), f"{p.v('BACK_BUF', 4):02x}{p.v('BACK_BUF', 5):02x}", turns)
        p.step(n=5)
        self.look('card')
        p.step(n=60)
        p.tap('fire')
        return out

    def sees(self, what):
        if what not in self.memo:
            self.memo[what] = self.p.rng.random() < self.hands
        return self.memo[what]

    def fall(self):
        """Looks ahead: where everything will be, and which way round it's best to go."""
        p = self.p
        pace, x, y = self.own(26), p.v('PL_X'), p.v('PL_Y')
        if p.rng.random() > self.hands ** .2 or self.own(25):
            return p.step()
        gain = {}                                       # (step of two frames, column) -> what being there is worth
        for i in range(5):
            kind, wait, ix, iy = (self.own(4 * i + k) for k in range(4))
            for row in range(iy, y - 2, -1) if kind else ():
                first = 0 if row == iy else (wait + (iy - row - 1) * pace) // 2
                last = (wait + (iy - row) * pace) // 2
                if abs(row - y) < 2 and (kind > 3 or row == y):
                    for c in range(ix - 1, ix + 2):
                        for t in range(first, last + 1) if kind > 3 else [first]:
                            gain[t, c] = gain.get((t, c), 0) + (-20 if kind > 3 else 10)
        if not gain:
            return p.step()
        best = {}
        for t in range(max(t for t, _ in gain), -1, -1):
            best = {c: gain.get((t, c), 0) + max(best.get(n, 0) - .01 * abs(n - c) for n in (c, c - 1, c + 1) if 6 <= n <= 24)
                    for c in range(6, 25)}
        to = max((n for n in (x, x - 1, x + 1) if 6 <= n <= 24), key=lambda n: best[n] - .01 * abs(n - x))
        p.step(*({1: ['right'], -1: ['left']}.get(to - x, [])))

    def plates(self):
        p = self.p
        if self.own(24):
            return p.step()
        for i in range(4):
            on, _, x, y, dx = (self.own(5 * i + k) for k in range(5))
            if on != 1:
                self.memo.pop(i, None)
                continue
            dx = dx - 256 if dx > 127 else dx
            if (x - PLATES_X) * dx < 0 and abs(x - PLATES_X) <= 5 and self.sees(i):
                left = x < PLATES_X
                if p.v('PL_DIR') != left:
                    return p.step('left' if left else 'right')
                if abs(x - PLATES_X) <= 4:
                    p.step(*(['fire', 'up'] if y == 11 else ['fire']))
                    return p.step()
        p.step()

    def cups(self):
        p = self.p
        if self.own(0) != 3:
            self.memo.clear()
            return p.step()
        want = self.own(5) if self.sees('him') else (self.own(5) + 1) % 3
        x, to = p.v('PL_X'), 5 + 10 * want
        if x == to:
            p.tap('fire')
        else:
            p.step('right' if x < to else 'left')

    def flight(self):
        p = self.p
        state = self.own(0)
        off = 0 if self.sees(('go', self.own(1), state)) else 2
        if state == 0 and self.own(3) == 6 - off or state == 1 and self.own(4) == 16 - off:
            return p.tap('fire')
        p.step()


if __name__ == '__main__':
    import argparse
    import play                                                             # (it goes to cpc/)
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--games', type=int, default=4)
    ap.add_argument('--hands', type=float, default=.8)
    ap.add_argument('--after', type=int, choices=range(7))
    ap.add_argument('--gr', action='store_true')
    ap.add_argument('--shots')
    ap.add_argument('--on', choices=('cpc', 'spectrum', '48', 'c64'), default='cpc')
    a = ap.parse_args()
    disk = lambda: play.cpcmedia.Disk('build/rv.dsk')
    if a.shots:
        a.shots = os.path.abspath(a.shots)
    if a.on == 'c64':
        os.chdir('../c64')
        sys.path.insert(0, 'tools')
        import c64run as run
        run.use(disk=os.path.abspath('build/disk'))
        machine, disk = run.C64, run.Disk
    elif a.on != 'cpc':
        os.chdir('../spectrum')
        sys.path.insert(0, 'tools')
        import zxrun as run
        run.use(tap='build/rv.tap', is_48=a.on == '48')
        machine, disk = run.ZX, lambda: None
    if a.on != 'cpc':
        play.cpcrun.CPC, play.cpcmedia.Disk = machine, lambda *_: None
    for after in range(7) if a.after is None else [a.after]:
        for g in range(a.games):
            args = argparse.Namespace(universe=play.UNIVERSES[after], hands=a.hands, head=1, sweep=False, set=[], level='normal')
            p = play.Player(args, g + 1)
            p.c.disk = disk()
            if a.on == '48':
                p.c.tape = run.Tape(run.blocks('build/rv.tap')[6:])
            for name in ('PEOPLE_ON', 'CALLS_ON', 'TWISTS_ON'):
                p.c.poke(p.syms[name], 0)
            p.step(n=5)
            p.c.poke(p.syms['LANG'], int(a.gr))
            p.c.poke(p.syms['RND_SEED'], 7 * g + 3)
            p.c.poke(p.syms['PATIENCE'], 16)
            room, x, y = (p.v('UNIVERSE', k) for k in (7, 8, 9))
            for k, v in (('CUR_ROOM', room), ('PL_X', x), ('PL_Y', y)):
                p.c.poke(p.syms[k], v)
            p.step(n=3)
            p.tap('up')
            p.step(n=40)
            assert p.v('PL_STATE') == 2, 'no report'
            p.c.poke(p.syms['PATIENCE'], 16)
            p.tap('fire')
            p.step(n=2)
            assert p.v('BONUS_ON'), 'no bonus'
            look = lambda name: a.shots and g == 0 and p.c.screenshot(f'{a.shots}/{after}_{name}.png')
            got = Bonus(p, a.hands, look).play()
            p.step(n=30)
            look('after')
            print(after, got, 'then', play.UNIVERSES[p.v('UNIVERSE')], 'breath', p.v('BREATH_MAX') + 256 * p.v('BREATH_MAX', 1), flush=True)
