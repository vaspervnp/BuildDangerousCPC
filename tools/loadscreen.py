#!/usr/bin/env python3
"""Loading screen: a full-colour 16:10 picture -> Amstrad CPC Mode 0 (160x200, 16 inks) or 1 (320x200, 4).

  loadscreen.py IN.png|jpg SCREEN.BIN LOADER.BAS [--preview OUT.png] [--dither ordered|fs]
                [--crop x0,y0,x1,y1] [--inks a,b,...] [--saturation f] [--contrast f]
                [--inks-out INKS.BIN] [--splash NOTE.TXT] [--loader ADDR] [--touchup FILE]
                [--mode 1] [--strength f] [--sharpen n]

Scales to 160x200 (Mode 0 pixels are twice as wide), picks the 16 of the CPC's 27 colours
that fit the picture best (black always kept for pen 0, the border), dithers with
Floyd-Steinberg, and writes the screen as the 16K at #C000 in CPC memory order. LOADER.BAS
is the disk's BD.BAS (ASCII BASIC; RUN"BD finds it before BD.BIN): Mode 0, the inks, load
the picture to #C000 (it appears as it loads, the classic way), then run the game (GAME.BIN).
INKS.BIN is the 16 firmware colours as bytes, for the tape loader (src/tape_loader.asm).
--splash puts a ready-made screen up first (NOTE.TXT's picture: the .scr beside it, with
its 16 inks read off the note's table), for 10 seconds or until Space, then the loading
screen and the game as usual.
--loader leaves the rest to a machine code loader, LOADER.BIN at ADDR (the second game's: a
RUN"GAME that then takes a second to unpack itself would spend it on a blank screen).
--mode 1: twice as sharp, and only four inks, so pick them (--inks). LOADER.BAS then shows the
picture until SPACE: there's no game with one yet.
--touchup changes pixels by hand once the picture is 160x200 (see touchup).
"""
import argparse
from PIL import Image, ImageEnhance, ImageFilter

