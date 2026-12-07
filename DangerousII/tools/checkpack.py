#!/usr/bin/env python3
"""Run the packed game's unpacker (src/unpack.asm) on a bare Z80, and check that what it leaves
in memory is the game.

  checkpack.py build/disk/rd.bin build/rd.bin
"""
import sys
import z80

ORG = 0x0040
packed, game = (open(p, 'rb').read() for p in sys.argv[1:3])
m = z80.Z80Machine()
m.set_memory_block(ORG, packed)
m.set_output_callback(lambda addr, val: None)
m.pc = ORG
m.ticks_to_stop = 1                 # off the mark, so that the breakpoint is the game starting
m.run()
m.set_breakpoint(ORG)
t = 0
while m.pc != ORG:
    m.ticks_to_stop = 100000
    m.run()
    t += 100000 - m.ticks_to_stop if 0 <= m.ticks_to_stop < 100000 else 100000     # (an LDIR may overshoot)
    if t > 60 * 4000000:
        sys.exit(f"still unpacking after a minute, at #{m.pc:04x}")
if bytes(m.memory[ORG:ORG + len(game)]) != game:
    sys.exit("what's unpacked isn't the game")
print(f"{len(game)} bytes packed into {len(packed)}, unpacked in {t / 4e6:.1f} s")
