#!/usr/bin/env python3
"""Can every universe be walked? Works out Tasha's moves (common/rules/player.asm) on its rooms, cell
by cell, and:

  - checks that wherever she can get to, she can get back from
  - writes a tour of every storey of every room and every trap, and out by the portal, as a script for
    tools/cpcrun.py: the real program has to be where this says it will, find the traps this says
    it will, and open the portal when this says so. All that before GP Weird is out of breath

  route.py common/assets/universes/mansion.txt cpc/tests/route_mansion.txt

Relax Dangerous's tools/route.py, in reverse.
"""
import heapq
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from convert import HUD_ROWS, REAL_TRAPS, ROOM_H, ROOM_W, UNIVERSES, parse_universe                # noqa: E402

MAP_W, MAP_H = ROOM_W, ROOM_H + HUD_ROWS
FLOORS = (7, 14, 21)                                    # the rows they're usually on, in a room

# Tile flags (common/rules/tiles.asm) by room character; out of the play area is solid.
SOLID, CLIMB, STAIR_R, STAIR_L, ESC_UP, ESC_DOWN = 1, 2, 4, 8, 16, 32
FLAGS = {'=': SOLID, '#': SOLID, '<': SOLID, '>': SOLID, '`': SOLID,
         '[': CLIMB, ']': CLIMB, '{': CLIMB | ESC_DOWN, '}': CLIMB | ESC_DOWN, '≈': SOLID,
         '╟': CLIMB | ESC_DOWN | ESC_UP, '╢': CLIMB | ESC_DOWN | ESC_UP, '/': STAIR_R, '\\': STAIR_L,
         'u': STAIR_R | ESC_UP, 'U': STAIR_L | ESC_UP, 'n': STAIR_R | ESC_DOWN, 'N': STAIR_L | ESC_DOWN}

# Costs in frames: a step is STEP_DELAY+1, a fall row FALL_DELAY+1; a room takes about eight to draw.
STEP, FALL, ESC, ROOM = 5, 2, 3, 8
VIGNETTE = 125                                          # about what a trap takes, trying it
# Her reach (common/rules/traps.asm)
REACH_LEFT, REACH_W, REACH_UP, REACH_H = 1, 4, 4, 6
KEYS = ('up', 'down', 'left', 'right')


