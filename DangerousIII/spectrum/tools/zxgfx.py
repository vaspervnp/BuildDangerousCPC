#!/usr/bin/env python3
"""The pictures in common/assets/gfx, which have four colours, for a Spectrum, which has two to a cell.

  zxgfx.py tiles    IN.png OUT.bin        8x8 tiles, 9 bytes each: eight lines, and the cell's pens
                                          (in tiles.png the wallpaper's dots are left out: plain black)
  zxgfx.py font     IN.png OUT.bin        the same without the pens
  zxgfx.py sprites  IN.png OUT.bin [--mirror]   16x16 frames, four cells of 17 bytes: eight of (mask, line),
                                          and pens; --mirror appends every frame flipped
  zxgfx.py sprites8 IN.png OUT.bin        8x8 ones, 17 bytes each
  zxgfx.py traps    IN.png OUT.bin        the same, but whatever's taped up is yellow, and nothing that's live is
  zxgfx.py raw      IN.png OUT.bin W      pictures W wide side by side: for each, its cells' lines, a line
                                          after another as wide as it is; then its cells' pens
  zxgfx.py vortex   IN.png OUT.bin        the half spiral, its dots two by two
  zxgfx.py closeup  IN.png OUT.bin        one of the ending's faces: his head, twice as big, 32x16

Pens: a byte, ink + 4 * paper, each 0 to 3 as in the other machines: black, orange, the walls', white. What
colours those are is up to src/video.asm, and so the power can go, and walls be of any colour, without
drawing anything again. #ff: leave the cell's as they are (there's nothing of the picture in it).
Everything's drawn a whole cell at a time, sprites too, so each cell has the two that suit it best.
"""
import os
import sys
from PIL import Image

PENS = [(0, 0, 0), (255, 128, 0), (0, 128, 255), (255, 255, 255)]
KEEP = 0xFF
# What it costs to show a pen as another: against black is worst, for a shape's what matters
COST = [[0, 10, 8, 14],
        [10, 0, 4, 5],
        [7, 4, 0, 5],
        [14, 5, 6, 0]]


def load(path):
    im = Image.open(path).convert('RGBA')
    w, h = im.size
    out = []
    for y in range(h):
        row = []
        for x in range(w):
            *rgb, a = im.getpixel((x, y))
            row.append(None if a < 128 else PENS.index(tuple(rgb)))
        out.append(row)
    return out


def cell_of(px, x, y):
    return [[px[y + j][x + i] for i in range(8)] for j in range(8)]


def two_pens(cell):
    """-> (eight lines, pens) for a cell that hides what's behind it."""
    flat = [p for row in cell for p in row]
    flat = [0 if p is None else p for p in flat]
    count = [flat.count(p) for p in range(4)]
    if count[0] == 64:                                              # nothing at all: no dots, or whoever's in front would get them
        return [0] * 8, 3
    best = None
    for ink in range(4):
        for paper in range(4):
            if ink == paper and sum(1 for c in count if c) > 1:
                continue
            cost = sum(n * min(COST[p][ink], COST[p][paper]) for p, n in enumerate(count))
            cost += (paper != 0) * .5 + (paper > ink) * .2         # black behind, if it's all the same
            if best is None or cost < best[0]:
                best = cost, ink, paper
    _, ink, paper = best
    lines = lines_of(cell, ink, paper)
    return lines, ink | paper << 2


def lines_of(cell, ink, paper):
    """Bits, a bit set for ink. A colour that's neither goes with whichever stands out from what's round it."""
    out = []
    for y in range(8):
        b = 0
        for x in range(8):
            p = cell[y][x] or 0
            if p == ink:
                on = 1
            elif p == paper:
                on = 0
            else:
                on = COST[p][ink] < COST[p][paper]
                if paper == 0 and p:                                # third colours: a hole in the ink, if they're in it
                    near = [cell[j][i] for i, j in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))
                            if 0 <= i < 8 and 0 <= j < 8]
                    on = sum(n == ink for n in near) < 2 or any(n in (0, None) for n in near) and \
                        sum(n == ink for n in near) < 3
            b = b << 1 | bool(on)
        out.append(b)
    return out


def shared_ink(cells):
    """Two halves of a face are better in one colour, if it's in both of them: which, or None."""
    counts = [[sum(p == q for row in c for q in row) for p in range(4)] for c in cells]
    ink = max((1, 2, 3), key=lambda p: (sum(c[p] for c in counts), p))
    return ink if all(c[ink] * 4 >= sum(c[1:]) for c in counts) else None


