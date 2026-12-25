"""Tasha's twelve disasters (16x16), and what causes them (8x8): art.py draws them with the rest.

Her hair isn't in the pictures of the frames below. It's stamped on afterwards, always the same: nothing
that happens to her ever happens to it.
"""
HAIR = """
.....OOOOO......
...OOOOOOOOO....
..OOWOOOOWOOO...
..OOOOOOOOOOO...
..OOOO.....O....
..OOO...........
...OO...........
....O...........
""".split()

FACE = """
......WWWWW.....
.....WKKKKKK....
.....WWKKWKK....
.....WWWWWWWW...
.....WWWWOOW....
......WWWW......
""".split()
AGHAST = FACE[:3] + "..... .....".split()[:0] + """
.....WWWWKKWW...
.....WWWWKKW....
......WWWW......
""".split()
DRESS = """
....BBBBBBB.....
...BBWBBBWBB....
...WBBBBBBBW....
...WBWBBBBWBOO..
....BBBBWBBOOOO.
....OOO..OOO....
""".split()


def frame(rows, hair=(0, 0), over=()):
    """rows: 16 of them, or the bottom ones; hair: how far it's moved, or None; over: (x, y, pictures
    of a few rows) on top of everything."""
    rows = [r for r in rows]
    g = [list('.' * 16)] * (16 - len(rows)) + [list(r) for r in rows]
    g = [list(r) for r in g[:16]]
    assert all(len(r) == 16 for r in g), [''.join(r) for r in g if len(r) != 16]
    layers = [(hair[0], hair[1], HAIR)] if hair else []
    for x, y, text in layers + [(x, y, t.split()) for x, y, t in over]:
        for j, row in enumerate(text):
            for i, ch in enumerate(row):
                if ch != '.' and 0 <= y + j < 16 and 0 <= x + i < 16:
                    g[y + j][x + i] = '.' if ch == '_' else ch
    return [''.join(r) for r in g]


def lower(rows, n):
    return ['.' * 16] * n + rows[:len(rows) - n]


def lean(rows, *by):
    """Each row that much to the right."""
    return [('.' * 16 + r + '.' * 16)[16 - d:32 - d] for r, d in zip(rows, by)]


HEAD = ['.' * 16] * 4
STAND = HEAD + FACE + DRESS
SHOCKED = HEAD + AGHAST + DRESS
ARMS_UP = HEAD + AGHAST[:4] + ["..WW.WWWWKKW.WW.", "...WW.WWWW..WW.."] + """
....BBBBBBBBB...
.....BWBBBWB....
.....BBBBBBB....
....BBWBBBBWB...
....BBBBBWBBB...
""".split()
SPLAYED = ["...OO.....OO...."]
TOGETHER = ["....OOO..OOO...."]
SITTING = ['.' * 16] * 9 + """
......WWWWW.....
.....WKKKKKK....
.....WWKKWKK....
.....WWWWWWWW...
....BWWWWOOWB...
...WBBWBBBWBBW..
...BBBBBBBBBBOOO
""".split()                                             # hair 5 down

SKELETON = HEAD + """
....KWWWWWWK....
....KWKKWKKWK...
.....WKKWKKWK...
....KWWWKWWWK...
.....KWKWKWK....
......KKWKK.....
.KWWWWWWWWWWWK..
.KWKKWKWKWKKWK..
.KWK.KWWWK.KWK..
..KKKWKWKWKKK...
....KWWWWWK.....
...KWWK.KWWK....
""".split()
CHARRED = HEAD + """
......KKKKK.....
.....KKWWKWW....
.....KKWWKWW....
.....KKKKKKKK...
.....KKKKOOK....
......KKKK......
....KKKKKKK.....
...KKKKKKKKK....
...KKKKKKKKK....
...KKKKKKKKKOK..
....KKKKKKKKOOO.
....KKK..KKK....
""".split()
SINGED = HEAD + CHARRED[4:10] + """
....BKBBBKB.....
...KBWBKBWBK....
...KBBKBBBBK....
...KBWBBKBWKOO..
....BKBBWKBOOOO.
....OOO..OOO....
""".split()

FERRET = "OO.O. OKOOO .OOOO"                            # its good side
STARS = ((0, 1, ".W. WWW .W."), (13, 5, ".W. WWW .W."))
LAMP = ".....WW..... ...WWWWWW... ..WWWWWWWW.. .WWWWWWWWWW."
TAPE = "WWWWWWWWW"
PLASTER = ".W. WOW .W."
BARS = ((0, 0, "WW " * 16), (14, 0, "WW " * 16))


