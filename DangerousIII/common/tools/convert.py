#!/usr/bin/env python3
"""Reverse Dangerous's data -> what the machines read. Relax Dangerous's converter, for rooms of
32x22 cells (they have to fit a Spectrum) and four-ink graphics.

  convert.py tiles    IN.png OUT.bin            8x8 tiles, 16 bytes each (8 lines x 2 bytes)
  convert.py sprites  IN.png OUT.bin [--mirror] 16x16 masked frames, 96 bytes each: 16 lines of
                                                two lots of (mask, a bit a pixel; two bytes of
                                                pixels); --mirror appends every frame flipped
  convert.py raw      IN.png OUT.bin W          pictures W wide side by side, unmasked, each a
                                                line after another
  convert.py universe IN.txt OUT.asm            a stop: its rooms, and how they join
  convert.py text     IN.txt OUT.asm FONT.png [uni]   "ID | English | Greek" lines -> string
                                                tables: everybody's, or (uni) one universe's own
"""
import collections
import os
import subprocess
import sys
import tempfile
import unicodedata
from PIL import Image

# Pen RGB values; must match the ink table in cpc/src/video.asm.
PENS = [(0, 0, 0), (255, 128, 0), (0, 128, 255), (255, 255, 255)]

# Room text legend -> tile id; must match TILE_* in common/rules/tiles.asm.
ROOM_LEGEND = {
    ' ': 0, '.': 1, '=': 2, '#': 3, '[': 4, ']': 5, 'w': 6, 'D': 7, 'd': 8, 'L': 9, 's': 10,
    'X': 15, 'x': 16,                          # (s X x h C V k: letters for a sign, B A T H C V E)
    '*': 28, 'o': 29, 'r': 30,
    'h': 32, 'p': 33, 'b': 34, 'e': 35, '+': 36, 'k': 37, 'K': 38, 'C': 39,
    'g': 40, 'q': 41, 'v': 42,
    '/': 43, '\\': 44,                         # stairs rising right / left
    'u': 45, 'U': 46, 'n': 47, 'N': 48,         # water slides (escalators): up rising right / left, down ...
    'T': 49, 'Z': 50, 'I': 51,                  # title logo: bricks, barrier stripes, girder
    '$': 52, 'G': 53, 'A': 54,                  # suitcase, travel poster, loudspeaker
    'y': 55, 'z': 56, 'P': 57, 'c': 58,         # seats left/right, picture, clock,
    't': 59, 'F': 60, 'f': 61, 'm': 62,         # TV, vending machine top/bottom, bin
    'B': 63, 'E': 64, 'W': 65, 'V': 66,         # bookcase top/bottom, water cooler top/bottom
    'R': 67, 'M': 68, 'J': 69,                  # reception desk left/middle/right
    '>': 70, '<': 71,                           # baggage belts: floor that moves right / left
    '{': 19, '}': 20, '`': 21,                  # a pole, which goes down only; wet paint
    '╟': 76, '╢': 77, '≈': 78,                  # a chimney: down like a pole, up like magic; ice
    '!': 74,                                    # curtain
}

# From here up a tile is the universe's own: its `tiles` line gives each a character. The last twelve
# are the portal's.
UNI_TILES, PORTAL_TILES = 80, 116
PORTAL_W, PORTAL_H = 3, 4
DOOR_TILES, DOOR_W, DOOR_H = 22, 2, 3       # the small ones (DOOR_* in common/rules/tiles.asm)

# In the order they're numbered: universe.0, universe.1... on the disk.
UNIVERSES = ['mansion', 'bc', 'martel', 'what', 'trip', 'skirmish', 'christmas', 'finale', 'ending', 'title',
             'plates', 'cups', 'flight']           # what's between some of them (common/rules/bonus.asm)

# A bonus's own program goes this far into its file (BONUS_CODE in common/rules/bonus.asm).
BONUS_AT = 64

# What somebody does all day (ACTS_* in common/rules/people.asm), and what's special about a universe
# (RULE_*).
ACTS = {'throws': 1, 'talks': 2, 'creeps': 3, 'keen': 4}
RULES = {'dark': 1, 'snap': 2, 'back': 4, 'hit': 8, 'trebles': 16, 'bag': 32, 'miss': 64, 'farce': 128}