LEVELS = (0, 128, 255)
# firmware colour n = 9*green + 3*red + blue, each 0/1/2
CPC = [(LEVELS[(n // 3) % 3], LEVELS[n // 9], LEVELS[n % 3]) for n in range(27)]


def dist(a, b):
    """'Redmean' colour distance: cheap, and much closer to the eye than plain RGB."""
    rm = (a[0] + b[0]) / 2
    dr, dg, db = a[0] - b[0], a[1] - b[1], a[2] - b[2]
    return (2 + rm / 256) * dr * dr + 4 * dg * dg + (2 + (255 - rm) / 256) * db * db


def pick_inks(pixels, count=16):
    """Greedily drop the CPC colour whose loss hurts least, until `count` remain."""
    # histogram of the picture snapped to 6 levels per channel, to keep it quick
    hist = {}
    for p in pixels:
        q = tuple(round(c / 51) * 51 for c in p)
        hist[q] = hist.get(q, 0) + 1
    inks = list(range(27))

    def cost(set_):
        return sum(n * min(dist(c, CPC[i]) for i in set_) for c, n in hist.items())
    while len(inks) > count:
        best = None
        for i in inks:
            if i == 0:
                continue                    # keep black
            trial = [j for j in inks if j != i]
            c = cost(trial)
            if best is None or c < best[0]:
                best = (c, i)
        inks.remove(best[1])
    # pen 0 black; the rest darkest to brightest
    inks.sort(key=lambda i: (i != 0, sum(CPC[i])))
    return inks


def dither(img, inks, strength=0.7):
    w, h = img.size
    buf = [[list(img.getpixel((x, y))) for x in range(w)] for y in range(h)]
    pal = [CPC[i] for i in inks]
    out = [[0] * w for _ in range(h)]
    for y in range(h):
        xs = range(w) if y % 2 == 0 else range(w - 1, -1, -1)
        d = 1 if y % 2 == 0 else -1
        for x in xs:
            old = [min(255, max(0, v)) for v in buf[y][x]]
            k = min(range(len(pal)), key=lambda i: dist(old, pal[i]))
            out[y][x] = k
            err = [(o - n) * strength for o, n in zip(old, pal[k])]
            for dx, dy, f in ((d, 0, 7 / 16), (-d, 1, 3 / 16), (0, 1, 5 / 16), (d, 1, 1 / 16)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < w and yy < h:
                    for c in range(3):
                        buf[yy][xx][c] += err[c] * f
    return out


BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def dither_ordered(img, inks, spread=40):
    """4x4 Bayer: a fixed pattern, the regular cross-hatch of classic CPC screens."""
    w, h = img.size
    pal = [CPC[i] for i in inks]
    out = [[0] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            t = (BAYER[y & 3][x & 3] + 0.5) / 16 - 0.5
            p = [v + t * spread for v in img.getpixel((x, y))]
            out[y][x] = min(range(len(pal)), key=lambda i: dist(p, pal[i]))
    return out


def encode1(pens):
    """320x200 pens -> 16384 bytes of Mode 1 screen at #C000."""
    scr = bytearray(16384)
    for y in range(200):
        base = (y >> 3) * 80 + (y & 7) * 2048
        for x in range(320):
            p = pens[y][x]
            scr[base + (x >> 2)] |= ((p & 1) << 7 | (p >> 1) << 3) >> (x & 3)
    return scr


def loader1(inks):
    """A BASIC program that shows a Mode 1 picture by itself."""
    lines = ["10 MODE 1:BORDER 0", "20 " + ":".join(f"INK {p},{c}" for p, c in enumerate(inks)),
             '30 LOAD"SCREEN.BIN",&C000', f"40 IF INKEY({KEY_SPACE})<>0 THEN 40",
             '50 WHILE INKEY$<>"":WEND:MODE 1']
    return ("\r\n".join(lines) + "\r\n").encode('ascii') + b"\x1a"


def encode(pens):
    """160x200 pens -> 16384 bytes of Mode 0 screen at #C000."""
    scr = bytearray(16384)
    for y in range(200):
        base = (y >> 3) * 80 + (y & 7) * 2048
        for bx in range(80):
            p0, p1 = pens[y][bx * 2], pens[y][bx * 2 + 1]
            b = (((p0 >> 0) & 1) << 7 | ((p1 >> 0) & 1) << 6 |
                 ((p0 >> 2) & 1) << 5 | ((p1 >> 2) & 1) << 4 |
                 ((p0 >> 1) & 1) << 3 | ((p1 >> 1) & 1) << 2 |
                 ((p0 >> 3) & 1) << 1 | ((p1 >> 3) & 1) << 0)
            scr[base + bx] = b
    return scr


def touchup(path, pens, inks):
    """Draw over the finished 160x200 pens. Lines (';' comments):
      ink <char> <firmware colour>            what the letters below mean
      swap <x> <y> <w> <h> <char> <char>      in that rectangle, the first colour becomes the second
      bolt <char> <char> x,y x,y ...          a line (two pixels wide) through those points, outlined
      at <x> <y>                              then rows of letters, '.' leaving the picture alone"""
    ink, at = {}, None
    for n, line in enumerate(open(path, encoding='utf-8'), 1):
        parts = line.split(';', 1)[0].split()
        if not parts:
            continue
        if parts[0] == 'ink':
            ink[parts[1]] = inks.index(int(parts[2]))
        elif parts[0] == 'swap':
            x, y, w, h = map(int, parts[1:5])
            for yy in range(y, y + h):
                for xx in range(x, x + w):
                    if pens[yy][xx] == ink[parts[5]]:
                        pens[yy][xx] = ink[parts[6]]
        elif parts[0] == 'bolt':
            pts = [tuple(map(int, p.split(','))) for p in parts[3:]]
            cells = []
            for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
                steps = max(abs(x1 - x0), abs(y1 - y0), 1)
                cells += [(round(x0 + (x1 - x0) * i / steps), round(y0 + (y1 - y0) * i / steps))
                          for i in range(steps + 1)]
            for x, y in cells:
                for dx, dy in ((-1, 0), (2, 0), (0, -1), (0, 1), (1, -1), (1, 1)):
                    pens[y + dy][x + dx] = ink[parts[2]]
            for x, y in cells:
                pens[y][x] = pens[y][x + 1] = ink[parts[1]]
        elif parts[0] == 'at':
            at = [int(parts[1]), int(parts[2])]
        elif at and len(parts) == 1:
            for i, ch in enumerate(parts[0]):
                if ch != '.':
                    pens[at[1]][at[0] + i] = ink[ch]
            at[1] += 1
        else:
            raise SystemExit(f"{path}:{n}: {line.strip()!r}?")


SPLASH_TICKS = 3000         # 10 s: TIME counts in 1/300 s
KEY_SPACE = 47


def splash_inks(note):
    """The firmware ink per pen from a palette note: rows of 'pen firmware &hardware ...'."""
    import re
    rows = {}
    for line in open(note, encoding='utf-8'):
        m = re.match(r"\s*(\d+)\s+(\d+)\s+&([0-9A-Fa-f]{2})\s", line)
        if m:
            rows[int(m[1])] = int(m[2])
    if sorted(rows) != list(range(16)) or not all(0 <= c <= 26 for c in rows.values()):
        raise SystemExit(f"{note}: expected 16 rows 'pen firmware &hw', pens 0-15")
    return [rows[p] for p in range(16)]


def loader(inks, splash=None, mc=None):
    """BD.BAS. With a splash (file name on the disc, its inks): that screen first, held for
    10 s or until Space - counted after its load, as TIME stands still during disc reads -
    then a clear screen in the loading picture's inks."""
    lines = ["10 MODE 0:BORDER 0"]
    if splash:
        name, sinks = splash
        lines += [
            "20 " + ":".join(f"INK {p},{sinks[p]}" for p in range(8)),
            "30 " + ":".join(f"INK {p},{sinks[p]}" for p in range(8, 16)),
            f"40 LOAD\"{name}\",&C000",
            f"50 t=TIME+{SPLASH_TICKS}",
            f"60 IF INKEY({KEY_SPACE})<>0 AND TIME<t THEN 60",
            "70 MODE 0",
        ]
    if mc:
        lines[0] = f"10 MEMORY &{mc - 1:X}:MODE 0:BORDER 0"
        lines += [f"80 LOAD\"LOADER.BIN\",&{mc:X}", f"90 CALL &{mc:X}"]
        return ("\r\n".join(lines) + "\r\n").encode('ascii') + b"\x1a"
    lines += [
        "80 FOR i=0 TO 15:READ c:INK i,c:NEXT",
        "90 LOAD\"SCREEN.BIN\",&C000",
        "100 RUN\"GAME\"",
        "110 DATA " + ",".join(str(i) for i in inks),
    ]
    return ("\r\n".join(lines) + "\r\n").encode('ascii') + b"\x1a"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('src')
    ap.add_argument('screen')
    ap.add_argument('basic')
    ap.add_argument('--preview')
    ap.add_argument('--mode', type=int, choices=(0, 1), default=0)
    ap.add_argument('--strength', type=float, default=0.7, help='of --dither fs')
    ap.add_argument('--sharpen', type=int, default=60)
    ap.add_argument('--dither', choices=('ordered', 'fs'), default='ordered')
    ap.add_argument('--saturation', type=float, default=1.35)
    ap.add_argument('--contrast', type=float, default=1.15)
    ap.add_argument('--crop', help='x0,y0,x1,y1: use this part of the picture (it is then '
                                   'stretched to 16:10, so get close)')
    ap.add_argument('--inks-out', help='also write the 16 inks as bytes here')
    ap.add_argument('--splash', help="a screen to show first: its palette note (NAME.txt, "
                                     "beside NAME.scr, which goes on the disc as NAME.SCR)")
    ap.add_argument('--loader', type=lambda v: int(v, 16), help='the address (hex) of LOADER.BIN, which does the rest')
    ap.add_argument('--touchup', help='changes made by hand to the finished picture')
    ap.add_argument('--inks', help='the 16 firmware colours to use (comma-separated), '
                                   'instead of picking them; 0 first')
    args = ap.parse_args()
    width, count = ((160, 16), (320, 4))[args.mode]
    im = Image.open(args.src).convert('RGB')
    if args.crop:
        im = im.crop(tuple(int(v) for v in args.crop.split(',')))
    w, h = im.size
    if abs(w / h - 1.6) > 0.1:
        raise SystemExit(f"{args.src}: {w}x{h} is too far from 16:10 to stretch; --crop it")
    half = im.resize((width, 200), Image.LANCZOS)     # Mode 0: half the width, same height
    # the CPC's inks are saturated: lift a dark, hazy picture towards them
    half = ImageEnhance.Color(half).enhance(args.saturation)
    half = ImageEnhance.Contrast(half).enhance(args.contrast)
    half = half.filter(ImageFilter.UnsharpMask(radius=1, percent=args.sharpen, threshold=2))
    if args.inks:
        inks = [int(v) for v in args.inks.split(',')]
        if len(inks) != count or inks[0] != 0 or len(set(inks)) != count or not all(0 <= i < 27 for i in inks):
            raise SystemExit(f"--inks: {count} different colours 0-26, black (0) first")
    else:
        inks = pick_inks([half.getpixel((x, y)) for y in range(200) for x in range(width)], count)
    pens = dither_ordered(half, inks) if args.dither == 'ordered' else dither(half, inks, args.strength)
    if args.touchup:
        touchup(args.touchup, pens, inks)
    open(args.screen, 'wb').write((encode, encode1)[args.mode](pens))
    splash = None
    if args.splash:
        import os
        name = os.path.splitext(os.path.basename(args.splash))[0].upper() + '.SCR'
        splash = (name, splash_inks(args.splash))
    open(args.basic, 'wb').write(loader1(inks) if args.mode and not args.loader else loader(inks, splash, args.loader))
    if args.inks_out:
        open(args.inks_out, 'wb').write(bytes(inks))
    if args.preview:
        pv = Image.new('RGB', (640, 400))
        for y in range(200):
            for x in range(width):
                c = CPC[inks[pens[y][x]]]
                for dx in range(640 // width):
                    pv.putpixel((x * (640 // width) + dx, y * 2), c)
                    pv.putpixel((x * (640 // width) + dx, y * 2 + 1), c)
        pv.save(args.preview)
    print(f"{args.screen}: Mode {args.mode}, inks {inks}")


if __name__ == '__main__':
    main()
