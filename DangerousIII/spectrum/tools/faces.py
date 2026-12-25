#!/usr/bin/env python3
"""GP Weird and Mrs Eternia, small enough for a corner of a Spectrum's screen (src/panel.asm): 32x16, eight
cells, two colours each. The other machines have them in 64x80.

  faces.py BUILD        -> weird.bin, eyes.bin, mouths.bin, mother.bin, mother_mouths.bin

Only the left half is drawn here; the right one's its reflection, but for Mrs Eternia's telephone.
"""
import sys

OPEN, SHUT = ("WW...WWW", "WWW.WWWW"), ("WWWWWWWW", "WW...WWW")
# her turban, her face, and her hands up on either side of it: it's that sort of note
WEIRD = """
........ .....WWW
......O. ..WW.WW.
.....OO. .WW.WW.W
.O...OO. WW.WW.WW
.OO.OOO. W.WW.WW.
.OOOOOO. WWWWWWWW
..OOOOO. WW...WWW
..OOOOO. WWW.WWWW
..OOOOO. WWWWWWWW
...OOOO. WWWWWWWW
...OOOO. WWWWWWWW
...OOOO. WWWWWWWW
...OOOO. .WWWWWWW
..OOOOO. .WWWWWWW
.OOOOOO. ..WWWWWW
OOOOOOO. ....WWWW
"""
# the lower half of her face, with her mouth: closed, open, wider, and as wide as it goes
MOUTHS = ["""
WWWWWWWW WWWWWWWW WWWWWWWW WWWWW... .WWWWWWW .WWWWWWW ..WWWWWW ....WWWW
""", """
WWWWWWWW WWWWWWWW WWWWWW.. WWWWWW.. .WWWWW.. .WWWWWWW ..WWWWWW ....WWWW
""", """
WWWWWWWW WWWWWW.. WWWWW... WWWWW... .WWWW... .WWWWW.. ..WWWWWW ....WWWW
""", """
WWWWWW.. WWWWW... WWWW.... WWWW.... .WWW.... .WWW.... ..WWW... ...WWWWW
"""]
# her mother: a great deal of white hair, dark glasses, and a telephone at her ear (on the right)
MOTHER = """
........ ..WWWWWW
.....WW. WWWWWWWW
...WWWWW WWWWWWWW
..WWWWWW WWWWWWWW
..WWWWWW WWWWWWWW
.WWWWWWW W.......
.WWWWWWW W.WW....
.WWWWWWW W......W
..WWWWWW .OOO.OOO
..WWWWWW .OOOOOOO
...WWWWW .OOOOOOO
....WWW. .OOOOOOO
......W. .OOOOOOO
........ ..OOOOOO
........ ...OOOOO
........ ....OOOO
"""
MOTHER_RIGHT = """
WWWWWW.. ........
WWWWWWWW .WW.....
WWWWWWWW WWWWW...
WWWWWWWW WWWWWW..
WWWWWWWW WWWWWW..
.......W WWW..WW.
.WW....W WW....W.
W......W WW....W.
OOO.OOO. W...W...
OOOOOOO. W...W...
OOOOOOO. W...W...
OOOOOOO. ....W...
OOOOOOO. ..WWW...
OOOOOO.. ..WWW...
OOOOO... ........
OOOO.... ........
"""
MOTHER_MOUTHS = ["""
.OOO.OOO .OOOOOOO .OOOOOOO .OOO.... .OOOOOOO ..OOOOOO ...OOOOO ....OOOO
""", """
.OOO.OOO .OOOOOOO .OOO.... .OOOO... .OOOO... ..OOO... ...OOOOO ....OOOO
"""]
PEN = {'O': 1, 'B': 2, 'W': 3}


def bits(cell):
    return sum((c != '.') << (7 - i) for i, c in enumerate(cell))


def pen(cells):
    used = {c for row in cells for c in row if c != '.'}
    assert len(used) == 1, f"one colour to a cell: {cells}"
    return PEN[used.pop()]


def face(left, right=None):
    left = [line.split() for line in left.split('\n') if line]
    right = [line.split() for line in right.split('\n') if line] if right else [[c[::-1] for c in row[::-1]] for row in left]
    rows = [a + b for a, b in zip(left, right)]
    assert len(rows) == 16 and all(len(r) == 4 and all(len(c) == 8 for c in r) for r in rows)
    return bytes(bits(c) for row in rows for c in row) + \
        bytes(pen([rows[y][x] for y in range(top, top + 8)]) for top in (0, 8) for x in range(4))


def middle(lines):
    """Two cells side by side, the right one a reflection."""
    assert len(lines) == 8 and all(len(c) == 8 for c in lines)
    return b''.join(bytes((bits(c), bits(c[::-1]))) for c in lines)


def main(build):
    brow = [line.split()[1] for line in WEIRD.split('\n') if line][:6]
    for name, data in (('weird', face(WEIRD)),
                       ('eyes', b''.join(middle(brow + list(e)) for e in (OPEN, SHUT))),
                       ('mouths', b''.join(middle(m.split()) for m in MOUTHS)),
                       ('mother', face(MOTHER, MOTHER_RIGHT)),
                       ('mother_mouths', b''.join(middle(m.split()) for m in MOTHER_MOUTHS))):
        with open(f'{build}/{name}.bin', 'wb') as f:
            f.write(data)


main(*sys.argv[1:])
