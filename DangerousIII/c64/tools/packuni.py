#!/usr/bin/env python3
"""A universe, for the disk: ../cpc/tools/packuni.py's job, with a C64's pictures and colours.

  packuni.py NAME BUILD    BUILD/NAME.asm, text_NAME.asm, tune_NAME.asm, tiles_NAME.bin, people_NAME.bin, thing_NAME.bin;
                           ../common/assets/scenes_NAME.asm, if there is
                           -> BUILD/disk/<n>, BUILD/NAME.uni (as it is unpacked)
  packuni.py --pack FILE OUT                 any file, packed (ZX0)
"""
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location('cpc_packuni', os.path.join(HERE, '../../cpc/tools/packuni.py'))
cpc = importlib.util.module_from_spec(spec)
spec.loader.exec_module(cpc)
from convert import UNI_TILES, UNIVERSES                                              # noqa: E402

# What colour the walls are, by universe
WALLS = {'mansion': 14, 'bc': 4, 'martel': 10, 'what': 3, 'trip': 5, 'skirmish': 12, 'christmas': 2, 'finale': 8, 'ending': 14,
         'title': 14, 'plates': 2, 'cups': 5, 'flight': 14}


def pack(raw, out, tmp):
    with open(tmp, 'w') as f:
        f.write(f"        org 0\n        inczx0 \"{raw}\"\n")
    cpc.rasm(tmp, out)
    packed = open(out, 'rb').read()
    back, ahead = cpc.unzx0(packed)
    assert back == open(raw, 'rb').read(), "it doesn't unpack to what it was"
    return packed, ahead


def main(argv):
    if len(argv) == 4 and argv[1] == '--pack':
        packed, _ = pack(argv[2], argv[3], argv[3] + '.asm')
        return print(f"{argv[3]}: {len(packed)} bytes")
    if len(argv) != 3:
        sys.exit(__doc__)
    name, build = argv[1:]
    layout = open(os.path.join(HERE, '../src/layout.asm')).read()
    start, end = (int(re.search(rf"^{s}\s+equ\s+#(\w+)", layout, re.M)[1], 16) for s in ('UNI_ADDR', 'UNI_END'))
    src, raw = f"{build}/{name}_whole.asm", f"{build}/{name}.uni"
    text = open(f"{build}/{name}.asm").read()
    text, n = re.subn(r"db #\w\w   ; pen 2", f"db {WALLS[name]}   ; the walls", text)
    assert n == 1, f"{name}.asm has no colour"
    with open(src, 'w') as f:
        f.write(f"        org #{start:x}\n{text}\n        include \"{build}/tune_{name}.asm\"\n"
                f"        include \"{build}/text_{name}.asm\"\nuni_tiles equ $-{9 * UNI_TILES}\n        incbin \"{build}/tiles_{name}.bin\"\n"
                f"uni_people:     incbin \"{build}/people_{name}.bin\"\nuni_thing:      incbin \"{build}/thing_{name}.bin\"\n")
        if os.path.exists(f"{build}/costume_{name}.bin"):           # (right after: draw_bambis)
            f.write(f"        incbin \"{build}/costume_{name}.bin\"\n")
        scenes = os.path.join(HERE, f'../../common/assets/scenes_{name}.asm')
        if os.path.exists(scenes):
            f.write(f"        include \"{os.path.relpath(scenes)}\"\n")
    cpc.rasm(src, raw)
    whole = open(raw, 'rb').read()
    packed, ahead = pack(raw, f"{build}/pack_{name}.bin", f"{build}/pack_{name}.asm")
    room = end - start
    if len(whole) > room:
        sys.exit(f"{name}: {len(whole)} bytes, and there's room for {room}")
    spare = min(room - len(packed) + i - n for i, n in ahead[:-1])
    if spare < 0:
        sys.exit(f"{name}: unpacking it in place would run over itself, by {-spare} bytes")
    a = b = 0
    for v in packed:
        a = (a + v) & 255
        b = (b + a) & 255
    n = UNIVERSES.index(name)
    os.makedirs(f"{build}/disk", exist_ok=True)
    with open(f"{build}/disk/{n}", 'wb') as f:                      # (the first two are where the KERNAL would put it)
        f.write(bytes((start & 255, start >> 8, n, len(packed) & 255, len(packed) >> 8, a, b)) + packed)
    print(f"disk/{n}: {name}, {len(whole)} bytes, {len(packed)} packed; {room - len(whole)} free")


main(sys.argv)
