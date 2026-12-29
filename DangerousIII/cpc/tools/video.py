#!/usr/bin/env python3
"""Cuts a filmed game (tools/film.py) into a video, with Relax Dangerous's tools/video.py, which see.

  tools/video.py [--on cpc|spectrum|c64] <cuts.txt> <run> <sound> <out.mp4>
  tools/video.py [--on ...] <cuts.txt> <run> --sheet <out>

What's different: one list of cuts has both languages. <from> <to> are the steps in <run>.events, not
frames (the .steps file says which is which), and a line that starts with en: or gr: is for that one only
(<run> ends in _en or _gr), and "include <file>" is another list. Everything's where it is from the machine's own directory; <sound> is what makes a
.wav of a .psg. Another machine is switched on another way (tools/boots.py), and a Spectrum's screen is smaller.
"""
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ON = sys.argv[2] if sys.argv[1:2] == ['--on'] else 'cpc'
os.chdir(os.path.join(HERE, '../..', ON))
THEIRS = os.path.join(HERE, '../../../DangerousII/tools')
sys.path[0] = THEIRS
import video                                                                # noqa: E402  (theirs: this one's __main__)

video.HERE = os.path.join(HERE, '../../common/tools')                       # for the letters


def onto(picture, border=(0, 0, 0)):
    """A machine's screen in the middle of the view."""
    size = (256, 192) if ON == 'spectrum' else (320, 200)
    im = video.Image.new('RGB', (video.W, video.H), border)
    im.paste(picture.convert('RGB').resize(size, video.Image.NEAREST), ((video.W - size[0]) // 2, (video.H - size[1]) // 2))
    return im


if ON != 'cpc':
    sys.path.append(HERE)
    import boots
    video.screen = onto
    video.boot = lambda frames, typed: (onto(*got) for got in getattr(boots, ON)(frames, typed))


def lines(path):
    for line in open(path, encoding='utf-8'):
        if line.startswith('include '):
            yield from lines(line.split()[1])
        else:
            yield line


def main(argv):
    if len(argv) != 4:
        sys.exit(__doc__)
    cuts, run, *rest = argv
    lang = run[-2:]
    data = open(run + '.steps', 'rb').read()
    frame = struct.unpack(f'<{len(data) // 4}I', data)
    out = []
    for line in lines(cuts):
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


main(sys.argv[3:] if sys.argv[1:2] == ['--on'] else sys.argv[1:])