def iced(*over):
    f = frame(STAND, over=[(9, 8, "KK")])
    f = [''.join('B' if c == '.' else c for c in r) for r in f]
    f[0] = f[15] = 'W' * 16
    f = ['W' + r[1:15] + 'W' for r in f]
    return frame(f, None, over)


def disasters():
    """The frames, in the order of VF_* in common/rules/vignette.asm."""
    up = [r for r in ARMS_UP]
    return [
        # electrocuted: lit up, an X-ray, smoking
        frame(HEAD + """
......WWWWW.....
.....WKWWKWW....
.....WWWWKWW....
.....WWWWKKWW...
.....WWWWKKW....
......WWWW......
.WW.WWWWWWW.WW..
..WWWWBWWWBWW...
....WWWWWWW.....
....WBWWWWBW....
...WWWWWBWWWW...
...OO.....OO....
""".split(), over=[(12, 0, "..W .W. ..W"), (0, 5, "W. .W W."), (13, 12, "OO. OOO")]),
        frame(SKELETON),
        frame(SINGED, over=[(13, 1, "W.. .W. W.."), (0, 8, ".W W.")]),
        # bitten: it's got hold of an ankle; it lets go of the ground; friends
        frame(SHOCKED, over=[(0, 13, "O.... OO.OO .OOKO")]),
        frame(up + SPLAYED, over=[(0, 11, "OO... .OO.. ..OOO ..OKO")]),
        frame(STAND, over=[(11, 9, ".OO.. OKOO. WOOOO ..OO."), (4, 15, "WWW")]),
        # drowned: holding it; bobbing, with a duck; wrung out
        frame(ARMS_UP + SPLAYED, over=[(0, 2, "W. .. .W"), (14, 0, "W. .. .W .. W.")]),
        frame(lower(STAND, 5), (0, 5), [(5, 1, ".WWW.. OWKW.. .WWWWW ..WWWW"), (0, 14, "BB.BBB.BBB.BBB.B .BBB.BBB.BBB.BBB")]),
        frame(STAND, over=[(2, 6, "B"), (1, 9, "B"), (13, 5, "B"), (14, 8, "B"), (13, 11, "B"), (2, 13, "B"), (0, 15, "BBBB....BB..BBBB")]),
        # hit on the head: here it comes; the hair breaks its fall, she takes the rest; stars
        frame(lower(STAND, 3), (0, 3), [(1, 0, LAMP)]),
        frame(['.' * 16] * 11 + """
.....WKKKKKK....
....BBBBBBBBB...
...WWWWWWWWWWW..
....BBBBBBBBBOO.
...OOOO..OOOOOOO
""".split(), (0, 6), [(1, 3, LAMP)]),
        frame(SHOCKED, over=STARS),
        # cut in half: the doors; the halves; a bit of tape
        frame(STAND, over=BARS),
        frame(HEAD + FACE + DRESS[:2] + ['.' * 16] + lean(DRESS[2:5], -3, -3, -3), (0, 0)),
        frame(STAND, over=[(3, 12, TAPE), (3, 11, "W.......W"), (3, 13, "W.......W")]),
        # impaled: sits down; doesn't; a plaster where it matters
        frame(SITTING, (0, 5)),
        frame(ARMS_UP + SPLAYED, over=[(4, 15, "OOW...WOO")]),
        frame(STAND, over=[(2, 12, PLASTER)]),
        # squashed: the walls; a pancake; and up
        frame(STAND, over=[(0, 0, "WWB " * 16), (13, 0, "BWW " * 16)]),
        frame("""
WWKKKKKWWKKKKKWW
BBWBBBBOOBBBBWBB
.OOOOOO..OOOOOO.
""".split(), (1, 8)),
        frame(HEAD + FACE + """
.....BBBBB......
.....BWBBW......
......BBB.......
......BWB.......
.....BBBBBOOO...
....OOO..OOOO...
""".split(), over=[(0, 13, ".W. W.W"), (13, 9, ".W. W.W")]),
        # incinerated: whoomp; done; well done
        frame("""
.....O....O.....
..O..OO..OO..O..
..OO.OWOOWO.OO..
...OOWWWWWWOO...
.O.OWWWWWWWWO.O.
.OOOWKKKKKKWOOO.
..OWWWKKWKKWWO..
..OWWWWWWWWWWO..
.OOWWWWKKWWWWOO.
.OWWWWWKKWWWWWO.
OOWWWWWWWWWWWWOO
.OWWWWWWWWWWWWO.
.OOWWWWWWWWWWOO.
..OOWWWWWWWWOO..
...OOOWWWWOOO...
.....OOOOOO.....
""".split(), None, [(3, 0, "..OOOOO.... OOOOOOOOO.. OWOOOOWOOO. OOOOOOOOOO.")]),
        frame(CHARRED),
        frame(CHARRED, over=[(13, 0, ".W W. .W W."), (0, 7, "W. .W W.")]),
        # frozen: solid; cracking; out, and blue
        iced(),
        iced((3, 1, "K... .K.. K... .K.."), (9, 9, "..K .K. ..K .K. K..")),
        frame(HEAD + """
......BBBBB.....
.....BKKKKKK....
.....BBKKBKK....
.....BBBBBBBB...
.....BBBBWWB....
......BBBB......
""".split() + DRESS, over=[(0, 6, "W"), (14, 3, "W"), (13, 10, "W"), (1, 11, "W")]),
        # poisoned: this way; that way; down
        frame(lean(STAND, *[-2] * 6, *[-1] * 5, *[0] * 5), (-2, 0), [(7, 8, "KK")]),
        frame(lean(STAND, *[2] * 6, *[1] * 5, *[0] * 5), (2, 0), [(11, 8, "KK")]),
        frame(SITTING, (0, 5), [(5, 13, "WWWWKKW")]),
        # sucked up: going; gone, but for the feet
        frame(["......WWWWW.....", ".....WKKKKKK....", ".....WWKKWKK....", ".....WWWWKKWW...", ".....WWWWKKW....",
               ".....BBBBB......", ".....BWBBW......", ".....BBBBB......", ".....BWBBB......", "......BBB.......",
               ".....WW.WW......", "....OO...OO....."], over=[(0, 0, "W W . W W"), (14, 0, "W W . W W")]),
        frame(["....BBBBBBB.....", ".....WW.WW.OO...", ".....WW.WWOOOO..", "....OOO.OOO....."] + ['.' * 16] * 12, None),
        # upside down: spat out, or on the way back
        frame(STAND)[::-1],
        # catapulted: ready; off; home
        frame(SITTING, (0, 5), [(1, 14, "W"), (13, 11, "W")]),
        frame(HEAD + AGHAST + """
.....BBBBB......
.....WWBWW......
.....WBBBW......
.....BWBBB......
.....BBBBB......
.....OO.OO......
""".split(), over=[(1, 9, "W W . W W W"), (13, 9, "W W . W W W")]),
        frame(SITTING, (0, 5), [(12, 2, PLASTER), (0, 6, ".W. WWW .W.")]),
        # reading a postcard
        frame(STAND, over=[(9, 9, "WWWWWW WBBWOW WWWWWW WBBBWW WWWWWW")]),
    ]