# Building palettes: hardware ink for pen 2 (walls, windows... and Thanos's suit).
PALETTES = {'skyblue': 0x57, 'green': 0x56, 'mauve': 0x5D, 'cyan': 0x5B, 'paleblue': 0x5F,
            'magenta': 0x4D, 'sand': 0x5E, 'red': 0x4C, 'teal': 0x46, 'grey': 0x40}
ROOM_W, ROOM_H = 32, 22
HUD_ROWS = 2

# Trap names used in room files; the order is that of trap_types in common/rules/traps.asm.
HAZARD_TYPES = ['electric', 'bite', 'drown', 'head', 'cut', 'impale', 'squash', 'fire', 'ice',
                'poison', 'suck', 'catapult',
                'decoy', 'card', 'letter']      # these aren't: furniture he's taped up, a postcard, a letter
REAL_TRAPS = 12

# Glyph order of assets/gfx/font.png (see FONT in tools/art/gen_placeholder_art.lua).
FONT_CHARS = " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,!?:;-'/ΓΔΘΛΞΠΣΦΨΩ"
# Greek capitals drawn with the Latin glyph of the same shape.
GREEK_AS_LATIN = dict(zip("ΑΒΕΖΗΙΚΜΝΟΡΤΥΧ", "ABEZHIKMNOPTYX"))
TEXT_MAX = 32


def pen_of(rgba):
    r, g, b, a = rgba
    if a < 128:
        return None
    best = min(range(4), key=lambda i: sum((c - p) ** 2 for c, p in zip((r, g, b), PENS[i])))
    if sum((c - p) ** 2 for c, p in zip((r, g, b), PENS[best])) > 3 * 40 ** 2:
        raise ValueError(f"colour {rgba[:3]} is not in the Mode 1 palette")
    return best


def encode_byte(pens):
    """4 pens (left->right) -> Mode 1 byte. Pixel n: bit(7-n)=pen bit0, bit(3-n)=pen bit1."""
    v = 0
    for n, p in enumerate(pens):
        v |= ((p & 1) << (7 - n)) | (((p >> 1) & 1) << (3 - n))
    return v


def load(path):
    return Image.open(path).convert('RGBA')


