#!/usr/bin/env python3
"""The pictures in common/assets/gfx, which have four colours, for a C64, which has two to a cell, out of sixteen.

  c64gfx.py tiles    IN.png OUT.bin        8x8 tiles, 9 bytes each: eight lines, and the cell's pens
  c64gfx.py font     IN.png OUT.bin        the same without the pens
  c64gfx.py sprites  IN.png OUT.bin [--mirror]   16x16 frames, four cells of 17 bytes: eight masks, eight lines, pens;
                                           --mirror appends every frame flipped
  c64gfx.py sprites8 IN.png OUT.bin        8x8 ones, 17 bytes each
  c64gfx.py cells    IN.png OUT.bin W      pictures W wide side by side: for each, its cells, a row after another
  c64gfx.py faces    GFX OUT               weird, eyes, mouths, mother, mother_mouths: whole cells of a face each
  c64gfx.py vortex   IN.png OUT.bin        the top half of the spiral, its dots two by two

It's ../spectrum/tools/zxgfx.py that says which two of the four. Pens: a byte, ink * 16 + paper, each 0 to 15: the four are
black, yellow (the CPC's orange), the walls' and white, as in the other machines, and the rest (PENS) are the C64's own, for the things that
RECOLOUR says. $ff: leave the cell's as they are (there's nothing of the picture in it).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '../../spectrum/tools'))
import zxgfx                                                                # noqa: E402
from PIL import Image                                                       # noqa: E402

PENS = dict(black=0, yellow=1, walls=2, white=3, pink=4, brown=5, wood=6, green=7, grey=8, red=9, sky=10, purple=11, dark=12,
            cyan=13, blue=14, light=15)             # (pen_colours in src/video.s)
KEEP = 0xFF
# by file: {tiles or frames: {pen it's drawn in: what it is here}}. 1: the CPC's orange, 2: the walls', 3: white
O, B, W = 1, 2, 3


def six(n):                         # somebody's frames
    return range(6 * n, 6 * n + 6)


THANOS, HULK, ANGEL = {O: 'pink'}, {B: 'green', O: 'purple'}, {W: 'light'}
PIANO, FIRST_AID, SHARDS = {B: 'purple'}, {O: 'red'}, {B: 'sky'}
OPERA = {(2, 3, 4, 5, 6, 7): PIANO, 12: FIRST_AID, 13: {O: 'red'}, (14, 15): SHARDS, 18: {O: 'wood', B: 'light'}, 19: {B: 'red'},
         (21, 22, 23, 24): {O: 'wood', B: 'purple'}, 25: {O: 'red', B: 'yellow'}}
RECOLOUR = {
    'tiles': {6: {O: 'wood', B: 'sky'}, (7, 8, 52, 57, 63, 64, 67, 68, 69, 75): {O: 'wood'}, 74: {O: 'red'}, 33: {B: 'green', O: 'wood'},
              (55, 56, 60, 61): {B: 'red'}, 53: {B: 'sky'}, 59: {B: 'grey'}, 65: {B: 'cyan'}, 72: {O: 'pink'}, (76, 77): {W: 'light'}},
    'tiles_mansion': OPERA,
    'tiles_finale': {**OPERA, (26, 27, 28): {O: 'pink'}},
    'tiles_bc': {(14, 15, 16, 17, 18, 19, 20): {B: 'sky'}, (23, 24, 25): {B: 'grey'}, 26: {W: 'red'}, (27, 28): {O: 'yellow', B: 'wood'},
                 (29, 30): {B: 'sky'}},
    'tiles_martel': {(18, 19, 20, 21, 22): {B: 'grey'}, 9: {O: 'red'}, 12: {O: 'red'}},
    'tiles_what': {tuple(range(6)): {B: 'sky'}, (10, 11, 12): {B: 'grey'}, (22, 25): {B: 'purple'}},
    'tiles_trip': {(6, 7): {B: 'grey', O: 'red'}, (8, 9): {B: 'red'}, 13: {B: 'cyan'}, tuple(range(22, 26)): {B: 'grey'}},
    'tiles_christmas': {(0, 1, 2, 3): {W: 'green'}, 4: {W: 'green', O: 'wood'}, 6: {B: 'red'}, 7: {B: 'green', O: 'yellow'}, 8: {B: 'red'},
                        tuple(range(9, 17)): {B: 'red'}, (19, 20): {B: 'grey'}, 22: {B: 'green'}, 23: {O: 'wood'}, 27: {B: 'grey'},
                        29: {B: 'green', W: 'green', O: 'red'}, (31, 32): {B: 'red'}, 33: {W: 'green', O: 'red', B: 'red'}},
    'tiles_title': {2: {O: 'red', B: 'yellow'}, (4, 5): SHARDS},
    'tasha': {range(99): {B: 'cyan'}}, 'duck': {range(99): {B: 'cyan'}}, 'acts': {range(99): {B: 'cyan'}},
    'vignettes': {range(99): {B: 'cyan'}},
    'traps': {15: {W: 'red'}, tuple(n for n in range(1, 26, 2) if n != 15): {B: 'cyan'}},
    'bambis': {range(99): {O: 'pink', B: 'sky'}},
    'costume_mansion': {range(9): {B: 'red'}}, 'costume_finale': {range(9): {B: 'red'}}, 'costume_christmas': {range(9): {B: 'red'}},
    'costume_bc': {range(9): {B: 'grey'}},
    'people_mansion': {six(0): THANOS, six(1): {O: 'red'}, six(2): {O: 'pink', B: 'sky'}},
    'people_bc': {six(0): {O: 'pink', B: 'grey'}, six(1): {O: 'red'}, six(2): {O: 'pink', B: 'purple'}, six(3): {B: 'sky'},
                  six(4): {O: 'red', B: 'green'}},
    'people_martel': {six(0): {B: 'purple'}, six(1): {O: 'red'}, six(2): HULK, six(3): {O: 'yellow', B: 'red'}, six(4): {B: 'sky', O: 'red'}},
    'people_what': {six(0): {O: 'pink', B: 'sky'}, six(1): {O: 'pink', B: 'purple'}, six(2): {}, six(3): ANGEL},
    'people_trip': {six(0): {O: 'pink', B: 'grey'}, six(2): {B: 'sky'}, six(3): {B: 'sky'}, six(4): {O: 'red'}},
    'people_skirmish': {six(0): {O: 'pink', B: 'dark'}, six(2): {B: 'brown', O: 'wood'}, six(3): {O: 'green', B: 'wood'}},
    'people_christmas': {six(0): {O: 'pink', B: 'red'}, six(1): {O: 'pink', B: 'green'}, six(2): {O: 'pink', B: 'red'},
                         six(3): {O: 'pink', B: 'red'}, six(4): {O: 'wood'}},
    'people_finale': {six(0): THANOS, six(2): HULK, six(3): ANGEL, six(4): {O: 'red'}},
    'people_ending': {(0, 1, 2, 3): {O: 'pink', B: 'sky'}, 4: {O: 'red', B: 'purple'}, 5: {O: 'red'}, 6: HULK, 7: {O: 'pink', B: 'red'},
                      8: {O: 'pink', B: 'purple'}, 9: ANGEL, 10: {B: 'sky'}, 12: {B: 'sky', O: 'red'}, (13, 14): {B: 'purple', O: 'red'},
                      15: {O: 'pink'}, 16: THANOS, 17: {O: 'pink', B: 'grey'}, 18: {B: 'purple'}, 19: {O: 'pink', B: 'sky'}, 20: {O: 'pink'},
                      21: {O: 'pink', B: 'dark'}, 22: {O: 'pink', B: 'red'}},
    'thing_ending': {range(9): {O: 'pink', B: 'sky'}},
    'people_title': {(0, 1): THANOS, (2, 3): {O: 'red', B: 'purple'}},
    'tiles_plates': {(4, 5): {B: 'grey'}, 9: {O: 'wood'}, 10: {B: 'green'}, 11: {O: 'purple', B: 'green'}},
    'tiles_cups': {tuple(range(8)): {B: 'wood', O: 'brown'}, (8, 9): {O: 'yellow'}},
    'tiles_flight': {2: {O: 'red'}, (3, 4): {W: 'light'}, (5, 6, 7): {B: 'grey'}},
    'people_plates': {(0, 1): {O: 'pink', B: 'sky'}, (2, 3): {O: 'red'}, (4, 5): {B: 'sky'}, (7, 8): {B: 'cyan'}},
    'people_cups': {2: {O: 'pink', B: 'sky'}, 3: {O: 'wood'}, (4, 5): {O: 'pink', B: 'sky'}},
    'people_flight': {(0, 1): {O: 'wood'}, range(2, 17): {O: 'pink', B: 'sky'}},
}


def pens_of(p, change=None):
    if p == zxgfx.KEEP:
        return KEEP
    ink, paper = p & 3, p >> 2 & 3
    change = change or {}
    return change.get(ink, ink) << 4 | change.get(paper, paper)


def change_for(path, n):
    for which, change in RECOLOUR.get(os.path.basename(path)[:-4], {}).items():
        if n in (which if isinstance(which, (tuple, range)) else (which,)):
            return {k: PENS[v] for k, v in change.items()}
    return None


def cells(px, change=None):
    out = bytearray()
    for y in range(0, len(px), 8):
        for x in range(0, len(px[0]), 8):
            lines, pens = zxgfx.two_pens(zxgfx.cell_of(px, x, y))
            out += bytes(lines) + bytes([pens_of(pens, change(x // 8, y // 8) if callable(change) else change)])
    return out


def named(**pens):
    return {dict(o=O, b=B, w=W)[k]: PENS[v] for k, v in pens.items()}


def weird_colours(x, y):
    """GP Weird, by cell: her face and her hands are flesh, and it's her face that goes blue (src/video.s put_cells)."""
    if 2 <= x <= 5 and 2 <= y <= 7:
        return named(o='red', b='purple', w='pink')
    return named(o='pink' if y < 8 else 'yellow', b='purple')


