"""Everybody else (16x16), by universe: art.py draws them with the rest.

A universe brings three: its Thanos, one who throws things, one who just gets in the way. Six frames each
(PEOPLE_FRAMES in common/rules/people.asm): walking right (two), walking left (two), doing what they do,
and out cold. And Mrs Eternia, on the phone (64x80, as big as GP Weird, whose place she takes).
"""
import math


def grid(text):
    return text.split()


THANOS = grid("""
................
.....WWWWWW.....
....WWWWWWWW....
...KKKKKKKKKKK..
.....OOOOOOO....
.....OOOKOKO....
.....OOOOOOOO...
.....OKKKKKO....
.....OOOOOO.....
....WWWBBWWW....
...WWWWBBWWWW...
...WWWWWWWWWW...
...OWWWWWWWWO...
....WWWWWWWW....
....BBB..BBB....
...KKKK..KKKK...
""")
THANOS_STEP = THANOS[:14] + grid(".....BBBBBB..... .....KKKKKKK....")
THANOS_FIX = grid("""
....W......W....
.....WWWWWW...W.
....WWWWWWWW....
...KKKKKKKKKKK..
.....OOOOOOO....
.O...OWWOWWO..O.
.WW..OOOOOOO.WW.
..WW.OKKKKKOWW..
...WWOOOOOOWW...
....WWWBBWWW....
.....WWBBWW.....
.....WWWWWW.....
.....WWWWWW.....
....WWWWWWWW....
....BBB..BBB....
...KKKK..KKKK...
""")
USHER = grid("""
................
......OOOOO.....
......OOOOO.....
.....KKKKKKK....
.....KWWWWWW....
.....KWWKWKW....
.....KWWWWWWW...
......WWOOW.....
.......WWW......
.....OOOWOOO....
....OOOOWOOOO...
....OOOOOOOOWW..
....WOOOOOOO.WW.
.....BBBBBBB....
.....WW..WW.....
.....KKK.KKK....
""")
USHER_STEP = USHER[:14] + grid("......WWWW...... ......KKKKK.....")
USHER_THROW = USHER[:2] + grid("""
......OOOOO.WWW.
.....KKKKKKKWBW.
.....KWWWWWWWWW.
.....KWWKWKWWW..
.....KWWWWWWWO..
......WWKKW.OO..
.......WWW.OO...
.....OOOWOOO....
....OOOOWOO.....
....OOOOOOO.....
....WOOOOOO.....
""") + USHER[13:]
PATIENT = grid("""
................
......WWWWWW....
.....WWWWWWWW...
.....WOWWWWWW...
.....OOOKOKO....
.....OOOOOOOO...
.....OOOKKKO....
......OOOOO.....
.....BWBWBWB....
....BBWBWBWBB...
....BBWBWBWBBWWW
....BBWBWBWBOW..
....OBWBWBWB.W..
.....BWBWBWB.W..
.....WWW.OOO.W..
....WWWW.OOO.W..
""")
PATIENT_STEP = PATIENT[:14] + grid("......WWWOO..W.. ......WWWOOO.W..")
PATIENT_TALK = PATIENT[:6] + grid("""
.....OOOKKKO.W..
......OOKOO.WWW.
.....BWBWBWB.W..
....BBWBWBWBB...
....BBWBWBWBBOWW
....BBWBWBWB.W..
....OBWBWBWB.W..
""") + PATIENT[13:]


def lying(who):
    """On the back, feet up: the picture on its side, the head to the left, and squashed a little."""
    turned = [''.join(who[15 - x][y] for x in range(16)) for y in range(16)]      # a quarter turn
    turned = [r[::-1] for r in turned]
    kept = [r for i, r in enumerate(turned) if r.strip('.')]
    kept = kept[-11:]
    return ['.' * 16] * (16 - len(kept)) + kept


def recolour(cell, table, rows=range(16)):
    return [''.join(table.get(c, c) for c in r) if y in rows else r for y, r in enumerate(cell)]


def over(cell, rows):
    return [''.join(b if b != '.' else a for a, b in zip(r, rows[y])) if y in rows else r for y, r in enumerate(cell)]


def six(a, b, act):
    return [a, b, [r[::-1] for r in a], [r[::-1] for r in b], act, lying(a)]


def mansion():
    """The locum, an usher, and the next patient."""
    return six(THANOS, THANOS_STEP, THANOS_FIX) + six(USHER, USHER_STEP, USHER_THROW) \
        + six(PATIENT, PATIENT_STEP, PATIENT_TALK)


