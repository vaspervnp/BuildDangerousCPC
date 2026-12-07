#!/usr/bin/env python3
"""Cuts a recorded game (tools/play.py) into a video: 1920x1080, 50 frames a second.

  video.py <cuts.txt> <run> <ay> <out.mp4>    <run>: what play.py wrote; <ay>: tools/ay.c, compiled
  video.py <cuts.txt> <run> --sheet <out>     just look: out-1.png..., a frame every second

The cuts, a line each (a ';' with a space before it starts a comment):
  boot <seconds> <what's typed>           a CPC 6128, just switched on
  picture <image> <seconds>               a whole CPC screen (a Mode 0 .scr, its inks in a .txt beside it)
  <from> <to>                             those frames of the run
  text <seconds> <line> | <line> ...      in the game's letters
Every cut fades in and out, quickly; <from>~ doesn't fade in, <to>~ doesn't fade out, for cuts
that follow on from each other; <to>~~ takes two seconds about it.
"""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from cpcgfx import FONT_CHARS, GREEK_AS_LATIN                               # noqa: E402
sys.path.append(os.path.join(HERE, '../../tools'))
from loadscreen import CPC as COLOURS, splash_inks                          # noqa: E402
from PIL import Image, ImageDraw                                            # noqa: E402

W, H, SCALE, FPS = 384, 216, 5, 50
RATE, SPF = 48000, 960          # sound: samples a second, samples a frame
FADE, LONG = 7, 100             # frames
PENS = {'white': (255, 255, 255), 'orange': (255, 128, 0)}
ROM = '/snap/caprice32/current/usr/bin/rom/cpc6128.rom'


def screen(picture, border=(0, 0, 0)):
    im = Image.new('RGB', (W, H), border)
    im.paste(picture.convert('RGB').resize((320, 200), Image.NEAREST), (32, 8))
    return im


def mode0(path):
    if not path.endswith('.scr'):
        return Image.open(path)
    inks = [COLOURS[i] for i in splash_inks(path[:-3] + 'txt')]
    data = open(path, 'rb').read()[-16384:]
    im = Image.new('RGB', (160, 200))
    for y in range(200):
        for x in range(80):
            b = data[(y & 7) * 0x800 + (y >> 3) * 80 + x]
            for n in (0, 1):
                b1 = b << n
                pen = (b1 >> 7 & 1) | (b1 >> 3 & 1) << 1 | (b1 >> 5 & 1) << 2 | (b1 >> 1 & 1) << 3
                im.putpixel((x * 2 + n, y), inks[pen])
    return im


