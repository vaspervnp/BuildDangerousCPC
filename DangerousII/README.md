# Dangerous II: Relax Dangerous

The sequel to [Build Dangerous](../README.md): Inspector Thanos on holiday, sworn not to work. Amstrad CPC 64K, Mode 1, English and Greek. The story: [English](../DangerousII_en.md), [Ελληνικά](../DangerousII.md).

## Status

**Milestone 1: the first stop, the airport, plays from the title screen to the next-stop screen**, in both languages. Build Dangerous's engine, copied and changed; new title, text, people, trap tells and rooms. Runs in Caprice32 from disk as a CPC 464.

| Stop | Rooms | |
|---|---|---|
| 1. Lower Nowhere Airport | 4 | Done |
| 2. The *Unsinkable II* | 6 | To do |
| 3. The All In Hotel | 6 | To do: also the conga line and the timeshare |
| 4. The Pharaoh's Tomb | 6 | To do |
| 5. The Avalanche | 6 | To do: also Mrs Eternia |
| 6. The Grand Volcano | 8 | To do: also the policies, the cork, the twist and the real endings |

Also to do: loading screen and tape, music, manuals, Windows and Linux packages.

## Build

    make            # build/rd.dsk: RUN"RD
    make test       # headless runs of tests/*.txt; screenshots in build/shots
    make art        # redraw assets/gfx, after editing tools/art.py

Run from this directory. Needs rasm, iDSK, and Python with Pillow and z80. The test harness is the first game's, `../tools/cpcrun.py`.

## What's new in the engine

- **Tasha** (`src/tasha.asm`, `tests/tasha.txt`) goes through to a neighbouring room every 8-13 seconds, at random. A second and a half before she walks in on Thanos he hears her flip-flops. If she is on his storey, and facing him or right beside him, as he sets a trap off, then it costs a hat once he's back on his feet. Behind her back or on another floor is safe. Room files: `tasha <xmin> <xmax> <feet row>`; without one she never appears in that room.
- **Alibis**: an ice cream (`hazard alibi <x> <row>`) is picked up with SPACE, shows in the HUD, and is used up the next time she sees him. It melts between stops.
- **Bambis's selfies** bring Tasha to the room (`tests/people.txt`).
- **Lakis on the phone** (`src/phone.asm`, `tests/lakis.txt`): one more bandage on his portrait, up to four, for every wrong answer, for the rest of the trip.
- **Siesta** (`src/siesta.asm`, `tests/siesta.txt`), in place of blackouts, from the second stop on: for 8 seconds everyone is asleep, but a trap wakes the place up and costs a hat.
- **Baggage belts** (`>` and `<` in room files, `src/player.asm`, `tests/belt.txt`): floor that carries him along; quick to walk with, slow against.
- **A stop's own captions**: `caption <type> <STRING_ID>` in a building file replaces the usual excuse for that trap. At the airport the live socket is "just charging" rather than a jacuzzi.

Kept as they were, with new art and words: rooms, stairs, traps, the jump and the duck, the "?", the hint windows, the fun team (the workers, in the source), Don Mustachio (the owner; not in a room yet), pause, results.

`tools/art.py` builds every sheet: the first game's (`../assets/gfx`) with the new pictures drawn over them, so no Aseprite is needed.

## Memory

The game loads at #0040 and must end below #A600. With the airport (and the test gallery) about 7.2K is free. The airport's four rooms take 1.1K, so the other 32 would need around 8.7K before any new text or code: **they won't all fit at once.** Before stop 5, either the engine and text are trimmed or each stop loads separately.

## Log

- 2026-12-06: Milestone 1. Nine test scripts, all passing; also six runs of random keys with everyone switched on.
