#!/usr/bin/env python3
"""Paints the loading picture, assets/gfx/loadscreen.png (1280x800; `make loadart`, needs
pycairo): sunset at the Grand Volcano, the Unsinkable II going down by the bow, Tasha watching
Thanos, and Thanos not looking at the toaster. Mostly in the CPC's own colours, with thick
outlines: ../tools/loadscreen.py makes it 160x200.
"""
import math
import os
import random

import cairo

W, H = 1280, 800
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'gfx', 'loadscreen.png')

BLACK, WHITE, GREY = (0, 0, 0), (1, 1, 1), (.5, .5, .5)
YELLOW, ORANGE, RED, DARKRED = (1, 1, 0), (1, .5, 0), (1, 0, 0), (.5, 0, 0)
PINK, MAGENTA = (1, .5, .5), (.5, 0, .5)
NAVY, BLUE, SKY, CYAN = (0, 0, .5), (0, 0, 1), (0, .5, 1), (0, 1, 1)
GREEN, OLIVE, SAND = (0, .5, 0), (.5, .5, 0), (1, 1, .5)

surface = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H)
c = cairo.Context(surface)
c.set_line_join(cairo.LINE_JOIN_ROUND)
c.set_line_cap(cairo.LINE_CAP_ROUND)


def curve(pts, closed=True, k=.5):
    """A smooth path through the points (Catmull-Rom)."""
    n = len(pts)

    def p(i):
        return pts[i % n] if closed else pts[max(0, min(n - 1, i))]
    c.new_path()
    c.move_to(*pts[0])
    for i in range(n if closed else n - 1):
        a, b, d, e = p(i - 1), p(i), p(i + 1), p(i + 2)
        c.curve_to(b[0] + (d[0] - a[0]) * k / 3, b[1] + (d[1] - a[1]) * k / 3,
                   d[0] - (e[0] - b[0]) * k / 3, d[1] - (e[1] - b[1]) * k / 3, *d)
    if closed:
        c.close_path()


def poly(pts):
    c.new_path()
    for x in pts:
        c.line_to(*x)
    c.close_path()


def ink(fill=None, line=BLACK, width=9):
    if fill:
        c.set_source_rgb(*fill)
        c.fill_preserve()
    if line:
        c.set_source_rgb(*line)
        c.set_line_width(width)
        c.stroke()
    c.new_path()


def blob(pts, fill, line=BLACK, width=9):
    curve(pts, k=1)
    ink(fill, line, width)


def shape(pts, fill, line=BLACK, width=9):
    poly(pts)
    ink(fill, line, width)


def stroke(pts, line=BLACK, width=9):
    curve(pts, closed=False, k=1)
    ink(None, line, width)


def oval(x, y, rx, ry, fill, line=BLACK, width=9, turn=0):
    c.save()
    c.translate(x, y)
    c.rotate(turn)
    c.scale(rx, ry)
    c.new_path()
    c.arc(0, 0, 1, 0, 2 * math.pi)
    c.restore()
    ink(fill, line, width)


def inside(pts, smooth=True):
    """Clip to a shape, until c.restore()."""
    c.save()
    curve(pts, k=1) if smooth else poly(pts)
    c.clip()


