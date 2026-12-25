#!/usr/bin/env python3
"""A picture -> a Spectrum's screen (6912 bytes): the best two colours for every cell, and dither between them.

  mkscr.py IN OUT.scr [--crop x0,y0,x1,y1] [--saturation f] [--contrast f] [--sharpen n] [--strength f] [--preview OUT.png]

IN may be a CPC's Mode 0 screen (.scr, with its inks in the .txt beside it), as ../../assets/revive8b.scr is.
"""
import argparse
import itertools
import os
import sys
from PIL import Image, ImageEnhance, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '../../../DangerousII/tools'))
COLOURS = {b: [tuple((255 if b else 205) * (n >> k & 1) for k in (1, 2, 0)) for n in range(8)] for b in (0, 1)}


def near(a, b):
    """How different two colours look ('redmean')."""
    rm = (a[0] + b[0]) / 2
    dr, dg, db = a[0] - b[0], a[1] - b[1], a[2] - b[2]
    return (2 + rm / 256) * dr * dr + 4 * dg * dg + (2 + (255 - rm) / 256) * db * db


def pair_cost(cell, ink, paper):
    """How far each dot is from the line between the two: what dithering can do about it."""
    d = [i - p for i, p in zip(ink, paper)]
    long = sum(v * v for v in d) or 1
    total = 0
    for c in cell:
        t = max(0, min(1, sum((v - p) * e for v, p, e in zip(c, paper, d)) / long))
        t = 0 if t < .12 else 1 if t > .88 else t
        total += near(c, [p + t * e for p, e in zip(paper, d)]) + 9000 * t * (1 - t) * long / 195075
    return total


def settle(cost, choice, pull):
    """Cells next to each other look better in the same colours, if it costs them little."""
    for _ in range(4):
        for (cx, cy), costs in cost.items():
            near_by = [choice[n] for n in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)) if n in choice]

            def price(q):
                b, p, i = q
                strange = sum((b != nb) + (p not in (np, ni)) + (i not in (np, ni)) for nb, np, ni in near_by)
                return costs[q] + pull * strange
            choice[cx, cy] = min(costs, key=price)


def convert(im, strength, pull=0):
    px = [[list(map(float, im.getpixel((x, y)))) for x in range(256)] for y in range(192)]
    screen, attrs = bytearray(6144), bytearray(768)
    pairs = [(b, i, p) for b in (0, 1) for i, p in itertools.combinations(range(8), 2)]
    choice, cost = {}, {}
    for cy in range(24):
        for cx in range(32):
            cell = [im.getpixel((cx * 8 + x, cy * 8 + y)) for y in range(8) for x in range(8)]
            costs = {q: pair_cost(cell, COLOURS[q[0]][q[2]], COLOURS[q[0]][q[1]]) for q in pairs}
            least = min(costs.values())
            cost[cx, cy] = {q: c for q, c in costs.items() if c < 2.5 * least + 200000}
            choice[cx, cy] = min(costs, key=costs.get)
    if pull:
        settle(cost, choice, pull)
    for (cx, cy), (b, p, i) in choice.items():
        attrs[cy * 32 + cx] = b << 6 | p << 3 | i
    for y in range(192):
        for x in range(256):
            b, p, i = choice[x >> 3, y >> 3]
            c = px[y][x]
            on = near(c, COLOURS[b][i]) < near(c, COLOURS[b][p])
            got = COLOURS[b][i if on else p]
            if on:
                screen[(y & 0xC0) << 5 | (y & 7) << 8 | (y & 0x38) << 2 | x >> 3] |= 128 >> (x & 7)
            for dx, dy, w in ((1, 0, 7), (-1, 1, 3), (0, 1, 5), (1, 1, 1)):
                if 0 <= x + dx < 256 and y + dy < 192:
                    for k in range(3):
                        px[y + dy][x + dx][k] += max(-90, min(90, c[k] - got[k])) * w / 16 * strength
    return bytes(screen + attrs)


def show(scr):
    im = Image.new('RGB', (256, 192))
    for y in range(192):
        for x in range(256):
            a = scr[6144 + (y >> 3) * 32 + (x >> 3)]
            on = scr[(y & 0xC0) << 5 | (y & 7) << 8 | (y & 0x38) << 2 | x >> 3] >> (7 - (x & 7)) & 1
            im.putpixel((x, y), COLOURS[a >> 6 & 1][a & 7 if on else a >> 3 & 7])
    return im


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('src')
    ap.add_argument('dst')
    ap.add_argument('--crop', type=lambda s: tuple(int(v) for v in s.split(',')))
    ap.add_argument('--saturation', type=float, default=1)
    ap.add_argument('--contrast', type=float, default=1)
    ap.add_argument('--sharpen', type=int, default=0)
    ap.add_argument('--strength', type=float, default=.8)
    ap.add_argument('--pull', type=float, default=0, help='how much a cell wants the colours of those next to it')
    ap.add_argument('--preview')
    args = ap.parse_args()
    if args.src.endswith('.scr'):
        import video
        im = video.mode0(args.src).convert('RGB').resize((320, 200), Image.LANCZOS)
    else:
        im = Image.open(args.src).convert('RGB')
    if args.crop:
        im = im.crop(args.crop)
    im = im.resize((256, 192), Image.LANCZOS)
    im = ImageEnhance.Color(im).enhance(args.saturation)
    im = ImageEnhance.Contrast(im).enhance(args.contrast)
    if args.sharpen:
        im = im.filter(ImageFilter.UnsharpMask(1.2, args.sharpen, 2))
    scr = convert(im, args.strength, args.pull)
    open(args.dst, 'wb').write(scr)
    if args.preview:
        show(scr).resize((768, 576), 0).save(args.preview)


main()
