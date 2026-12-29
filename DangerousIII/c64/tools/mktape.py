#!/usr/bin/env python3
"""The tape, as a .tap: LOAD (or SHIFT and RUN/STOP), and PLAY.

  mktape.py BUILD OUT.tap     BUILD/tapeload.prg, as the KERNAL wants it; and then, as src/tape.s wants them, REVIVE8BIT, the
                              picture, the game, and the universes in the order they're visited: title, mansion, ...
"""
import re
import struct
import sys

CLOCK = 985248
SHORT, MEDIUM, LONG = 0x30, 0x42, 0x56                  # the KERNAL's waves, in eights of a cycle, as a .tap has them
ZERO, ONE = 240 // 8, 512 // 8                          # and ours (TAPE_HALF in src/tape.s)
PILOT, COUNT = 0x02, 9
LEADER = 2.5                                            # seconds of it: the motor stops between blocks, and has to get going
ORDER = (9, 0, 1, 10, 2, 3, 11, 4, 5, 12, 6, 7, 8)


def kernal_byte(v):
    out, parity = [LONG, MEDIUM], 1
    for i in range(8):
        b = v >> i & 1
        parity ^= b
        out += [MEDIUM, SHORT] if b else [SHORT, MEDIUM]
    return out + ([MEDIUM, SHORT] if parity else [SHORT, MEDIUM])


def kernal_block(data, leader):
    """Twice, as it's always had it."""
    check = 0
    for v in data:
        check ^= v
    out = []
    for first, n in ((0x80, leader), (0, 0x4F)):
        out += [SHORT] * n
        for v in [first | k for k in range(9, 0, -1)] + list(data) + [check]:
            out += kernal_byte(v)
        out += [LONG, SHORT]
    return out + [SHORT] * 0x4E


def silence(seconds):
    n = int(seconds * CLOCK)
    return [('gap', n)]


def turbo(what, data, to):
    body = bytes([what]) + struct.pack('>HH', len(data), to) + data
    body += bytes([sum(body) & 255])
    pilot = int(LEADER * CLOCK / (7 * ZERO + ONE) / 8)
    whole = bytes([PILOT] * pilot + list(range(COUNT, 0, -1))) + body + bytes(2)       # (and a little after, for the last wave to end)
    return [ONE if v >> i & 1 else ZERO for v in whole for i in range(7, -1, -1)]


def tape(b):
    """-> [(what, its waves)]"""
    prg = open(f'{b}/tapeload.prg', 'rb').read()
    start, body = struct.unpack('<H', prg[:2])[0], prg[2:]
    head = (bytes([1]) + struct.pack('<HH', start, start + len(body)) + b'REVERSE'.ljust(16)).ljust(192)
    game_at = int(re.search(r'\$(\w+)', open(f'{b}/game_at.s').read())[1], 16)
    out = [('kernal', kernal_block(head, 0x6A00) + silence(.3) + kernal_block(body, 0x1A00) + silence(.2))]
    for letter, name, to in (('l', 'revive8b.zx0', 0x5800), ('p', 'loading.zx0', 0x5800), ('g', 'game.zx0', game_at)):
        what = ord(letter.upper())                                      # (as a C64 has it)
        out.append((what, turbo(what, open(f'{b}/{name}', 'rb').read(), to) + silence(.2)))
    for n in ORDER:
        f = open(f'{b}/disk/{n}', 'rb').read()
        out.append((n, turbo(n, f[2:], f[0] | f[1] << 8) + silence(.2)))
    return out


def length(waves):
    return sum(w[1] if isinstance(w, tuple) else w * 8 for w in waves) / CLOCK


def main(b, path):
    blocks = tape(b)
    out = bytearray()
    for _, waves in blocks:
        for w in waves:
            out += bytes([w]) if isinstance(w, int) else b'\0' + struct.pack('<I', w[1])[:3]
    open(path, 'wb').write(b'C64-TAPE-RAW\1\0\0\0' + struct.pack('<I', len(out)) + out)
    t = [length(w) for _, w in blocks]
    print(f"{path}: {sum(t[:2]):.0f} s to REVIVE8BIT, {t[2]:.0f} to the picture, {t[3]:.0f} to the game, {t[4]:.0f} to the title; "
          f"{max(t[5:]):.0f} at the most for a universe; {sum(t) / 60:.1f} minutes in all")


if __name__ == '__main__':
    main(*sys.argv[1:])
