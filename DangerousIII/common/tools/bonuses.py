"""What's in the bonuses, between some of the universes (common/rules/bonus*.asm): art.py draws them with the rest.

Pictures are 16x16, in the order their programs know them by: PLP_*, CUP_*, FLP_*, and FI_KIND for what comes up the vortex.
"""
import people
from people import grid, over, recolour


def mirror(cell):
    return [r[::-1] for r in cell]


# ------------------------------------------------------------------ lost property: his, in white; and theirs, in orange
HAT = grid("""
................
................
......WWWW......
.....WWWWWW.....
....WWWKKWWW....
...WWWWKKWWWW...
...WWWWKKWWWW...
..WWWWWKKWWWWW..
..WWWWWWWWWWWW..
..WWWWWWWWWWWW..
.KKKKKKKKKKKKKK.
WWWWWWWWWWWWWWWW
WWWWWWWWWWWWWWWW
................
................
................
""")
SANDALS = grid("""
................
..WWWW....WWWW..
.WWWWWW..WWWWWW.
.WWWWWW..WWWWWW.
.KWWWWK..KWWWWK.
.WKKKKW..WKKKKW.
.WWWWWW..WWWWWW.
.KKKKKK..KKKKKK.
.WWWWWW..WWWWWW.
.KKKKKK..KKKKKK.
.WWWWWW..WWWWWW.
..WWWW....WWWW..
..WWWW....WWWW..
..WWWW....WWWW..
...WW......WW...
................
""")
PROGRAMME = grid("""
................
.WWWWWWWWWWWWW..
.WWWWWWWWWWWWW..
.WWKKKKKKKKKWW..
.WWWWWWWWWWWWW..
.WWWWWKKWWWWWW..
.WWWWWKWKWWWWW..
.WWWWWKWWWWWWW..
.WWWKKKWWWWWWW..
.WWWKKKWWWWWWW..
.WWWWWWWWWWWWW..
.WWKKKKKKKKWWW..
.WWWWWWWWWWWWW..
.WWKKKKKKWWWWW..
.WWWWWWWWWWWWW..
................
""")


def lost():
    his = [HAT, SANDALS, PROGRAMME]
    return his + [recolour(c, {'W': 'O'}) for c in his]


# ------------------------------------------------------------------ plates
PLATE = grid("""
................
.....WWWWWW.....
...WWWWWWWWWW...
..WWWWBBBBWWWW..
..WWBBWWWWBBWW..
.WWWBWWWWWWBWWW.
.WWBWWWWWWWWBWW.
.WWBWWWWWWWWBWW.
.WWBWWWWWWWWBWW.
.WWBWWWWWWWWBWW.
.WWWBWWWWWWBWWW.
..WWBBWWWWBBWW..
..WWWWBBBBWWWW..
...WWWWWWWWWW...
.....WWWWWW.....
................
""")
PLATE_TURNED = grid("""
................
................
................
................
.....WWWWWW.....
..WWWWBBBBWWWW..
.WWBBWWWWWWBBWW.
.WBWWWWWWWWWWBW.
.WBWWWWWWWWWWBW.
.WWBBWWWWWWBBWW.
..WWWWBBBBWWWW..
.....WWWWWW.....
................
................
................
................
""")
SMASH = grid("""
W......W......W.
WW....WW.....WW.
.WW..........W..
......O...O.....
...O...OWO...WWW
WW...OWWWWWO..W.
WWW..WWWWWW.....
....OWWWWWWWO...
.....WWWWWW.....
..W..OWWWWO..W..
.WW...O.O....WW.
.W...........WW.
......W...W.....
.W...WW...WW..W.
WW....W....W..WW
W...............
""")
# The handbag over her head, for the high ones. The hair is the same as ever
TASHA_UP = grid("""
.....OOOOO...OO.
...OOOOOOOO.OOOO
..OOWOOOOWO.OOOO
..OOOOOOOOO.OOOO
..OOOOWWWWO..WW.
..OOOWKKKKKK.WW.
...OOWWKKWKK.WW.
....OWWWWWWWWW..
.....WWWWOOWWW..
......WWWW.WW...
....BBBBBBBB....
...BBWBBBWB.....
...WBBBBBBB.....
....BWBBBBWB....
....BBBBWBBB....
...OOO....OOO...
""")


def plates():
    bc = people.bc()
    return [bc[18], bc[22], mirror(bc[6]), mirror(bc[10]), PLATE, PLATE_TURNED, SMASH, TASHA_UP, mirror(TASHA_UP)]


