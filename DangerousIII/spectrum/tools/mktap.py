#!/usr/bin/env python3
"""The tape: as .tap, and as .tzx, which says how long to wait between one block and the next.

  mktap.py OUT.tap OUT.tzx NAME LOADER.BIN SCREEN.SCR GAME.BIN UNIVERSE...

A BASIC program that loads the loader (src/loader.asm) and runs it; and then blocks without headers, each with
a first byte that says what it is: 1 the picture, 2 the game, #10 + n universe n (as its own first byte says).
"""
import struct
import sys

LOADER_ADDR = 0x6000


def block(flag, data):
    body = bytes([flag]) + data
    parity = 0
    for b in body:
        parity ^= b
    return body + bytes([parity])


def header(kind, name, length, a, b):
    return block(0, bytes([kind]) + name.encode('ascii').ljust(10)[:10] + struct.pack('<HHH', length, a, b))



def basic():
    """10 BORDER 0: PAPER 0: INK 0: CLEAR 24575: LOAD ""CODE: RANDOMIZE USR 24576"""
    val = lambda n: b'\xb0"' + str(n).encode() + b'"'                       # VAL "n"
    line = (b'\xe7' + val(0) + b':\xda' + val(0) + b':\xd9' + val(0) + b':\xfd' + val(LOADER_ADDR - 1)
            + b':\xef""\xaf:\xf9\xc0' + val(LOADER_ADDR) + b'\r')
    return struct.pack('>H', 10) + struct.pack('<H', len(line)) + line


def main(argv):
    if len(argv) < 8:
        sys.exit(__doc__)
    tap, tzx, name, *files = argv[1:]
    loader, screen, game, *unis = [open(f, 'rb').read() for f in files]
    assert len(screen) == 6912
    prog = basic()
    blocks = [(header(0, name, len(prog), 10, len(prog)), 1000), (block(0xFF, prog), 1000),
              (header(3, name, len(loader), LOADER_ADDR, 0x8000), 1000), (block(0xFF, loader), 1500),
              (block(1, screen), 1000), (block(2, game), 4000)]
    blocks += [(block(0x10 + u[0], u), 3000) for u in unis]
    with open(tap, 'wb') as f:
        for b, _ in blocks:
            f.write(struct.pack('<H', len(b)) + b)
    with open(tzx, 'wb') as f:
        f.write(b'ZXTape!\x1a\x01\x14')
        for b, pause in blocks:
            f.write(b'\x10' + struct.pack('<HH', pause, len(b)) + b)
    # how long it takes: the pilot, and a bit is two pulses of 855 T, or of 1710
    t = [((8063 if b[0] < 128 else 3223) * 2168 + 1402 + sum(16 * 855 + 1710 * bin(v).count('1') for v in b)) / 3.5e6 + p / 1000
         for b, p in blocks]
    print(f"{tap}: {len(blocks)} blocks; {sum(t[:6]):.0f} s to the game, {sum(t[6:7]):.0f} more to the title, "
          f"{sum(t[6:19]):.0f} for all thirteen, {max(t[7:]):.0f} at the most for one")


main(sys.argv)
