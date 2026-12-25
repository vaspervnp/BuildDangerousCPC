#!/usr/bin/env python3
"""The manuals' screenshots, in both languages: docs/shots.txt -> docs/img/<en|gr>/<name>.png.

  tools/shots.py [name ...]     those only; all of them if none are named

Also docs/img/traps.png, the twelve traps, taped and live, numbered as they are in the manuals.
After make.
"""
import os
import re
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
os.chdir(os.path.join(HERE, '..'))
sys.path.insert(0, os.path.join(HERE, '../../common/tools'))
from convert import UNIVERSES                                               # noqa: E402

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


def traps():
    sheet = Image.open('../common/assets/gfx/traps.png').convert('RGB')
    font = ImageFont.truetype('DejaVuSans-Bold.ttf', 20)
    im = Image.new('RGB', (6 * 150 + 4, 2 * 92), 'black')
    d = ImageDraw.Draw(im)
    for n in range(12):
        x, y = n % 6 * 150 + 8, n // 6 * 92 + 16
        d.text((x - 2, y - 12), str(n + 1), fill='white', font=font)
        for k in (0, 1):
            pic = sheet.crop(((2 * n + k) * 8, 0, (2 * n + k) * 8 + 8, 8)).resize((48, 48), Image.NEAREST)
            im.paste(pic, (x + 26 + k * 56, y + 8))
    im.save('docs/img/traps.png')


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
            os.makedirs(f'docs/img/{lang}', exist_ok=True)
            r = subprocess.run([sys.executable, '../../tools/cpcrun.py', 'build/rv.bin', '--sym', 'build/rv.sym', '--disk', 'build/rv.dsk',
                                '--script', path, '--out', f'docs/img/{lang}'], capture_output=True, text=True)
            if r.returncode:
                failed = True
                print(f'{name} ({lang}): FAILED\n{r.stdout[-300:]}{r.stderr[-300:]}')
            else:
                os.remove(path)
                print(f'{name} ({lang})')
    traps()
    sys.exit(failed)


main(sys.argv[1:])
