# Reverse Dangerous for the ZX Spectrum

*48K and 128K (and +2, +3), one tape for all. English and Greek. The story, and why things are as they are: [planCPC.md](planCPC.md). This is what's different.*

## The idea

The rules are the CPC's, to the byte: `common/rules` is included as it is, and so are the rooms, the words, the tunes and the traps. What's written for this machine is in `spectrum/`: the screen, the sound, the keys, the top two lines, the vortex and the tape. So the two games go the same way, turn for turn, and most of the CPC's test scripts are the Spectrum's as well.

## The screen

A room is 32×22 cells, which leaves two rows and no panel.

```
 0   4       8     15  18  21     26    31
+----+----------------------------------+
| GP | curlers  danger  breath  Look score |  row 0
|WEIRD| what somebody says, or: cards, names |  row 1
+----+----------------------------------+
|                                       |
|            the room, 32 x 22          |
|                                       |
+---------------------------------------+
```

- **GP Weird** is 32×16 in the corner, and still sings every note, shuts her eyes at the top, and turns the walls' colour as her breath goes, the chin first. Mrs Eternia takes her place on the telephone, and Thanos in the line-up, with his one dot.
- **Captions are up to 32 characters, and there are 28 cells for them.** The letters are six dots wide, so they're set seven apart. When nobody's talking, that line has the postcards, and what the two bars above it are.
- **Two colours to a cell.** Everything in the game is drawn at whole cells, people as well, so nothing ever shares one: `tools/zxgfx.py` picks the best two for every cell of every picture.
- **A trap's yellow while it's taped up,** all of it, and never when it's live.
- **Colours are pens,** ink and paper from the same four as the CPC's: black, "orange" (yellow here), the walls', white. A map of the screen's pens and a table of what they look like make the power cut, the floods and the vortex a matter of a third of a frame. Each universe has walls of its own colour.
- **No dots on the wallpaper:** it's black (`WALLPAPER` in `tools/zxgfx.py`), on this machine only.
- The screen can't jolt. The border does something about it.

## The sound

- **128K:** the CPC's driver, with the periods put right for a faster clock.
- **48K:** the beeper, a few thousandths of a second in every frame, for whichever voice matters most: an effect, or else GP Weird. The louder, the longer. She's on her own: no bass, no chords.

## Memory

| | |
|---|---|
| #4000 | the screen |
| #5B00 | a universe, one at a time: 6K |
| #7300 | pens, variables, stack, the interrupt table |
| #8000 | the game, 26K; 6.5K free |
| the 128K's banks 1, 3, 4, 6 | the ten universes and the three bonuses, packed, 4K each |

## The tape

- BASIC, a loader with REVIVE8BIT's screen in it, the picture, the game, then the universes in the order she visits them, and the title and the mansion again. Every block is at the ROM's own speed and is read by the ROM.
- **A 128K** reads all thirteen at the start (five minutes more), and never needs the tape again.
- **A 48K** reads each when she gets there: under half a minute. There's no motor to switch off, so it asks for the tape to be started, and stopped.
- Blocks that aren't the one she wants are passed over. Everything has a checksum besides the ROM's.

## Keys

QAOP and SPACE, the cursor keys and 0, or a Kempston; M (or a second button) for the Look, L, S. ENTER is the interval, or BREAK.

## Milestones

1. **It runs:** all of the game, from the title to the new mayor, on both machines. **Done.**
2. **Out of the door:** a manual of its own (**done**), packages (**done**: Fuse and the tape, for Windows and Linux), a video (**done**, in both languages).
3. Perhaps: a +3 disk; a tape that loads faster.

## Risks

- No real Spectrum has tried it. It's been run in two emulators: the test harness, and ZX-M8XXX.
- The harness has no waits for the ULA. There's room for them: a frame's work is about a fifth of a frame, a third on a 48K, with the beeper.