class Universe:
    def __init__(self, src):
        u = parse_universe(src)
        self.src = src
        self.names = u['rooms']
        self.grids = [u['loaded'][r][0] for r in self.names]
        self.exits = [{d: self.names.index(t) for d, t in u['links'][r].items()} for r in self.names]
        name, x, y = u['start']
        self.start = (self.names.index(name), x, y)
        self.breath = u['breath']
        self.traps = []                                 # (room, x, row, type), in the game's order
        for r, name in enumerate(self.names):
            data = u['loaded'][name][2]
            self.traps += [(r, data[1 + 4 * i], data[2 + 4 * i], data[3 + 4 * i]) for i in range(data[0])]
        room, x, y, self.to = u['portal']
        self.portal = (self.names.index(room), x, y)
        doors = [(self.names.index(r), x, y) for r, x, y in u['doors'] or ()]
        self.doors = dict(zip(doors, doors[::-1]))

    def cell(self, r, x, y):
        if not (HUD_ROWS <= y < MAP_H and 0 <= x < MAP_W):
            return '#'
        return self.grids[r][y - HUD_ROWS][x]

    def flags(self, r, x, y):
        return FLAGS.get(self.cell(r, x, y), 0)

    # ---- player.asm, cell by cell
    def on_ladder(self, s):
        r, x, y = s
        return self.flags(r, x, y + 1) & self.flags(r, x + 1, y + 1) & CLIMB

    def pole(self, s):
        r, x, y = s
        return self.flags(r, x, y + 1) & self.flags(r, x + 1, y + 1) & ESC_DOWN

    def down_climb(self, s):
        """A step down a ladder, or a pole: where to, and whether that's another room."""
        r, x, y = s
        if y == MAP_H - 2:
            return ((self.exits[r]['down'], x, HUD_ROWS), True) if self.on_ladder(s) and 'down' in self.exits[r] else None
        if not self.flags(r, x, y + 2) & self.flags(r, x + 1, y + 2) & CLIMB:
            return None
        return (r, x, y + 1), False

    def up_climb(self, s):
        """A step up a ladder, the same way."""
        r, x, y = s
        if y == HUD_ROWS:
            return ((self.exits[r]['up'], x, MAP_H - 2), True) if 'up' in self.exits[r] else None
        if (self.flags(r, x, y - 1) | self.flags(r, x + 1, y - 1)) & SOLID:
            return None
        return (r, x, y - 1), False

    def door(self, s):
        """The small portal she'd go through with UP here, or None: (where to)."""
        for d, to in self.doors.items():
            if d[0] == s[0] and d[2] == s[2] and abs(d[1] - s[1]) <= 1:
                return to

    def support(self, s):
        """What holds her up at a step frame: 'floor', 'stair' (mid-flight: input moves),
        'escalator' (carried), or None (falls)."""
        r, x, y = s
        if self.on_ladder(s) & CLIMB:
            if self.pole(s) and self.down_climb(s):
                return 'pole'
            if not self.pole(s):
                return 'floor'
        b, c = self.flags(r, x, y + 2), self.flags(r, x + 1, y + 2)
        if b & c & CLIMB or (b | c) & SOLID:
            return 'floor'
        f = b if b & STAIR_R else c if c & STAIR_L else 0
        if not f:
            return None
        return 'escalator' if f & (ESC_UP | ESC_DOWN) else 'stair'

    def stair_flags(self, s):
        """pl_stair: the step's flags when mid-flight."""
        r, x, y = s
        b, c = self.flags(r, x, y + 2), self.flags(r, x + 1, y + 2)
        if b & c & CLIMB or (b | c) & SOLID or self.on_ladder(s):
            return 0
        return b if b & STAIR_R else c if c & STAIR_L else 0

    def stair_up(self, s):
        r, x, y = s
        f = self.flags(r, x + 1, y + 1)
        if f & STAIR_R:
            dx = 1
        else:
            f = self.flags(r, x, y + 1)
            if not f & STAIR_L:
                return None
            dx = -1
        if f & ESC_DOWN:
            return None
        if y == HUD_ROWS:
            ex = self.exits[r]
            return ((ex['up'], x + 2 * dx, MAP_H - 2), True) if 'up' in ex else None
        return (r, x + dx, y - 1), False

    def stair_down(self, s):
        r, x, y = s
        ex = self.exits[r]
        if y == MAP_H - 2:
            f = self.flags(r, x + 1, y + 1)
            if f & STAIR_R:
                dx = -2
            else:
                f = self.flags(r, x, y + 1)
                if not f & STAIR_L:
                    return None
                dx = 2
            if f & ESC_UP or 'down' not in ex:
                return None
            return (ex['down'], x + dx, HUD_ROWS), True
        f = self.flags(r, x, y + 2)
        if f & STAIR_R:
            dx = -1
        else:
            f = self.flags(r, x + 1, y + 2)
            if not f & STAIR_L:
                return None
            dx = 1
        if f & ESC_UP:
            return None
        return (r, x + dx, y + 1), False

    def move(self, s, key):
        """One step with key held, from a state standing on something.
        Returns (new state, changed room) or None if blocked."""
        r, x, y = s
        ex = self.exits[r]
        st = self.stair_flags(s)
        if key == 'up':
            if self.door(s):
                return self.door(s), True
            m = self.stair_up(s)
            if m or not self.on_ladder(s):
                return m
            if not self.pole(s):
                return self.up_climb(s)
            changed = False                         # a chimney: all the way, or nothing
            while self.on_ladder(s) and self.flags(s[0], s[1], s[2] + 1) & ESC_UP:
                m = self.up_climb(s)
                if not m:
                    break
                s, changed = m[0], changed or m[1]
            return (s, changed) if s != (r, x, y) else None
        if key == 'down':
            m = self.stair_down(s)
            if m:
                return m
            return self.down_climb(s)
        if key == 'left':
            if st & STAIR_R:
                return self.stair_down(s)
            if st & STAIR_L:
                return self.stair_up(s)
            if x == 0:
                return ((ex['left'], MAP_W - 2, y), True) if 'left' in ex else None
            if (self.flags(r, x - 1, y) | self.flags(r, x - 1, y + 1)) & SOLID:
                return None
            return (r, x - 1, y), False
        if st & STAIR_R:
            return self.stair_up(s)
        if st & STAIR_L:
            return self.stair_down(s)
        if x == MAP_W - 2:
            return ((ex['right'], 0, y), True) if 'right' in ex else None
        if (self.flags(r, x + 2, y) | self.flags(r, x + 2, y + 1)) & SOLID:
            return None
        return (r, x + 1, y), False

    def settle(self, s):
        """Falls and escalator rides until she stands on something. Returns (state, frames)."""
        frames = 0
        for _ in range(200):
            how = self.support(s)
            if how in ('floor', 'stair'):
                return s, frames
            if how is None:
                s = (s[0], s[1], s[2] + 1)
                frames += FALL
                continue
            m = self.down_climb(s) if how == 'pole' else \
                self.stair_up(s) if self.stair_flags(s) & ESC_UP else self.stair_down(s)
            if not m:
                return s, frames            # stuck at a broken escalator: the planner avoids it
            s = m[0]
            frames += ESC + (ROOM if m[1] else 0)
        sys.exit(f"{self.src}: stuck falling or riding at {s}")

    def neighbours(self, s):
        for key in KEYS:
            m = self.move(s, key)
            if m:
                t, changed_room = m
                t, fall = self.settle(t)
                yield key, t, STEP + fall + (ROOM if changed_room else 0)

    def path_to(self, s, goal):
        """Dijkstra from s to the nearest state where goal(state) holds.
        Returns (state, [(key, state)...], frames) or None."""
        dist = {s: 0}
        prev = {}
        heap = [(0, s)]
        while heap:
            d, u = heapq.heappop(heap)
            if d > dist[u]:
                continue
            if goal(u):
                end, path = u, []
                while u != s:
                    key, p = prev[u]
                    path.append((key, u))
                    u = p
                return end, path[::-1], d
            for key, v, c in self.neighbours(u):
                if d + c < dist.get(v, 1 << 30):
                    dist[v] = d + c
                    prev[v] = (key, u)
                    heapq.heappush(heap, (d + c, v))
        return None

    def in_reach(self, s, taped):
        """The trap SPACE would try at s, or None."""
        r, x, y = s
        for t in self.traps:
            if t in taped and t[0] == r and 0 <= t[1] - (x - REACH_LEFT) < REACH_W and 0 <= t[2] - (y - REACH_UP) < REACH_H:
                return t

    def reachable(self):
        """Every place she can stand, and how: {state: [states a step away]}."""
        steps, todo = {}, [self.start]
        while todo:
            s = todo.pop()
            if s not in steps:
                steps[s] = [t for _, t, _ in self.neighbours(s)]
                todo += steps[s]
        return steps


