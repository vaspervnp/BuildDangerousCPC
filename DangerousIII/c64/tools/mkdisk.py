#!/usr/bin/env python3
"""The disk, with VICE's c1541.

  mkdisk.py pack BUILD                 BUILD/rv.bin -> BUILD/game.zx0, and where it has to be loaded (BUILD/game_at.s)
  mkdisk.py disk BUILD OUT.d64         the loader, the picture, the game, the universes
"""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.argv, args = [sys.argv[0]], sys.argv[1:]
source = open(os.path.join(HERE, 'packuni.py')).read().rsplit('main(sys.argv)', 1)[0]
packuni = {'__file__': os.path.join(HERE, 'packuni.py'), '__name__': 'packuni'}
exec(compile(source, 'packuni.py', 'exec'), packuni)
GAME, TOP = 0x0800, 0xC000


def main(what, b, *more):
    if what == 'pack':
        packed, ahead = packuni['pack'](f'{b}/rv.bin', f'{b}/game.zx0', f'{b}/pack_game.asm')
        at = TOP - len(packed)
        spare = min(at + i - GAME - n for i, n in ahead[:-1])
        size = os.path.getsize(f'{b}/rv.bin')
        top = int(re.search(r'^VARS_END #(\w+)', open(f'{b}/rv.sym').read(), re.M)[1], 16)        # what src/load.s keeps, and where
        title, mansion = (os.path.getsize(f'{b}/disk/{n}') - 2 for n in (9, 0))
        if title > 2760 or top + 2760 + mansion - 0xE000 > 0xFFFA - 0xFF40:
            sys.exit(f"the title ({title}) and the mansion ({mansion}) don't fit where they're kept, from ${top:04x}")
        if spare < 0:
            sys.exit(f"unpacking the game would run over itself, by {-spare} bytes")
        open(f'{b}/game_at.s', 'w').write(f"GAME_AT = ${at:04x}\n")
        print(f"{b}/game.zx0: {size} bytes in {len(packed)}, from ${at:04x}; {spare} to spare unpacking")
        return
    out = more[0]
    at = int(re.search(r'\$(\w+)', open(f'{b}/game_at.s').read())[1], 16)

    def prg(name, data, where):
        path = f'{b}/{name}.prg'
        open(path, 'wb').write(bytes((where & 255, where >> 8)) + data)
        return path
    files = [('reverse', f'{b}/loader.prg'), ('p', prg('p', open(f'{b}/loading.zx0', 'rb').read(), 0x5800)),
             ('g', prg('g', open(f'{b}/game.zx0', 'rb').read(), at))]
    files += [('0123456789abc'[n], f'{b}/disk/{n}') for n in (9, 0, 1, 10, 2, 3, 11, 4, 5, 12, 6, 7, 8)]
    if os.path.exists(out):
        os.remove(out)
    cmd = ['c1541', '-format', 'dangerous iii,rv', 'd64', out]
    for name, path in files:
        cmd += ['-write', path, name]
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode or 'rror' in r.stdout + r.stderr:
        sys.exit(r.stdout + r.stderr)
    total = sum(os.path.getsize(p) for _, p in files)
    listing = subprocess.run(['c1541', out, '-list'], capture_output=True, text=True).stdout
    print(f"{out}: {total} bytes in {len(files)} files; {listing.strip().splitlines()[-1]}; "
          + ', '.join(f"{n} {os.path.getsize(p)}" for n, p in files[:3]))


main(*args)