def sprite_cell(cell, want=None):
    """-> 17 bytes: (mask, line) times eight, pens. Paper's black: what's behind shows through round it."""
    flat = [p for row in cell for p in row]
    if all(p is None for p in flat):
        return bytes([0xFF, 0] * 8 + [KEEP])
    count = [flat.count(p) for p in range(4)]
    clear = flat.count(None)
    ink, paper = want or max((1, 2, 3), key=lambda p: (count[p], p)), 0
    if not any(count[1:]):
        ink = 3
    if not clear and not count[0]:                                  # solid: two colours, then
        lines, pens = two_pens(cell)
        ink, paper = pens & 3, pens >> 2
    else:
        lines = lines_of(cell, ink, 0)
    out = bytearray()
    for y in range(8):
        mask = sum((cell[y][x] is None) << (7 - x) for x in range(8))
        out += bytes((mask, lines[y] & ~mask & 0xFF))
    return bytes(out) + bytes([ink | paper << 2])


TAPED = range(0, 26, 2)             # in traps.png: safe, live, safe, live...


def trap_cell(cell, n):
    """There's no room for a strip of yellow tape on something white, so all of it's yellow until the tape's off."""
    flat = [p for row in cell for p in row]
    if n in TAPED and flat.count(1) < 24:                           # (or it's yellow already)
        away = 0 if 0 in flat else 2 if {1, 2, 3} <= set(flat) else None
        if away is not None:
            return bytes(b for row in cell for b in (0, sum((p != away) << (7 - x) for x, p in enumerate(row)))) + bytes([1])
    elif n - 1 in TAPED and max((1, 2, 3), key=flat.count) == 1:
        return sprite_cell(cell, 3)
    return sprite_cell(cell)


def flip(px, left, w):
    return [row[left:left + w][::-1] for row in px]


WALLPAPER = 1                       # TILE_WALLPAPER in common/rules/tiles.asm


def tiles(px, plain=()):
    """The tiles numbered in plain come out empty."""
    out = bytearray()
    for x in range(0, len(px[0]), 8):
        lines, pens = two_pens([[0] * 8] * 8 if x >> 3 in plain else cell_of(px, x, 0))
        out += bytes(lines) + bytes([pens])
    return out


def sprites(px, size, mirror=False):
    out = bytearray()
    n = len(px[0]) // size
    for m in (False, True) if mirror else (False,):
        for f in range(n):
            pic = flip(px, f * size, size) if m else [r[f * size:f * size + size] for r in px]
            for y in range(0, size, 8):
                cells = [cell_of(pic, x, y) for x in range(0, size, 8)]
                for c in cells:
                    out += sprite_cell(c, shared_ink(cells))
    return out


def raw(px, width):
    out = bytearray()
    for left in range(0, len(px[0]), width):
        rows, pens = [], bytearray()
        for y in range(0, len(px), 8):
            cells = [two_pens(cell_of(px, left + x, y)) for x in range(0, width, 8)]
            rows += [bytes(c[0][line] for c in cells) for line in range(8)]
            pens += bytes(c[1] for c in cells)
        out += b''.join(rows) + pens
    return out


def closeup(px):
    """His head from the first 16x16 sprite in the sheet, rows 1 to 8, doubled."""
    return [[px[TOP + (y >> 1)][x >> 1] or 0 for x in range(32)] for y in range(16)]


TOP = 1                             # (src/panel.asm SMILE_ADDR goes by this)


def main(argv):
    if len(argv) < 4:
        sys.exit(__doc__)
    what, src, dst, *more = argv[1:]
    px = load(src)
    if what == 'tiles':
        out = tiles(px, (WALLPAPER,) if os.path.basename(src) == 'tiles.png' else ())
    elif what == 'font':
        out = bytes(sum((px[y][x + i] or 0 != 0) and 128 >> i for i in range(8)) for x in range(0, len(px[0]), 8) for y in range(8))
    elif what == 'sprites':
        out = sprites(px, 16, '--mirror' in more)
    elif what == 'sprites8':
        out = sprites(px, 8)
    elif what == 'traps':
        out = b''.join(trap_cell(cell_of(px, x, 0), x >> 3) for x in range(0, len(px[0]), 8))
    elif what == 'raw':
        out = raw(px, int(more[0]))
    elif what == 'vortex':
        out = raw([[p or 0 for p in row for _ in (0, 1)] for row in px[::-1] for _ in (0, 1)], 2 * len(px[0]))    # (it's stored from the middle up)
    elif what == 'closeup':
        out = raw(closeup(px), 32)
    else:
        sys.exit(__doc__)
    open(dst, 'wb').write(out)
    print(f"{dst}: {len(out)} bytes")


if __name__ == '__main__':
    main(sys.argv)
