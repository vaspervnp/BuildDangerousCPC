#!/usr/bin/env python3
"""The art of Reverse Dangerous for the four-ink machines: the last game's tiles
(../../DangerousII/assets/gfx) with new ones over them, Tasha, and GP Weird, drawn here and saved to
common/assets/gfx.

  common/tools/art.py              (`make art`)

Cells are ASCII pictures: K black, O orange, B pen 2 (sky blue here), W white, '.' transparent.
Re-running overwrites the PNGs: change the pictures here.
"""
import math
import os
from PIL import Image
import bonuses as extra
import disasters
import people

HERE = os.path.dirname(os.path.abspath(__file__))
BASE = os.path.join(HERE, '../../../DangerousII/assets/gfx')
OUT = os.path.join(HERE, '../assets/gfx')
RGB = {'K': (0, 0, 0, 255), 'O': (255, 128, 0, 255), 'B': (0, 128, 255, 255),
       'W': (255, 255, 255, 255), '.': (0, 0, 0, 0)}
CHAR = {v: k for k, v in RGB.items()}


def sheet(name, size):
    im = Image.open(os.path.join(BASE, name + '.png')).convert('RGBA')
    return [[''.join(CHAR[p] if (p := im.getpixel((c * size + x, y)))[3] else '.' for x in range(size))
             for y in range(size)] for c in range(im.width // size)]


def save(name, cells):
    """Cells side by side, all as tall as the first."""
    h = len(cells[0])
    im = Image.new('RGBA', (sum(len(c[0]) for c in cells), h), RGB['.'])
    left = 0
    for n, rows in enumerate(cells):
        assert len(rows) == h, f"{name} cell {n}: {len(rows)} rows"
        for y, row in enumerate(rows):
            assert len(row) == len(rows[0]), f"{name} cell {n} row {y}: {len(row)} columns"
            for x, ch in enumerate(row):
                im.putpixel((left + x, y), RGB[ch])
        left += len(rows[0])
    os.makedirs(OUT, exist_ok=True)
    im.save(os.path.join(OUT, name + '.png'))
    print(f"{name}: {len(cells)}")


def mirror(cell):
    return [r[::-1] for r in cell]


def edit(base, rows):
    return [rows.get(y, r) for y, r in enumerate(base)]


def grid(text):
    return text.split()


# ------------------------------------------------------------------ Tasha (16x16)
# Walking right (the converter mirrors her). The hair is the same in every frame there is.
WALK = grid("""
.....OOOOO......
...OOOOOOOOO....
..OOWOOOOWOOO...
..OOOOOOOOOOO...
..OOOOWWWWWO....
..OOOWKKKKKK....
...OOWWKKWKK....
....OWWWWWWWW...
.....WWWWOOW....
......WWWW......
....BBBBBBB.....
...BBWBBBWBB....
...WBBBBBBBW....
...WBWBBBBWBOO..
....BBBBWBBOOOO.
....OOO..OOO....
""")
STEP = edit(WALK, {15: '.....OOOOOO.....'})
CLIMB = grid("""
.....OOOOO......
...OOOOOOOOO....
..OOWOOOOWOOO...
..OOOOOOOOOOO.WW
..OOOOOOOOOOO.WW
..OOOOOOOOOOO.WW
...OOOOOOOOO.WW.
...OOOOOOOOO.WW.
....OOOOOOO.WW..
......WWW..WW...
....BBBBBBBBB...
...BBWBBBWBB....
.WWBBBBBBBB.....
.WOOBWBBBWB.....
OOOOBBBBWBB.....
....OOO..OOO....
""")
DUCK = ['.' * 16] * 5 + grid("""
.....OOOOO......
...OOOOOOOOO....
..OOWOOOOWOOO...
..OOOOOOOOOOO...
..OOWWWWWWWOO...
..OKKKKKKKKKO...
..OOKKWWKKWOO...
...WWWWWWWWW....
..BBWWOOWWBBOO..
.BBWBBBBBWBBOOO.
.BOOOBBBOOOBB...
""")


# The handbag, swung; and the glasses, lowered: the Look.
BAG = WALK[:8] + grid("""
.....WWWWKKW....
......WWWW...OO.
....BBBBBBBWWOOO
...BBWBBBWBWWOOO
...WBBBBBBB..OOO
....BWBBBBWB....
....BBBBWBBB....
...OOO....OOO...
""")
LOOK = WALK[:4] + grid("""
..OOOOWWWWWO....
..OOOWWOKWOKW...
...OOWWWWWWWW...
....OWKKKKKKK...
.....WWKKWKK....
......WWWW......
....BBBBBBB.....
...BBWBBBWBB....
...WBBBBBBBW....
...WWBWBBWWBOO..
....BBWWWBBOOOO.
....OOO..OOO....
""")


def tasha():
    save('tasha', [WALK, STEP, CLIMB, mirror(CLIMB)])
    save('duck', [DUCK])
    save('acts', [BAG, LOOK, mirror(BAG), mirror(LOOK)])
    save('vignettes', disasters.disasters())


# ------------------------------------------------------------------ GP Weird
# 64x80, for the panel. The white of her face turns blue from the bottom up as she runs out of
# breath: the CPC's src/panel.asm does that, to every white pixel in columns 16-47, so there is no other
# white there. Then her mouths and her eyes, which change as she sings.
FACE_W, FACE_H = 64, 80
MOUTH = (20, 40, 24, 18)        # x, y, w, h
EYES = (16, 28, 32, 8)


def ell(x, y, cx, cy, rx, ry):
    return ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2


def weird(mouth, eyes):
    """mouth 0 shut ... 3 as wide as it goes; eyes 0 open, 1 shut."""
    rows = []
    for y in range(FACE_H):
        row = ''
        for x in range(FACE_W):
            m = x if x < 32 else 63 - x             # she's symmetrical, nearly
            c = 'K'
            # the Dressing Gown of Levitation: a collar like a pair of wings
            if y >= 34:
                edge = 25 - (y - 34) * .62 if y < 62 else 7.6
                outer = max(0, 12 - (y - 34) * .55)
                if outer <= m < edge + max(0, (y - 62) * .2):
                    c = 'O'
                    if m < outer + 1.5 or m >= edge - 1.2:
                        c = 'W' if m < 16 else 'O'
                    elif (m * 2 + y) % 9 < 1.5:
                        c = 'B'
            # gown
            if y >= 62 and m >= 7 + (y - 62) * .2:
                c = 'B' if (m + y) % 6 else 'K'
                if m > 24 - (y - 62) * .5:
                    c = 'O'
            # hair, piled up, with white wings at the temples
            hair = ell(x, y, 32, 23, 24, 22)
            curl = 1 + .05 * math.sin(math.atan2(y - 23, x - 32) * 14)
            if hair <= curl and y < 46:
                c = 'B'
                if hair > curl - .1:
                    c = 'K'
                elif int(ell(x, y, 32, 40, 30, 36) * 13) % 3 == 0:
                    c = 'K'
                if 9 <= m <= 14 and 8 + (m - 9) * -1.2 < y < 40 and (y + m * 2) % 7 > 1:
                    c = 'W'
            # neck, face
            if 24 <= m and 52 <= y < 66:
                c = 'W' if m > 24 else 'K'
            face = ell(x, y, 32, 37, 15, 21)
            if face <= 1:
                c = 'W' if face < .88 else 'K'
            if face < .88 and y < 22 + 3 * math.sin((x - 16) / 32 * math.pi):
                c = 'B' if (x + y) % 3 else 'K'     # fringe
            # stethoscope
            if y >= 60 and abs(m - (21 + (y - 60) * .35)) < .9:
                c = 'W' if m < 16 else 'B'
            # a tuning fork, for a brooch
            if (68 <= y < 74 and m == 29) or (y == 74 and m >= 29) or (75 <= y < 79 and m == 31):
                c = 'W'
            if face < .84:
                # brows: up, of course
                if abs(y - (26 - (6.5 - abs(m - 25)) * .35)) < .8 and 19 <= m <= 28:
                    c = 'K'
                # eyes
                ex, ey = 25, 32
                if eyes == 0:
                    if ell(m, y, ex, ey, 4.4, 2.6) <= 1:
                        c = 'K' if ell(m, y, ex + .6, ey, 1.6, 2.4) <= 1 or ell(m, y, ex, ey, 4.4, 2.6) > .62 else 'B'
                elif abs(y + .5 - (31.5 + 2 * (1 - ((m - ex) / 4.5) ** 2))) < .8 and abs(m - ex) <= 4.4:
                    c = 'K'
                if 28.4 <= y < 29.6 + (eyes and 1.5) and abs(m - ex) <= 4:
                    c = 'B'                         # eye shadow
                # nose
                if y in (38, 39) and m in (29, 30):
                    c = 'K' if y == 39 else c
                # beauty spot
                if (x, y) == (43, 42):
                    c = 'K'
                # cheeks
                if ell(m, y, 21, 39, 2.4, 1.6) <= 1 and (x + y) % 2:
                    c = 'O'
            # the mouth
            mw, mh, my = [(5, 1.6, 47), (4.6, 3.6, 47.5), (6.4, 6, 48.5), (8.6, 8, 49)][mouth]
            lips = ell(x, y, 32, my, mw, mh)
            if lips <= 1.0:
                c = 'O'
                inner = ell(x, y, 32, my, max(.1, mw - 1.7), max(.1, mh - 1.7))
                if mouth and inner <= 1:
                    c = 'K'
                    if ell(x, y, 32, my + mh * .75, mw * .55, mh * .4) <= 1:
                        c = 'O'                     # tongue
                if not mouth and int(y) == 47:
                    c = 'K'
            row += c
        rows.append(row)
    return rows


def cut(rows, box):
    x, y, w, h = box
    return [r[x:x + w] for r in rows[y:y + h]]


def soprano():
    base = weird(0, 0)
    for m in range(4):
        for e in (0, 1):
            test = weird(m, e)
            for y in range(FACE_H):
                for x in range(FACE_W):
                    inside = any(bx <= x < bx + bw and by <= y < by + bh for bx, by, bw, bh in (MOUTH, EYES))
                    assert inside or test[y][x] == base[y][x], (m, e, x, y)
    save('weird', [base])
    save('mouths', [cut(weird(m, 0), MOUTH) for m in range(4)])
    save('eyes', [cut(weird(0, e), EYES) for e in range(2)])


# ------------------------------------------------------------------ tiles (8x8)
def tiles():
    """The ones every universe has (ids 0-74)."""
    c = sheet('tiles', 8)[:74]
    new = {
        11: "KKKKKKKK KWOOOOWK WOWOOWOW WOOWWOOW WOOWWOOW WOWOOWOW KWOOOOWK KKKKKKKK",  # HUD: a curler
        12: "KKKKKKKK KKBKKBKK KBKKKKBK KKKKKKKK KKKKKKKK KBKKKKBK KKBKKBKK KKKKKKKK",  # ... lost
        17: "KKKKKKKK KWOOKBKK WOWOKKBK WOOWKKKK WOOWKKKK WOWOKKBK KWOOKBKK KKKKKKKK",  # ... half
        13: "KKKKKKKK KKKOOKKK KKKOOKKK KKOKKOKK KKOKKOKK KOOOOOOK KOOKKOOK OOOOOOOO",  # HUD: danger
        49: "OOWWOOWW OOWWOOWW OOWWOOWW OOWWOOWW OOWWOOWW OOWWOOWW OOWWOOWW OOWWOOWW",
    }
    new.update({
        19: "KKKKKKWW KKKKKKWO KKKKKKWO KKKKKKWO KKKKKKWO KKKKKKWO KKKKKKWO KKKKKKWW",  # a pole
        20: "WWKKKKKK BWKKKKKK BWKKKKKK BWKKKKKK BWKKKKKK BWKKKKKK BWKKKKKK WWKKKKKK",
        21: "WWWWWWWW OWWBWWOW OOWBBWOO OOOBBBOO BBBBBBBB BBBBBBBB KBBKKBBK KBKKKKKK"})  # wet paint
    # Letters for a sign, in the places of the last game's things that aren't in any room of this one
    new.update({
        10: "KOOOOKKK KOKKKOKK KOKKKOKK KOOOOKKK KOKKKOKK KOKKKOKK KOOOOKKK WWWWWWWW",  # s B
        15: "KKOOOKKK KOKKKOKK KOKKKOKK KOOOOOKK KOKKKOKK KOKKKOKK KOKKKOKK WWWWWWWW",  # X A
        16: "KOOOOOKK KKKOKKKK KKKOKKKK KKKOKKKK KKKOKKKK KKKOKKKK KKKOKKKK WWWWWWWW",  # x T
        32: "KOKKKOKK KOKKKOKK KOKKKOKK KOOOOOKK KOKKKOKK KOKKKOKK KOKKKOKK WWWWWWWW",  # h H
        39: "KKOOOKKK KOKKKOKK KOKKKKKK KOKKKKKK KOKKKKKK KOKKKOKK KKOOOKKK WWWWWWWW",  # C C
        66: "KOKKKOKK KOKKKOKK KOKKKOKK KOKKKOKK KOKKKOKK KKOKOKKK KKKOKKKK WWWWWWWW",  # V V
        37: "KOOOOOKK KOKKKKKK KOKKKKKK KOOOOKKK KOKKKKKK KOKKKKKK KOOOOOKK WWWWWWWW"}) # k E
    for i, t in new.items():
        c[i] = grid(t)
    # a small portal, 16x24
    door = [''.join('K' if ell(x, y, 8, 13, 8, 11) > 1 or ell(x, y, 8, 13, 1.4, 2) < 1
                    else 'OBW'[swirl((x + .5 - 8) * 1.37, y + .5 - 13, -1, 3.2)] for x in range(16)) for y in range(24)]
    c[22:28] = [[r[x:x + 8] for r in door[y:y + 8]] for y in (0, 8, 16) for x in (0, 8)]
    c += [grid("OOKOOOKO OOKOOOKO OOKOOOKO OOKOOOKO OOKOOOKO OOKOOOKO OOKOOOKO OOKOOOKO")]    # 74 ! curtain
    c.append(grid("KKKKKKKK KKKKKKKK KKWOKOKK KOOOWOWK OWOOOOOO OOWOOWOO OWOOOOWO KOOWOOOK"))      # 75: a Treble
    c += [grid(t) for t in (
        "KWWWWWWW KWOKKKKK KWWWWWWW KWKKWOKK KWWWWWWW KWOKKKKK KWWWWWWW KWKKWOKK",                 # 76: a chimney
        "WWWWWWWK KKWOKKWK WWWWWWWK KKKKWOWK WWWWWWWK KKWOKKWK WWWWWWWK KKKKWOWK",
        "WWWWWWWW WWWWWWWW WKWWWKWW WWWWWWWW KWWKWWKW KWWKKWKW KKWKKKKW KKKKKKKW")]               # 78: ice
    save('tiles', c)


# A universe's own: ids from 80 (UNI_TILES), in the order of its file's `tiles` line, whose characters
# are given here too.
def mansion():
    lamp = grid("""KKKKKKKWWKKKKKKK KKKKKKKWWKKKKKKK KKOKKKWWWWKKKOKK KWOWKWBWWBWKWOWK
                   KKWWWWWBBWWWWWKK WKKWBWBWWBWBWKKW KWKWKWKWWKWKWKWK KKWKWKKBBKKWKWKK""")
    c = [[r[:8] for r in lamp], [r[8:] for r in lamp]]                                       # ( ) chandelier
    piano = grid("""KKKKKKKKKKKKKKWWKKKKKKKK KKKKKKKKKKKWWWBBWKKKKKKK KKKKKKKKWWWBBBBBBWWKKKKK
                    KKKKKWWWBBBBBBBBBBBWWKKK KKKKWWBBBBBBBBBBBBBBBWKK KKKKWKKWKKKKKKKKKKKKKKWK
                    KKKWKKWKKKKKKKKKKKKKKKWK KWWWWWWWWWWWWWWWWWWWWWWW WBBBBBBBBBBBBBBBBBBBBBBW
                    WWWWWWBBBBBBBBBBBBBBBBBW WKWKWKWBBBBBBBBBBBBBBBBW WWWWWWWWWWWWWWWWWWWWWWWK
                    KWWKKKKKKKKWWKKKKKKWWKKK KWWKKKKKKKKWWKKKKKKWWKKK KWWKKKKKKKKWWKKKKKKWWKKK
                    KOOKKKKKKKKOOKKKKKKOOKKK""")
    c += [[r[x:x + 8] for r in piano[y:y + 8]] for y in (0, 8) for x in (0, 8, 16)]           # 1-6 the piano
    c += [grid(t) for t in (
        "WWWWWWWW WKKKKKKW WWKWWWWW WWKKWWWW WWKWWWWW WWKKKKWW WWWWWWWW WKWKKWKW",      # 7 eye chart
        "WWWWWWWW WKWKWKWW WWWWWWWW WKWKWKWW WWWWWWWW WKKWKKWW WWWWWWWW KKKKKKKK",      # 8
        "KKWWWWKK KWKWWKWK KWWKKWWK KKWWWWKK KKKWWKKK KWWWWWWK WKKWWKKW WKWWWWKW",      # 9 skeleton
        "WKKWWKKW KKWWWWKK KKKWWKKK KKWWWWKK KKWKKWKK KKWKKWKK KKWKKWKK KWWKKWWK",      # 0
        "WWWWWWWW WWWOOWWW WWWOOWWW WOOOOOOW WOOOOOOW WWWOOWWW WWWOOWWW WWWWWWWW",      # % red cross
        "KOOOOOOK KOWWWWOK KOWKKWOK KOOOOOOK KOKKKKOK KOOWWOOK KKKWWKKK KKKWWKKK",      # & take a number
        "WWWWWWWW WKKKKBKW WKKKBKKW WKKBKKKW WKBKKKBW WBKKKBKW WKKKBKKW WWWWWWWW",      # : a pane of glass
        "WWWWWWWW WKKWKKKW WKKKWKKW WWWKKWKW WKKWKKWW WKWKWKKW WKWKKWKW WWWWWWWW",      # ~ ... after a high C
        "KWWWWWWK KWKWKWWK KWWWWWWK KKKWWKKK KKKWWKKK KKKWWKKK KKKWWKKK KKWWWWKK",      # @ music stand
        "KKWWWWKK KWWWWWWK KWBWWBWK KWWWWWWK KKWBBWKK KKKWWKKK KWWWWWWK WWWWWWWW",      # ^ a composer
        "KOOOOOOK KKWBWBKK KKWBWBKK KKWBWBKK KKWBWBKK KKWBWBKK KOOOOOOK OOOOOOOO",      # , ... on a plinth
        "KWBBWBWK KWBBWBWK KWBBWBWK KWBBWBWK KWBBWBWK KWBBWBWK KWBBWBWK KWBBWBWK",      # | column
        "KKKOKKKK OKKWKKOK WKKWKKWK WWWWWWWK KKKWKKKK KKKWKKKK KKKWKKKK KKWWWKKK")]     # i candles
    # herself, by herself
    pic = grid("""OOOOOOOOOOOOOOOO OKKKKBBBBBBKKKKO OKKKWBBBBBBWKKKO OKKWWBBBBBBWWKKO
                  OKKWBBWWWWBBWKKO OKKWBWWWWWWBWKKO OKKKBWKWWKWBKKKO OKOKBWWWWWWBKOKO
                  OKOOBWWWWWWBOOKO OKOOKWWOOWWKOOKO OKKOOWWOOWWOOKKO OKKOOKWWWWKOOKKO
                  OKKKOOBWWBOOKKKO OKKKOBBOOBBOKKKO OKKKBBBOOBBBKKKO OOOOOOOOOOOOOOOO""")
    c += [[r[x:x + 8] for r in pic[y:y + 8]] for y in (0, 8) for x in (0, 8)]                 # Q S Y _
    c += [grid("KKOOOKKK KOOOOOKK KOBOBOKK KOOOOOKK KOBOBOKK WOOOOOWK WOOOOOWK KWKKKWKK")]    # j a seat
    save('tiles_mansion', c)
    return c



def bc():
    """Goth Town. It's always night; it saves on scenery."""
    c = [grid(t) for t in (
        "BBBBBBBB BKKBBKKB BKKBBKKB BBBBBBBB BBBBBBBB BKKBBKKB BKKBBKKB BBBBBBBB",      # H a tower block
        "BBBBBBBB BOOBBKKB BOOBBKKB BBBBBBBB BBBBBBBB BKKBBOOB BKKBBOOB BBBBBBBB",      # I ... somebody's up
        "KKKBBKKK KKKBBKKK KKKBBKKK KKBBBBKK KBBBBBBK KBKBBKBK BBBBBBBB BBBBBBBB",      # A its top
        "KKKKKKKK KKKKKKKK KKKKKKKK KKBKKKKK KBBBKKKK BBBBBKKK BBBBBBBK BBBBBBBB",      # a another
        "KKWWWWWK KWWWWWKK WWWWWKKK WWWWKKKK WWWWKKKK WWWWWKKK KWWWWWKK KKWWWWWK",      # ( the moon
        "KKKKKKKK KWKKKKWK KWWKKWWK KWWWWWWK KKWOOWKK KKKWWKKK KKKKKKKK KKKKKKKK",      # ^ a bat
        "BKKKBKKK KBKBKBKK KKBKKKBK KKKKKKKK KKKKKKKK KKKKKKKK KKKKKKKK KKKKKKKK")]     # ~ bubbles, dripping
    signal = grid("""KKKKKKKWWKKKKKKK KKKKWWWOOWWWKKKK KKWWOOOOOOOOWWKK KWWOOOOOOOOOOWWK KWOOKKOOOOKKOOWK
                     WOOOKKOOOOKKOOOW WOOKKKKOOKKKKOOW WOKKKKKKKKKKKKOW WOKKKKKKKKKKKKOW WOKKKKKKKKKKKKOW
                     WOOKOOKKKKOOKOOW KWOOOOOKKOOOOOWK KWWOOOOKKOOOOWWK KKWWOOOOOOOOWWKK KKKKWWWOOWWWKKKK
                     KKKKKKKWWKKKKKKK""")                                                         # 1234 the Bath Signal
    c += [[r[x:x + 8] for r in signal[y:y + 8]] for y in (0, 8) for x in (0, 8)]
    lamp = grid("""KKKKKKKKKKKKKKWW KKKKKKKKKKKKWWOW KKKKKKKKKKWWOOOW KKKKKKKKWWOOOOOW KKKKKKBBWWOOOOOW
                   KKKKKBBBBBWWOOOW KKKKBBBBBBBBWWOW KKKKBBBBBBBBBBWW KKKKKBBBBBBBBBBK KKKKKKBBBBBBBBKK
                   KKKKKKKWWWWWWKKK KKKKKKKKWWWWKKKK KKKKKKKKWWWWKKKK KKKKKKKWWWWWWKKK KKKKKKWWWWWWWWKK
                   KKKKKWWWWWWWWWWK""")                                                           # 5678 its searchlight
    c += [[r[x:x + 8] for r in lamp[y:y + 8]] for y in (0, 8) for x in (0, 8)]
    bath = grid("""KKKKKKKKKKKKKKKKKKKWWWKK KKKKKBKKBBKKKBKKKKWKKKWK KKKBKKBBKKBKBBKBKKWKKKKK KKBKBBKKBBKBKKBBKBWKKKKK
                   WWWWWWWWWWWWWWWWWWWWWWWW WWWWWWWWWWWWWWWWWWWWWWWW KWBBBBBBBBBBBBBBBBBBBBWK KWWWWWWWKWWKWWWWWWWWWWWK
                   KWWWWWWWKKKKWWWWWWWWWWWK KWWWWWWKKKKKKWWWWWWWWWWK KKWWWWWWKWWKWWWWWWWWWWKK KKWWWWWWWWWWWWWWWWWWWWKK
                   KKKWWWWWWWWWWWWWWWWWWKKK KKKKKOOKKKKKKKKKKOOKKKKK KKKKOOOKKKKKKKKKKOOOKKKK KKKKOOKKKKKKKKKKKKOOKKKK""")
    c += [[r[x:x + 8] for r in bath[y:y + 8]] for y in (0, 8) for x in (0, 8, 16)]          # QSYJjN the Bath
    c += [grid(t) for t in (
        "BBBBBBBB BBBBBBBB KBBBBBBK KBBBBBBK KKBBBBKK KKBBBBKK KKKBBKKK KKKBBKKK",      # v stalactite
        "KKKKKKKK KKKOOOKK KKOOKOOK KOOOOOOO KKOOOWWK WKKOOOKK WOOOOOOK KOOOOOKK",      # i a duck
        "KWWWWWWK KWOOOOWK KWOBBOWK KWOOOOWK KWWWWWWK KWBWWBWK KWWWWWWK KWWWWWWK",      # % the Bath Computer
        "WWWWWWWW WKKKKKKW WKOKKBKW WKKOOKKW WWWWWWWW KKKWWKKK KKWWWWKK KWWWWWWK",      # & its screen
        "WWWWWWWW KKKKKKKK KOOKBBKK KOOKBBKK KOOKBBKK KOOKBBKK KOOKKBKK KKOKKKKK",      # @ towels, his and hers
        "KKKKKKKK KKWWKWWK KWKKWKKW KWKKKKKW KKWKKKWK KKKWKWKK KKKKWKKK KKKKKKKK")]     # , a heart. Robbin' drew it
    fire = grid("""OOOOOOOOOOOOOOOO WWWWWWWWWWWWWWWW KBBBBBBBBBBBBBBK KBBKKKKOKKKKKBBK KBBKKKOOKOKKKBBK KBBKKOWOOOOKKBBK
                   KBBKOOWWOWOOKBBK KBBBWWWWWWWWBBBK""")
    bowl = grid("""KKKKBKKKKBKKKKKK KKKKKBKKKKBKKKKK KKKKBKKKKBKKKKKK OOOOOOOOOOOOOOOO KWWWWWWWWWWWWWWK KKWBBWWBBWWBBWKK
                   KKKWWWWWWWWWWKKK KKKKKWWWWWWKKKKK""")
    c += [[r[:8] for r in fire], [r[8:] for r in fire], [r[:8] for r in bowl], [r[8:] for r in bowl]]    # ) " | :
    c += [grid(t) for t in (
        "KWWWWWWK KWOOOOWK KOOWWOOK KOWOOWOK KOOWWOOK KWOOOOWK KWWWWWWK KWWWWWWK",      # ' tinned soup
        "KKKWKKKK KKWBKKKK KKWBKWKK KWWBWBWK KWBBWBBW WWBWBBBW WBBWBBBW WBWBBBBW",      # ? ice, or it's meant to be
        "KBBBKBBB BKKKBKKK BKKKBKKK KBBBKBBB BKKKBKKK BKKKBKKK KBBBKBBB BKKKBKKK")]     # - padded
    save('tiles_bc', c)


def martel():
    """Earth 42."""
    machine = grid("""WWWWWWWWWWWWWWWW WOKOKWWWWWWBBBBW WWWWWWWWWWWWWWWW WWWWWBBBBBBWWWWW WWWWBKKKKKKBWWWW WWWBKKOOOOKKBWWW
                      WWWBKOWWOOOKBWWW WWWBKOWOOBBKBWWW WWWBKOOOBBBKBWWW WWWBKKOBBBKKBWWW WWWWBKKKKKKBWWWW WWWWWBBBBBBWWWWW
                      WWWWWWWWWWWWWWWW WWWWWWWWWWWWWWWW WBBBBBBBBBBBBBBW WWWWWWWWWWWWWWWW""")
    vault = grid("""WWWWWWWWWWWWWWWW WBBBBBBBBBBBBBBW WBWWWWWWWWWWWWBW WBWWBBBOOBBBWWBW WBWBBBBOOBBBBWBW WBWBBOBOOBOBBWBW
                    WBWBBBOWWOBBBWBW WBWOOOWKKWOOOWBW WBWOOOWKKWOOOWBW WBWBBBOWWOBBBWBW WBWBBOBOOBOBBWBW WBWBBBBOOBBBBWBW
                    WBWWBBBOOBBBWWBW WBWWWWWWWWWWWWBW WBBBBBBBBBBBBBBW WWWWWWWWWWWWWWWW""")
    screen = grid("""WWWWWWWWWWWWWWWWWWWWWWWW WKKKKKKKKKKKKKKKKKKKKKKW WKBBBKBKBKBBBKKKKKKKKKKW WKKBKKBKBKBKKKKKKKKKKKKW
                     WKKBKKBBBKBBKKKKKKKKKKKW WKKBKKBKBKBKKKKKKKKKKKKW WKKBKKBKBKBBBKKKKKKKKKKW WKKKKKKKKKKKKKKKKKKKKKKW
                     WKKKKKKKKOOOKOKKOKOOKKKW WKKKKKKKKOKKKOOKOKOKOKKW WKKKKKKKKOOKKOKOOKOKOKKW WKKKKKKKKOKKKOKKOKOKOKKW
                     WKKKKKKKKOOOKOKKOKOOKOOW WKKKKKKKKKKKKKKKKKKKKOOW WWWWWWWWWWWWWWWWWWWWWWWW KKKKKKKKKKKKKKKKKKKKKKKK""")
    sign = grid("""WWWWWWWWWWWWWWWW WBBBBBBBBBBBBBBW WBWBBWBBBWWWBBBW WBWBBWBBWBBBWBBW WBWWWWBBBBWWBBBW WBBBBWBBBWBBBBBW
                   WBBBBWBBWWWWWBBW WWWWWWWWWWWWWWWW""")
    two = lambda g: [[r[x:x + 8] for r in g[y:y + 8]] for y in range(0, len(g), 8) for x in range(0, len(g[0]), 8)]
    c = [grid(t) for t in (
        "BBBBBBBB BWWBBWWB BWWBBWWB BBBBBBBB BBBBBBBB BWWBBWWB BWWBBWWB BBBBBBBB",       # H Starch Tower
        "BBBBBBBB BOOBBWWB BOOBBWWB BBBBBBBB BBBBBBBB BWWBBOOB BWWBBOOB BBBBBBBB",       # a ... working late
        "KKKKKKKK KKKKKWWW KKKWWWWW KKWWWWWW KWWWWWWW WWWWWWWW KWWBBWWW KKKKKKKK",       # ( a cloud
        "KKKKKKKK WWKKKKKK WWWWKKKK WWWWWWKK WWWWWWWK WWWWWWWW WWBBWWWK KKKKKKKK")]      # )
    c += two(machine)                                                                        # 1234 a washing machine
    c += [grid(t) for t in (
        "BBBBBBBB KWKKKKWK WWWWWWWW WKWOOWKW KKWOOWKK KKWWWWKK KKWWWWKK KKKKKKKK",       # 5 on the line: a shirt
        "BBBBBBBB KOKKKKOK KOOOOOOK KOOOOOOK KOOKKOOK KOOKKOOK KOOKKOOK KKKKKKKK",       # 6 pants, worn outside
        "BBBBBBBB KWKKWKKK KWKKWKKK KWWKWWKK KKWWKWWK KKKKKKKK KKKKKKKK KKKKKKKK",       # 7 socks
        "WWWWWWWW WOOOOOOW WOWWWWOW WOWOOOOW WOWWWWOW WOOOOWOW WOWWWWOW WWWWWWWW",       # 8 starch
        "KWWWWWWK KKWOOWKK KKOOOOKK KKOWWOKK KKOOOOKK KKKOOKKK KKKOKKKK KKKKKKKK",       # 0 what keeps the board up
        "OWBKOWBK OWBKOWBK OWBKOWBK OWBKOWBK OWBKOWBK OWBKOWBK OWBKOWBK OWBKOWBK",       # Q the rainbow, in our colours
        "KKKKKKKK KWWWWWWK WKKKKKKW WOOOOOOW WWOOWWWW WWWOWWWW KWWWWWWK KWWWWWWK",       # % a pot of it
        "WWWWWWWW WOOKKOOW WOKOOKOW WOOKOOOW WWWWWWWW KKKWWKKK KKKWWKKK KKWWWWKK")]      # & wet
    c += two(sign)                                                                           # @ ~ Earth 42
    c += two(vault)                                                                          # Y _ i j the vault
    c += [grid(t) for t in (
        "WWWWWWWW WBBWWBBW WBOWWBOW WBBWWBBW WWWWWWWW WBBWWBBW WBOWWBOW WWWWWWWW",       # | deposit boxes
        "KKKKKKKK KKKKKKKK KKKOOOKK KKOWOOOK KKKKKKKK OOOKKOOO WOOOOWOO KKKKKKKK",       # , gold
        "KKOOOKKK KOOOOOKK KOOOOOKK KOOOOOKK KOOOOOKK WWWWWWWK WOOOOOWK KWKKKWKK")]      # l a seat
    c += two(screen)                                                                         # ^ ? : ' " - the end
    c += [grid("KKWWWKKK KWWWWWKK KWKWKWKK KWWWWWKK KKWWWKKK WWWWWWWK WKWWWKWK WWWWWWWW")]    # O somebody, in marble
    save('tiles_martel', c)


# ------------------------------------------------------------------ portals
def two(g):
    """A picture, in tiles, row by row."""
    assert all(len(r) == len(g[0]) for r in g) and len(g) % 8 == 0 and len(g[0]) % 8 == 0, [len(r) for r in g]
    return [[r[x:x + 8] for r in g[y:y + 8]] for y in range(0, len(g), 8) for x in range(0, len(g[0]), 8)]


def what():
    """Doctor What's ship, which is bigger on the inside."""
    box = grid("""KKKKKKKOOKKKKKKK KKBBBBBBBBBBBBKK KBBBBBBBBBBBBBBK KBKWKWWKWKWWKWBK KBKWKWKKWKWKKWBK KBKKWKWWKWKWWKBK
                  KBBBBBBBBBBBBBBK KBBBBBBBBBBBBBBK KBWWWBWBBWBWWWBK KBWKWBWBBWBWKWBK KBWWWBWBBWBWWWBK KBBBBBBBBBBBBBBK
                  KBKKKKKBBKKKKKBK KBKBBBKBBKBBBKBK KBKBBBKBBKBBBKBK KBKBBBKBBKBBBKBK KBKKKKKBBKKKKKBK KBBBBBBOOBBBBBBK
                  KBKKKKKBBKKKKKBK KBKBBBKBBKBBBKBK KBKBBBKBBKBBBKBK KBKKKKKBBKKKKKBK KBBBBBBBBBBBBBBK BBBBBBBBBBBBBBBB""")
    desk = grid("""KKKKKKKKKWWWWWWKKKKKKKKK KKKKKKKKKWOOOOWKKKKKKKKK KKKKKKKKKWOWWOWKKKKKKKKK KKKKKKKKKWOOOOWKKKKKKKKK
                   KKKKKKKKKWOWWOWKKKKKKKKK KKKKKKKKKWOOOOWKKKKKKKKK KKKKKKKKKWWWWWWKKKKKKKKK KKKKKWWWWWWWWWWWWWWKKKKK
                   KKKWWOBBOWWBBWWOBBOWWKKK KKWWOWWOWWOBBOWWWOWWOWKK KWWWWWWWWWWWWWWWWWWWWWWK KBBBBBBBBBBBBBBBBBBBBBBK
                   KKKKKKBBWBBBBBBWBBKKKKKK KKKKKKBBWBBBBBBWBBKKKKKK KKKKKKBBWBBBBBBWBBKKKKKK KKKKKBBBWBBBBBBWBBBKKKKK""")
    day = grid("""KWKKWKKWKKWKKWKK WWWWWWWWWWWWWWWK WOOOOOOOOOOOOOWK WWWWWWWWWWWWWWWK WKKKWKWKWKKKWWWK WWKWWKWKWKWWWWWK
                  WWKWWKWKWKKWWWWK WWKWWKWKWKWWWWWK WWKWWKKKWKKKWWWK WWWWWWWWWWWWWWWK WBWBWBWBWBWBWBWK WWWWWWWWWWWWWWWK
                  WBWBWOOBWBWBWBWK WWWWWOOWWWWWWWWK WBWBWBWBWBWBWWWK WWWWWWWWWWWWWWWK""")
    lost = grid("""KKKKKKKKKKKKKKKK KKKKWWKKKKKOOKKK KKKWKKWKKKOKKKKK KKKKKKWKKKOKKKKK KKKKKWKKKKKOKKKK KKWWWWWWWWWWWWKK
                   KWOOWOOOWOOOWOWK KWWWWWWWWWWWWWWK KWKWWKKWKKWKKKWK KWKWWKKWKWWWKWWK KWKKWKKWWWKWKWWK KWWWWWWWWWWWWWWK
                   KWOOOWOOWOOOWOWK KWWWWWWWWWWWWWWK KWBBBBBBBBBBBBWK KWWWWWWWWWWWWWWK""")
    c = two(box) + [grid("KKWWWWKK KWWBBWWK WWBKKBWW WBKKKKBW WBKKKKBW WWBKKBWW KWWBBWWK KKWWWWKK")] + two(desk) + two(day) + two(lost)
    c += [grid(t) for t in (                             # 123456 the TARDY; 0 a roundel; 789aij; (): ?; HQOS
        "WWWWWWWW KKOKKBKK KKOKKBKK KKWKKWKK KKOKKBKK KKWKKWKK KKOKKBKK KKOKKBKK",      # ~ scarves
        "KKKKKKKK KKBBBBKK KKBBBBKK KKOOOOKK KKBBBBKK BBBBBBBB KKKWWKKK KKWWWWKK",      # ^ a hat, on a stand
        "KKKKKKKK KBKKKBKK BKBKBKBK KKKBKKKB BBBBBBBB BBBBBBBB BBBWWBBB BBBBBBBB",      # _ water: the top of it
        "BBBBBBBB BWWBBBBB BBBBBBBB BBBBBBWW BBBBBBBB BBBWBBBB BBBBBBBB BBBBBBBB",      # - and the rest
        "KKKWWKKK KWWBBWWK WBBBBBBW WKBKKBKW KKKKWKKK KKKKWKKK KKKKWKWK KKKKKWKK",      # Y an umbrella
        "KKKKKKKK KKKKKKKK KKKKKKKK KWWWWKKK KOOOOKKK KWWWWKKK KOOOOWWK KWWWWOOK",      # , a sock. The other one's in 1791
        "KKKOKKKK KKKOOKKK KKOWOKKK KKKOKKKK KKKWKKKK KKKWKKKK KKKWKKKK KWWWWWKK",      # & a candle
        "KBBWWOOW KBBWWOOW KBBWWOOW KBBWWOOW KBBWWOOW KWKKKKKK KWKKKKKK KWKKKKKK",      # | a flag
        "KKWWWWKK KWWWWWWK WWBWWBWW WWWWWWWW WWKKKKWW WWWKKWWW KKKWWKKK KWWWWWWK",      # " a wig, on its stand
        "WWWWWWWW WKKKKKKW WKOOOKKW WKKOOOKW WKOOOKKW WKKKKKKW WWWWWWWW KKKKKKKK")]     # ' THIS WAY. They all say that
    save('tiles_what', c)


def trip():
    """The USS Free Enterprise, and a planet that looks like a quarry."""
    view = ["WWWWWWWWWWWWWWWWWWWWWWWW"]
    for y in range(1, 15):
        row = 'W'
        for x in range(1, 23):
            ring = ell(x, y, 11, 7.5, 10, 2.6)
            c = 'O' if ell(x, y, 11, 7.5, 5, 5) <= 1 else 'K'
            if c == 'O' and y in (4, 10, 11):
                c = 'W'
            if .6 < ring <= 1.1 and (y > 7 or c == 'K'):
                c = 'B'
            if c == 'K' and (x * 7 + y * 13) % 29 == 0:
                c = 'W'
            row += c
        view.append(row + 'W')
    view.append("WWWWWWWWWWWWWWWWWWWWWWWW")
    chair = grid("""KKKKWWWWWKKKKKKK KKKWWBBBWWKKKKKK KKKWBBBBBWKKKKKK KKKWBBBBBWKKKKKK KKKWBBBBBWKKKKKK KKKWBBBBBWKKKKKK
                    KKKWBBBBBWKKKKKK KKKWBBBBBWKKOKKK KKKWWBBBWWWWWWKK KKKKWWWWWOWOWWKK KKKKBBBBBBBBBBKK KKKKBBBBBBBBBBKK
                    KKKKKKKWWWKKKKKK KKKKKKKWWWKKKKKK KKKKKWWWWWWWKKKK KKKKWWWWWWWWWKKK""")
    shuttle = grid("""KKKKKKWWWWWWWWWWWWWWWWWWWWWWKKKK KKKKWWWWWWWWWWWWWWWWWWWWWWWWWKKK KKKWKKKKWWWWWWWWWWWWWWWWWWWWWWKK
                      KKWWKKKKWWKKKKWWKKKKWWKKKKWWWWKK KKWWKKKKWWKKKKWWKKKKWWKKKKWWWWKK KWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWK
                      KWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWK WWOOOOOOOOOOOOOOOOOOOOOOOOOOOOWW WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW
                      WWWWBKBKBWBKBWBKBWBKBWBWWWWWWWWK KWWWWWWWWWWWWWWWWWWWWWWWWWWWWWKK KKKBBBBBBBBBBBBBBBBBBBBBBBBBBKKK
                      KKBWWWWWWWWWWWWWWWWWWWWWWWWOOBKK KKBBBBBBBBBBBBBBBBBBBBBBBBBBBBKK KKKKKWWKKKKKKKKKKKKKKKWWKKKKKKKK
                      KKKKWWWWKKKKKKKKKKKKKWWWWKKKKKKK""")
    shuttle = [r[:32].ljust(32, 'K') for r in shuttle]
    rock = grid("""KKKKKKWWWWKKKKKK KKKKWWBWWWWKKKKK KKKWWWWWWBWWKKKK KKWWBWWWWWWWWKKK KKWWWWWBBWWWWWKK KWWWWWBWWWWWBWWK
                   KWBWWWWWWWBWWWWK WWWWWWWWWBBWWWWK WWWBWWWWWWWWWWWW WWBBWWWBWWWWWBWW WWWWWWWWWWWBBWWW WBWWWWWWBWWWWWWW
                   WWWWWBWWWWWWWWBW WWWWBBWWWWWBWWWW WWWWWWWWWWWWWWWW BBBBBBBBBBBBBBBB""")
    c = two(view) + [grid(t) for t in (                                            # 123456 the view
        "WWWWWWWW WOKBKOKW WKOKBKBW WWWWWWWW WBBBBBBW WBWWWWBW WBWOOWBW WWWWWWWW",      # 7 lights
        "WWWWWWWW WKOKKKKW WOKOKOOW WKKKOKKW WWWWWWWW BOWBOWBB BBBBBBBB BBBBBBBB")]     # 8 more lights
    c += two(chair)                                                                           # ( ) : ? the captain's
    c += [grid(t) for t in (
        "KKKKKKKK KKKKKKKK KKKKKKKK KKKKKKKK KWWWWWWK WOOOOOOW BWWWWWWB BBBBBBBB",      # _ a pad
        "KBKKWKKB KKBKKWKK WKKBKKBK KKWKKBKK KBKKWKKB KKBKKWKK WKKBKKBK KKWKKBKK",      # | and the beam
        "WWWWWWWW WKKKKKKW WKKWKKKW WOWKWOOW WKKKKWKW WKKKKKKW WWWWWWWW KKKWWKKK",      # H a heart, going
        "KKWWKKKK KKWWKKKK KWOOWKWW KWOOWKWW KWOOWWBB KWOOWWBB KWOOWWBB KWWWWWWW",      # Q bottles
        "BWOOOOWB BWOWWOWB BWOOOOWB WWWWWWWW BWOOOOWB BWOWWOWB BWOOOOWB WWWWWWWW",      # 0 what makes it go
        "KKKKKKKK KKKKKKKK WWWWWWWW BBBBBBBB BBBBBBBB WWWWWWWW KKKKKKKK KKKKKKKK")]     # - pipes
    c += two(shuttle)                                                                         # 9aijlOSY
    c += two(rock)                                                                            # % & , ~
    c += [grid(t) for t in (
        "KKKKKKKK KKKKKKKK KKKKKKKK KKKKKKKK KKWWKKKK KWWBWKKK WWWWWWKK WBWWWBWK",      # ^ a smaller one
        "WWWWWWWW WOOWOWOW WOWWOWOW WOOWOOOW WWOWOWOW WOOWOWOW WWWWWWWW KKKWWKKK")]     # @ SH... it says QUIET, SHOOTING
    save('tiles_trip', c)


def skirmish():
    """The Debt Star, and what it says at the beginning."""
    crawl = [['K'] * 40 for _ in range(24)]
    y, n = 23, 0
    for size, gap in ((3, 2), (3, 2), (3, 1), (2, 1), (2, 1), (1, 1), (1, 0)):          # away into the distance
        for k in range(size):
            half = 5 + (y - k) * 14 // 23
            for x in range(20 - half, 20 + half):
                if (x * 5 // max(1, size + 1) + n * 3) % 7 not in (0, 3) or size == 1:
                    crawl[y - k][x] = 'O' if size > 1 or (x + n) % 2 else 'K'
                if size == 3 and k == 1 and (x + n) % 3 == 0:
                    crawl[y - k][x] = 'K'
        y -= size + gap
        n += 1
    fighter = grid("""WWKKKKKKKKKKKKWW WKKKKKKKKKKKKKKW WKKKKKKKKKKKKKKW WKKKKKBBBBKKKKKW WKKKKBWWWWBKKKKW WKKKBWWKKWWBKKKW
                      WWWWBWKOOKWBWWWW WBBBBWKOOKWBBBBW WWWWBWWKKWWBWWWW WKKKKBWWWWBKKKKW WKKKKKBBBBKKKKKW WKKKKKKKKKKKKKKW
                      WKKKKKKKKKKKKKKW WWKKKKKKKKKKKKWW KKKKKKKKKKKKKKKK KKKKKKKKKKKKKKKK""")
    star = []
    for y in range(16):
        row = ''
        for x in range(16):
            c = 'K'
            if ell(x, y, 8, 8, 7.8, 7.8) <= 1:
                c = 'B' if (x * 3 + y * 5) % 11 else 'W'
                if y == 8:
                    c = 'K'
                if ell(x, y, 5, 4.5, 2.6, 2.6) <= 1:
                    c = 'W' if ell(x, y, 5, 4.5, 1.4, 1.4) > 1 else 'K'
            row += c
        star.append(row)
    sign = grid("""WWWWWWWWWWWWWWWWWWWWWWWW WKKKKKKKKKKKKKKKKKKKKKKW WKOOKKOOOKOOKKOOOKKOKKKW WKOKOKOKKKOKOKKOKKKOKKKW
                   WKOKOKOOKKOOKKKOKKKOKKKW WKOKOKOKKKOKOKKOKKKKKKKW WKOOKKOOOKOOKKKOKKKOKKKW WWWWWWWWWWWWWWWWWWWWWWWW""")
    junk = grid("""KKKKKKWWKKKKKKKK KKOOKWBWKKKKWWKK KOWOOWWKKKBBWWBK KOOOOKKWWBBWBBBB KKOOBBWOOWBBBWBB WWKBBBBOWOWKBBBW
                   WBWWBBOOOOBWWBOO WWWWWBBOOBBWWWOW""")
    c = two([''.join(r) for r in crawl]) + two(fighter) + two(star)                 # 123456789 0aijlO; ():?; HQSY
    c += two(grid("""WWWWWWWW WBBBBBBW WBBBBBBW WBWWWWBW WBWKKWBW WBWKKWBW WBWWWWBW WBBBBBBW
                     WBBBBBBW WBBBBOBW WBBBBOBW WBBBBBBW WBBBBBBW WBBBBBBW WBBBBBBW WWWWWWWW"""))      # , & a cell
    c += two(junk)                                                                 # ^ ~ rubbish
    c += [grid(t) for t in (
        "BBBKKKKK BWWBBKKK BWWWWWBK BWWBBKKK BBBKKKKK BWWBBKKK BWWWWWBK BWWBBKKK",      # | teeth
        "KKKKKKKK KKKKKKKK KWWWWWWK KKWWWWKK KKKBBKKK KKKBBKKK KKKBBKKK KKBBBBKK")]     # _ a stool
    c += two(sign)                                                                 # % ' " DEBT
    c += [grid(t) for t in (
        "BBBBBBBB BWWBBKKB BWWBBKKB BBBBBBBB BKKKBWBB BKKKBWBB BBBBBOBB BBBBBBBB",      # - what a trench is made of
        "BBBBBBBB BKBWWWWB BKBWWWWB BKBBBBBB BBBKKKKB BOBKKKKB BBBKKKKB BBBBBBBB")]     # @ and more of it
    save('tiles_skirmish', c)


def christmas():
    """The North Pole. Pen 2 is red here, so everything blue is red."""
    tree = grid("""KKKKKKKOOKKKKKKK KKKKKKOOOOKKKKKK KKKKKKKOOKKKKKKK KKKKKKKWWKKKKKKK KKKKKKWWWWKKKKKK KKKKKKWBWWKKKKKK
                   KKKKKWWWWWWKKKKK KKKKWWWWWOWWKKKK KKKKKKWWWWKKKKKK KKKKKWWWWWWKKKKK KKKKWWOWWWWWKKKK KKKWWWWWWWBWWKKK
                   KKWWWWWWWWWWWWKK KKKKKWWWWWWKKKKK KKKKWWWWBWWWKKKK KKKWWBWWWWWWWKKK KKWWWWWWWWWOWWKK KWWWWWOWWWWWWWWK
                   WWWWWWWWWWWWWWWW KKKKKKKOOKKKKKKK KKKKKKKOOKKKKKKK KKKKKBBBBBBKKKKK KKKKKBBBBBBKKKKK KKKKKKBBBBKKKKKK""")
    sleigh = grid("""KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK KWWKKKKKKKKKKKKKKKKKKKKKKKKKWWKK KWBBKKKKKKKKKKKKKKKKKKKKKKKKBBWK
                     KWBBBKKKKKKKKKKKKKKKKKKKKKKBBBWK KKWBBBBKKKKKKKKKKKKKKKKKKBBBBWKK KKWBBBBBBBBBKKKKKKKKKBBBBBBBWKKK KKWBBBBBBBBBBBBBBBBBBBBBBBBWKKKK
                     KKWBOOBBOOBBOOBBOOBBOOBBBWWKKKKK KKKWBBBBBBBBBBBBBBBBBBBBWKKKKKKK KKKKWWWWWWWWWWWWWWWWWWWWKKKKKWKK KKKKKKOKKKKKKKKKKKKKOKKKKKKKKOKK
                     KKKKKKOKKKKKKKKKKKKKOKKKKKKKOOKK KKWWWWWWWWWWWWWWWWWWWWWWWWWWOKKK KKKOOOOOOOOOOOOOOOOOOOOOOOOOKKKK KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK""")
    fire = grid("""WWWWWWWWWWWWWWWW BBBBBBBBBBBBBBBB BWBKKKKKKKKKKBWB BBBKKKKOKKKKKBBB BWBKKOKOOKKKKBWB BBBKKOOWOKOKKBBB
                   BWBKOOWWOOOKKBWB BBBWWWWWWWWWWBBB""")
    man = grid("""KKBBBBKK KKBBBBKK KBBBBBBK KKWWWWKK KWKWWKWK KWWOOWWK KWWWWWWK KKWWWWKK
                  KWWWWWWK WWWKWWWW WWWWWWWW WWWKWWWW WWWWWWWW WWWKWWWW WWWWWWWW KWWWWWWK""")
    shut = grid("""WWWWWWWWWWWWWWWW WBBBBBBBBBBBBBBW WBWWBWWBWWWBWWBW WBWWWWWBWBWBWWBW WBWBWWWBWBWBWWBW WBWBBWWBWWWBBBBW
                   WBBBBBBBBBBBWWBW WWWWWWWWWWWWWWWW""")
    c = two(tree) + [grid(t) for t in (                                              # 123456 a tree
        "KKWKKWKK KKKWWKKK BBBWWBBB BBBWWBBB WWWWWWWW BBBWWBBB BBBWWBBB BBBWWBBB",      # 7 a present
        "KKKKKKKK KKKKBKBK KKKKKBKK OOOOOBOO OWOWOBOW BBBBBBBB OWOWOBOW OOOOOBOO",      # 8 another
        "KWWWWKKK KWWWWKKK KBBBBKKK KBBBBKKK KBBBBKKK KBBBBBKK KKBBBBBK KKKBBBKK")]     # 9 a stocking
    c += two(sleigh)                                                                   # 0aij lOSY
    c += [grid(t) for t in (
        "KKKKKKKK KKOKKOKK OKKOOKOK KOOKOOKO OKOOKOOK OOKOOKOO KOOKOOKO OOOOOOOO",      # - hay
        "KWKKKKWK WWWWWWWW KWKKKKWK KWKWWKWK KWKWWKWK KWKKKKWK WWWWWWWW KWKKKKWK")]     # | a stall
    c += two(fire)                                                                     # ( )
    c += [grid(t) for t in (
        "KKWWBKKK KWKKKBKK KBKKKWKK KKKKKWKK KKKKKBKK KKKKKBKK KKKKKWKK KKKKKWKK",      # : a candy cane
        "KKKKKKKK KKKKKWWK KBBKKWKK KBBBBBBB BBOBBOBB BBBBBBBB KWWKKWWK KWWKKWWK",      # ? a train
        "KOKKKOKK KOOOOOKK KOKOKOKK KOOKOOKK KKOOOKKK OOOWOOOK KKOOOKKK KOOKOOKK",      # H a bear
        "KKKOOKKK KKOKKOKK KKWWWWKK KWWWWWWK WWBBBWWW WWWBWWWW WWBBBWWW KWWWWWWK",      # Q a sack of post
        "OOOOOOOO OWWKOWKO OWWKOWKO OOOOOOOO OKWKOWWO OKWKOWWO OOOOOOOO OWKKOKWO",      # & pigeonholes
        "KKKKKKKK KKKKKKKK KKKKKKKK KKKWWKKK KWWWWWWK WWWWWWWW WWWWWWWW WWWWWWWW")]     # ^ a drift
    c += two(man)                                                                      # , _ somebody, out of snow
    c += [grid(t) for t in (
        "WKKKKKKW KWWKKWWK KKKWWKKK KBKKKKOK BBBKKOOO KBKKKKOK KKKKKKKK KKKKKKKK",      # ~ baubles
        "KKKKKKKK KKKKKKKK KKKKKKKK KKKKKKKK KOOKOOKK OWOOOWOK KOOKOOKK WWWWWWWW")]     # % biscuits, for him
    c += two(shut)                                                                     # @ ' NO!
    c += [grid("KKWWWWKK KWWOWWWK WWKKKKWW WOKKKKWW WWKKKKOW WWWKKWWW KWBBBBWK KKBKKBKK")]    # " a wreath
    save('tiles_christmas', c)


def finale():
    """The mansion again, seen from the other side; and its concert hall, full."""
    c = [mirror(t) for t in mansion()]
    c += [grid(t) for t in (
        "KKBBBKKK KBBBBBKK KOKOKOKK KOOOOOKK KKOKOKKK OWWWWWOK OWWWWWOK KWKKKWKK",      # ? ' " the audience
        "KKKKKKKK KKWWWKKK KWWWWWKK KWKWKWKK KWWWWWKK OOWWWOOK OBBBBBOK KWKKKWKK",
        "KBKKKBKK KBBBBBKK KBWBWBKK KBBBBBKK KKBKBKKK OBBBBBOK OBBBBBOK KWKKKWKK",
        "KKKKKKKK KKKKKKKK KKKKKKKK KKKKKKKK KKKOOKKK KKOWWOKK KOWWWWOK WWWWWWWW")]     # - footlights
    save('tiles_finale', c)


def ending():
    """The cellar, the street and the office."""
    boiler = grid("""KKKKKKWWWWKKKKKK KKKKKKWBBWKKKKKK KKKKKKWBBWKKKKKK KKWWWWWWWWWWWWKK KWWBBBBBBBBBBWWK KWBBBBBBBBBBBBWK
                     KWBBWWWWWWWWBBWK KWBBWKOKKKKWBBWK KWBBWKOOKKKWBBWK KWBBWKKOKKKWBBWK KWBBWWWWWWWWBBWK KWBBBBBBBBBBBBWK
                     KWBWBBBBBBBBWBWK KWBBBBBBBBBBBBWK KWBBKKKKKKKKBBWK KWBBKKOKKOKKBBWK KWBBKOOOOOOKBBWK KWBBKOWOOWOKBBWK
                     KWBBKKKKKKKKBBWK KWBBBBBBBBBBBBWK KWWWWWWWWWWWWWWK KKWWKKKKKKKKWWKK KKWWKKKKKKKKWWKK KWWWKKKKKKKKWWWK""")
    vote = grid("""WWWWWWWWWWWWWWWW WBBBBBBBBBBBBBBW WBWBWBWWBWWWWWBW WBWBWWBBWBBWBBBW WBWBWWBBWBBWWBBW WBBWBBWWBBBWBBBW
                   WBBBBBBBBBBBWWBW WWWWWWWWWWWWWWWW WWWWWKKKKKWWWWWW WWWWWOKOKOWWWWWW WWWWWOOOOOWWWWWW WWWWBBBBBBBWWWWW
                   WWWWBBBKBBBWWWWW WWWWWBBBBBWWWWWW WWWWWWBBBWWWWWWW WWWWWWWWWWWWWWWW""")
    c = two(boiler) + [grid(t) for t in (                                                     # 123456
        "KKKWWKKK KKKWWKKK KKWBBWKK KKOOOOKK KOOWWOOK KOOWWOOK KKOOOOKK KKKKKKKK",      # 7 a bulb: forty watts
        "WWWWWWWW WKKKKKKW WKBBBBKW WKKKKKKW WWWWWWWW WWWWWWWW WWWWWWWW WWWWWWWW",      # 8 a letter box, from below
        "KKKKKKKK KKKKKKKK KKKKKKKK KKKKKKKK KWWWWWWK KWBBWOWK WWWWWWWW WBBBWOOW",      # 9 postcards, to post
        "KKKBKKKK KKKBKKKK KKKKKKKK KKKBKKKK KKBWBKKK KKKBKKKK KKKKKKKK KKKKKKKK",      # 0 a drip
        "KKKKKKKK WWWWWWWW BBBBBBBB WWWWWWWW KKKKKKKK WWWWWWWW BBBBBBBB WWWWWWWW",      # - pipes
        "KWWWWWWK WOOOOOOW WOWWWWOW WOWWWWOW WOOOOOOW KWWWWWWK KKKWWKKK KKKWWKKK",      # l a street light
        "KKKWWKKK KKKWWKKK KKKWWKKK KKKWWKKK KKKWWKKK KKKWWKKK KKKWWKKK KKKWWKKK",      # i and its post
        "KKKKKKKK KKKKKKKK KKKKKKKK KKKKKKKK KKKOOKKK KKOWWOKK KOWWWWOK WWWWWWWW",      # ~ footlights
        "KWWWWWWK KWKWKWWK KWWWWWWK KKKWWKKK KKKWWKKK KKKWWKKK KKKWWKKK KKWWWWKK")]     # @ a music stand
    c += two(vote)                                                                            # a H j O a poster
    c += mansion()[:2]                                                                        # ( ) a chandelier
    save('tiles_ending', c)


# The logo's letters: 6x8, four times as wide and three times as tall. (O is a vortex.)
LETTERS = {
    'A': "001100 011110 110011 110011 111111 110011 110011 110011", 'D': "111100 110110 110011 110011 110011 110011 110110 111100",
    'E': "111111 110000 110000 111110 110000 110000 110000 111111", 'G': "011110 110011 110000 110000 110111 110011 110011 011110",
    'N': "110011 111011 111011 111111 110111 110111 110011 110011", 'O': "011110 111111 110011 110011 110011 110011 111111 011110",
    'R': "111110 110011 110011 111110 111100 110110 110011 110011", 'S': "011111 110000 110000 011110 000011 000011 000011 111110",
    'T': "111111 111111 001100 001100 001100 001100 001100 001100", 'U': "110011 110011 110011 110011 110011 110011 110011 011110",
    'V': "110011 110011 110011 110011 110011 011110 011110 001100"}


def logo(word, look):
    """A word of the title, 256x24."""
    rows = [['K'] * 256 for _ in range(24)]
    left = (256 - 28 * len(word) + 4) // 2
    for n, ch in enumerate(word):
        g = grid(LETTERS[ch])
        for y in range(24):
            for x in range(24):
                if g[y // 3][x // 4] == '1':
                    rows[y][left + 28 * n + x] = look(ch, x, y, g)
    return [''.join(r) for r in rows]


def bunting(ch, x, y, g):
    return 'W' if (x + y) // 4 % 2 else 'B'


def bricks(ch, x, y, g):
    top = y < 3 or g[y // 3 - 1][x // 4] == '0'
    if top and y % 3 < (1, 2, 2, 1, 2, 1)[x // 4 % 6]:
        return 'W'                                          # (it's been snowing)
    return 'B' if y % 8 == 7 or (x + y // 8 * 6) % 12 == 5 and y % 8 > 1 else 'O'


def gold(ch, x, y, g):
    if ch == 'O':
        turn = math.atan2(y - 11.5, x - 11.5) / math.pi * 3 + math.hypot(x - 11.5, y - 11.5) / 3
        return 'WBWB'[int(turn) % 4]
    low = y == 23 or (y % 3 == 2 and g[y // 3 + 1][x // 4] == '0') if y // 3 < 7 else y % 3 == 2
    high = y % 3 == 0 and (y == 0 or g[y // 3 - 1][x // 4] == '0')
    return 'W' if high else 'B' if low else 'O'


def title():
    """The logo; the hall as it was; and who was in it."""
    save('thing_title', [logo('VOTE', bunting), logo('REVERSE', bricks), logo('DANGEROUS', gold)])
    m = mansion()
    c = m[:2] + [m[-1]] + [grid("KKKKKKKK KKKKKKKK KKKKKKKK KKKKKKKK KKKOOKKK KKOWWOKK KOWWWWOK WWWWWWWW"),      # ( ) j ~
                           m[14], m[15], m[16]]                                                      # : a pane, @ a music stand
    save('tiles_title', c)
    save('people_title', people.title())


def swirl(x, y, turns, inward, phase=0.0):
    """Two arms, in three pens, winding in: pen 1-3 at x, y from the middle. Half a turn round it's
    the same again."""
    r = math.hypot(x, y)
    return int(math.floor(3 * turns * math.atan2(y, x) / math.pi + inward * math.log(r + .6) + phase)) % 3


def portal():
    """24x32: the way out. Its pens go round while it's there, so three frames for the price of one."""
    rows = []
    for y in range(32):
        row = ''
        for x in range(24):
            e = ell(x, y, 12, 16, 12, 16)
            c = 'OBW'[swirl((x + .5 - 12) * 1.33, y + .5 - 16, 1, 3.2)]
            row += 'K' if e > 1 or ell(x, y, 12, 16, 2, 2.6) < 1 else c
        rows.append(row)
    cells = lambda rows: [[r[x:x + 8] for r in rows[y:y + 8]] for y in range(0, 32, 8) for x in range(0, 24, 8)]
    save('portal', cells(rows))
    # and before it's dangerous enough: half the size, down by the floor
    small = [['K'] * 24 for _ in range(32)]
    for y in range(16):
        for x in range(12):
            small[15 + y][6 + x] = rows[2 * y + (y < 8)][2 * x + (x < 6)]
    save('portal_small', cells([''.join(r) for r in small]))


VORTEX_W, VORTEX_H = 128, 88            # in dots of 2x2 pixels: the whole room


def vortex():
    """What's between universes. The top half: the bottom is the same upside down (which is why two arms
    and not three). Bottom line first, since that's how it opens."""
    rows = []
    for y in range(VORTEX_H // 2 - 1, -1, -1):
        row = ''
        for x in range(VORTEX_W):
            dx, dy = x + .5 - VORTEX_W / 2, (y + .5 - VORTEX_H / 2) * 1.25
            row += 'K' if math.hypot(dx, dy) < 3 else 'OBW'[swirl(dx, dy, 1, 5)]
        rows.append(row)
    save('vortex', [rows])


def everybody():
    save('people_mansion', people.mansion())
    save('people_bc', people.bc())
    save('people_martel', people.martel())
    save('people_what', people.what())
    save('people_trip', people.trip())
    save('people_skirmish', people.skirmish())
    save('people_christmas', people.christmas())
    save('people_finale', people.finale())
    save('people_ending', people.ending())
    save('thing_ending', [people.close_up()])
    people.THINGS['finale'] = people.THINGS['skirmish']
    for name, both in people.THINGS.items():
        save('thing_' + name, [grid(t) for t in both])
        save('costume_' + name, people.costume(name))
    save('bambis', people.bambis())
    face, mouths = people.mother()
    save('mother', [face])
    save('mother_mouths', mouths)


def bonuses():
    """Between some of the universes."""
    save('lost', extra.lost())
    save('people_plates', extra.plates())
    save('tiles_plates', extra.plates_tiles())
    save('people_cups', extra.cups())
    save('tiles_cups', extra.cups_tiles())
    save('people_flight', extra.flight())
    save('tiles_flight', extra.flight_tiles())
    for name in ('plates', 'cups', 'flight'):
        save('thing_' + name, [extra.ARROW if name == 'flight' else extra.NOTHING])


def traps():
    """Each trap taped and live; and what flies about when one goes off, the last game's."""
    save('traps', disasters.traps() + sheet('hazards', 8)[34:42])


def font():
    save('font', sheet('font', 8))


if __name__ == '__main__':
    tasha()
    tiles()
    mansion()
    bc()
    martel()
    what()
    trip()
    skirmish()
    christmas()
    finale()
    ending()
    title()
    traps()
    everybody()
    bonuses()
    portal()
    vortex()
    font()
    soprano()