# Each trap, taped and live; in the order of HAZARD_TYPES in convert.py. Tape is orange, always, and so is
# a padlock: orange is what comes off.
TRAPS = [
    # electric: a socket
    ("O......O WOWWWWOW WWOKKOWW WKKOOKKW WKKOOKKW WWOKKOWW WOWWWWOW O......O",
     "...W..W. ....WW.. WWWWWWWW WKKKKKKW WKOKKOKW WKKWWKKW WWWWWWWW ........"),
    # bite: a grille, padlocked; and what's in there
    ("WWWWWWWW WKWKKWKW WKWOOWKW WKOKKOKW WKOOOOKW WKOWWOKW WKOOOOKW WWWWWWWW",
     "WWWWWWWW WKKKKKKW WKOKKOKW WKOKKOKW WKKKKKKW WKWKWKWW WKKWKWKW WWWWWWWW"),
    # drown: a valve
    ("OOBBBBOO OOOWWOOO BWOOOOWB BBWOOWBB BBWOOWBB BWOOOOWB OOOWWOOO OOBBBBOO",
     "..BBBB.. .BWBBWB. BBBWWBBB BBBWWBBB .BWBBWB. ..BBBB.. ...WW.B. .B.BB..."),
    # head: a lamp, on a chain
    ("...OO... ..O..O.. ...OO... ..O..O.. ...OO... ..WWWW.. .WWWWWW. WWWWWWWW",
     "....W... ...W.... ....W... ........ ...W.... ..WWWW.. .WWOOWW. WWOWWOWW"),
    # cut: a guillotine of a door
    ("WWWWWWWW WOKKKKOW WKOKKOKW WKKOOKKW WKKOOKKW WKOKKOKW WOKKKKOW WWWWWWWW",
     "WWWWWWWW WBBBBBBW WBBBBBWW WBBBBWWW WBBBWWKW WBBWWKKW WWWWKKKW WWKKKKKW"),
    # impale: a cushion
    ("OOKKKKOO OOOWWOOO WWOOOOWW BWWOOWWB BWWOOWWB BBOOOOBB OOOBBOOO OOBBBBOO",
     "........ W..W..W. W..W..W. WW.WW.WW BWBBWBBW BBBBBBBB BBBBBBBB .BBBBBB."),
    # squash: NOT A PRESS
    ("WWWWWWWW WOKKKKOW WWOWWOWW WKKOOKKW WWWOOWWW WKOKKOKW WOWWWWOW WWWWWWWW",
     "WWWWWWWW .WW..WW. .WW..WW. WWWWWWWW BBBBBBBB ........ .O.O.O.. WWWWWWWW"),
    # fire: a pilot light
    (".O....O. ..O..O.. ...OO... ...OO... ..O..O.. .O....O. WWWWWWWW WKKKKKKW",
     "...O.... ...OO... ..OOO.O. .OOWOOO. .OWWWOO. ..OWWO.. WWWWWWWW WKKKKKKW"),
    # ice: a fridge
    ("WWWWWWWW WBBBBBBW WBBBBOOO WWWWOOOW WBBOOOBW WBBOBBBW WBBBBBBW WWWWWWWW",
     "WWWWWBWW WBBBWBBW WBBBBWBW WWWWBWWB WBBBWBB. WBBWBBBB WBBBWBBW WWWWWWBW"),
    # poison: a drum
    ("OOWWWWOO OOOBBOOO BWOOOOWB WWWOOWWW WWWOOWWW BWOOOOWB OOOBBOOO OOWWWWOO",
     ".BBBWBB. BBBWBBBB BBBBBBBB WWKWKWWW WWWKWWWW BBBBBOOB BBBBBBO. .BBB.OOO"),
    # suck: a vent
    ("WWWWWWWW WOWWWWOW WKOKKOKW WWWOOWWW WKKOOKKW WWOWWOWW WOKKKKOW WWWWWWWW",
     "WWWWWWWW WKKKKKKW WKKBBKKW WKBKKBKW WKBKBBKW WKKBKKKW WKKKKKKW WWWWWWWW"),
    # catapult: a cable, and what it holds down
    ("...OO... ...WW... ...OO... ...WW... ...OO... .OWWWWO. BBBBBBBB BWBBBBWB",
     "...WW... ...W.W.. ....W... ...W..W. ..W.W... .WWWWWW. BBBBBBBB BWBBBBWB"),
    # not a trap: a chair, taped up and not
    ("WO....O. W.O..O.. W..OO... WWWOOWWW WWOWWOWW WO.WW.OW W..WW..W W......W",
     "WW...... WW...... WW...... WWWWWWWW WWWWWWWW W..WW..W W..WW..W W......W"),
    # nor is this: a postcard; and where it was
    ("........ WWWWWWWW WBBWWOOW WBBWWOOW WWWWWWWW WBBBBWWW WWWWWWWW ........", "........ " * 8),
    # nor this: a letter, stamped; and open
    ("........ WWWWWWWW WWBBBBWW WBWWWWOW WBWWWWWW WWBBBBWW WWWWWWWW ........",
     "WWWWWWK. WBBBBWW. WWWWWWW. WBBBWWW. WWWWWWW. WBBBBWW. WWWWOWW. WWWWWWW."),
    # and one of her hairs. (The particles start at 32: there's no room for any more)
    ("........ ........ ........ ........ .......O ........ ........ ........", "........ " * 8),
]


def traps():
    # What's taped up stands out from whatever is behind it: nothing shows through
    return [(c if n else c.replace('.', 'K')).split() for pair in TRAPS for n, c in enumerate(pair)]
