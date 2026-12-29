#!/usr/bin/env python3
"""Looks for what's worth seeing in a filmed game (tools/film.py's .events), for a video's list of cuts (tools/video.py).

  tools/moments.py <moments.txt> <run.events> [en|gr]     (or the run ends in _en or _gr)

Prints the cuts, and on stderr what it didn't find. A moment is a universe, an ID of common/assets/text, and how many steps
before and after it starts to be said; ID#2 for the second time, >name and <name for when something in the .events goes from
nothing to something and back. Said more than once, it's the one that stays on longest. Cuts that meet are one.
"""
import glob
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '../../common/tools'))
from convert import FONT_CHARS, encode_text                                 # noqa: E402

SHORTEST = 25                   # said for less, and it can't be read


def texts(col):
    out = {}
    for f in glob.glob(os.path.join(HERE, '../../common/assets/text/*.txt')):
        for line in open(f, encoding='utf-8'):
            p = [q.strip() for q in line.split('|')]
            if len(p) == 3 and not line.startswith(';'):
                out[os.path.basename(f)[:-4], p[0]] = ''.join(FONT_CHARS[c] for c in encode_text(p[col], f)).strip()
    return out


def events(path):
    """[(step, universe, caption or None, what)]"""
    for line in open(path, encoding='utf-8'):
        step, where, what = line.rstrip('\n').split(' ', 2)
        said = what[1:].rstrip('"').split('~')[0].strip() if what[0] == '"' else None
        yield int(step), where, said, what


def main(moments, run, lang=None):
    lang = lang or re.search(r'_(en|gr)', os.path.basename(run))[1]
    says, film, cuts = texts(1 if lang == 'en' else 2), list(events(run)), []
    captions = [(s, u, c) for s, u, c, _ in film if c]
    for line in open(moments, encoding='utf-8'):
        line, _, note = line.partition(';')
        if not line.strip():
            continue
        where, what, before, after = line.split()
        name, _, nth = what.partition('#')
        if name[0] in '<>':
            want = rf'{name[1:]} ' + (r'0 -> [1-9]' if name[0] == '>' else r'[1-9]\d* -> 0')
            found = [(0, s) for s, u, _, w in film if u == where and re.match(want, w)]
        else:
            text = says.get((where, name)) or next(t for (_, k), t in says.items() if k == name)
            found = [((captions + [(s + 999, '', '')])[n + 1][0] - s, s) for n, (s, u, c) in enumerate(captions) if u == where and c == text]
            found = [f for f in found if f[0] >= SHORTEST or nth]
        if not found:
            print(f'{where} {what}: no', file=sys.stderr)
            continue
        at = found[int(nth) - 1][1] if nth else max(found, key=lambda f: (min(f[0], int(after)), -f[1]))[1]
        cuts.append([at - int(before), at + int(after), where, note.strip()])
    cuts.sort()
    out = []
    for c in cuts:
        if out and c[0] < out[-1][1] + 15 and c[2] == out[-1][2] and c[3]:
            out[-1][1] = max(c[1], out[-1][1])
            out[-1][3] += '; ' + c[3]
        else:
            out.append(c)
    last = None
    for a, b, where, note in out:
        if where != last:
            print(f'\n; {where}')
            last = where
        print(f'{a} {b}'.ljust(24) + (f'; {note}' if note else ''))
    print(f'{len(out)} cuts, {sum(b - a for a, b, *_ in out) / 50:.0f} s', file=sys.stderr)


if __name__ == '__main__':
    if len(sys.argv) not in (3, 4):
        sys.exit(__doc__)
    main(*sys.argv[1:])