def plates_tiles():
    return [grid(t) for t in (
        "KKKKKKKK KKKKKKKK KKKKKKKK KKWWKKKK KWWBWKKK KWBWWKKW WWWWWKWW WWWWKKKK",      # 1-4 pieces of a plate
        "KKKKKKKK KKKKKKKK KKKKKKKK KKKKKWKK KKWKKWWK KWWWKWBW KWBWWKWW WWWWWKKK",
        "KKKKKKKK KKKKKKKK KKKKKKKK KKKKKKKK WWKKKKWK WBWKKWWW KWWKWWBW KKKKWWWW",
        "KKKKKKKK KKKKKKKK KWKKKKKK KWWKKKKK KWBWKKKK WWBWWKKW WBWWWKWW WWWWKKWW",
        "WWBBBBBB KKWWKKKK KKKWKKKK KKOOOKKK KOOWOOKK KOOOOOKK KKOOOKKK KKKKKKKK",      # ( ) lights on a string
        "BBBBBBWW KKKKWWKK KKKKWKKK KKKWWWKK KKWWOWWK KKWWWWWK KKKWWWKK KKKKKKKK",
        "KKKKKKKK WWKKKKWW KKWWWWKK KKKKKKKK KKKKKKKK KKKKKKKK KKKKKKKK KKKKKKKK",      # ~ and the string
        "WWWWWWWW WWWWWWWW BBBBBBBB WWBBWWBB WWBBWWBB BBWWBBWW BBWWBBWW KKKKKKKK",      # - the edge of the table
        "WWBBWWBB WWBBWWBB BBWWBBWW BBWWBBWW WWBBWWBB WWBBWWBB BWWKBWWK KWKKKWKK",      # " its cloth
        "KKKOOKKK KKKOOKKK KKKOOKKK KKKOOKKK KKKOOKKK KKKOOKKK KKKOOKKK KKOOOOKK",      # i a leg
        "KKKBKKKK KBBBKKKK BBBBKKKK KBBBBKKK KKKBKKBK KKKKBBBB KKKKBBBK KKKBBKKK",      # | a vine
        "KKBBBKKK KOOOOKKK OOWOOOKK OOOOOOKK KOOWOOKK KOOOOKKK KKOOKKKK KKKOKKKK",      # , grapes
        "WWWWBBBB WWWWBBBB WWWWBBBB WWWWBBBB WWWWBBBB WWWWBBBB KWWKKBBK KKKKKKKK")]     # ^ the awning


# ------------------------------------------------------------------ three hats
BIG_HAT = grid("""
................................
............WWWWWWWW............
.........WWWWWWWWWWWWWW.........
.......WWWWWWWOOOOWWWWWWW.......
......WWWWWWWWOOOOWWWWWWWW......
.....WWWWWWWWWOOOOWWWWWWWWW.....
....WWWWWWWWWWOOOOWWWWWWWWWW....
....WWWWWWWWWWOOOOWWWWWWWWWW....
...WWWWWWWWWWWOOOOWWWWWWWWWWW...
...WWWWWWWWWWWOOOOWWWWWWWWWWW...
...WWWWWWWWWWWWWWWWWWWWWWWWWW...
...WWWWWWWWWWWWWWWWWWWWWWWWWW...
..BBBBBBBBBBBBBBBBBBBBBBBBBBBB..
WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW
WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW
.KKKKKKKKKKKKKKKKKKKKKKKKKKKKKK.
""")
FERRET = grid("""
................
...OO......OO...
..OWOO....OOWO..
..OWOOOOOOOOWO..
...OOOOOOOOOO...
..OOWWWOOWWWOO..
..OWWKWOOWKWWO..
..OOWWWOOWWWOO..
...OOOWWWWOOO...
....OOWKKWOO....
.....OWWWWO.....
....OOOWWOOO....
...OOOOOOOOOO...
..OOOWWWWWWOOO..
..OOWWWWWWWWOO..
..WWW......WWW..
""")


def cups():
    him = over(people.THANOS, people.SUIT)
    return [[r[:16] for r in BIG_HAT], [r[16:] for r in BIG_HAT], him, FERRET, people.BAMBIS, people.BAMBIS_SELFIE]


def cups_tiles():
    return [grid(t) for t in (
        "KKKKKKKK KWWWWWWW KWBBBBBB KWBBBBBB KWBBOOOO KWBBOKKK KWBBOKKK KWBBOKKK",      # 1-8 the edge of the table
        "KKKKKKKK WWWWWWWW BBBBBBBB BBBBBBBB OOOOOOOO KKKKKKKK KKKKKKKK KKKKKKKK",
        "KKKKKKKK WWWWWWWK BBBBBBWK BBBBBBWK OOOOBBWK KKKOBBWK KKKOBBWK KKKOBBWK",
        "KWBBOKKK KWBBOKKK KWBBOKKK KWBBOKKK KWBBOKKK KWBBOKKK KWBBOKKK KWBBOKKK",
        "KKKOBBWK KKKOBBWK KKKOBBWK KKKOBBWK KKKOBBWK KKKOBBWK KKKOBBWK KKKOBBWK",
        "KWBBOKKK KWBBOKKK KWBBOOOO KWBBBBBB KWBBBBBB KWWWWWWW KWKKKKKK KWKKKKKK",
        "KKKKKKKK KKKKKKKK OOOOOOOO BBBBBBBB BBBBBBBB WWWWWWWW KKKKKKKK KKKKKKKK",
        "KKKOBBWK KKKOBBWK OOOOBBWK BBBBBBWK BBBBBBWK WWWWWWWK KKKKKKWK KKKKKKWK",
        "KKKKKKKW KKKKKKKW KKKKKKBB KKKKKBBB KKKKBBBB KKKBBBBB KKBBBBBB KKKKKOOW",      # ( ) a lamp over it
        "WKKKKKKK WKKKKKKK BBKKKKKK BBBKKKKK BBBBKKKK BBBBBKKK BBBBBBKK WOOKKKKK")]


