#!/usr/bin/env python3
"""A universe, for the disk and the tape: assembles what the converters made of it, on its own, for
UNI_ADDR; packs it; and puts in front what src/travel.asm wants to know.

  packuni.py NAME BUILD          BUILD/NAME.asm, text_NAME.asm, tune_NAME.asm, tiles_NAME.bin,
                                 people_NAME.bin, thing_NAME.bin; ../common/assets/scenes_NAME.asm, if there is
                                 -> BUILD/disk/universe.<n>, BUILD/NAME.uni (as it is unpacked)

Checks that it fits, and that unpacking it from UNI_END downwards never catches up with itself.
"""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '../../common/tools'))
from convert import UNI_TILES, UNIVERSES                                              # noqa: E402


def unzx0(data):
    """-> (what's in it, the least by which reading was ahead of writing, both from their ends)."""
    out, i, bits, nbits, off = bytearray(), 0, 0, 0, 1
    ahead = []

    def bit():
        nonlocal i, bits, nbits
        if not nbits:
            bits, nbits, i = data[i], 8, i + 1
        nbits -= 1
        return bits >> nbits & 1

    def elias(n=1, inverted=0):
        while not bit():
            n = n << 1 | (bit() ^ inverted)
        return n

    def copy(n):
        for _ in range(n):
            out.append(out[-off])
        ahead.append((i, len(out)))

    while True:
        for _ in range(elias()):
            out.append(data[i])
            i += 1
        ahead.append((i, len(out)))
        if not bit():
            copy(elias())
            if not bit():
                continue
        while True:
            n = 1                                   # the high part, inverted (ZX0 v2)
            while not bit():
                n = n << 1 | (bit() ^ 1)
            if n == 256:
                return bytes(out), ahead
            low = data[i]
            i += 1
            off = n * 128 - (low >> 1)
            n = 1
            if not low & 1:                         # its last bit is the length's first
                n = n << 1 | bit()
                while not bit():
                    n = n << 1 | bit()
            copy(n + 1)
            if not bit():
                break


def rasm(src, out):
    subprocess.run([os.environ.get('RASM', 'rasm'), src, '-I.', '-ob', out], check=True,
                   stdout=subprocess.DEVNULL)


def main(argv):
    if len(argv) != 3:
        sys.exit(__doc__)
    name, build = argv[1:]
    layout = open(os.path.join(HERE, '../src/layout.asm')).read()
    start, end = (int(re.search(rf"^{s}\s+equ\s+#(\w+)", layout, re.M)[1], 16) for s in ('UNI_ADDR', 'UNI_END'))
    src, raw = f"{build}/{name}_whole.asm", f"{build}/{name}.uni"
    with open(src, 'w') as f:
        f.write(f"        org #{start:x}\n        include \"{build}/{name}.asm\"\n        include \"{build}/tune_{name}.asm\"\n"
                f"        include \"{build}/text_{name}.asm\"\nuni_tiles equ $-{16 * UNI_TILES}\n        incbin \"{build}/tiles_{name}.bin\"\nuni_people:     incbin \"{build}/people_{name}.bin\"\nuni_thing:      incbin \"{build}/thing_{name}.bin\"\n")
        if os.path.exists(f"{build}/costume_{name}.bin"):           # (right after: draw_bambis)
            f.write(f"        incbin \"{build}/costume_{name}.bin\"\n")
        scenes = os.path.join(HERE, f'../../common/assets/scenes_{name}.asm')
        if os.path.exists(scenes):
            f.write(f"        include \"{os.path.relpath(scenes)}\"\n")
    rasm(src, raw)
    whole = open(raw, 'rb').read()
    with open(f"{build}/pack.asm", 'w') as f:
        f.write(f"        org 0\n        inczx0 \"{raw}\"\n")
    rasm(f"{build}/pack.asm", f"{build}/pack.bin")
    packed = open(f"{build}/pack.bin", 'rb').read()
    room = end - start
    if len(whole) > room or len(packed) + 5 > room - 1023:      # (disk_load reads whole blocks)
        sys.exit(f"{name}: {len(whole)} bytes, {len(packed)} packed, and there's room for {room}")
    back, ahead = unzx0(packed)
    assert back == whole, "it doesn't unpack to what it was"
    spare = min(room - len(packed) + i - n for i, n in ahead[:-1])
    if spare < 0:
        sys.exit(f"{name}: unpacking it in place would run over itself, by {-spare} bytes")
    a = b = 0
    for v in packed:
        a = (a + v) & 255
        b = (b + a) & 255
    n = UNIVERSES.index(name)
    os.makedirs(f"{build}/disk", exist_ok=True)
    with open(f"{build}/disk/universe.{n}", 'wb') as f:
        f.write(bytes((n, len(packed) & 255, len(packed) >> 8, a, b)) + packed)
    print(f"universe.{n}: {name}, {len(whole)} bytes, {len(packed)} packed; {room - len(whole)} free")


if __name__ == '__main__':
    main(sys.argv)
