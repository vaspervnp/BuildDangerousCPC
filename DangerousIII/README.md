# Dangerous III: Reverse Dangerous

*Till Death Do Us Portal.* The third [Build Dangerous](../README.md), after [Relax Dangerous](../DangerousII/README.md): Thanos has gone down a vortex, and Tasha goes after him, untaping traps. For the Amstrad CPC first (64K, Mode 1, English and Greek), then the Spectrum and the Commodore 64. The scenario and the plan: [planCPC.md](planCPC.md).

## Status

**Milestone 3 of 10: in reverse.** GP Weird's mansion has twelve taped-up traps, one of each kind, and BC has eight, in the two of its five rooms there are. SPACE takes the tape off one, and Tasha finds out whether it works. When three quarters of them are live the portal opens; she can squeeze through sooner, for half a curler a trap. Then it's on to the other universe, loaded from disk or tape, and back.

Still to come: anybody else. There's no local Thanos to tape things up again, no Look, no handbag, and when GP Weird's breath runs out she takes another. With no curlers left Tasha starts the same universe again. Runs in Caprice32 as a CPC 464.

## Build

From `cpc/`:

    make            # build/rv.dsk: RUN"RV; build/rv.cdt, the tape: RUN"" (|TAPE first, with a disc drive)
    make test       # headless runs of tests/*.txt from the disk, and tests/tape/*.txt from the tape
    make art        # redraw common/assets/gfx, after editing common/tools/art.py

It needs what the first two do: rasm, iDSK, Python 3 with Pillow and z80.

Keys, for now: the arrows or a joystick (up climbs, goes through a portal, or jumps where there's neither; down ducks), SPACE or Fire to take the tape off a trap (there's a "?" when one's in reach), L for the language, S for the music, ESC for an interval.

## Where things are

| | |
|---|---|
| `common/assets` | Pictures, rooms, universes, text, music. Nothing about any one machine, except that the pictures have four colours |
| `common/rules` | The game, in Z80, never touching the hardware: rooms, universes, Tasha's moves, the breath, traps, vignettes, the danger. The Spectrum's version will use the same files. What they ask of a machine is listed at the top of [main.asm](cpc/src/main.asm) |
| `common/tools` | `convert.py` (all of that into data), `art.py` (draws the pictures; `disasters.py` has the traps and what they do to her), `music.py`, `route.py` (can everything be reached and set off, in the time there is?) |
| `cpc/src` | The CPC: screen, sound, keys, text, HUD, the panel; the vortex (`travel.asm`), and the readers, `disk.asm` and `tape.asm` |
| `cpc/tools` | `packuni.py`: a universe into one packed file |
| `cpc/tests` | Scripts for the first game's `tools/cpcrun.py` |

A room is 32×22 cells, a width all three machines have. The CPC's other eight columns are GP Weird's.

## Loading

The game is one file. Each universe is another, `universe.0` and so on: its rooms, tiles, words and tune, packed. It's unpacked to #9000, where there's room for 10K, one at a time. By then the firmware is gone, so the readers are our own.

- **Disk:** AMSDOS's DATA format. Files are found by name, so the disk can be copied file by file. A sector that won't read is tried six times.
- **Tape:** 2000 baud, a record for each universe, in the order she visits them: the mansion, BC, the mansion again. How long a bit is gets measured on each leader. Records for other universes are passed over.
- Everything has a checksum. If something's wrong, she's told, and can put the disk back or rewind.

## Log

### Milestone 3: in reverse

- **Twelve disasters,** 36 new frames of Tasha. Her hair isn't in the drawings: `disasters.py` stamps it on each, always the same. It's the one thing nothing happens to.
- **Traps** have two pictures each, taped and live. The tape, or a padlock, is always orange: orange is what comes off. What she says is the same everywhere unless a universe has its own words for it (`says` in its file); BC has four.
- **The danger** is in the top line, orange until it's enough and white after that. The portal is half its size until then. Leaving with everything live is worth 1000 points, and getting to the next universe gives three curlers back.
- **Fewer flashes.** The last two games flashed the whole screen up to eight times a second for electricity and fire. This one doesn't go over three.
- **`route.py`** now plans a tour of every trap as well as every storey, and the real game has to follow it, trap by trap, with the portal opening when it says so. A perfect run takes 66 seconds in the mansion, of 240, and 46 in BC, of 200. That's generous, but nobody is in the way yet.
- **Memory:** 18.8K of the 36K.

### Milestone 2: the portal

- **Both readers work**, in Caprice32 and in the harness. No real CPC has tried them yet.
- **The vortex** is a spiral in three pens. It's drawn once and turns by the three inks going round, which takes so little time that it goes on between the bytes of a tape. GP Weird holds one long high note meanwhile. The inks change five times a second, so that nothing flashes quickly.
- **The harness has a disk controller and a tape deck** (`tools/cpcmedia.py`): it loses a byte that isn't fetched within 32 microseconds. The tests take the disk out, spoil sectors, wipe bits of the tape, wind it to the wrong place, and run it 6% slow and fast.
- **Times**, for a universe of the size the plan expects (5.7K packed, padded for the purpose): 2.3 seconds from disk, 27 from tape. The two there are now are about 1K each.
- **BC** has its roof, with the Bath Signal, and the Bath Cave, and its tune: Prince Orlofsky's song from *Die Fledermaus*, the refrain, Strauss's notes an octave up and without the grace notes, read from Adriane C. Fox's edition on [Mutopia](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2178) (CC BY-SA 4.0).
- **Memory:** the game takes 11.3K of the 36K it has. With 128K, every universe could be read at the start; that isn't done yet.

### Milestone 1: the room

- **32×22 works.** The rooms have one row of solid floor at the bottom, where the last two games had two, and flights of stairs carry on through it into the room below. The code for that didn't need changing; the converter's check did. `route.py` works out every place Tasha can stand in the mansion (420), checks that there's a way back from each, and writes a walk through all twelve storeys, which the real program then has to follow cell by cell.
- **GP Weird** is 64×80 pixels, drawn by `art.py`, with four mouths and two pairs of eyes. She sings the tune: `panel.asm` looks at which note the melody is on. Higher is wider, from Bb5 up her eyes shut, and her mouth closes for rests.
- **Her breath** is a bar, a number, and her face, which goes blue from the neck up. The plan said purple; a chequerboard of orange and blue came out grey on the CPC, and blue in the face is what the saying says. It uses the walls' ink, so in other universes it'll be whatever colour the walls are.
- **The music** is the Queen of the Night's aria, Mozart, 1791. The first five bars and the D after them are his notes, less the grace notes, as given in the score excerpts in Wikipedia's [French](https://fr.wikipedia.org/wiki/Der_H%C3%B6lle_Rache_kocht_in_meinem_Herzen) article about it. The rest of the loop, up to the high F and back, and the accompaniment, are ours.
- **Memory:** the engine, the mansion and all its pictures are 10.4K. Drawing a room takes about seven frames.