def mother_colours(x, y):
    return named(o='pink', b='sky')


def small(data, change=None):
    """zxgfx's 17 bytes, in our order."""
    return data[0:16:2] + data[1:16:2] + bytes([pens_of(data[16], change)])


def sprite(path, pic, n):
    """zxgfx's cells of it. (What's taped up is yellow, all of it: there, and here.)"""
    return bytes(zxgfx.trap_cell(pic, n) if os.path.basename(path) == 'traps.png' else zxgfx.sprites(pic, len(pic)))


def part(px, x, w):
    return [r[x:x + w] for r in px]


def faces(gfx, out):
    weird, mother = zxgfx.load(f'{gfx}/weird.png'), zxgfx.load(f'{gfx}/mother.png')
    eyes, mouths, hers = (zxgfx.load(f'{gfx}/{n}.png') for n in ('eyes', 'mouths', 'mother_mouths'))

    def with_part(face, sheet, n, w, x, y, rows):
        """Cells 2 to 5 of these rows of a face, with the nth of a sheet put on it."""
        f = [list(r) for r in face]
        for j, row in enumerate(sheet):
            for i in range(w):
                f[y + j][x + i] = row[n * w + i]
        return [r[16:48] for r in f[rows[0] * 8:rows[1] * 8]]
    def at(colours, row):
        return lambda x, y: colours(x + 2, y + row)
    files = {'weird': cells(weird, weird_colours), 'mother': cells(mother, mother_colours),
             'eyes': b''.join(cells(with_part(weird, eyes, n, 32, 16, 28, (3, 5)), at(weird_colours, 3)) for n in range(2)),
             'mouths': b''.join(cells(with_part(weird, mouths, n, 24, 20, 40, (5, 8)), at(weird_colours, 5)) for n in range(4)),
             'mother_mouths': b''.join(cells(with_part(mother, hers, n, 24, 20, 40, (5, 8)), at(mother_colours, 5))
                                       for n in range(len(hers[0]) // 24))}
    for name, data in files.items():
        open(f'{out}/{name}.bin', 'wb').write(data)
        print(f'{out}/{name}.bin: {len(data)} bytes')


def main(argv):
    if len(argv) < 4:
        sys.exit(__doc__)
    what, src, dst, *more = argv[1:]
    if what == 'faces':
        return faces(src, dst)
    px = zxgfx.load(src)
    wide = len(px[0])
    if what == 'tiles':
        out = b''.join(cells(part(px, x, 8), change_for(src, x // 8)) for x in range(0, wide, 8))
    elif what == 'font':
        out = bytes(sum((px[y][x + i] or 0 != 0) and 128 >> i for i in range(8)) for x in range(0, wide, 8) for y in range(8))
    elif what in ('sprites', 'sprites8'):
        size = 16 if what == 'sprites' else 8
        out = b''
        for m in (False, True) if '--mirror' in more else (False,):
            for n in range(wide // size):
                pic = part(px, n * size, size)
                if m:
                    pic = [r[::-1] for r in pic]
                data = sprite(src, pic, n)
                out += b''.join(small(data[k:k + 17], change_for(src, n)) for k in range(0, len(data), 17))
    elif what == 'cells':
        w = int(more[0])
        out = b''.join(cells(part(px, x, w), change_for(src, x // w)) for x in range(0, wide, w))
    elif what == 'vortex':
        out = cells([[p or 0 for p in row for _ in (0, 1)] for row in px[::-1] for _ in (0, 1)])    # (it's stored from the middle up)
    else:
        sys.exit(__doc__)
    open(dst, 'wb').write(out)
    print(f"{dst}: {len(out)} bytes")


if __name__ == '__main__':
    main(sys.argv)
