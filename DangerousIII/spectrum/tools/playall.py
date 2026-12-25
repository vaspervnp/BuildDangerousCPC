#!/usr/bin/env python3
"""Plays the whole game on a Spectrum, from the title to the seven of them in a row: ../cpc/tools/film.py's player.

  tools/playall.py OUT [--48] [--lang en|gr] [--seed N]        after make; writes OUT.events

On a 48K the universes come off the tape. The same seed is the same game as on the CPC, as far as Star Trip.
"""
import argparse
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, '../../cpc/tools'), os.path.join(HERE, '../../common/tools')]
import zxrun                                                                # noqa: E402

TAP = os.path.join(HERE, '../build/rv.tap')

ap = argparse.ArgumentParser()
ap.add_argument('out')
ap.add_argument('--48', dest='is_48', action='store_true')
ap.add_argument('--lang', choices=('en', 'gr'), default='en')
ap.add_argument('--seed', type=int, default=3)
args = ap.parse_args()
args.out, args.seeds, args.hands, args.head = os.path.abspath(args.out), [args.seed] * 8, .8, .8

zxrun.use(TAP, is_48=args.is_48)
zxrun.cpcrun.cpcmedia.Disk = lambda *_: None
import film                                                                 # noqa: E402  (it goes to ../cpc)
os.chdir(os.path.join(HERE, '..'))
film.Screen, film.FRAME_T = zxrun.ZX, zxrun.FRAME_T
f = film.Film(args)
f.c.tape = zxrun.Tape(zxrun.blocks(TAP)[6:])
f.film()
print(f"the end, after {len(f.steps)} turns")