def text_path(s, x, y, height, width, font='DejaVu Sans'):
    """The outline of s, its capitals `height` high and the whole `width` wide, from x,y (top left)."""
    c.select_font_face(font, cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    c.set_font_size(200)
    e = c.text_extents(s)
    c.save()
    c.translate(x, y)
    c.scale(width / e.width, height / e.height)
    c.translate(-e.x_bearing, -e.y_bearing)
    c.new_path()
    c.text_path(s)
    c.restore()


def star(x, y, r, fill, line=None, width=5, points=5, inner=.45, turn=-math.pi / 2):
    poly([(x + (r if i % 2 == 0 else r * inner) * math.cos(turn + i * math.pi / points),
           y + (r if i % 2 == 0 else r * inner) * math.sin(turn + i * math.pi / points))
          for i in range(2 * points)])
    ink(fill, line, width)


def flower(x, y, r, petal, heart):
    for i in range(5):
        a = -math.pi / 2 + i * 2 * math.pi / 5
        oval(x + r * .6 * math.cos(a), y + r * .6 * math.sin(a), r * .5, r * .5, petal, None)
    oval(x, y, r * .32, r * .32, heart, None)


# ------------------------------------------------------------------ sky, sea, sand
HORIZON, SHORE = 445, 610


def backdrop():
    g = cairo.LinearGradient(0, 0, 0, HORIZON)
    for at, col in ((0, NAVY), (.30, NAVY), (.62, MAGENTA), (.80, PINK), (.92, ORANGE), (1, YELLOW)):
        g.add_color_stop_rgb(at, *col)
    c.set_source(g)
    c.paint()
    r = random.Random(3)
    for _ in range(26):
        x, y = r.randrange(20, W), r.randrange(8, 170)
        c.rectangle(x // 8 * 8, y // 4 * 4, 8, 4)
        ink(WHITE, None)
    oval(700, HORIZON, 105, 125, YELLOW, None)
    oval(700, HORIZON, 78, 95, SAND, None)
    c.rectangle(0, HORIZON, W, H)
    ink(BLUE, None)
    c.rectangle(0, HORIZON + 60, W, H)
    ink(SKY, None)
    for y in range(HORIZON + 6, SHORE, 16):                 # the sun on the water
        w = 105 - (y - HORIZON) * .45 + r.randrange(-18, 18)
        c.rectangle(700 - w, y, 2 * w, 8)
        ink(YELLOW if y < HORIZON + 70 else SAND, None)
    for _ in range(26):
        x, y = r.randrange(0, W), r.randrange(HORIZON + 20, SHORE)
        c.rectangle(x, y // 4 * 4, r.choice((32, 48, 64)), 4)
        ink(CYAN, None)
    blob([(-60, SHORE + 20), (300, SHORE - 2), (560, SHORE + 22), (820, SHORE + 2), (1100, SHORE + 20), (1360, SHORE),
          (1360, 900), (-60, 900)], WHITE, None)
    blob([(-60, SHORE + 38), (300, SHORE + 18), (560, SHORE + 42), (820, SHORE + 22), (1100, SHORE + 40),
          (1360, SHORE + 20), (1360, 900), (-60, 900)], SAND, None)
    for _ in range(60):
        x, y = r.randrange(0, W), r.randrange(SHORE + 55, H)
        c.rectangle(x // 8 * 8, y // 4 * 4, 16, 4)
        ink(ORANGE if r.random() < .5 else OLIVE, None)


# ------------------------------------------------------------------ the Grand Volcano, corked
def volcano():
    left, right = 800, 1330
    cone = [(left, HORIZON + 14), (860, 400), (925, 300), (965, 205), (1125, 205), (1180, 300), (1265, 400),
            (right, HORIZON + 14)]
    inside(cone, False)
    c.set_source_rgb(*DARKRED)
    c.paint()
    shape([(1060, 190), (1400, 190), (1400, 480), (1140, 480)], BLACK, None)         # its dark side
    shape([(1060, 190), (1120, 330), (1105, 360), (1150, 480), (1010, 480), (1010, 190)], DARKRED, None)
    for pts, col in (([(990, 190), (985, 260), (955, 320), (965, 372), (940, 480)], RED),
                     ([(1085, 190), (1090, 250), (1125, 300), (1120, 350), (1150, 410)], RED),
                     ([(1035, 190), (1040, 245), (1025, 285)], RED),
                     ([(990, 190), (985, 260), (955, 320), (965, 365)], YELLOW),
                     ([(1085, 190), (1090, 250), (1122, 300)], YELLOW)):
        stroke(pts, col, 30 if col == RED else 10)
    c.restore()
    poly(cone)
    ink(None, BLACK, 9)
    star(895, 400, 30, YELLOW, BLACK, 6)                                            # its reviews
    oval(1045, 206, 86, 24, ORANGE, BLACK, 9)
    oval(1045, 206, 62, 13, YELLOW, None)
    # steam
    for x, y, rad in ((950, 168, 30), (925, 130, 24), (1150, 160, 32), (1180, 118, 26), (1160, 80, 18), (944, 92, 17)):
        oval(x, y, rad, rad * .85, GREY, None)
        oval(x - 5, y - 6, rad * .65, rad * .5, WHITE, None)
    # the cork
    shape([(992, 116), (1098, 116), (1084, 216), (1006, 216)], SAND, BLACK, 10)
    shape([(1060, 120), (1094, 120), (1082, 212), (1056, 212)], ORANGE, None)
    blob([(966, 108), (970, 76), (1000, 56), (1045, 50), (1090, 56), (1120, 76), (1124, 108), (1090, 120), (1045, 122), (1000, 120)],
         SAND, BLACK, 10)
    for x, y in ((992, 84), (1048, 68), (1080, 88), (1024, 100), (1012, 140), (1032, 176), (1016, 196)):
        c.rectangle(x, y, 16, 8)
        ink(OLIVE, None)
    # the wire that's supposed to hold it
    stroke([(1045, 50), (1000, 84), (986, 122), (972, 196)], GREY, 8)
    stroke([(1045, 50), (1090, 84), (1104, 122), (1118, 196)], GREY, 8)


# ------------------------------------------------------------------ the Unsinkable II
def ship():
    c.save()
    c.translate(545, 462)
    c.rotate(math.radians(13))
    shape([(-40, -120), (4, -120), (4, -70), (-40, -70)], ORANGE, BLACK, 8)
    c.rectangle(-40, -106, 44, 14)
    ink(WHITE, None)
    shape([(-92, -78), (66, -78), (80, -46), (-100, -46)], WHITE, BLACK, 8)
    for x in range(-80, 60, 32):
        c.rectangle(x, -68, 16, 10)
        ink(BLUE, None)
    shape([(-140, -46), (136, -46), (100, 24), (-112, 24)], WHITE, BLACK, 8)
    c.rectangle(-118, -8, 226, 14)
    ink(RED, None)
    for x in range(-104, 100, 40):
        oval(x, -26, 8, 7, BLUE, None)
    c.restore()
    c.rectangle(400, 482, 290, HORIZON + 60 - 482)      # the waterline
    ink(BLUE, None)
    for x in (430, 480, 540, 610, 660):
        oval(x, 484, 26, 7, WHITE, None)


# ------------------------------------------------------------------ the paddling pool, with the toaster he swore on
def pool():
    x, y = 720, 712
    oval(x, y + 14, 170, 62, RED, BLACK, 9)
    oval(x, y, 170, 58, WHITE, BLACK, 9)
    oval(x, y - 2, 138, 40, SKY, BLACK, 7)
    for dx, dy in ((-90, 6), (50, 18), (80, -12)):
        c.rectangle(x + dx, y + dy, 40, 5)
        ink(CYAN, None)
    # sparks
    for bolt in ([(-60, -46), (-120, -80), (-100, -84), (-160, -128), (-84, -104), (-104, -98), (-48, -64)],
                 [(52, -50), (104, -96), (88, -100), (134, -150), (66, -114), (84, -108), (38, -72)],
                 [(-10, -120), (-30, -156), (-12, -154), (-18, -206), (20, -146), (4, -146), (14, -120)]):
        shape([(x + a, y + b) for a, b in bolt], CYAN, NAVY, 7)
    # the toaster
    for dx in (-44, 10):
        blob([(x + dx, y - 70), (x + dx - 3, y - 116), (x + dx + 17, y - 124), (x + dx + 37, y - 116), (x + dx + 34, y - 70)], ORANGE,
             BLACK, 8)
    shape([(x - 68, y + 2), (x - 68, y - 74), (x - 52, y - 92), (x + 52, y - 92), (x + 68, y - 74), (x + 68, y + 2)], GREY, BLACK, 10)
    shape([(x - 58, y - 8), (x - 58, y - 72), (x - 48, y - 82), (x - 12, y - 82), (x - 28, y - 8)], WHITE, None)
    c.rectangle(x + 36, y - 64, 14, 34)
    ink(BLACK, None)
    stroke([(x - 100, y), (x - 40, y + 14), (x + 30, y + 2), (x + 100, y + 8)], WHITE, 6)
    stroke([(x + 60, y - 14), (x + 118, y + 10), (x + 180, y - 20), (x + 240, y + 30)], BLACK, 8)     # its lead


# ------------------------------------------------------------------ Tasha
def tasha():
    x, y = 1085, 560
    # the dress
    dress = [(x - 150, 830), (x - 128, 720), (x - 90, 672), (x, 655), (x + 92, 672), (x + 135, 720), (x + 160, 830)]
    inside(dress)
    c.set_source_rgb(*MAGENTA)
    c.paint()
    for i in range(-3, 4):
        for j in range(5):
            oval(x + i * 56 + (28 if j % 2 else 0), 676 + j * 36, 11, 9, WHITE, None)
    c.restore()
    curve(dress, k=1)
    ink(None, BLACK, 10)
    shape([(x - 26, 620), (x + 30, 620), (x + 34, 668), (x, 690), (x - 32, 668)], SKIN2, BLACK, 8)
    # hair, a great deal of it
    for dx, dy, r in ((-96, 10, 58), (-104, -52, 60), (-62, -112, 64), (10, -134, 66), (78, -106, 62), (108, -46, 60),
                      (98, 14, 56)):
        oval(x + dx, y + dy, r, r * .92, ORANGE, BLACK, 10)
    for dx, dy, r in ((-96, 10, 54), (-104, -52, 56), (-62, -112, 60), (10, -134, 62), (78, -106, 58), (108, -46, 56),
                      (98, 14, 52), (0, -40, 110)):
        oval(x + dx, y + dy, r, r * .92, ORANGE, None)
    for dx, dy in ((-100, -60), (-60, -130), (20, -152), (90, -110), (116, -30), (-108, 16)):
        stroke([(x + dx - 18, y + dy + 8), (x + dx, y + dy - 10), (x + dx + 18, y + dy + 4)], RED, 8)
    # face
    blob([(x - 78, y - 30), (x - 72, y - 76), (x, y - 92), (x + 70, y - 76), (x + 76, y - 30), (x + 58, y + 46), (x - 2, y + 84),
          (x - 60, y + 46)], SKIN2, BLACK, 9)
    # sunglasses, down her nose, and the eyes over them
    for s in (-1, 1):
        oval(x - 12 + s * 36, y - 34, 26, 16, WHITE, BLACK, 6)
        oval(x - 24 + s * 36, y - 34, 10, 12, BLACK, None)
        stroke([(x - 12 + s * 62, y - 66 + (0 if s < 0 else -4)), (x - 12 + s * 36, y - 62), (x - 12 + s * 10, y - 52)], BLACK, 10)
    shape([(x - 92, y - 22), (x - 14, y - 16), (x - 22, y + 18), (x - 76, y + 18)], BLACK, None)
    shape([(x - 8, y - 16), (x + 72, y - 22), (x + 58, y + 18), (x + 2, y + 18)], BLACK, None)
    shape([(x - 78, y - 12), (x - 52, y - 10), (x - 66, y + 6)], SKY, None)
    shape([(x + 8, y - 10), (x + 34, y - 11), (x + 18, y + 6)], SKY, None)
    stroke([(x - 88, y - 18), (x + 72, y - 18)], BLACK, 9)
    # a mouth that knows
    stroke([(x - 34, y + 50), (x - 8, y + 42), (x + 24, y + 48)], RED, 11)
    # arms crossed
    blob([(x - 150, 760), (x - 120, 732), (x - 20, 752), (x + 92, 740), (x + 120, 758), (x + 100, 784), (x - 20, 794), (x - 130, 796)],
         SKIN2, BLACK, 9)
    blob([(x + 148, 746), (x + 110, 730), (x - 40, 776), (x - 96, 762), (x - 104, 786), (x - 60, 806), (x + 60, 812), (x + 150, 800)],
         SKIN2, BLACK, 9)


SKIN = (1, .55, .45)
SKIN2 = (1, .88, .72)


# ------------------------------------------------------------------ Thanos
def thanos():
    c.save()
    c.translate(0, 52)
    x = 270
    # the shirt
    shirt = [(-20, 840), (10, 710), (70, 642), (170, 606), (270, 620), (370, 606), (460, 640), (515, 710), (545, 840)]
    inside(shirt)
    c.set_source_rgb(*BLUE)
    c.paint()
    for fx, fy, r, p in ((60, 720, 40, WHITE), (150, 672, 34, ORANGE), (140, 770, 42, YELLOW), (398, 664, 36, WHITE),
                         (470, 730, 40, ORANGE), (382, 764, 40, YELLOW), (40, 800, 30, ORANGE), (236, 800, 34, WHITE),
                         (226, 720, 26, ORANGE), (520, 800, 32, WHITE)):
        flower(fx, fy, r, p, RED if p != ORANGE else YELLOW)
    c.restore()
    curve(shirt, k=1)
    ink(None, BLACK, 11)
    # neck and collar
    shape([(x - 58, 560), (x + 58, 560), (x + 62, 632), (x, 700), (x - 62, 632)], SKIN, BLACK, 9)
    shape([(x - 62, 600), (x - 4, 688), (x - 52, 726), (x - 118, 640)], SKY, BLACK, 10)
    shape([(x + 62, 600), (x + 4, 688), (x + 52, 726), (x + 118, 640)], SKY, BLACK, 10)
    stroke([(x, 700), (x, 830)], BLACK, 9)
    # ears and head
    oval(x - 112, 478, 24, 36, SKIN, BLACK, 9)
    oval(x + 112, 478, 24, 36, SKIN, BLACK, 9)
    blob([(x - 108, 410), (x - 112, 500), (x - 92, 568), (x - 46, 618), (x, 628), (x + 46, 618), (x + 92, 568), (x + 112, 500),
          (x + 108, 410), (x, 390)], SKIN, BLACK, 10)
    # hair at the sides
    for s in (-1, 1):
        shape([(x + s * 112, 408), (x + s * 92, 408), (x + s * 100, 452), (x + s * 112, 458)], OLIVE, None)
    # bags, then eyes: half shut
    for s in (-1, 1):
        ex = x + s * 50
        stroke([(ex - 32, 508), (ex, 522), (ex + 32, 508)], (.7, .35, .2), 8)
        oval(ex, 484, 34, 23, WHITE, BLACK, 7)
        oval(ex + 12, 490, 10, 12, BLACK, None)
        c.save()
        c.rectangle(ex - 46, 450, 92, 34)
        c.clip()
        oval(ex, 484, 34, 23, SKIN, BLACK, 7)
        c.restore()
        stroke([(ex - 36, 484), (ex + 36, 484)], BLACK, 9)
        stroke([(ex - s * 30, 440), (ex + s * 38, 458)], OLIVE, 15)
    # the nose, with sun cream
    stroke([(x - 10, 486), (x - 26, 546), (x + 4, 556), (x + 22, 548)], BLACK, 8)
    blob([(x - 16, 516), (x - 22, 544), (x + 2, 550), (x + 22, 542), (x + 14, 514)], WHITE, None)
    # the mouth: not a holiday mouth
    stroke([(x - 50, 590), (x - 40, 584), (x + 40, 584), (x + 50, 590)], BLACK, 9)
    # the hat. It's a hat.
    blob([(x - 122, 412), (x - 118, 340), (x - 76, 280), (x, 258), (x + 76, 280), (x + 118, 340), (x + 122, 412)], WHITE, BLACK, 11)
    inside([(x - 122, 412), (x - 118, 340), (x - 76, 280), (x, 258), (x + 76, 280), (x + 118, 340), (x + 122, 412)])
    shape([(x + 56, 250), (x + 150, 250), (x + 150, 420), (x + 78, 420), (x + 84, 340)], GREY, None)
    c.restore()
    for dx in (-34, 34):
        stroke([(x + dx * 1.25, 390), (x + dx, 320), (x + dx * .7, 276)], BLACK, 7)
    blob([(x - 150, 422), (x - 132, 396), (x, 384), (x + 132, 396), (x + 152, 424), (x + 100, 420), (x, 412), (x - 100, 420)], WHITE,
         BLACK, 11)
    # the arm, and a coconut with an umbrella in it
    blob([(392, 840), (410, 760), (470, 730), (520, 760), (535, 840)], BLUE, BLACK, 10)
    cx, cy = 470, 668
    stroke([(cx + 24, cy - 40), (cx + 44, cy - 130)], RED, 14)
    stroke([(cx - 18, cy - 40), (cx - 34, cy - 122)], OLIVE, 8)
    shape([(cx - 112, cy - 96), (cx - 84, cy - 138), (cx - 36, cy - 152), (cx + 14, cy - 130), (cx + 32, cy - 84)], PINK, BLACK, 8)
    shape([(cx - 70, cy - 92), (cx - 36, cy - 152), (cx - 8, cy - 88)], YELLOW, None)
    oval(cx, cy + 14, 78, 72, (.5, .25, 0), BLACK, 10)
    oval(cx, cy - 34, 56, 20, WHITE, BLACK, 8)
    for dx, dy in ((-44, 10), (40, 0), (-30, 40), (48, 38)):
        stroke([(cx + dx, cy + dy), (cx + dx + 8, cy + dy + 12)], BLACK, 6)
    # fingers
    for i in range(4):
        fy = cy + 8 + i * 25
        blob([(cx - 92, fy - 10), (cx - 40, fy - 14), (cx - 22, fy), (cx - 40, fy + 14), (cx - 92, fy + 12)], SKIN, BLACK, 8)
    blob([(cx - 100, cy + 2), (cx - 82, cy + 50), (cx - 84, cy + 108), (cx - 118, cy + 108),
          (cx - 122, cy + 40)], SKIN, BLACK, 8)
    c.restore()


# ------------------------------------------------------------------ the title
def title():
    # DANGEROUS, on the first game's tape
    c.rectangle(-10, 196, 660, 124)
    ink(BLACK, BLACK, 8)
    for y in (200, 300):
        c.save()
        c.rectangle(-10, y, 660, 16)
        c.clip()
        for x in range(-40, 700, 64):
            shape([(x, y + 16), (x + 16, y), (x + 48, y), (x + 32, y + 16)], YELLOW, None)
        c.restore()
    text_path('DANGEROUS', 24, 226, 64, 600)
    ink(YELLOW, None)
    # RELAX, in deckchair canvas
    x0, y0, h, w = 40, 34, 136, 560
    text_path('RELAX', x0 + 8, y0 + 10, h, w)
    ink(BLACK, BLACK, 26)
    text_path('RELAX', x0, y0, h, w)
    ink(BLACK, BLACK, 24)
    c.save()
    text_path('RELAX', x0, y0, h, w)
    c.clip()
    for i, x in enumerate(range(x0 - 8, x0 + w + 40, 32)):
        c.rectangle(x, 0, 32, 200)
        ink(RED if i % 2 else WHITE, None)
    c.restore()


backdrop()
volcano()
ship()
pool()
tasha()
title()
thanos()
surface.write_to_png(OUT)
print(OUT)