def convert_tiles(src, dst):
    im = load(src)
    w, h = im.size
    if h != 8 or w % 8:
        sys.exit(f"{src}: tiles sheet must be N*8 x 8, got {w}x{h}")
    out = bytearray()
    for t in range(w // 8):
        for y in range(8):
            for bx in range(2):
                pens = []
                for n in range(4):
                    p = pen_of(im.getpixel((t * 8 + bx * 4 + n, y)))
                    pens.append(0 if p is None else p)
                out.append(encode_byte(pens))
    open(dst, 'wb').write(out)
    print(f"{dst}: {w // 8} tiles, {len(out)} bytes")


def frame_bytes(im, ox, mirror, size=16):
    out = bytearray()
    for y in range(size):
        for cx in range(size // 8):
            pens, mask = [], 0
            for n in range(8):
                x = cx * 8 + n
                if mirror:
                    x = size - 1 - x
                p = pen_of(im.getpixel((ox + x, y)))
                if p is None:
                    mask |= 1 << (7 - n)
                    p = 0
                pens.append(p)
            out += bytes((mask, encode_byte(pens[:4]), encode_byte(pens[4:])))
    return out


def convert_sprites(src, dst, mirror):
    im = load(src)
    w, h = im.size
    if h != 16 or w % 16:
        sys.exit(f"{src}: sprite sheet must be N*16 x 16, got {w}x{h}")
    n = w // 16
    out = bytearray()
    for f in range(n):
        out += frame_bytes(im, f * 16, False)
    if mirror:
        for f in range(n):
            out += frame_bytes(im, f * 16, True)
    open(dst, 'wb').write(out)
    print(f"{dst}: {len(out) // 96} frames, {len(out)} bytes")


def convert_sprites8(src, dst):
    im = load(src)
    w, h = im.size
    if h != 8 or w % 8:
        sys.exit(f"{src}: sprite sheet must be N*8 x 8, got {w}x{h}")
    out = bytearray()
    for f in range(w // 8):
        out += frame_bytes(im, f * 8, False, 8)
    open(dst, 'wb').write(out)
    print(f"{dst}: {w // 8} frames, {len(out)} bytes")


def convert_raw(src, dst, width):
    im = load(src)
    w, h = im.size
    if w % width or width % 4:
        sys.exit(f"{src}: {w} wide isn't so many pictures of {width}, or they aren't whole bytes")
    out = bytearray()
    for left in range(0, w, width):
        for y in range(h):
            for x in range(left, left + width, 4):
                pens = [pen_of(im.getpixel((x + n, y))) for n in range(4)]
                out.append(encode_byte([0 if p is None else p for p in pens]))
    open(dst, 'wb').write(out)
    print(f"{dst}: {w // width} pictures, {len(out)} bytes")


def packed_cells(cells):
    """Room tiles, row by row, packed (ZX0, by rasm), as asm."""
    assert max(cells) < 128, "tile ids must stay below 128 (bit 7 marks hazards in the map)"
    with tempfile.TemporaryDirectory() as d:
        with open(f"{d}/cells", 'wb') as f:
            f.write(bytes(cells))
        with open(f"{d}/pack.asm", 'w') as f:
            f.write(f'        org 0\n        inczx0 "{d}/cells"\n')
        subprocess.run([os.environ.get('RASM', 'rasm'), f"{d}/pack.asm", '-ob', f"{d}/packed"],
                       check=True, stdout=subprocess.DEVNULL)
        return db_lines(open(f"{d}/packed", 'rb').read())


def db_lines(data):
    return ["        db " + ','.join(map(str, data[i:i + 40])) for i in range(0, len(data), 40)]


def room_lines(data, cells):
    """A room's data: the length of what comes before the tiles, that (see load_room), and the
    tiles, packed."""
    return [f"        db {len(data)}"] + db_lines(data) + packed_cells(cells)


def load_room(src, legend=ROOM_LEGEND, people=(), stage=False):
    """Room text -> (grid of chars, tiles row by row, the rest of its data): how many traps and (x, row,
    type, state) for each; how many floors the universe's Thanos may take and (min, max, row) for each;
    how many other people and (kind, min, max, row) for each.

      trap <type> <x> <row>            (row within the room, 0-21)
      local <xmin> <xmax> <feet row>   a floor for the Thanos (1-3 of them; feet 20 on the ground floor)
      <who> <xmin> <xmax> <feet row>   one of the universe's `people` (two of them at the most)
      bambis <xmin> <xmax> <feet row>  the nephew"""
    lines = open(src, encoding='utf-8').read().split('\n')
    lines = [l for l in lines if not l.startswith(';')]
    hazard_lines = [l for l in lines if l.startswith('trap ')]
    local_lines = [l for l in lines if l.startswith('local ')]
    people = list(people) + ['bambis'] if people else people
    people_lines = sorted((l for l in lines if l.split(' ')[0] in people), key=lambda l: l.startswith('bambis'))
    lines = [l for l in lines if not l.startswith(('trap ', 'local ')) and l not in people_lines]
    while lines and lines[-1] == '':
        lines.pop()
    if len(lines) != ROOM_H:
        sys.exit(f"{src}: expected {ROOM_H} rows, got {len(lines)}")
    cells = []
    for y, line in enumerate(lines):
        if len(line) != ROOM_W:
            sys.exit(f"{src}:{y + 1}: expected {ROOM_W} columns, got {len(line)}")
        for x, ch in enumerate(line):
            if ch not in legend:
                sys.exit(f"{src}:{y + 1}:{x + 1}: unknown tile char {ch!r}")
            cells.append(legend[ch])
    out = bytearray()

    # trap <type> <x> <row>
    out.append(len(hazard_lines))
    seen = set()
    for l in hazard_lines:
        parts = l.split()
        if len(parts) != 4 or parts[1] not in HAZARD_TYPES:
            sys.exit(f"{src}: bad trap line {l!r} (types: {', '.join(HAZARD_TYPES)})")
        x, y = int(parts[2]), int(parts[3])
        if not (0 <= x < ROOM_W and 0 <= y < ROOM_H) or (x, y) in seen:
            sys.exit(f"{src}: trap position out of range or duplicated: {l!r}")
        seen.add((x, y))
        out += bytes((x, y + HUD_ROWS, HAZARD_TYPES.index(parts[1]), 0))

    if not (stage or 1 <= len(local_lines) <= 3) or sum(not l.startswith('bambis') for l in people_lines) > 2 \
            or sum(l.startswith('bambis') for l in people_lines) > 1:
        sys.exit(f"{src}: needs one to three `local` floors, and has room for two people, and Bambis")
    out.append(len(local_lines))
    for l in local_lines:
        out += beat(src, lines, l)
    out.append(len(people_lines))
    for l in people_lines:
        out.append(6 if l.startswith('bambis') else 2 + people.index(l.split()[0]))      # KIND_* in common/rules/people.asm
        out += beat(src, lines, l)
    return lines, cells, out


def beat(src, lines, line):
    """<who> <xmin> <xmax> <feet row> -> xmin, xmax, top row: a floor to walk up and down on."""
    try:
        xmin, xmax, feet = (int(v) for v in line.split()[1:])
    except ValueError:
        sys.exit(f"{src}: bad line {line!r} (<who> <xmin> <xmax> <feet row>)")
    if not (0 <= xmin < xmax <= ROOM_W - 2 and 1 <= feet < ROOM_H - 1):
        sys.exit(f"{src}: out of range: {line!r}")
    for x in range(xmin, xmax + 2):
        if lines[feet + 1][x] not in SOLID_CHARS + LADDER_CHARS + '/\\':
            sys.exit(f"{src}: {line!r}: no floor under column {x}")
        if lines[feet][x] in SOLID_CHARS or lines[feet - 1][x] in SOLID_CHARS:
            sys.exit(f"{src}: {line!r}: column {x} is blocked")
    return bytes((xmin, xmax, feet - 1 + HUD_ROWS))


SOLID_CHARS = '=#<>`≈'
LADDER_CHARS = '[]{}╟╢'
STAIR_DX = {'/': 1, '\\': -1}                 # stairs that can cross into the room above
DIRS = ['left', 'right', 'up', 'down']
OPPOSITE = {'left': 'right', 'right': 'left', 'up': 'down', 'down': 'up'}
NO_EXIT = 255


def parse_universe(src):
    """A stop: a dict of rooms (names, in index order), links {room: {dir: room}}, start (room, x,
    screen row), breath, palette, says {room: STRING_ID}, loaded {room: load_room's}.

      room <name> <STRING_ID> [left=<room>] [right=<room>] [up=<room>] [down=<room>]
                             the string is said the first time she walks in
      start <room> <x> <screen row>
      breath <seconds>       how long GP Weird can hold it (48-399)
      palette <name>         wall colour (pen 2): skyblue (default), green, mauve, cyan, paleblue,
                             magenta, sand, red, teal, grey
      music <tune>           from common/assets/music.txt
      stay <seconds>         how long its Thanos stays in a room, and up to five more (2-30)
      people <name>:throws|talks|creeps|keen ...     everybody else, in the order of their pictures (four at the most):
                             in a room, <name> <min> <max> <row>; what they say is the string NAME
      doors <room> <x> <screen row> <room> <x> <screen row>      a pair of small portals, where she
                             stands in them: two cells wide, three high
      rule dark|snap|back|hit|trebles|bag|miss|farce     what's special here (RULE_* in common/rules/universe.asm);
                             as many lines as it takes
      bonus                  as `scenes`, but with a program of its own, BUILD/bonus_<name>.bin; and what `portal` says is
                             only where she's going next: a room, x, y that don't matter
      scenes                 it isn't a universe but the ending: rooms for its scripts, without traps, ways
                             out or anybody in them (common/rules/ending.asm)
      call top|bottom        where the right answer to her mother is (text: CALL_Q1 and nine more lines)
      says <type> <STRING_ID>     what she thinks of a kind of trap here, if it isn't the usual
      tiles <characters>     what the tiles in common/assets/gfx/tiles_<universe>.png are in its rooms
      portal <room> <x> <screen row> <universe>     the way out, where she stands in it, and to where:
                             three cells wide, four high

    Rooms are common/assets/rooms/<name>.txt, beside the universe's own folder."""
    u = dict(rooms=[], links={}, says={}, start=None, breath=300, palette='skyblue', music=None, portal=None, opinions={}, call=None, stay=10, people=[], doors=None, rules=0, scenes=False, bonus=False)
    legend = dict(ROOM_LEGEND)
    for n, line in enumerate(open(src, encoding='utf-8'), 1):
        parts = line.split(';', 1)[0].split()
        if not parts:
            continue
        if parts[0] == 'room' and len(parts) > 2:
            name = parts[1]
            u['rooms'].append(name)
            u['says'][name] = parts[2]
            u['links'][name] = {}
            for kv in parts[3:]:
                k, _, v = kv.partition('=')
                if k not in DIRS or not v:
                    sys.exit(f"{src}:{n}: bad exit {kv!r}")
                u['links'][name][k] = v
        elif parts[0] == 'start' and len(parts) == 4:
            u['start'] = (parts[1], int(parts[2]), int(parts[3]))
        elif parts[0] == 'breath' and len(parts) == 2 and 48 <= int(parts[1]) <= 399:
            u['breath'] = int(parts[1])
        elif parts[0] == 'palette' and len(parts) == 2 and parts[1] in PALETTES:
            u['palette'] = parts[1]
        elif parts[0] == 'music' and len(parts) == 2:
            u['music'] = parts[1]
        elif parts[0] == 'people' and 1 < len(parts) < 6 and all(w.partition(':')[2] in ACTS for w in parts[1:]):
            u['people'] = [tuple(w.split(':')) for w in parts[1:]]
        elif parts[0] == 'doors' and len(parts) == 7:
            u['doors'] = [(parts[k], int(parts[k + 1]), int(parts[k + 2])) for k in (1, 4)]
        elif parts[0] == 'rule' and len(parts) == 2 and parts[1] in RULES:
            u['rules'] |= RULES[parts[1]]
        elif parts == ['scenes']:
            u['scenes'] = True
        elif parts == ['bonus']:
            u['scenes'] = u['bonus'] = True
        elif parts[0] == 'stay' and len(parts) == 2 and 2 <= int(parts[1]) <= 30:
            u['stay'] = int(parts[1])
        elif parts[0] == 'call' and parts[1:] in (['top'], ['bottom']):
            u['call'] = int(parts[1] == 'top')
        elif parts[0] == 'says' and len(parts) == 3 and parts[1] in HAZARD_TYPES:
            u['opinions'][HAZARD_TYPES.index(parts[1])] = parts[2]
        elif parts[0] == 'tiles' and len(parts) == 2:
            for i, ch in enumerate(parts[1]):
                if ch in legend:
                    sys.exit(f"{src}:{n}: {ch!r} is a tile already")
                legend[ch] = UNI_TILES + i
            if UNI_TILES + len(parts[1]) > PORTAL_TILES:
                sys.exit(f"{src}:{n}: {len(parts[1])} tiles, max {PORTAL_TILES - UNI_TILES}")
            u['tiles'] = len(parts[1])
        elif parts[0] == 'portal' and len(parts) == 5 and parts[4] in UNIVERSES:
            u['portal'] = (parts[1], int(parts[2]), int(parts[3]), parts[4])
        else:
            sys.exit(f"{src}:{n}: what is {line.strip()!r}")
    if not u['rooms'] or not u['start'] or u['start'][0] not in u['rooms'] or not u['music'] \
            or (not u['scenes'] and (not u['portal'] or u['portal'][0] not in u['rooms'] or u['call'] is None)):
        sys.exit(f"{src}: needs rooms, music, a call, and start and portal lines naming one of the rooms")
    folder = os.path.join(os.path.dirname(src), '../rooms')
    u['loaded'] = {r: load_room(f"{folder}/{r}.txt", legend, [w for w, _ in u['people']], u['scenes']) for r in u['rooms']}
    check_joins(src, u['links'], u['loaded'])
    count = sum(data[3 + 4 * i] < REAL_TRAPS for _, _, data in u['loaded'].values() for i in range(data[0]))
    if not 4 <= count <= 12 and not (u['scenes'] and not count):
        sys.exit(f"{src}: {count} traps; a stop has 4 to 12")
    stamps = [u['portal'][:3] + (PORTAL_W, PORTAL_H, PORTAL_TILES)] if u['portal'] and not u['bonus'] else []
    stamps += [d + (DOOR_W, DOOR_H, DOOR_TILES) for d in u['doors'] or ()]
    for room, x, y, w, h, tiles in stamps:
        grid, cells, _ = u['loaded'][room]
        top = y + 1 - HUD_ROWS - (h - 1)                # her feet are on row y+1
        if not (0 <= x <= ROOM_W - w and 0 <= top and top + h < ROOM_H
                and all(c in SOLID_CHARS for c in grid[top + h][x:x + w])):
            sys.exit(f"{src}: a portal needs a floor to stand on: {room} {x} {y}")
        for i in range(w * h):
            px, py = x + i % w, top + i // w
            if grid[py][px] in SOLID_CHARS + LADDER_CHARS + '/\\':
                sys.exit(f"{src}: the portal in {room} is on top of {grid[py][px]!r}")
            cells[py * ROOM_W + px] = tiles + i
    return u


def check_joins(src, links, loaded):
    """Rooms side by side must be open and solid at the same rows; a flight of stairs or a ladder
    through a ceiling must carry on through the floor above."""
    for a in links:
        for d, b in links[a].items():
            if b not in links:
                sys.exit(f"{src}: {a} {d}={b}: no such room")
            if links[b].get(OPPOSITE[d]) != a:
                sys.exit(f"{src}: {a} {d}={b} but {b} has no {OPPOSITE[d]}={a}")
            ga, gb = loaded[a][0], loaded[b][0]
            if d == 'right':
                for y in range(ROOM_H):
                    if (ga[y][-1] in SOLID_CHARS) != (gb[y][0] in SOLID_CHARS):
                        sys.exit(f"{src}: {a} right edge and {b} left edge differ at row {y}")
            if d == 'up':
                below = {x for x, c in enumerate(ga[0]) if c in LADDER_CHARS}
                above = {x for x, c in enumerate(gb[-1]) if c in LADDER_CHARS}
                if below != above:
                    sys.exit(f"{src}: ladders through {a}'s ceiling {sorted(below)} and "
                             f"{b}'s floor {sorted(above)} must line up")
                # The last step below is in row 0; the next one is the floor above (row 21) itself,
                # a column along, and from there she's on it.
                flights = 0
                for x, c in enumerate(ga[0]):
                    if c in STAIR_DX:
                        dx = STAIR_DX[c]
                        if not (0 <= x + dx < ROOM_W and gb[-1][x + dx] == c):
                            sys.exit(f"{src}: the flight through {a}'s ceiling at column {x} must carry "
                                     f"on in {b} at row {ROOM_H - 1} column {x + dx}")
                        if not (0 <= x + 2 * dx < ROOM_W and gb[-1][x + 2 * dx] in SOLID_CHARS):
                            sys.exit(f"{src}: {b}: no floor at the top of the flight, column {x + 2 * dx}")
                        flights += 1
                for x, c in enumerate(gb[-1]):
                    if c in STAIR_DX and not (0 <= x - STAIR_DX[c] < ROOM_W and ga[0][x - STAIR_DX[c]] == c):
                        sys.exit(f"{src}: the flight in {b}'s floor at column {x} doesn't come "
                                 f"from {a}'s ceiling")
                if not below and not flights:
                    sys.exit(f"{src}: {a} up={b} needs a ladder or a flight of stairs between them")


def convert_universe(src, dst):
    """-> asm, for a file that's loaded on its own (cpc/tools/packuni.py): how it starts (UH_* in
    common/rules/universe.asm), a record a room (its data, 4 exits, what's said), the rooms."""
    u = parse_universe(src)
    rooms, start, portal = u['rooms'], u['start'], u['portal']
    name = os.path.splitext(os.path.basename(src))[0]
    out = [f"; Generated by common/tools/convert.py from {src}. Do not edit.", "",
           f"        db {UNIVERSES.index(name)}   ; {name}",
           "        dw uni_tune, uni_tiles, uni_text",
           f"        db {rooms.index(portal[0])}, {portal[1]}, {portal[2]}, {UNIVERSES.index(portal[3])}"
           f"   ; the portal: room, x, row, to {portal[3]}" if portal else "        db #ff, 0, 0, 0   ; no way out",
           f"        dw {u['breath']}   ; seconds of breath",
           f"        db #{PALETTES[u['palette']]:02x}   ; pen 2",
           "        dw uni_says, uni_people, uni_thing",
           "        db STR_LOCAL, STR_FIX" if not u['scenes'] else "        db 0, 0",
           "        db " + ', '.join([f"{ACTS[act]}, STR_{who.upper()}" for who, act in u['people']]
                                  + ["0, 0"] * (4 - len(u['people']))) + "   ; the others",
           f"        db STR_CALL_Q1, {u['call']}" if not u['scenes'] else "        db 0, 0",
           f"        dw {50 * u['stay']}   ; the Thanos stays",
           f"        db {u['rules']}   ; what's special",
           "        db " + (', '.join(f"{rooms.index(r)}, {x}, {y}" for r, x, y in u['doors']) if u['doors']
                            else "#ff, 0, 0, #ff, 0, 0") + "   ; small portals",
           f"        db {len(rooms)}, {rooms.index(start[0])}, {start[1]}, {start[2]}   ; rooms, start room, x, row"]
    for i, r in enumerate(rooms):
        ex = [rooms.index(u['links'][r][d]) if d in u['links'][r] else NO_EXIT for d in DIRS]
        out.append(f"        dw uni_room_{i}")
        out.append(f"        db {', '.join(map(str, ex))}, STR_{u['says'][r]}   ; {r}: left right up down")
    if u['bonus']:
        head = 45 + 7 * len(rooms)
        out += [f"        ds {BONUS_AT - head}", f'        incbin "build/bonus_{name}.bin"', "uni_says:"]
    if not u['scenes']:                 # (its scripts are there instead: assets/scenes_<name>.asm)
        out.append("uni_says:")
        out += [f"        db {t}, STR_{sid}   ; {HAZARD_TYPES[t]}" for t, sid in u['opinions'].items()] + ["        db #ff"]
    for i, r in enumerate(rooms):
        _, cells, data = u['loaded'][r]
        out.append(f"uni_room_{i}:   ; {r}")
        out += room_lines(data, cells)
    open(dst, 'w').write('\n'.join(out) + '\n')
    print(f"{dst}: {len(rooms)} rooms")


def encode_text(s, where):
    s = ''.join(c for c in unicodedata.normalize('NFD', s.upper())
                if unicodedata.category(c) != 'Mn')
    codes = []
    for c in s:
        c = GREEK_AS_LATIN.get(c, c)
        if c not in FONT_CHARS:
            sys.exit(f"{where}: no glyph for {c!r}")
        codes.append(FONT_CHARS.index(c))
    if len(codes) > TEXT_MAX:
        sys.exit(f"{where}: {len(codes)} characters, max {TEXT_MAX}")
    return codes


TEXT_UNI = 128                          # string ids from here up are the universe's own


def convert_text(src, dst, font_png, own=False):
    w, _ = Image.open(font_png).size
    if w // 8 != len(FONT_CHARS):
        sys.exit(f"{font_png} has {w // 8} glyphs but FONT_CHARS has {len(FONT_CHARS)}")
    rows = []
    for n, line in enumerate(open(src, encoding='utf-8'), 1):
        line = line.rstrip('\n')
        if not line.strip() or line.lstrip().startswith(';'):
            continue
        parts = [p.strip() for p in line.split('|')]
        if len(parts) != 3:
            sys.exit(f"{src}:{n}: expected 'ID | English | Greek'")
        most = {'CALL_GOOD': 27, 'CALL_BAD': 27}.get(parts[0], 29 if parts[0].startswith('CALL_') else 32) if own else 32
        for p in parts[1:]:
            if len(p) > most:
                sys.exit(f"{src}:{n}: {len(p)} characters, and there's room for {most}: {p!r}")
        rows.append((parts[0], encode_text(parts[1], f"{src}:{n} EN"),
                     encode_text(parts[2], f"{src}:{n} GR")))
    if own:
        ids = [r[0] for r in rows]
        call = ['CALL_' + x for x in ('Q1', 'Q2', 'GOOD', 'BAD', 'YES1', 'YES2', 'NO1', 'NO2', 'NO3', 'NO4')]
        at = ids.index('CALL_Q1') if 'CALL_Q1' in ids else 0
        if not {'EN_HELLO', 'TI_START', 'PL_NAME', 'CU_NAME', 'FL_NAME'} & set(ids) and (ids[at:at + 10] != call or not {'LOCAL', 'FIX'} <= set(ids)):
            sys.exit(f"{src}: needs LOCAL, FIX, and in this order {', '.join(call)}")
    first, prefix = (TEXT_UNI, 'uni_') if own else (0, '')
    head = [f"; Generated by common/tools/convert.py from {src}. Do not edit.", ""]
    out = head if own else head + [
           f"GLYPH_0 equ {FONT_CHARS.index('0')}", f"GLYPH_SLASH equ {FONT_CHARS.index('/')}",
           f"GLYPH_DASH equ {FONT_CHARS.index('-')}", ""]
    if len(rows) > 128:
        sys.exit(f"{src}: {len(rows)} strings, max 128")
    out += [f"STR_{sid} equ {first + i}" for i, (sid, _, _) in enumerate(rows)]
    texts = [r[col] for col in (1, 2) for r in rows]
    raw = sum(len(t) + 3 for t in texts)
    packed, pairs = pack_text(texts)
    if not own:
        out += ["", f"TEXT_MAX equ {TEXT_MAX}", f"TEXT_UNI equ {TEXT_UNI}",
                f"TEXT_GLYPHS equ {len(FONT_CHARS)}   ; codes from here up are pairs"]
    # where get_string starts from: the strings in English, in Greek, and the pairs
    out += ["", f"{prefix}text:", f"        dw {prefix}strings_en, {prefix}strings_gr, {prefix}text_pairs",
            f"{prefix}text_pairs:"] + [f"        db {a},{b}" for a, b in pairs]
    n = len(rows)
    for lang, half in (('en', packed[:n]), ('gr', packed[n:])):
        out.append(f"\n{prefix}strings_{lang}:")
        out += [f"        dw {prefix}str_{lang}_{i}" for i in range(0, n, 16)]
        for i, t in enumerate(half):
            if i % 16 == 0:
                out.append(f"{prefix}str_{lang}_{i}:")
            out.append(f"        db {','.join(map(str, t + [255]))}   ; {rows[i][0]}")
    open(dst, 'w').write('\n'.join(out) + '\n')
    size = sum(len(t) + 1 for t in packed) + 2 * len(pairs) + 4 * ((n + 15) // 16)
    print(f"{dst}: {n} strings, {raw} bytes packed into {size}")


def pack_text(texts):
    """Byte pair encoding: the commonest pair of neighbouring codes becomes a new code, over
    and over, until the codes run out (255 ends a string) or it stops paying.
    Returns (texts in the new codes, [(a, b) for each new code])."""
    texts, pairs = [list(t) for t in texts], []
    while len(FONT_CHARS) + len(pairs) < 255:
        seen = collections.Counter(p for t in texts for p in zip(t, t[1:]))
        pair, n = max(seen.items(), key=lambda kv: (kv[1], kv[0]))
        if n < 4:
            break
        code = len(FONT_CHARS) + len(pairs)
        pairs.append(pair)
        for t in texts:
            i = 0
            while i < len(t) - 1:
                if (t[i], t[i + 1]) == pair:
                    t[i:i + 2] = [code]
                i += 1
    return texts, pairs


def main(argv):
    if len(argv) < 4:
        sys.exit(__doc__)
    cmd, src, dst = argv[1:4]
    if cmd == 'tiles':
        convert_tiles(src, dst)
    elif cmd == 'sprites':
        convert_sprites(src, dst, '--mirror' in argv[4:])
    elif cmd == 'sprites8':
        convert_sprites8(src, dst)
    elif cmd == 'raw' and len(argv) > 4:
        convert_raw(src, dst, int(argv[4]))
    elif cmd == 'universe':
        convert_universe(src, dst)
    elif cmd == 'text' and len(argv) > 4:
        convert_text(src, dst, argv[4], argv[5:] == ['uni'])
    else:
        sys.exit(__doc__)


if __name__ == '__main__':
    main(sys.argv)
