#!/usr/bin/env python3
"""The art of Relax Dangerous: the first game's sheets (../assets/gfx), with whatever is
different about the holiday drawn over them, saved to assets/gfx.

  tools/art.py              (from DangerousII/; `make art`)

Cells are ASCII pictures: K black, O orange, B pen 2 (sky blue here), W white, '.'
transparent. In overlays '.' keeps the pixel underneath. Re-running overwrites assets/gfx:
change the pictures here, not in the PNGs.
"""
import os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
BASE = os.path.join(HERE, '..', '..', 'assets', 'gfx')
OUT = os.path.join(HERE, '..', 'assets', 'gfx')
RGB = {'K': (0, 0, 0, 255), 'O': (255, 128, 0, 255), 'B': (0, 128, 255, 255),
       'W': (255, 255, 255, 255), '.': (0, 0, 0, 0)}
CHAR = {v: k for k, v in RGB.items()}


def sheet(name, size):
    """The first game's sheet as a list of cells (lists of strings)."""
    im = Image.open(os.path.join(BASE, name + '.png')).convert('RGBA')
    return [[''.join(CHAR[p] if (p := im.getpixel((c * size + x, y)))[3] else '.' for x in range(size))
             for y in range(size)] for c in range(im.width // size)]


def save(name, cells, size):
    im = Image.new('RGBA', (size * len(cells), size), RGB['.'])
    for c, rows in enumerate(cells):
        assert len(rows) == size, f"{name} cell {c}: {len(rows)} rows"
        for y, row in enumerate(rows):
            assert len(row) == size, f"{name} cell {c} row {y}: {len(row)} columns"
            for x, ch in enumerate(row):
                im.putpixel((c * size + x, y), RGB[ch])
    os.makedirs(OUT, exist_ok=True)
    im.save(os.path.join(OUT, name + '.png'))
    print(f"{name}: {len(cells)}")


def edit(base, rows):
    """base with some rows replaced: {row: picture}."""
    return [rows.get(y, r) for y, r in enumerate(base)]


def over(base, rows):
    """base with pictures drawn over some rows."""
    return [''.join(n if n != '.' else o for o, n in zip(r, rows[y])) if y in rows else r
            for y, r in enumerate(base)]


def mirror(cell):
    return [r[::-1] for r in cell]


def grid(text):
    return text.split()


# ------------------------------------------------------------------ Thanos, dressed for the beach
LEGS = {'....KKK..KKK....': '....WWW..WWW....', '.....KKKKKK.....': '.....WWWWWW.....',
        '...KKKK..KKKK...': '...OOOO..OOOO...', '.....KKKKKKK....': '.....OOOOOOO....'}


def tourist(cell):
    """Hawaiian shirt (flowers on the blue), white socks, sandals. The hard hat stays."""
    out = []
    for y, row in enumerate(cell):
        row = LEGS.get(row, row)
        out.append(''.join(('W' if (x + 2 * y) % 4 == 0 else 'O' if (x + 2 * y) % 8 == 2 else c)
                           if c == 'B' else c for x, c in enumerate(row)))
    return out


def thanos():
    save('thanos', [tourist(c) for c in sheet('thanos', 16)], 16)


PLAIN = (22, 23, 24, 25)   # vignette frames left as they are: burnt to a crisp, and in ice


def vignettes():
    c = [c if i in PLAIN else tourist(c) for i, c in enumerate(sheet('vignettes', 16))]
    # 38-39: sitting on a champagne cork, in flight
    cork = ['...OWWWOOWWWO...', '...OOWOOOOWOO...', '....OOOWOOOO....']
    ride = c[15][2:14] + cork
    c += [ride + ['....W..O.W..O...'], ride + ['..O...W..O..W...']]
    save('vignettes', c, 16)


# ------------------------------------------------------------------ people (16x16)
ANIMATOR = grid("""
................
.....BBBBBB.....
....BBBBBBBB....
....WWWWWWWWWW..
....OOOOOOOO....
....OKKOOKKO....
....OOOOOOOO....
....OWWWWWWO....
....OOWWWWOO....
.....OOOOOO.....
...OWWOOWWOOW...
..OOWWOOWWOOWOO.
..O.WWOOWWOO.O..
....BBBBBBBB....
....OO....OO....
...WWW....WWW...
""")
ANIMATOR_THROW = over(ANIMATOR, {0: '.WOB............', 1: 'WWOBB...........', 2: 'WOOBB...........',
                                 3: '.OBB............', 4: '..O.............', 5: '..O.............',
                                 6: '..OO............', 7: '...O............', 8: '...O............'})
ANIMATOR_STEP = edit(ANIMATOR, {14: '...OO......OO...', 15: '..WWW......WWW..'})

# Walking right; the left-facing pair is mirrored.
TASHA = grid("""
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
TASHA_STEP = edit(TASHA, {15: '.....OOOOOO.....'})
TASHA_ANGRY = over(TASHA, {0: 'W..............W', 1: '.W............W.', 2: 'W..............W',
                           7: '.W............W.', 8: '.WW..........WW.', 9: '..WW........WW..',
                           10: '...WB......BW...'})


# Mrs Eternia, on skis, to the right. Nobody has ever seen her stop.
ETERNIA = grid("""
.....WW.........
....WWWW........
...WWWWWW.......
....WOOOO.......
....WKKOKK......
....OOOOOOO.....
.....OOWO.......
...BBBBBB.......
..BBWBBBBB......
..BBBWBBBOOWWWWW
..BBBBWBBBOO...W
..BBBBBBBB.....W
..KBBBBBBBK.....
....WW..WW......
O...WW..WW....OO
OOOOOOOOOOOOOOO.
""")


def sparse(rows):
    """A 16x16 cell, mostly empty: {row: picture}."""
    return [rows.get(y, '.' * 16) for y in range(16)]


MOUSTACHE = sparse({5: 'WW............WW', 6: '.WWW........WWW.', 7: '..WWWWW..WWWWW..', 8: '....WWWWWWWW....',
                    9: '......W..W......'})
MOUSTACHE_FLAP = sparse({6: '......WWWW......', 7: '..WWWWWWWWWWWW..', 8: '.WWWW......WWWW.', 9: 'WW............WW'})


def people():
    c = sheet('people', 16)
    bare, shrug = c[0], c[1]
    for i in range(4):      # Don Mustachio: the owner, a boater and a moustache
        c[i] = edit(over(c[i], {3: '..W.........W...', 4: '...WWWWWWWWW....'}),
                    {0: '....WWWWWWW.....', 1: '..WWWWWWWWWWW...'})
    for i in (4, 5):        # the tourists: a sun hat...
        c[i] = edit(c[i], {0: '.....OOOOO......', 1: '...OOOOOOOOO....'})
    for i in (6, 7):        # ...a camera...
        c[i] = over(c[i], {9: '.....KKKKK......', 10: '.....KWOWK......', 11: '.....KKKKK......'})
    for i in (8, 9):        # ...a rubber ring
        c[i] = over(c[i], {11: '...OWOWOWOWOW...', 12: '...WOWOWOWOWO...'})
    c[13], c[14], c[16] = ANIMATOR, ANIMATOR_THROW, ANIMATOR_STEP
    c[15] = tourist(c[15])  # Thanos ducking
    assert len(c) == 17
    # 17 Tasha angry, 18-19 walking right, 20-21 left: pairs start on even AF_* numbers
    c += [TASHA_ANGRY, TASHA, TASHA_STEP, mirror(TASHA), mirror(TASHA_STEP)]
    c += [ETERNIA, mirror(ETERNIA)]     # 22-23
    c += [bare, shrug]                  # 24-25 Don Mustachio after the wind has been
    c += [MOUSTACHE, mirror(MOUSTACHE_FLAP)]    # 26-27 what it took, on the wing
    save('people', c, 16)


# ------------------------------------------------------------------ hazard tells (8x8)
def hazards():
    c = sheet('hazards', 8)
    new = {
        # drown: a porthole with a handle / bolted
        4: "..WWWW.. .WBBBBW. WBWBBBBW WBBBBOOW WBBBBOOW WBBBBBBW .WBBBBW. ..WWWW..",
        5: "..WWWW.. .WBBBBW. WBOBBOBW WBBOOBBW WBBOOBBW WBOBBOBW .WBBBBW. ..WWWW..",
        # head: a coconut with finger holes / gone
        6: "B.BBB.BB .BBBBBB. BB.BB.BB .OOOOOO. OOKOKOOO OOOKOOOO OOOOOOOO .OOOOOO.",
        7: "B.BBB.BB .BBBBBB. BB.BB.BB ........ ........ ........ ........ ........",
        # cut: a deckchair, half folded / flat
        8: "O....... WO....W. .WO..WO. ..WOWO.. ...WO... ..W.W... .W...W.. W.....W.",
        9: "........ ........ O....... WO...... .WOOOOO. ..WWWWWW ..W...W. ..W...W.",
        # impale: a massage mat, spines up / down
        10: "........ ........ ........ ........ W.W.W.W. W.W.W.W. BBBBBBBB BBBBBBBB",
        11: "........ ........ ........ ........ ........ ........ BBBBBBBB BBBBBBBB",
        # fire: a sunbed, smoking / cold
        14: ".W...W.. ..W...W. .W...W.. OOOOOOOO O.O.O.O. ........ WWWWWWWW W......W",
        15: "........ ........ ........ BBBBBBBB B.B.B.B. ........ WWWWWWWW W......W",
        # ice: air conditioning with icicles / off
        16: "WWWWWWWW WBBBBBOW WBBBBBBW WWWWWWWW B.B.BB.B B.B..B.B ..B..B.. ........",
        17: "WWWWWWWW WKKKKKKW WKKKKKKW WWWWWWWW ........ ........ ........ ........",
        # poison: a cocktail, boiling / drunk
        18: "..B...B. ....B... WWWWWWW. .WOOOW.. ..WOW... ...W.... ...W.... .WWWWW..",
        19: "........ ........ WWWWWWW. .W...W.. ..W.W... ...W.... ...W.... .WWWWW..",
        # suck: an aeroplane toilet, whistling / lid down
        20: "WWW..B.. WWW.B.B. WWW..B.. WWWWWWW. WWWBBBW. .WWWWW.. ..WWW... ..WWWW..",
        21: "WWW..... WWW..... WWW..... WWWOOOO. WWWWWWW. .WWWWW.. ..WWW... ..WWWW..",
        # catapult: a slide that goes up / flat
        22: "......BW .....BW. ....BW.. ..BBW... BBWWO... WW..O... ....O... ....O...",
        23: "........ ........ ........ BBBBBBBB WWWWWWWW ..O..O.. ..O..O.. ..O..O..",
    }
    for i, t in new.items():
        c[i] = grid(t)
    alibi = [grid("..WWW... .WWWWW.. .WBWWW.. .OOOOO.. ..OOO... ..OOO... ...O.... ........"),
             ['........'] * 8]
    thrown = [grid(t) for t in (
        # beach ball
        "..WWOO.. .WWWOOO. WWWWOOBB WWWWOBBB BBBWWWWW BBOOWWWW .OOOWWW. ..OOWW..",
        "..BBWW.. .BBBWWW. OOBBWWWW OOOBWWWW WWWWOOOO WWWWBOOO .WWWBBO. ..WWBB..",
        # frisbee
        "........ ........ ..OOOO.. OOWWWWOO OOOOOOOO ..OOOO.. ........ ........",
        "........ ........ ........ .OOOOOO. OWWWWWWO .OOOOOO. ........ ........",
        # flip-flop
        "........ ........ .WWWWWW. WWBWWWWW WBWBWWWW .WWWWWW. ........ ........",
        "...WW... ..WBWW.. ..WWBW.. ..WBWW.. ..WWWW.. ..WWWW.. ..WWWW.. ...WW...")]
    # types 0-13 (armed, dealt with), what the entertainers throw, the particles, and what
    # comes loose when the ship rolls; the timeshare's free gift
    barrel = [grid(t) for t in (
        "..OOOO.. .OWOOWO. OOWOOWOO OOWOOWOO OOWOOWOO OOWOOWOO .OWOOWO. ..OOOO..",
        "..OOOO.. .OOOOOO. OWWWWWWO OOOOOOOO OOOOOOOO OWWWWWWO .OOOOOO. ..OOOO..")]
    gift = [grid("..W..W.. ...WW... OOOWWOOO OOOWWOOO WWWWWWWW OOOWWOOO OOOWWOOO OOOWWOOO"),
            grid("........ O..WW..O .O.WW.O. ..OWWO.. WWWWWWWW OOOWWOOO OOOWWOOO OOOWWOOO")]
    # the Pharaoh's traps, long since passed: spikes, a boulder (its top left quarter; the rest
    # is tiles), a blade; and, once read, what it says on them
    passed = grid("OOOOOOOO OKKKKKKO OKWWWWKO OKKWWKKO OKKWWKKO OKKWWKKO OKKKKKKO OOOOOOOO")
    old = []
    for t in (SPIKES, BOULDER[0].replace('K', '.'), "...WW... ...WW... WO.WW.OW WOOWWOOW WWOOOOWW .WWOOWW. ..WWWW.. ........"):
        old += [grid(t), passed]
    snowball = [grid("..WWWW.. .WWWWBW. WWWWWWWW WBWWWWWW WWWWWWBW WWWWWBBW .WWBWWW. ..WWWW.."),
                grid("..WWWW.. .WWBWWW. WWWWWWBW WWWWWWWW WBWWWWWW WBBWWWWW .WWWWBW. ..WWWW..")]
    wire = [grid("...WW... ..WOOW.. .W.WW.W. W..WW..W W..WW..W .W.WW.W. .W.WW.W. ..WWWW.."), ['........'] * 8]
    lava = [grid("..OOOO.. .OOWOOO. OOWWOOOO OOOOOBBO OBOOOBBO OBBOOOOO .OOOOWO. ..OOOO.."),
            grid("..OOOO.. .OBBOOO. OOBBOOWO OOOOOWWO OOOOOOOO OWWOOBOO .OWOOBO. ..OOOO..")]
    save('hazards', c[:26] + alibi + thrown + c[32:] + barrel + gift + old + snowball + wire + lava, 8)


SPIKES = "...W.... ...W...W ..WWW..W ..WBW.WW ..WBW.WB .WWBWWWB .WBBBWBB WWBBBWBB"
BOULDER = ["...OOOOO ..OOOOOW .OOWWOOO OOOWOOOO OOOOOOOO OOOOOBOO OWOOOOOO OWWOOOOO".replace('.', 'K'),
           "OOOOO... OWOOOO.. OOOOOOO. OOOOOOBO OOOOBBOO OOOOOBOO OBOOOOOO OOOOOBBO".replace('.', 'K'),
           "OOOOOOOO OOOOBOOO OOOBBBOO OOOOBOOO BOOOOOOO .BOOOOBB ..BBOOOB ...BBBBB".replace('.', 'K'),
           "OOOOBBOO OOOOOOOB OOOOOOBB OBOOOOBB OBBOOBBB OOOOBBB. OBBBBB.. BBBBB...".replace('.', 'K')]


# The captain, who steers from the bar: white cap, white beard, a glass.
CAPTAIN = grid("""
KKKKKKKKKKKKKKKK
KKKKWWWWWWWWKKKK
KKKWWWWOOWWWWKKK
KKKKBBBBBBBBKKKK
KKKKOOOOOOOOKKKK
KKKKOKKOOKKOKKKK
KKKKOOOOOOOOKKKK
KKKKWWWOOWWWKKKK
KKKKWWWWWWWWKKKK
KKKKKWWWWWWKKKKK
KKKBBBWWWWBBBKKK
KKBBBOBWWBOBBBKK
KKBBBBBBBBBBBBOK
KKBBBOBBBBOBKOOK
KKBBBBBBBBBBKWOW
KKBBBBBBBBBBKKWK
""")


# ------------------------------------------------------------------ tiles (8x8)
def glass(gone):
    """The welcome drink, with `gone` eighths drunk."""
    rows = [list(r) for r in grid("KKKBBBBK KWOOOOWK KWOOOOWK KWOOOOWK KWOOOOWK KWOOOOWK KWOOOOWK KKWWWWKK")]
    for n in range(gone * 3):
        rows[1 + n // 4][2 + n % 4] = 'K'
    return [''.join(r) for r in rows]


def tiles():
    c = sheet('tiles', 8)
    new = {
        11: "KKKKKKKK KKKOOKKK KKOOOOKK KKWWWWKK KOOOOOOK OOOOOOOO KKKKKKKK KKKKKKKK",  # straw hat
        12: "KKKKKKKK KKKBBKKK KKBKKBKK KKBKKBKK KBKKKKBK BBBBBBBB KKKKKKKK KKKKKKKK",  # ... lost
        17: "KKKKKKKK KKKOBKKK KKOOKBKK KKWWKBKK KOOOKKBK OOOOBBBB KKKKKKKK KKKKKKKK",  # ... half
        13: "KKKKKKKK WWWWWWWW WKKKKKKW WKKKKKKW WKKKKKKW WKKKKKKW WWWWWWWW KKKKKKKK",  # no postcard yet
        14: "KKKKKKKK WWWWWWWW WWWWWOOW WKKWWOOW WWWWWWWW WKKKWKKW WWWWWWWW KKKKKKKK",  # sent
        39: "WWWWWWWW KKKKKKKK KOOKOOOK KKKKKKKK KOOOKOOK KKKKKKKK KOKOOKOK WWWWWWWW",  # C departures
        49: "OOWWOOWW OOWWOOWW OOWWOOWW OOWWOOWW OOWWOOWW OOWWOOWW OOWWOOWW OOWWOOWW",  # T deckchair canvas
        51: "KKKKKKKK KWWKKKKK WBBWKKKW BBBBWWWB BBBBBBBB BBWBBBBB BBBBBBWB BBBBBBBB",  # I the sea
        52: "KKKWWKKK KKWKKWKK OOOOOOOO OWOOOOWO OOOOOOOO OWOOOOWO OOOOOOOO KWKKKKWK",  # $ suitcase
        53: "WWWWWWWW WBBBWBBW WWBBWWBW WWWWWWWW WBBBWWBW WBBBWBBW WWWWWWWW KKKKKKKK",  # G travel poster
        54: "KKKKKKKK KKKKKWKK KKKWWWKK WWWWWWKK WWWWWWKK KKKWWWKK KKKKKWKK KKKKKKKK",  # A loudspeaker
        55: "BBKBBKBB BBKBBKBB BBKBBKBB BBKBBKBB WWWWWWWW KKKWKKKK KKKWKKKK KKWWWKKK",  # y seats
        56: "BBKBBKBB BBKBBKBB BBKBBKBB BBKBBKBB WWWWWWWW KKKKWKKK KKKKWKKK KKKWWWKK",  # z
        60: "BBBBBBBB BWOWOWKB BWOWOWOB BKKKKKKB BOWOWOKB BOWOWOKB BKKKKKKB BWOWOWKB",  # F vending machine
        61: "BWOWOWKB BKKKKKKB BBBBBBBB BKKKKKKB BKKKKKKB BBBBBBBB BBBBBBBB KBKKKKBK",  # f
    }
    # 36 + a lifebelt
    new[36] = "KKOOWWKK KOOOWWWK OOKKKKWW OOKKKKWW WWKKKKOO WWKKKKOO KWWWOOOK KKWWOOKK"
    # the escalators are water slides: 45, 46 those that go up, 47, 48 those that go down
    slide = grid("KKKKKKKW KKKKKKWB KKKKKWBB KKKKWBBB KKKWBBBW KKWBBBWK KWBBBWKK WBBBWKKK")
    for s, t in ((47, slide), (48, mirror(slide)), (45, [r.replace('W', 'O') for r in slide]),
                 (46, [r.replace('W', 'O') for r in mirror(slide)])):
        new[s] = ' '.join(t)
    for i, t in new.items():
        c[i] = grid(t)
    for s in range(9):      # 19-27: the dial is a drink
        c[19 + s] = glass(s)
    assert len(c) == 70
    c += [grid(t) for t in (
        "WWWWWWWW KOKKKOKK KKOKKKOK KOKKKOKK WWWWWWWW BKBBBBBB BBBBBKBB KKKKKKKK",      # 70 > belt, right
        "WWWWWWWW KKOKKKOK KOKKKOKK KKOKKKOK WWWWWWWW BKBBBBBB BBBBBKBB KKKKKKKK",      # 71 < belt, left
        "KKKKKKKK KKWWWKKK KWWWWWKK KWBWWWKK KOOOOOKK KKOOOKKK KKKOKKKK KKKKKKKK",      # 72 alibi (HUD)
        "WWWWWWWW WOWWWWOW WWOWWOWW WWWOOWWW WWWOOWWW WWOWWOWW WOWWWWOW WWWWWWWW")]     # 73 bandage
    boat = grid("""WWWWWWWWWWWWWWWW WKKKKKKKKKKKKKKW WKKKKKKKKKKKKKKW WKOOOOOOOOOOOOKW
                   WKKWWWWWWWWWWKKW WKKKWWWWWWWWKKKW WBBBBBBBBBBBBBBW WWWWWWWWWWWWWWWW""")
    c += [grid("KKWWWWKK KWBBBBWK WBWBBBBW WBBBBBBW WBBBBBBW WBBBBBBW KWBBBBWK KKWWWWKK")]      # 74 O porthole: the
    c += [[r[:8] for r in boat], [r[8:] for r in boat]]                                      #   live ones have a handle
    c += [grid("KKKOOKKK KOKOOKOK KKOWWOKK OOWOOWOO OOWOOWOO KKOWWOKK KOKOOKOK KKKOOKKK")]      # 77 @ wheel
    c += [[r[x:x + 8] for r in CAPTAIN[y:y + 8]] for y in (0, 8) for x in (0, 8)]             # 78-81 the captain
    c += [grid(t) for t in (
        "BBBBBBBB BBBBBBBB BWWBBBBB BBBBBBBB BBBBBBBB BBBBBWWB BBBBBBBB BBBBBBBB",      # 82 ~ water
        "WWWWWWWW KKKWKKKK KKKWKKKK WWWWWWWW KKKWKKKK KKKWKKKK KKKWKKKK KKKWKKKK",      # 83 : rail
        "OOKOOOKO OOKOOOKO OOKOOOKO OOKOOOKO OOKOOOKO OOKOOOKO OOKOOOKO OOKOOOKO",      # 84 ! curtain
        "KKWWWWKK KWKKKKWK WKKKKOKW WKKKOKKW WKKOKKKW WKKKKKKW KWKKKKWK KKWWWWKK",      # 85 % dial
        "KKKKKKKK KKKKKKKK WWWWWWWW BBBBBBBB BBBBBBBB WWWWWWWW KKKKKKKK KKKKKKKK",      # 86 - pipe
        "KKWBBWKK KKWBBWKK KKWBBWKK KKWBBWKK KKWBBWKK KKWBBWKK KKWBBWKK KKWBBWKK")]     # 87 | pipe
    bed = grid("""KKKKKKKKKKKKKKKK KKKKKKKKKKKKKKKK WKKKKKKKKKKKKKKK WWKKOOWWOOWWOOKK
                  KWWKOOWWOOWWOOKK KKWWWWWWWWWWWWWW KKKWKKKKKKKKKWKK KKKWKKKKKKKKKWKK""")
    c += [[r[:8] for r in bed], [r[8:] for r in bed]]       # 88-89 { } a sunbed, taken since 1986
    c += [grid(t) for t in (
        "KKKWWKKK KKWWWWKK KWWWWWWK KWBWWWWK KWWWWWWK WWWWWWWW KOOOOOOK KKKKKKKK",      # 90 & a dish
        "KKKKKKKK KKKWWKKK KOOWWOOK OOWWWWOO OOWWWWOO OKKWWKKO KKKWWKKK KKKWWKKK",      # 91 ^ parasol
        "KKKWWKKK KKKWWKKK KKKWWKKK KKKWWKKK KKKWWKKK KKKWWKKK KKKWWKKK KKWWWWKK")]     # 92 , its pole
    c += [grid(t) for t in (
        "KKKKKKKK KWWWWKKK WKKKKWKK WKWWKKWK KWKKKWKK KKWWWKWK KKKWKKKW KKWWKKKK",      # 93 i hieroglyphs
        "KKOOKKKK KOKKOKKK KOKKOKKK KKOOKKKK OOOOOOKK KKOOKKKW KKOOKKWW KKOOKWWW",      # 94 j
        "KOOOOOOK OOKKKKOO OKWWWWKO OKKWWKKO OKKWWKKO OKKWWKKO OOKKKKOO KOOOOOOK",      # 95 a inspected. T.
        "WOOBOOBW WOBOOBOW KWOOOOWK KWWWWWWK KKOOOOKK KKWWWWKK KKBOOBKK KKBOOBKK",      # 96 H column
        "KKBOOBKK KKBOOBKK KKBOOBKK KKBOOBKK KKBOOBKK KKBOOBKK KKBOOBKK KKBOOBKK",      # 97 l
        "KKOOOOKK KOBOOBOK OBOOOOBO OBWKWKBO OOWWWWOO OBOOOOBO OOBWWBOO OWOOOOWO",      # 98 5 a mummy's case
        "OOWWWWOO OBBOOBBO OOOWWOOO OWBBBBWO KOWBBWOK KOBBBBOK KKOWWOKK KKOOOOKK",      # 99 6
        "KKKOKKKK KKOWOKKK KKOWOOKK KOWWWOKK KKOWOKKK KBBBBBKK KKBBBKKK KKKBKKKK",      # 100 7 torch
        "KKKKKKKK KKKOKKKK KKOOBKKO KOOOBBOO OOOOBBBO WWWWWWWW KKKKKKKK KKKKKKKK",      # 101 8 souvenir pyramids
        "KKKKKKKK KKOOKKKK KBOKOKKK KBOOOKKK KKBOOOOO WWWWWWWW KKKKKKKK KKKKKKKK",      # 102 9 ... sphinxes
        "KKOOOOKK KKKOOKKK KOOOOOOK OKBWBWKO OOOOOOOO KOBBBBOK KKOOOOKK KKKOOKKK")]     # 103 0 pot
    c += [grid(SPIKES.replace('.', 'K'))] + [grid(t) for t in BOULDER[1:]]      # 104 Y, 105 Q 106 S 107 _ boulder
    car = grid("""KKKKKKKWWKKKKKKK KKKKKKKWWKKKKKKK KKKKKKWWWWKKKKKK KKWWWWWWWWWWWWKK
                  KOOOOOOOOOOOOOOK OOOOOOOOOOOOOOOO OBBBBWBBBBWBBBBO OBBBWWBBBWWBBBWO
                  OBBWBWBBWBWBBWBO OBWBBWBWBBWBWBBO OBBBBWBBBBWBBBBO OOOOOOOOOOOOOOOO
                  OWWWWWWWWWWWWWWO OOOOOOOOOOOOOOOO KOOOOOOOOOOOOOOK KKKKKKKKKKKKKKKK""")
    c += [grid(t) for t in (
        "WWWWWWWW WWWWWWWW BWWBBWWB BBBBBBBB BBWBBBBB BBBBBBWB BWBBBBBB BBBBBBBB",      # 108 " ice
        "KKKWWKKK KKKWWKKK KKWBBWKK KKBBBBKK KWWBBWWK KBBBBBBK KKWBBWKK KWBBBBWK",      # 109 Λ pine
        "WBBBBBBW KBBBBBBK KWWBBWWK WWBBBBWW BBBBBBBB KKKOOKKK KKKOOKKK KKWOOWKK",      # 110 Π
        "KKKKKKKK KKOOOOKK KKOOOOKK KOOOOOOK KKWKWKKK KKWWOOOK KKWWWWKK KOOOOOOK",      # 111 θ snowman
        "KKWWWOKK KWWKWOKK WWWWWWWK WWWKWWWK WWWWWWWK KWWWWWKK BWWWWWBK KBBBBBKK",      # 112 φ
        "KWKKKKWK KOKKKKOK KOKKKKOK KKOKKOKK KKKOOKKK KKKOOKKK KKOKKOKK KOKKKKOK",      # 113 ψ skis
        "WWWWWWWW BKBBBBKB WWWWWWWW BKKOKKKB WKOOKOKW BKOWOOKB WOOWWOOW BOWWWWOB")]     # 114 σ fireplace
    c += [[r[x:x + 8] for r in car[y:y + 8]] for y in (0, 8) for x in (0, 8)]     # 115-118 Γ Δ Ξ Σ cable car
    c += [grid(t) for t in (
        "KKOKKKKO KOWOKKOW OWWWOOWW WWOWWWWO OOOOOWOO OOBOOOOO OOOOBOOO OBOOOOOO",      # 119 λ lava
        "OOOOOOOO OOBOOOOO OOOOOOBO OOOOOOOO OBOOOOOO OOOOBOOO OOOOOOOO OOOOOOBO",      # 120 μ ... below
        "WWWWWWWW WOWWWWWW WWWWWOWW WWWKWWWW WWWWWWOW WKWWWWWW WWWWOWWW WWOWWWWK",      # 121 Ω cork
        "BKKKKKKB KBKOOKBK KKBOOBKK OOKBBKOO OOKWWKOO KKKWWKKK KKKKKKKK KKKKKKKK",      # 122 ω garland
        "KKKWWKKK KKWKKWKK KKWOKWKK KWKKOKWK KWOOKKWK WKKOOOKW WOOOOOOW WWWWWWWW")]     # 123 δ lava lamp
    save('tiles', c, 8)


# ------------------------------------------------------------------ Lakis (32x32 portrait)
def lakis():
    """The trainee on the phone: a hard hat two sizes too big, wide eyes, a hopeful smile.
    The two frames differ only in the 8x8 mouth at (12,22)."""
    def frame(talking):
        rows = []
        for y in range(32):
            row = ''
            for x in range(32):
                def ell(cx, cy, rx, ry):
                    return ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
                ch = 'B'
                if ell(16, 38, 14, 9) <= 1:                             # shirt and tie
                    ch = 'O' if 14 <= x <= 17 else 'W'
                if ell(6.5, 18, 2.5, 3) <= 1 or ell(25.5, 18, 2.5, 3) <= 1:
                    ch = 'O'                                            # ears
                face = ell(16, 19, 9.5, 11.5)
                if face <= 1:
                    ch = 'K' if face > 0.84 else 'O'
                if face <= 1:
                    for ex in (11.5, 19.5):                             # eyes, wide open
                        e = ell(ex, 15.5, 2.6, 3)
                        if e <= 1:
                            ch = 'W'
                        if ell(ex, 16, 1.1, 1.2) <= 1:
                            ch = 'K'
                    if (x, y) in ((8, 20), (10, 21), (22, 21), (24, 20)):
                        ch = 'K'                                        # freckles
                    if y == 20 and 15 <= x <= 16:
                        ch = 'K'                                        # nose
                if talking:
                    m = ell(15.5, 25.5, 3.4, 3)
                    if m <= 1 and 22 <= y < 30 and 12 <= x < 20:
                        ch = 'W' if y < 25 else 'K'
                elif (y == 25 and 13 <= x <= 18) or (y == 24 and x in (12, 19)):
                    ch = 'K'
                hat = ell(16, 11, 13.5, 10.5)                           # the hat
                if y <= 10 and hat <= 1:
                    ch = 'K' if hat > 0.86 else 'W'
                    if 14 <= x <= 17 and y > 1:
                        ch = 'O'
                if 10 <= y <= 12 and 1 <= x <= 30:
                    ch = 'K' if y == 12 or x in (1, 30) else 'W'
                if 26 <= x <= 29 and 14 <= y <= 27:                     # handset
                    ch = 'W' if x == 27 and 15 < y < 26 else 'K'
                row += ch
            rows.append(row)
        return rows
    save('lakis', [frame(False), frame(True)], 32)


def font():
    save('font', sheet('font', 8), 8)


if __name__ == '__main__':
    for f in (thanos, vignettes, people, hazards, tiles, lakis, font):
        f()
