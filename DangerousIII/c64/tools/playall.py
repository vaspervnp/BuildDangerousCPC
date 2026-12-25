#!/usr/bin/env python3
"""Plays the whole game on a C64, from the title to the seven of them in a row: ../cpc/tools/film.py's player.

  tools/playall.py OUT [--lang en|gr] [--seed N]        after make; writes OUT.events
"""
import argparse
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, '../../cpc/tools'), os.path.join(HERE, '../../common/tools')]
import c64run                                                               # noqa: E402

ap = argparse.ArgumentParser()
ap.add_argument('out')
ap.add_argument('--lang', choices=('en', 'gr'), default='en')
ap.add_argument('--seed', type=int, default=3)
args = ap.parse_args()
args.out, args.seeds, args.hands, args.head = os.path.abspath(args.out), [args.seed] * 8, .8, .8

c64run.use(disk=os.path.join(HERE, '../build/disk'))
c64run.cpcrun.cpcmedia.Disk = lambda *_: None
import film                                                                 # noqa: E402  (it goes to ../cpc)
os.chdir(os.path.join(HERE, '..'))
film.Screen, film.FRAME_T = c64run.C64, c64run.FRAME_T
f = film.Film(args)
f.c.disk = c64run.Disk()
f.film()
late = sum(t > c64run.FRAME_T for _, t in f.c.busy)
print(f"the end, after {len(f.steps)} turns, {late} of them late; {f.c.t / 985248:.0f} s")