def bc():
    """The Dark Inspector, Robbin', and Souperman."""
    ears = {0: '....B......B....', 1: '....BB....BB....'}
    dark = lambda c: over(recolour(recolour(c, {'W': 'B'}, range(1, 4)), {'W': 'B', 'B': 'W'}, range(9, 14)), ears)
    robbin = lambda c: over(recolour(recolour(c, {'O': 'K'}, (1, 2)), {'B': 'W'}, (13,)), {5: '.....KKWKWKW....'})
    cape = {11: '..OO............', 12: '.OOO............', 13: '.OOO............'}
    def souper(c):
        c = recolour(c, {'W': 'B'}, range(8, 14))
        c = [r[:12] + '....' if y > 7 else r for y, r in enumerate(c)]        # (no crutch)
        c = over(c, {1: '......KKKKKK....', 2: '.....KKKKKKKK...', 3: '.....KOOOOOK....'})
        c = [r.replace('W', 'O') if y > 13 else r for y, r in enumerate(c)]
        c = over(c, {9: '......OOO.......', 10: '.......O........'})
        return over(c, cape)
    return six(*map(dark, (THANOS, THANOS_STEP, THANOS_FIX))) + six(*map(robbin, (USHER, USHER_STEP, USHER_THROW))) \
        + six(*map(souper, (PATIENT, PATIENT_STEP, PATIENT_TALK)))


# ------------------------------------------------------------------ Mrs Eternia
FACE_W, FACE_H = 64, 80
MOUTH = (20, 40, 24, 18)        # GP Weird's, so that the same code moves it


def ell(x, y, cx, cy, rx, ry):
    return ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2


def eternia(talking):
    """Her daughter's hair, in white, with the same flowers; her daughter's glasses, on a chain; pearls;
    and the telephone."""
    rows = []
    for y in range(FACE_H):
        row = ''
        for x in range(FACE_W):
            c = 'K'
            # shawl
            if y >= 62 and abs(x - 32) < 14 + (y - 62) * 1.1:
                c = 'O' if (x + y) % 6 and (x - y) % 6 else 'B'
            if 25 <= x < 39 and 54 <= y < 66:
                c = 'O' if 25 < x < 38 else 'K'
            # hair
            curl = 1 + .06 * math.sin(math.atan2(y - 26, x - 32) * 12)
            hair = ell(x, y, 32, 26, 27, 25)
            if hair <= curl and y < 50:
                c = 'W' if hair < curl - .12 else 'B'
                if (x * 7 + y * 5) % 23 == 0:
                    c = 'B'
                for fx, fy in ((15, 12), (32, 6), (49, 13), (10, 28), (54, 29)):
                    if ell(x, y, fx, fy, 3.2, 3.2) <= 1:
                        c = 'O' if ell(x, y, fx, fy, 1.4, 1.4) > 1 else 'W'
            face = ell(x, y, 32, 38, 15, 19)
            if face <= 1:
                c = 'O' if face < .86 else 'K'
            if face < .86:
                m = x if x < 32 else 63 - x
                if 28 <= y < 36 and 18 <= m <= 30 and ell(m, y, 24.5, 31.5, 6, 4.4) <= 1:
                    c = 'K'
                    if (m, y) in ((22, 30), (23, 29), (22, 31)):
                        c = 'W'
                if y in (29, 30) and 30 <= m:
                    c = 'K'
                if y == 25 and 20 <= m <= 28:
                    c = 'K'
                if y == 39 and m in (30, 31):
                    c = 'K'
                if y in (43, 51) and m == 19 + (y == 51):
                    c = 'K'
            # the mouth
            if talking:
                if ell(x, y, 32, 49, 7, 5) <= 1:
                    c = 'W' if ell(x, y, 32, 49, 5.2, 3.2) > 1 else 'K'
            elif ell(x, y, 32, 48, 6, 1.8) <= 1:
                c = 'W' if y != 48 else 'K'
            # the chain of the glasses, and pearls
            if y >= 34 and y < 60 and x == 16 - (y - 34) // 8 and y % 2:
                c = 'O'
            if ell(x, y, 32, 58, 13, 8) <= 1.15 and ell(x, y, 32, 58, 13, 8) > .8 and y > 58:
                c = 'W' if (x // 2 + y // 2) % 2 else 'K'
            # the telephone, at her ear
            if 47 <= x < 53 and 26 <= y < 58:
                c = 'B' if x > 47 else 'K'
            if 43 <= x < 54 and (24 <= y < 32 or 52 <= y < 60):
                c = 'B' if x > 43 and y not in (24, 31, 52, 59) else 'K'
            if 50 <= x < 60 and 40 <= y < 47 and ell(x, y, 53, 43, 6, 4) <= 1:
                c = 'O' if (y % 2 or x < 50) else 'K'
            if x == 56 + (y // 2) % 2 and y >= 60:
                c = 'B'
            row += c
        rows.append(row)
    return rows


def cut(rows, box):
    x, y, w, h = box
    return [r[x:x + w] for r in rows[y:y + h]]


def mother():
    shut, open_ = eternia(False), eternia(True)
    x0, y0, w, h = MOUTH
    for y in range(FACE_H):
        for x in range(FACE_W):
            assert shut[y][x] == open_[y][x] or (x0 <= x < x0 + w and y0 <= y < y0 + h), (x, y)
    return shut, [cut(shut, MOUTH), cut(open_, MOUTH)]
