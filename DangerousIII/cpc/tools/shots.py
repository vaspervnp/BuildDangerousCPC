#!/usr/bin/env python3
"""The manuals' screenshots, in both languages: docs/shots.txt -> docs/img/<en|gr>/<name>.png.

  tools/shots.py [--spectrum | --c64] [name ...] those only; all of them if none are named

Also docs/img/traps.png, the twelve traps, taped and live, numbered as they are in the manuals.
After make. With --spectrum they're the Spectrum's, by the same script: ../spectrum/docs/img; and with --c64 the C64's.
"""
import os
import re
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
os.chdir(os.path.join(HERE, '..'))
sys.path[:0] = [os.path.join(HERE, '../../common/tools'), os.path.join(HERE, '../../spectrum/tools')]
from convert import UNIVERSES                                               # noqa: E402

SPECTRUM, C64 = '--spectrum' in sys.argv, '--c64' in sys.argv
OUT = '../spectrum/docs/img' if SPECTRUM else '../c64/docs/img' if C64 else 'docs/img'
RUN = ['../spectrum/tools/zxrun.py', '../spectrum/build/rv.bin', '--sym', '../spectrum/build/rv.sym', '--tap', '../spectrum/build/rv.tap'] \
    if SPECTRUM else ['../c64/tools/c64run.py', '../c64/build/rv.bin', '--sym', '../c64/build/rv.sym'] \
    if C64 else ['../../tools/cpcrun.py', 'build/rv.bin', '--sym', 'build/rv.sym', '--disk', 'build/rv.dsk']

WORDS = {'nobody': ['poke people_on 0'],
         'quiet': ['poke calls_on 0', 'poke twists_on 0'],
         'alone': ['poke people_on 0', 'poke calls_on 0', 'poke twists_on 0']}


def script(head, body, lang):
    name, universe, *where = head.split()
    out = [f'poke boot_universe {UNIVERSES.index(universe)}', 'poke glint_on 0', 'run 5']
    greek = ['run 1 lang', 'run 5'] * (lang == 'gr')
    if 'lang' not in body:
        out += greek
    words = [w for line in body for w in WORDS.get(line, [])]
    if where:                           # out of breath is the quickest way to begin there
        out += [f'poke universe+{42 + n} {v}' for n, v in enumerate(where)]
        out += ['pokew breath_left 1', 'until pl_state 2 - 200', 'run 40'] + words + ['run 1 fire', 'run 2']
    else:
        out += words
    for line in body:
        if line == 'lang':
            out += greek
        elif line not in WORDS:
            out.append(line)
    return name, out + [f'shot {name}']


def zx_cell(path, n):
    """The nth 8x8 picture of a file of zxgfx.py's, in its colours."""
    data = open(path, 'rb').read()[17 * n:17 * n + 17]
    pens = [(0, 0, 0), (255, 255, 0), (0, 255, 255), (255, 255, 255)]
    im = Image.new('RGB', (8, 8))
    for y in range(8):
        for x in range(8):
            mask, line = data[2 * y], data[2 * y + 1]
            ink = line >> (7 - x) & 1
            im.putpixel((x, y), pens[data[16] >> (0 if ink else 2) & 3] if not mask >> (7 - x) & 1 else (0, 0, 0))
    return im


def c64_cell(path, n):
    """And of c64gfx.py's."""
    sys.path.append(os.path.join(HERE, '../../c64/tools'))
    from c64run import COLOURS
    data = open(path, 'rb').read()[17 * n:17 * n + 17]
    pens = [0, 7, 14, 1, 10, 9, 8, 5, 12, 2, 14, 4, 11, 3, 6, 15]           # (pen_colours in ../c64/src/video.s)
    im = Image.new('RGB', (8, 8))
    for y in range(8):
        for x in range(8):
            ink = data[8 + y] >> (7 - x) & 1
            if not data[y] >> (7 - x) & 1:
                im.putpixel((x, y), COLOURS[pens[data[16] >> 4 if ink else data[16] & 15]])
    return im


def traps():
    sheet = Image.open('../common/assets/gfx/traps.png').convert('RGB')
    font = ImageFont.truetype('DejaVuSans-Bold.ttf', 20)
    im = Image.new('RGB', (6 * 150 + 4, 2 * 92), 'black')
    d = ImageDraw.Draw(im)
    for n in range(12):
        x, y = n % 6 * 150 + 8, n // 6 * 92 + 16
        d.text((x - 2, y - 12), str(n + 1), fill='white', font=font)
        for k in (0, 1):
            pic = zx_cell('../spectrum/build/traps.bin', 2 * n + k) if SPECTRUM else \
                c64_cell('../c64/build/traps.bin', 2 * n + k) if C64 else sheet.crop(((2 * n + k) * 8, 0, (2 * n + k) * 8 + 8, 8))
            pic = pic.resize((48, 48), Image.NEAREST)
            im.paste(pic, (x + 26 + k * 56, y + 8))
    im.save(f'{OUT}/traps.png')


def main(only):
    text = re.sub(r'\s*;.*', '', open('docs/shots.txt').read())
    failed = False
    for part in re.split(r'^= ', text, flags=re.M)[1:]:
        head, *body = [l.strip() for l in part.splitlines() if l.strip()]
        if only and head.split()[0] not in only:
            continue
        for lang in ('en', 'gr'):
            name, lines = script(head, body, lang)
            path = f'build/shot_{name}.txt'
            open(path, 'w').write('\n'.join(lines) + '\n')
            os.makedirs(f'{OUT}/{lang}', exist_ok=True)
            r = subprocess.run([sys.executable, *RUN, '--script', path, '--out', f'{OUT}/{lang}'], capture_output=True, text=True)
            if r.returncode:
                failed = True
                print(f'{name} ({lang}): FAILED\n{r.stdout[-300:]}{r.stderr[-300:]}')
            else:
                os.remove(path)
                print(f'{name} ({lang})')
                if SPECTRUM:                    # most of the border's nothing
                    shot = f'{OUT}/{lang}/{name}.png'
                    Image.open(shot).crop((48, 32, 592, 448)).save(shot)
    traps()
    sys.exit(failed)


main([a for a in sys.argv[1:] if a not in ('--spectrum', '--c64')])
