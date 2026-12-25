#!/usr/bin/env python3
"""Cuts a filmed game (tools/film.py) into a video, with Relax Dangerous's tools/video.py, which see.

  tools/video.py <cuts.txt> <run> <ay> <out.mp4>
  tools/video.py <cuts.txt> <run> --sheet <out>

What's different: one list of cuts does for both languages. <from> <to> are the steps in <run>.events, not
frames (the .steps file says which is which), and a line that starts with en: or gr: is for that one only
(<run> ends in _en or _gr).
"""
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
os.chdir(os.path.join(HERE, '..'))
THEIRS = os.path.join(HERE, '../../../DangerousII/tools')
sys.path[0] = THEIRS
import video                                                                # noqa: E402  (theirs: this one's __main__)

video.HERE = os.path.join(HERE, '../../common/tools')                       # for the letters


def main(argv):
    if len(argv) != 4:
        sys.exit(__doc__)
    cuts, run, *rest = argv
    lang = run[-2:]
    data = open(run + '.steps', 'rb').read()
    frame = struct.unpack(f'<{len(data) // 4}I', data)
    out = []
    for line in open(cuts, encoding='utf-8'):
        if line[:3] in ('en:', 'gr:'):
            if line[:2] != lang:
                continue
            line = line[3:].lstrip()
        parts = line.split()
        if len(parts) > 1 and parts[0].rstrip('~').isdigit():
            a, b = parts[:2]
            line = ' '.join(str(frame[int(p.rstrip('~'))]) + '~' * p.count('~') for p in (a, b)) + '\n'
        out.append(line)
    mine = f'{run}.cuts'
    open(mine, 'w', encoding='utf-8').write(''.join(out))
    video.main([mine, run, *rest])


main(sys.argv[1:])