# ------------------------------------------------------------------ the flight of Lakis
SITS = grid("""
.....WWWWWW.....
....WWWOWWWW....
....WOOOWWWW....
....WWOWWWWW....
....OOOOOOO.....
....OKOWWWO.....
....OOOOOOOO....
.....OOKKO......
......OOO.......
....WWWBWWWW....
...WWWWBWWWOO...
...WWWWBWWWWW...
...OWWWWWWWWW...
....BBBBBBBBBB..
....BBBBBBBBBKK.
...........BBKK.
""")
# What he gets round him: one more every time
BANDAGES = [{}, {2: "...WWWWWWWWWW...", 3: "...WBBWWWBBWW...", 4: "...WWWWWWWWW...."},
            {2: "...WWWWWWWWWW...", 3: "...WBBWWWBBWW...", 4: "...WWWWWWWWW....", 10: "..WWBWWWWBWWWW..", 11: "..WWWWWBWWWWWW..", 12: "..WWWBWWWWWBWW.."},
            {2: "...WWWWWWWWWW...", 3: "...WBBWWWBBWW...", 4: "...WWWWWWWWW....", 10: "..WWBWWWWBWWWW..", 11: "..WWWWWBWWWWWW..", 12: "..WWWBWWWWWBWW..",
             13: "...WWWWBWWWWWWW.", 14: "...WBWWWWWBWWWK.", 15: "....WWWW.WWWWK.."}]
CATAPULT = grid("""
................
................
................
OOOOOOOOOOOOOOOO
WWWWWWWWWWWWWWWW
......KOOK....B.
.....KOOOOK...B.
.....OO..OO...B.
....OO.BB.OO..B.
....OO.BB.OO.BB.
...OOOOOOOOOOBB.
...OOOOOOOOOO...
..KKKK....KKKK..
..KWWK....KWWK..
..KWWK....KWWK..
...KK......KK...
""")
LET_GO = grid("""
.......OOW......
.......OOW......
.......OOW......
.......OOW......
.......OOW......
......KOOK......
.....KOOOOK.....
.....OO..OO.....
....OO.BB.OO....
....OO.BB.OO....
...OOOOOOOOOO...
...OOOOOOOOOO...
..KKKK....KKKK..
..KWWK....KWWK..
..KWWK....KWWK..
...KK......KK...
""")


def turned(cell):
    """A quarter of the way round, forwards."""
    return [''.join(cell[15 - x][y] for x in range(16)) for y in range(16)]


def flight():
    out = [CATAPULT, LET_GO]
    for b in range(3):
        cell = over(SITS, BANDAGES[b])
        for _ in range(4):
            out.append(cell)
            cell = turned(cell)
    return out + [people.lying(over(people.LAKIS, BANDAGES[b])) for b in (1, 2, 3)]


def flight_tiles():
    return [grid(t) for t in (
        "WWWWWWWW OOOOOOOK OOOOOOOK OOOOOOOK OOOOOOOK OOOOOOOK OOOOOOOK WWWWWWWW",      # 1 a bit of the bar, 2 and none
        "WWWWWWWW KKKKKKKK KKKKKKKK KKKKKKKK KKKKKKKK KKKKKKKK KKKKKKKK WWWWWWWW",
        "KWOOOKKK KWOOOOOK KWOOOOOO KWOOOOOK KWOOOKKK KWKKKKKK KWKKKKKK KWKKKKKK",      # 3 a flag
        "KKKKKKKK KKKWWWKK KKWWWWWW KWWWWWWW WWWWWWWW WWWWWWWW KWWWWWWW KKKKKKKK",      # ( ) a cloud
        "KKKKKKKK KKKKKKKK WWKKKKKK WWWWWKKK WWWWWWWK WWWWWWWW WWWWWWKK KKKKKKKK",
        "BBBBBBBB BKKKKKKB BKKKKKKB BKKKKKKB BKKKKKKB BKKKKKKB BKKKKKKB BBBBBBBB",      # | " the office's windows, dark and lit
        "BBBBBBBB BOOOOOOB BOOOOOOB BOOOOOOB BOOOOOOB BOOOOOOB BOOOOOOB BBBBBBBB",
        "KKKKKKKK KKKKKKKK KKKKKKKK KKKKKKKK WWWWWWWW WWWWWWWW BBBBBBBB BBBBBBBB")]     # ^ its roof


ARROW = grid("..WWWW.. .WWWWWW. WWWOOWWW WWOOOOWW WWOOOOWW WWWOOWWW .WWWWWW. ..WWWW..")
NOTHING = ['.' * 8] * 8
