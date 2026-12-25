#!/usr/bin/env python3
"""The game, packed (ZX0), for the top of memory: src/loader.asm unpacks it from there down to #8000.

  packgame.py IN.bin OUT.bin
"""
import importlib.util
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location('cpc_packuni', os.path.join(HERE, '../../cpc/tools/packuni.py'))
cpc = importlib.util.module_from_spec(spec)
spec.loader.exec_module(cpc)

src, dst = sys.argv[1:]
with open(dst + '.asm', 'w') as f:
    f.write(f'        org 0\n        inczx0 "{src}"\n')
cpc.rasm(dst + '.asm', dst)
whole, packed = open(src, 'rb').read(), open(dst, 'rb').read()
back, ahead = cpc.unzx0(packed)
assert back == whole, "it doesn't unpack to what it was"
spare = min(0x8000 - len(packed) + i - n for i, n in ahead[:-1])
if spare < 0:
    sys.exit(f"{src}: unpacking it in place would run over itself, by {-spare} bytes")
print(f"{dst}: {len(whole)} bytes in {len(packed)}; {0x8000 - len(whole)} free, {spare} to spare unpacking")
