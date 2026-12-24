# Dangerous III: Reverse Dangerous

*Till Death Do Us Portal.* The third [Build Dangerous](../README.md), after [Relax Dangerous](../DangerousII/README.md): Thanos has gone down a vortex, and Tasha goes after him, untaping traps. For the Amstrad CPC first (64K, Mode 1, English and Greek), then the Spectrum and the Commodore 64. The scenario and the plan: [planCPC.md](planCPC.md).

## Status

**Milestone 1 of 10: the room.** Tasha walks, climbs, jumps and ducks through the four rooms of GP Weird's mansion, and GP Weird sings in the panel beside them. Nothing can go wrong yet: no traps, no portals, and when her breath runs out she takes another. Runs in Caprice32 from disk as a CPC 464.

## Build

From `cpc/`:

    make            # build/rv.dsk: RUN"RV
    make test       # headless runs of tests/*.txt; screenshots in build/shots
    make art        # redraw common/assets/gfx, after editing common/tools/art.py

It needs what the first two do: rasm, iDSK, Python 3 with Pillow and z80.

Keys, for now: the arrows or a joystick (up climbs, or jumps where there's nothing to climb; down ducks), L for the language, S for the music, ESC for an interval.

## Where things are

| | |
|---|---|
| `common/assets` | Pictures, rooms, universes, text, music. Nothing about any one machine, except that the pictures have four colours |
| `common/rules` | The game, in Z80, never touching the hardware: rooms, universes, Tasha's moves, the breath. The Spectrum's version will use the same files. What they ask of a machine is listed at the top of [main.asm](cpc/src/main.asm) |
| `common/tools` | `convert.py` (all of that into data), `art.py` (draws the pictures), `music.py`, `route.py` (can every universe be walked, and back?) |
| `cpc/src` | The CPC: screen, sound, keys, text, HUD, the panel |
| `cpc/tests` | Scripts for the first game's `tools/cpcrun.py` |

A room is 32×22 cells, a width all three machines have. The CPC's other eight columns are GP Weird's.

## Log

### Milestone 1: the room

- **32×22 works.** The rooms have one row of solid floor at the bottom, where the last two games had two, and flights of stairs carry on through it into the room below. The code for that didn't need changing; the converter's check did. `route.py` works out every place Tasha can stand in the mansion (420), checks that there's a way back from each, and writes a walk through all twelve storeys, which the real program then has to follow cell by cell.
- **GP Weird** is 64×80 pixels, drawn by `art.py`, with four mouths and two pairs of eyes. She sings the tune: `panel.asm` looks at which note the melody is on. Higher is wider, from Bb5 up her eyes shut, and her mouth closes for rests.
- **Her breath** is a bar, a number, and her face, which goes blue from the neck up. The plan said purple; a chequerboard of orange and blue came out grey on the CPC, and blue in the face is what the saying says. It uses the walls' ink, so in other universes it'll be whatever colour the walls are.
- **The music** is the Queen of the Night's aria, Mozart, 1791. The first five bars and the D after them are his notes, less the grace notes, as given in the score excerpts in Wikipedia's [French](https://fr.wikipedia.org/wiki/Der_H%C3%B6lle_Rache_kocht_in_meinem_Herzen) article about it. The rest of the loop, up to the high F and back, and the accompaniment, are ours.
- **Memory:** the engine, the mansion and all its pictures are 10.4K. Drawing a room takes about seven frames.
