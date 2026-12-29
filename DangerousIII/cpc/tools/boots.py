"""How the other machines look just after they're switched on, for the videos (tools/video.py): a Spectrum 128's own ROMs, run, and
a C64's screen, in the letters from its ROM. Each gives pictures, one a frame: a machine's own screen, and its border's colour."""
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))


def spectrum(frames, typed):
    """The 128's menu, and ENTER on the Tape Loader. (typed isn't: there's nothing to.)"""
    sys.path[:0] = [os.path.join(HERE, '../../spectrum/tools')]
    import z80
    import zxrun
    roms = [open(f'/usr/share/spectrum-roms/128-{n}.rom', 'rb').read() for n in (0, 1)]
    m = z80.Z80Machine()
    m.set_memory_block(0, roms[0])
    banks, at = [bytes(16384)] * 8, dict(bank=0, border=0, key=False, locked=False)

    def out(addr, val):
        if not addr & 1:
            at['border'] = val & 7
        if not addr & 0x8002 and not at['locked']:
            banks[at['bank']] = bytes(m.memory[0xC000:0x10000])
            at['bank'], at['locked'] = val & 7, val >> 5 & 1
            m.set_memory_block(0xC000, banks[at['bank']])
            m.set_memory_block(0, roms[val >> 4 & 1])

    def in_(addr):
        return 0xFF if addr & 1 else 0xBE if at['key'] and not addr >> 14 & 1 else 0xBF     # ENTER
    m.set_output_callback(out)
    m.set_input_callback(in_)

    class Seen(zxrun.ZX):
        def __init__(self):
            self.m = m
    seen = Seen()
    start = 150                                         # (it takes a while to look at its memory)
    for n in range(start + frames):
        at['key'] = 0 <= n - start - frames * 5 // 8 < 6
        left = zxrun.FRAME_T
        while left > 0:
            m.ticks_to_stop = min(left, 1024)
            left -= m.ticks_to_stop
            m.run()
            if left > zxrun.FRAME_T - 2 * 1024 and not at.get('done') == n and m.on_handle_active_int():
                at['done'] = n
        if n >= start:
            yield seen.picture(), zxrun.COLOURS[at['border']]


def c64(frames, typed):
    sys.path[:0] = [os.path.join(HERE, '../../c64/tools')]
    import c64run
    rom = next(d for d in c64run.ROMS if os.path.exists(d + '/chargen-901225-01.bin'))
    font = open(rom + '/chargen-901225-01.bin', 'rb').read()
    blue, light = c64run.COLOURS[6], c64run.COLOURS[14]
    lines = ['', '    **** COMMODORE 64 BASIC V2 ****', '', ' 64K RAM SYSTEM  38911 BASIC BYTES FREE', '', 'READY.']
    for n in range(frames):
        im = Image.new('RGB', (320, 200), blue)
        done = n > frames - 45                          # and then it's looking
        sofar = typed[:max(0, (n - 35) // 6)]
        shown = lines + [sofar]
        if done:
            shown += ['', 'SEARCHING FOR ' + typed.split('"')[1]] + (['LOADING'] if n > frames - 22 else [])
        cells = [(row, col, ord(c) & 63) for row, line in enumerate(shown) for col, c in enumerate(line)]
        if not done and n // 20 % 2 == 0:
            cells.append((len(lines), len(sofar), 0xA0))
        for row, col, code in cells:
            for y in range(8):
                for x in range(8):
                    if font[code * 8 + y] >> (7 - x) & 1:
                        im.putpixel((col * 8 + x, row * 8 + y), light)
        yield im, light
