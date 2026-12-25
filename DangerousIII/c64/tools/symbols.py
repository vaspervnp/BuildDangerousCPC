#!/usr/bin/env python3
"""64tass's labels, for the test harness, which knows rasm's: LABELS SYM PROGRAM. And how much room there is."""
import os
import re
import sys

labels, out, prog = sys.argv[1:]
syms = {}
for line in open(labels):
    m = re.match(r'al ([0-9a-f]+) \.([\w:]+)$', line)
    if m and not m[2].startswith('z_'):
        syms[m[2].upper()] = int(m[1], 16)
size = syms['CODE_END'] - syms['START']         # (the variables came with it)
data = open(prog, 'rb').read()[:size]
open(prog, 'wb').write(data)
with open(out, 'w') as f:
    for n, v in sorted(syms.items(), key=lambda s: s[1]):
        if v < 65536:
            f.write(f"{n} #{v:04X} B0 L\n")
print(f"{prog}: {os.path.getsize(prog)} bytes, to ${syms['CODE_END']:04x}; {syms['UNIVERSE'] - syms['CODE_END']} free; "
      f"variables to ${syms['VARS_END']:04x}")
