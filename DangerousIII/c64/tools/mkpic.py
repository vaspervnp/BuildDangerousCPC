#!/usr/bin/env python3
"""A picture -> a C64's, in fat dots (160x200): in every cell black and the best three others, and dither between them.

  mkpic.py IN OUT.bin [--crop x0,y0,x1,y1] [--saturation f] [--contrast f] [--sharpen n] [--strength f] [--preview OUT.png]

OUT.bin: 1024 bytes for the screen, 1024 for the colour memory, 8000 of dots. IN may be a CPC's Mode 0 screen (.scr, with its
inks in the .txt beside it), as ../../assets/revive8b.scr is.
"""
import argparse
import os
import sys
from PIL import Image, ImageEnhance, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, '../../../DangerousII/tools'), HERE]
from c64run import COLOURS                                                  # noqa: E402


def near(a, b):
    """How different two colours look ('redmean')."""
    rm = (a[0] + b[0]) / 2
    dr, dg, db = a[0] - b[0], a[1] - b[1], a[2] - b[2]
    return (2 + rm / 256) * dr * dr + 4 * dg * dg + (2 + (255 - rm) / 256) * db * db


def diffuse(im, allowed, strength):
    """-> which colour each dot is, out of what allowed(x, y) says."""
    px = [[list(map(float, im.getpixel((x, y)))) for x in range(160)] for y in range(200)]
    out = [[0] * 160 for _ in range(200)]
    for y in range(200):
        way = 1 if y & 1 else -1                                    # there and back, or there'd be worms
        for x in range(160)[::way]:
            c = px[y][x]
            n = min(allowed(x, y), key=lambda q: near(c, COLOURS[q]))
            out[y][x] = n
            for dx, dy, w in ((way, 0, 7), (-way, 1, 3), (0, 1, 5), (way, 1, 1)):
                if 0 <= x + dx < 160 and y + dy < 200:
                    for k in range(3):
                        px[y + dy][x + dx][k] += max(-80, min(80, c[k] - COLOURS[n][k])) * w / 16 * strength
    return out


def convert(im, strength):
    free = diffuse(im, lambda x, y: range(16), strength)
    sets = {}
    for cy in range(25):
        for cx in range(40):
            dots = [free[cy * 8 + y][cx * 4 + x] for y in range(8) for x in range(4)]
            real = [im.getpixel((cx * 4 + x, cy * 8 + y)) for y in range(8) for x in range(4)]
            have = [0]
            for _ in range(3):                                      # whichever helps most: with what it'd be dithered in, and as it is
                def bad(q):
                    s = have + [q]
                    return sum(min(near(COLOURS[d], COLOURS[i]) for i in s) for d in dots) + \
                        sum(min(near(r, COLOURS[i]) for i in s) for r in real) * .5
                have.append(min(range(1, 16), key=bad))
            sets[cx, cy] = have
    return diffuse(im, lambda x, y: sets[x >> 2, y >> 3], strength), sets


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('src')
    ap.add_argument('dst')
    ap.add_argument('--crop', type=lambda s: tuple(int(v) for v in s.split(',')))
    ap.add_argument('--saturation', type=float, default=1)
    ap.add_argument('--contrast', type=float, default=1)
    ap.add_argument('--sharpen', type=int, default=0)
    ap.add_argument('--strength', type=float, default=.8)
    ap.add_argument('--preview')
    args = ap.parse_args()
    if args.src.endswith('.scr'):
        import video
        im = video.mode0(args.src).convert('RGB').resize((320, 200), Image.LANCZOS)
    else:
        im = Image.open(args.src).convert('RGB')
    if args.crop:
        im = im.crop(args.crop)
    im = im.resize((160, 200), Image.LANCZOS)
    im = ImageEnhance.Color(im).enhance(args.saturation)
    im = ImageEnhance.Contrast(im).enhance(args.contrast)
    if args.sharpen:
        im = im.filter(ImageFilter.UnsharpMask(1.2, args.sharpen, 2))
    dots, sets = convert(im, args.strength)
    screen, colour, bitmap = bytearray(1024), bytearray(1024), bytearray(8000)
    for (cx, cy), (_, a, b, c) in sets.items():
        screen[cy * 40 + cx], colour[cy * 40 + cx] = a << 4 | b, c
        for y in range(8):
            row = 0
            for x in range(4):
                row = row << 2 | [0, a, b, c].index(dots[cy * 8 + y][cx * 4 + x])
            bitmap[cy * 320 + cx * 8 + y] = row
    open(args.dst, 'wb').write(screen + colour + bitmap)
    if args.preview:
        o = Image.new('RGB', (160, 200))
        for y in range(200):
            for x in range(160):
                o.putpixel((x, y), COLOURS[dots[y][x]])
        o.resize((960, 600), 0).save(args.preview)


main()