def main(argv):
    if len(argv) != 3:
        sys.exit(__doc__)
    u = Universe(argv[1])
    label = os.path.splitext(os.path.basename(argv[1]))[0]
    steps = u.reachable()
    back = {s: [] for s in steps}
    for s, ts in steps.items():
        for t in ts:
            back[t].append(s)
    home, todo = set(), [u.start]
    while todo:
        s = todo.pop()
        if s not in home:
            home.add(s)
            todo += back[s]
    if len(home) != len(steps):
        s = min(set(steps) - home)
        sys.exit(f"{argv[1]}: no way back from {u.names[s[0]]} {s[1:]}, or {len(steps) - len(home) - 1} other places")
    storeys = {(r, f + HUD_ROWS - 2) for r in range(len(u.names)) for f in FLOORS
               if SOLID in [FLAGS.get(c) for c in u.grids[r][f]]}
    missed = storeys - {(r, y) for r, _, y in steps}
    if missed:
        sys.exit(f"{argv[1]}: no way to {[(u.names[r], y) for r, y in sorted(missed)]}")

    if u.portal not in steps:
        sys.exit(f"{argv[1]}: no way to the portal")
    lonely = [t for t in u.traps if not any(u.in_reach(s, {t}) for s in steps)]
    if lonely:
        sys.exit(f"{argv[1]}: nobody can reach {lonely}")
    s, left, taped, frames, body, seen = u.start, set(storeys), set(u.traps), 0, [], set()
    need = sum(t[3] < REAL_TRAPS for t in taped)
    need -= need // 4
    # A trap is tried standing still: on a floor that isn't going anywhere, not half way up a flight.
    floor = lambda t: not u.on_ladder(t) and all(u.cell(t[0], t[1] + d, t[2] + 2) in '=#' for d in (0, 1))
    real = lambda ts: sum(t[3] < REAL_TRAPS for t in ts)
    while taped or left or s != u.portal:
        at = s
        s, path, cost = u.path_to(s, lambda t: (floor(t) and u.in_reach(t, taped)) or (t[0], t[2]) in left
                                  if taped or left else t == u.portal)
        left.discard((s[0], s[2]))
        frames += cost
        i = 0
        while i < len(path):                            # hold each key for as long as it's the one
            key, before = path[i][0], path[i - 1][1] if i else at
            if key == 'up' and u.door(before):          # (a tap: it's a jump, otherwise)
                r, x, y = path[i][1]
                body += ["run 2", "run 1 up", f"expect cur_room {r}", f"expect pl_x {x}"]
            else:
                while i + 1 < len(path) and path[i + 1][0] == key and not (key == 'up' and u.door(path[i][1])):
                    i += 1
                r, x, y = path[i][1]
                body.append(f"goto {r} {x} {y} {key}")
            if r not in seen:
                seen.add(r)
                body.append(f"shot {label}_{u.names[r]}")
            i += 1
        t = u.in_reach(s, taped) if floor(s) else None
        if t:
            taped.discard(t)
            live = real(u.traps) - real(taped)
            frames += VIGNETTE
            body += ["run 2", "run 1 fire", "expect pl_state 1", "until pl_state 0 - 400", f"expect danger_live {live}",
                     f"expect portal_open {int(live >= need)}"]
    if frames / 50 > u.breath * .75:
        sys.exit(f"{argv[1]}: everything takes {frames / 50:.0f} s, and there are only {u.breath}")
    out = [f"; Generated by common/tools/route.py from common/assets/universes/{label}.txt. Do not edit.",
           f"; Every storey of its {len(u.names)} rooms, all {len(u.traps)} traps (or what looks like one), and out: about {frames / 50:.0f} s, of {u.breath} s of breath.",
           "poke people_on 0", "poke calls_on 0", "poke ice_slide 0", "poke twists_on 0", "poke bonuses_on 0", f"poke boot_universe {UNIVERSES.index(label)}", "run 5"] + body \
        + ["run 3", "expect portal_at 1", f"expect danger_need {need}", f"shot {label}_portal", "run 1 up", "run 30", f"shot {label}_report", "run 1 fire", f"expect universe {UNIVERSES.index(u.to)}"]
    open(argv[2], 'w').write('\n'.join(out) + '\n')
    print(f"{argv[2]}: {len(steps)} places to stand, all with a way back; {len(storeys)} storeys and {len(u.traps)} traps in "
          f"about {frames / 50:.0f} s")


if __name__ == '__main__':
    main(sys.argv)