def boot(frames, typed):
    """The CPC 6128's own start-up screen, in its own letters, and somebody typing."""
    font = open(ROM, 'rb').read()[0x3800:0x4000]
    lines = ['', ' Amstrad 128K Microcomputer  (v3)', '', ' \xa41985 Amstrad Consumer Electronics plc',
             '           and Locomotive Software Ltd.', '', ' BASIC 1.1', '', 'Ready']
    blue, yellow = (0, 0, 128), (255, 255, 0)

    def draw(im, text, row):
        for col, c in enumerate(text):
            for y in range(8):
                for x in range(8):
                    if font[ord(c) * 8 + y] >> (7 - x) & 1:
                        im.putpixel((col * 8 + x, row * 8 + y), yellow)
    for n in range(frames):
        im = Image.new('RGB', (320, 200), blue)
        for row, line in enumerate(lines):
            draw(im, line, row)
        done = n > frames - 25
        sofar = typed[:max(0, (n - 45) // 7)]
        draw(im, sofar + ('' if done else '\x8f'), len(lines))
        yield screen(im, blue)


def words(frames, lines):
    sheet = Image.open(os.path.join(HERE, '../assets/gfx/font.png')).split()[-1]
    im = Image.new('RGB', (W, H))
    top = (H - 16 * len(lines)) // 2
    for row, line in enumerate(lines):
        line = line.strip()
        colour = PENS['white' if row else 'orange']
        for col, c in enumerate(line):
            if c == ' ':
                continue
            n = FONT_CHARS.index(GREEK_AS_LATIN.get(c, c))
            x = (W - 8 * len(line)) // 2 + 8 * col
            im.paste(colour, (x, top + 16 * row), sheet.crop((n * 8, 0, n * 8 + 8, 8)))
    for _ in range(frames):
        yield im


def run_frames(run, first, count):
    ff = subprocess.Popen(['ffmpeg', '-loglevel', 'error', '-ss', f'{first / FPS - .005:.3f}', '-i', run + '.mkv',
                           '-frames:v', str(count), '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'],
                          stdout=subprocess.PIPE)
    for _ in range(count):
        yield Image.frombytes('RGB', (W, H), ff.stdout.read(W * H * 3))
    ff.wait()


def parse(path):
    """[(how many frames, what makes them, first frame in the run or None, fade in, fade out)]"""
    cuts = []
    for raw in open(path, encoding='utf-8'):
        line = re.sub(r'(^|\s+);.*', '', raw).strip()
        if not line:
            continue
        kind, *rest = line.split()
        fade_in = fade_out = FADE
        first = None
        if kind in ('boot', 'text'):
            n = round(float(rest[0]) * FPS)
            what = line.split(None, 2)[2]
            frames = (boot, (n, what)) if kind == 'boot' else (words, (n, what.split('|')))
        elif kind == 'picture':
            n = round(float(rest[1]) * FPS)
            frames = (still, (rest[0], n))
        else:
            a, b = kind, rest[0]
            if a.endswith('~'):
                fade_in = 0
            if b.endswith('~'):
                fade_out = LONG if b.endswith('~~') else 0
            first = int(a.strip('~'))
            n = int(b.strip('~')) - first
            if n < 2 * FADE:
                sys.exit(f'{path}: {line}: too short')
            frames = None
        cuts.append((n, frames, first, fade_in, fade_out))
    return cuts


def still(path, n):
    im = screen(mode0(path))
    for _ in range(n):
        yield im


def picture(cut, run):
    n, frames, first, fade_in, fade_out = cut
    source = run_frames(run, first, n) if frames is None else frames[0](*frames[1])
    for i, im in enumerate(source):
        level = min(1, (i + 1) / (fade_in + 1), (n - i) / (fade_out + 1))
        yield im if level >= 1 else im.point(lambda v: int(v * level))


def sound(cut, wav):
    n, _, first, fade_in, fade_out = cut
    if first is None:
        return bytes(n * SPF * 2)
    secs = n / FPS
    af = [f'aresample={RATE}']
    if fade_in:
        af.append(f'afade=t=in:d={fade_in / FPS}')
    if fade_out:
        af.append(f'afade=t=out:st={secs - fade_out / FPS}:d={fade_out / FPS}')
    got = subprocess.run(['ffmpeg', '-loglevel', 'error', '-ss', str(first / FPS), '-t', str(secs), '-i', wav,
                          '-af', ','.join(af), '-f', 's16le', '-ac', '1', '-'], capture_output=True, check=True).stdout
    return got[:n * SPF * 2].ljust(n * SPF * 2, b'\0')


def sheets(cuts, run, out):
    thumbs, at = [], 0
    for cut in cuts:
        for i, im in enumerate(picture(cut, run)):
            if (at + i) % FPS == FPS // 2:
                im = im.copy()
                d = ImageDraw.Draw(im)
                label = f"{(at + i) // FPS // 60}:{(at + i) // FPS % 60:02d}"
                if cut[2] is not None:
                    label += f"  {cut[2] + i}"
                d.rectangle((0, 206, 110, 216), fill=(0, 0, 0))
                d.text((2, 205), label, fill=(255, 255, 0))
                thumbs.append(im)
        at += cut[0]
    for page in range(0, len(thumbs), 20):
        sheet = Image.new('RGB', (W * 5 + 20, H * 4 + 15), (90, 90, 90))
        for k, im in enumerate(thumbs[page:page + 20]):
            sheet.paste(im, (k % 5 * (W + 5), k // 5 * (H + 5)))
        sheet.save(f'{out}-{page // 20 + 1:02d}.png')


def main(argv):
    if len(argv) != 4:
        sys.exit(__doc__)
    cuts, run = parse(argv[0]), argv[1]
    total = sum(c[0] for c in cuts)
    print(f"{len(cuts)} cuts, {total // FPS // 60}:{total / FPS % 60:05.2f}")
    if argv[2] == '--sheet':
        return sheets(cuts, run, argv[3])
    ay, out = os.path.abspath(argv[2]), argv[3]
    wav, track = out + '.run.wav', out + '.wav'
    with open(wav, 'wb') as f:
        subprocess.run([ay, run + '.psg'], stdout=f, check=True)
    with open(track, 'wb') as f:
        for c in cuts:
            f.write(sound(c, wav))
    os.remove(wav)
    ff = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}',
                           '-r', str(FPS), '-i', '-', '-f', 's16le', '-ar', str(RATE), '-ac', '1', '-i', track,
                           '-vf', f'scale={W * SCALE}:{H * SCALE}:flags=neighbor:out_color_matrix=bt709',
                           '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709',
                           '-c:v', 'libx264', '-preset', 'medium', '-crf', '17', '-pix_fmt', 'yuv420p',
                           '-af', 'lowpass=f=11000,volume=10dB,alimiter=limit=0.8:level=0', '-c:a', 'aac', '-b:a', '160k', '-ac', '2',
                           '-movflags', '+faststart', out], stdin=subprocess.PIPE)
    for c in cuts:
        for im in picture(c, run):
            ff.stdin.write(im.tobytes())
    ff.stdin.close()
    if ff.wait():
        sys.exit('ffmpeg failed')
    os.remove(track)
    print(out)


if __name__ == '__main__':
    main(sys.argv[1:])
