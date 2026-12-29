# Reverse Dangerous for the Commodore 64

*64K, a disk drive, PAL or NTSC. English and Greek. The story, and why things are as they are: [planCPC.md](planCPC.md). This is what's different.*

## The idea

The rules are a Z80's, 4,500 lines of them, and a C64 has a 6502. They aren't written again: `c64/tools/z80to6502.py` translates them, from the same files the other two are made of. So there's still one game, and whatever's changed in `common/rules` changes in all three.

What the C64 does a lot of, or its own way, is by hand (`c64/src/*.s`): drawing, unpacking, the map, the strings, the SID, the keys, the disk.

### How it translates

- A Z80's A is a 6502's A. The other registers are in the zero page.
- It follows what's live through the whole program, every branch, call and return, and leaves out whatever nobody's going to look at. Mostly that's flags.
- A 6502's carry is the other way round after a subtraction. It's left like that, and read like that, unless somebody could get it from two places that don't agree.
- `ld hl,x` and then `(hl)` is just `x`; a run of `inc hl` is Y counting up.
- A routine of the same name in a `.s` file takes the place of the translated one.
- It knows the instructions these files use, and stops at any other.

## The screen

As on the CPC: the room is 32×24 cells on the left, and GP Weird has the eight columns on the right, 64×80 of her.

- **320×200, two colours to a cell, out of sixteen.** The Spectrum's converter picks which two of the CPC's four; `tools/c64gfx.py` says what colour each really is, thing by thing: wood, plants, flesh, a red cross.
- **Pens** are sixteen here: four as in the others (black, yellow for the CPC's orange, the walls', white), and twelve that never change. The power cut, the floods and the vortex are a new table and the room's colours over again.
- **She really does turn blue,** a row at a time from the neck up.
- **Whatever's taped up is yellow,** and nothing that's live is, as on the Spectrum.
- The loading pictures are in fat dots, four colours to a cell (`tools/mkpic.py`).

## The sound

The SID has three voices, and so has the driver: the bass and the effects on the first, chords and small effects on the second, and GP Weird on the third, all to herself.

## Memory

| | |
|---|---|
| $0002 | the Z80's registers, and a few more |
| $0400 | the pens of every cell |
| $0800 | the game, 40K; under 100 bytes free |
| $A800 | a universe, one at a time: 6K |
| $C000 | the screen's colours, tables, variables |
| $CC19 | the title and the mansion, packed, once they've been loaded: 5K, most of it under the I/O |
| $E000 | the picture, under the KERNAL |

## The disk

`LOAD"*",8,1` and `RUN`. REVIVE8BIT, the picture, the game, and a file for each universe, all by the KERNAL's own LOAD: two minutes to the title, and about ten seconds for a universe, with the vortex turning.

## The tape

`LOAD` (or SHIFT and RUN/STOP), PLAY, `RUN`, and PLAY stays down: the machine has the motor. The KERNAL reads only the loader, and the rest comes by `c64/src/tape.s`.

- **A bit's one wave,** 240 cycles or 512, and every wave's an interrupt: about 330 bytes a second. The vortex goes on turning, and the note goes on.
- **Three minutes to the title,** and 13 seconds at the most for a universe. 5.1 minutes of tape in all.
- **It puts up with a lot:** a deck 14% fast or slow, in the test harness. Holes, the wrong place, nobody pressing PLAY: it says so, and goes on listening while the tape's wound back.
- **The menu and the mansion are kept in memory** after the first time, from a disk as well. Starting again needs the tape wound back to BC, but not before it's BC's turn.

## Keys

QAOP and SPACE, or the cursor keys, or a joystick in either port; M for the Look, or fire with the joystick pulled down; L, S. RUN/STOP or F1 is the interval.

## Milestones

1. **It runs:** all of the game, from the title to the new mayor, off a disk. **Done.**
2. **Out of the door:** a tape (**done**), a manual (**done**), packages (**done**: VICE and the disk, for Windows and Linux), a video (**done**, in both languages).
3. Perhaps: a faster loader for the disk; hardware sprites for Tasha.

## Risks

- No real C64 has tried it. It's been run in two emulators: the test harness, and VICE, with a 1541 in it.
- Nobody's listened to the SID yet. The notes are measured, and in tune.
- About one turn in twenty is late, mostly when somebody walks into the picture. It doesn't lose any: they take two frames.
- It fills the memory. There are under 100 bytes left for the program, and next to nothing elsewhere. A universe's file has 1.2K to spare at the least, so whatever's only wanted in one place should go there, words (`OWN` in `common/tools/bonusbin.py`) or code (`common/rules/bonus_files.asm`).
