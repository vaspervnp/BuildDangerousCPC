# Dangerous III: Reverse Dangerous

*Till Death Do Us Portal.* The third [Build Dangerous](../README.md), after [Relax Dangerous](../DangerousII/README.md): Thanos has gone down a vortex, and Tasha goes after him, untaping traps. For the Amstrad CPC (64K, Mode 1), the ZX Spectrum (48K and 128K) and the Commodore 64, in English and Greek. The scenario and the plan: [planCPC.md](planCPC.md); the Spectrum's: [planSpectrum.md](planSpectrum.md); the C64's: [planC64.md](planC64.md).

## Status

**All ten milestones are done.** The game is whole, from the loading picture to the new mayor: the title and its menu, how it began, the mansion, Goth Town, Earth 42, the TARDY, the USS *Free Enterprise*, the Debt Star, the North Pole, the mansion the wrong way round, and seven men in a row, one of whom is hers. That's 46 rooms, Bambis in sixteen of them, 96 traps, and an ending for whichever she takes home. And between any two of those places, a bonus.

The manuals: [English](cpc/manual.md) ([PDF](cpc/manual.pdf)), [Ελληνικά](cpc/manual_gr.md) ([PDF](cpc/manual_gr.pdf)). There's a file to double-click for Windows, one for Linux, and a six-minute video in each language (`make windows linux video`).

Milestone 4's question is still open: is it fun? Please play it.

**The Spectrum version** ([spectrum](spectrum)) has all of it too, on one tape for the 48K and the 128K. Its manuals: [English](spectrum/manual.md) ([PDF](spectrum/manual.pdf)), [Ελληνικά](spectrum/manual_gr.md) ([PDF](spectrum/manual_gr.pdf)). There's a zip of it for Windows and a file for Linux, with the Fuse emulator inside, and a six-minute video in each language.

**The Commodore 64 version** ([c64](c64)) has all of it as well, on a disk or a tape. Its manuals: [English](c64/manual.md) ([PDF](c64/manual.pdf)), [Ελληνικά](c64/manual_gr.md) ([PDF](c64/manual_gr.pdf)). There's a zip of it for Windows and a file for Linux, with the VICE emulator inside, and a six-minute video in each language.

Still missing:

- **128K:** nothing's kept in the extra memory yet; every universe is loaded when she gets there.
- No real CPC has tried any of it, no real Spectrum, and no real C64.

Out of breath or out of curlers, it's the same universe again, or M for the menu. Runs in Caprice32 as a CPC 464, from disk and from tape.

## Build

From `cpc/`:

    make            # build/rv.dsk: RUN"RV; build/rv.cdt, the tape: RUN"" (|TAPE first, with a disc drive)
    make test       # headless runs of tests/*.txt from the disk, and tests/tape/*.txt from the tape
    make play       # lets a player of its own loose on it, 16 games a universe, and says how it went
    make manual     # the manuals' PDFs (pip install markdown fpdf2)
    make shots      # their screenshots again, in both languages, from docs/shots.txt
    make windows    # build/win: ReverseDangerous.exe, with the emulator inside, and a zip of it (from WSL)
    make linux      # build/linux: ReverseDangerous.run, the same for Linux, and a tar.gz of it (caprice32 snap)
    make video      # build/video: six minutes of it, in Greek and in English, 1920x1080 (ffmpeg, caprice32 snap)
    make art        # redraw common/assets/gfx, after editing common/tools/art.py

It needs what the first two do: rasm, iDSK, Python 3 with Pillow and z80.

From `spectrum/`:

    make            # build/rv.tap and build/rv.tzx: LOAD ""
    make test       # the CPC's scripts again, and its own, on a 128K; and tests/48 on a 48K, from the tape
    make play       # the whole game, played by itself, on both
    make manual     # the manuals' PDFs
    make shots      # their screenshots again, by ../cpc/docs/shots.txt
    make video      # build/video: six minutes of a 128K's, in Greek and in English

The tests need the Spectrum's ROM (the `spectrum-roms` package).

And for packages, with Fuse, which they download the first time (`tools/fuse.sh`):

    make windows    # build/win: a zip, with Fuse and the tape
    make linux      # build/linux: ReverseDangerousZX.run, and a tar.gz of it (caprice32 snap, SDL2)

From `c64/` (it needs 64tass, a C compiler, and VICE for its c1541 and the ROMs):

    make            # build/rv.d64: LOAD"*",8,1 and RUN; build/rv.tap: LOAD and RUN
    make manual     # the PDFs; make shots: their screenshots
    make test       # the CPC's scripts again, and its own
    make play       # the whole game, played by itself
    make video      # build/video: six minutes of it, in Greek and in English (VICE's source too, for its SID)

And its packages, with VICE, which they download the first time (`tools/vice.sh`):

    make windows    # build/win: a zip, with VICE and the disk
    make linux      # build/linux: ReverseDangerousC64.run, and a tar.gz of it (caprice32 snap, SDL2; compiles VICE, ten minutes or so)

Keys: the arrows or a joystick (up climbs, goes through a portal, large or small, or jumps where there's neither; down ducks, or takes a ladder or a pole), SPACE or Fire to swing the handbag at whoever's in front of her, or else to take the tape off a trap (there's a "?" when one's in reach), M or Fire 2 for the Look, L for the language, S for the music, ESC for an interval, and M in the interval to go back to the menu.

## Where things are

| | |
|---|---|
| `common/assets` | Pictures, rooms, universes, text, music. Nothing about any one machine, except that the pictures have four colours |
| `common/rules` | The game, in Z80, never touching the hardware: rooms, universes, Tasha's moves, the breath, traps, vignettes, the danger, everybody else, the telephone, the cards, small portals and the dark, what else is wrong with each universe (`twists.asm`), the bonuses between them (`bonus.asm`, `bonus_*.asm`), and the line-up and the endings (`ending.asm`, which plays the scripts in `common/assets/scenes_ending.asm`, and in `scenes_title.asm` for the title). The Spectrum's version uses the same files. What they ask of a machine is listed at the top of [main.asm](cpc/src/main.asm) |
| `common/sound` | The tunes' player, the effects, and what steps them: the machine only has to make the noise |
| `common/tools` | `convert.py` (all of that into data), `art.py` (draws the pictures; `disasters.py` has the traps and what they do to her, `people.py` everybody else, `bonuses.py` the bonuses), `music.py`, `bonusbin.py` (the bonuses' programs, out of the game and into their own files), `route.py` (can everything be reached and set off, in the time there is?) |
| `cpc/src` | The CPC: screen, sound, keys, text, HUD, the panel; the vortex (`travel.asm`), and the readers, `disk.asm` and `tape.asm` |
| `cpc/tools` | `packuni.py`: a universe into one packed file; `play.py`: plays a universe, to see how hard it is; `bonus.py`: the same for the bonuses, on any of the three (`--on c64`); `film.py`: plays the whole game, and films it; `video.py`: cuts that; `shots.py`: the manuals' screenshots; `mkwin.sh`, `mklinux.sh` |
| `spectrum/src` | The Spectrum: the same list, for the ULA; `travel.asm` has the tape, the 128K's banks and the vortex; `loader.asm` is what BASIC runs |
| `spectrum/tools` | `zxgfx.py`: the pictures, two colours to a cell; `faces.py`: GP Weird and Mrs Eternia, small; `zxtext.py`, `packuni.py`, `packgame.py`, `mkscr.py` (a loading picture), `mktap.py`; `zxrun.py`: the test harness, a Spectrum in place of its CPC |
| `c64/src` | The C64: `.s` files are a 6502's, `.asm` ones a Z80's, to be translated with the rules; `loader.s` is what BASIC runs |
| `c64/tools` | `z80to6502.py`: the translator; `c64gfx.py`: the pictures, and what colour everything is; `mkpic.py`, `packuni.py`, `mkdisk.py`, `mktape.py`; `c64.c` and `c64run.py`: the test harness, a C64 in place of its CPC; `playall.py` |
| `cpc/docs` | What `shots.py` goes by |
| `*/videos`, `common/videos` | What `cpc/tools/video.py` cuts a filmed game by: each machine's list, and what's the same in all; `moments.txt`, what `moments.py` looks for |
| `cpc/tests` | Scripts for the first game's `tools/cpcrun.py` |

A room is 32×22 cells, a width all three machines have. The CPC's other eight columns are GP Weird's.

## Loading

The loader (`loader.asm`) puts up the picture, then the game, which is one file. The title is another, `universe.9`, and so is each universe, `universe.0` and so on: its rooms, tiles, words and tune, packed. It's unpacked to #9000, where there's room for 10K, one at a time. By then the firmware is gone, so the readers are our own.

- **Disk:** AMSDOS's DATA format. Files are found by name, so the disk can be copied file by file. A sector that won't read is tried six times.
- **Tape:** 2000 baud, a record for each universe, in the order she visits them, after the picture, the game and the title: the mansion, BC, Martel, Doctor What, Star Trip, Star Skirmish, Christmas, the mansion reversed, the ending; then the title and the mansion again, for another go. How long a bit is gets measured on each leader. Records for other universes are passed over.
- Everything has a checksum. If something's wrong, she's told, and can put the disk back or rewind.
- **The loading picture** is in `loadscreen/`: the user's illustration with only the title left on it, in Mode 1 (black, white, orange, mauve), by the first game's `tools/loadscreen.py --mode 1`. `make.sh` there makes a disk with nothing else on it: RUN"REVERSE. On the disk REVIVE8BIT's screen comes first, for ten seconds or until SPACE.

## Log

### The videos of the Spectrum and the C64

- **Four more,** in Greek and in English: the Spectrum's (a 128K's) 6:00 and 6:01, the C64's 6:20 and 6:12. `make video` in each one's directory. The CPC's player plays them, `cpc/tools/film.py --on spectrum` or `c64`, on the machines the tests run on.
- **With the same seeds it's the same game on all three,** step by step, as far as the trebles in Star Trip, two thirds of the way. So the first half of the cuts is one list (`common/videos/start.txt`). For the rest, `cpc/tools/moments.py` finds what's worth seeing by what's being said, and writes the list.
- **The sound:** the Spectrum's is the CPC's chip at its own clock. The C64's goes through reSID, out of the VICE source that's already there for the packages (`c64/tools/buildsid.sh`), as a 6581. Measured for loudness, and compared with the CPC's note for note here and there; nobody's listened to it.
- **They're switched on properly:** the 128's menu is its own ROM's, running (`cpc/tools/boots.py`).
- They stop at the seven in a row, before the first Look: on the Spectrum the first one's hers.

### The videos, with the bonuses

- **Both filmed again,** in Greek and in English: 6:21 and 6:17. All four of the bonuses are in it, with the card at the end of each. Still nothing about how it ends.
- **Six games were played in each language** to choose one. In this one she leaves Martel with a single second of breath, and finds Thanos under the hat five times out of five. Again the languages part company at the trebles in Star Trip.
- **It showed up a mistake,** from when the C64 was short of room and what's only said in one universe went to that universe's file: a Norm and a Sleeping Angel turn up again in the mansion reversed, and there they'd have said something else, or rubbish. It was in all three machines' bonus versions; it isn't any more. `bonusbin.py` now reads the universes to see where each of those lines is wanted, and won't build if it's missing from one; and there's a test (`cpc/tests/finale_says.txt`).

### A bonus between universes

Asked for: something between the stages that can't cost her anything. Six were thought up, and four chosen. GP Weird stops for breath, so there's no clock, and nothing in one takes a curler. All of it perfect is 1000 points and a curler; or if she'd have had no use for one, twenty seconds more breath in the next universe.

| On the way to | | |
|---|---|---|
| BC, Doctor What, Star Skirmish, the mansion reversed | **Lost property** | She falls down the vortex, and catches his things: the white ones. A little faster every time |
| Martel | **Smash it!** | A taverna: 24 plates from either side, high and low, and the handbag |
| Star Trip | **Thanos here, Thanos there** | Three hard hats, and Bambis moving them. Five rounds |
| Christmas | **The flight of Lakis** | A catapult: the angle, the power, three goes. A hundred metres is perfect |

- **Lost property doesn't load.** It's in memory, and it's played on what's left of the vortex once the next universe has come. The other three are files of their own, half as long as a universe: one more load each, a second or two from the CPC's disk, about a quarter of a minute from a tape.
- **They have their own programs in their files** (`common/rules/bonus_files.asm`), put together with the game, so that they can call it, and cut off the end of it. Nothing had been loaded but data until now.
- **The C64 was 760 bytes short.** Whatever's only ever said in one universe has moved from the game to that universe's file, on all three machines, and the wrong Thanoses' things are his in another colour.
- **They can all be done perfectly.** `cpc/tools/bonus.py` plays them: with sure hands, lost property came out perfect 24 times in 24, at all four speeds, and the others each time they were tried. With unsure ones it broke 15 to 18 of the plates, and found two to five of the Thanoses.
- **Played through by itself** on a CPC, a C64, and a Spectrum of 48K and of 128K, the whole game with all seven of them, and all the tests pass on all three. The C64's were loaded in VICE as well, out of the Linux package. Not on real machines, and nobody's judged the fun of them yet.
- The tunes are opera, as ever: the Toreador Song, the gallop from *William Tell*, and the *Flight of the Bumblebee*.
- The videos were from before this, until they were filmed again (above).

### The Commodore 64's packages

- **Windows:** a zip with VICE 3.10's C64 as its own people release it, and a `.bat` that starts it with the disk. **Linux:** one file, `ReverseDangerousC64.run`, with the same compiled here, for any x86-64. Under half a minute to the menu, with nothing to type.
- **The disk is read by VICE's KERNAL traps,** not by a 1541 at its own speed, so a universe takes no time at all. In 3.10 the setting for that has a new name, `TrapDevice8`.
- **The arrow keys are a joystick** there. As a C64's cursor keys, up and right together come out as up and left: both need SHIFT, or neither does.
- A gamepad's second button is the Look. That hasn't been tried with a real one.
- The Commodore ROMs are in both, as they are in VICE. They're copyright, which is worth a thought before any public release.

### The Commodore 64: a tape, and a manual

- **The tape** has a loader of its own (`c64/src/tape.s`): three minutes to the title, 13 seconds at the most for a universe, with the vortex turning. The game works the motor, so PLAY stays down.
- **Tried** in the test harness at speeds from 14% slow to 14% fast, with holes, in the wrong place and not playing; and in VICE from LOAD to BC, with the real KERNAL. Not on a real datasette.
- **The menu and the mansion are loaded once,** and kept under the I/O, from a disk or a tape.
- **The manual,** in English and Greek, with the C64's own pictures.

### The Spectrum's packages

- **Linux:** one file, `ReverseDangerousZX.run`, with Fuse 1.10.2 compiled here. **Windows:** a zip with Fuse as its own people release it, and a `.bat` that starts it with the tape. Both run a 128K, which loads the whole tape by itself in about 20 seconds. Fuse's source is in both.
- **Not one `.exe`,** as the CPC has: Malwarebytes quarantined that on sight, as `Malware.AI`, a guess from what it looks like. The CPC's is made the same way, so it may meet the same.
- **The arrow keys** hold CAPS SHIFT on a 128K, and with SPACE that was BREAK: an interval in place of the handbag. It isn't any more.

### The Commodore 64

All of it, off a disk: see [planC64.md](planC64.md) for how.

- **The rules are translated, not written again.** 5,600 Z80 instructions go through `c64/tools/z80to6502.py` each time it's built.
- **They come out the same.** All the CPC's scripts that aren't about its own screen pass. The player that plays by itself has finished the game twice, and until Star Trip, where the Trebles listen to the tune, it has the CPC's score to the point.
- **It keeps up:** fifty turns a second, busy for a third of a frame as a rule. One turn in twenty takes two frames.
- **Run in VICE too,** with a real 1541's ROM: from LOAD to the mansion, a jump, the Look, and her mother on the phone. NTSC as far as the menu.

### The Spectrum's manuals

- The CPC's, with the tape, the keys, the two lines at the top and the sound as they are on this machine, and the same pictures taken again (`cpc/tools/shots.py --spectrum`).
- **Whatever's taped up is yellow now, and nothing that's live is.** There's no room in a cell for orange tape on something white, and most of the traps had come out white either way.
- It loads on a +2 and a +3 as well, as a 128K: tried in ZX-M8XXX as far as the menu.

### The Spectrum

All of it, on a 48K and on a 128K: see [planSpectrum.md](planSpectrum.md) for how.

- **Nothing in the rules had to change.** What wasn't the CPC's in `cpc/src` has gone to `common`: the music, the effects and what steps them (`common/sound`), reading the packed text, the main loop, and when GP Weird opens her mouth. The CPC's game is still the same, byte for byte.
- **The CPC's test scripts run on it,** all but the disk's and three that look at the CPC's screen, which have versions of their own. A player of its own has played the whole game on both machines, on the 48K with every universe off the tape (`make play`). For four universes it has the same score as on the CPC, to the point; in Star Trip the Trebles listen to the tune, and the games part.
- **It fits, with room:** 25K of game, and the biggest universe is 5.3K of 6K. Pictures take half to two thirds of what they do on the CPC, and the ROM reads the tape.
- **It keeps up:** fifty turns a second, busy for about a fifth of each, or a third on a 48K, where the beeper takes its share.
- **Run in two emulators:** the harness, with the real ROM reading the tape pulse by pulse, and ZX-M8XXX, from LOAD "" to the mansion, as a 48K and as a 128K.
- **The walls are plain.** The CPC's wallpaper has a dot here and there; on the Spectrum, where a dot takes the colour of whoever's in front of it, `zxgfx.py` leaves them out, and rooms read better. The stars out of doors stay, and so does the asylum's padding.
- Two small things to know: "follow the orange" is "follow the yellow" here, and ESC is ENTER (`spectrum/assets/text.txt` has all that the Spectrum says differently).

### After milestone 10: the videos again

- **Both videos have been filmed again** with the game as it is now: the new sound, the menu with its difficulty and the credit line, the taped traps that show, BATHCAVE over the pole. About five minutes twenty each, on normal, and still nothing about how it ends.
- **Twelve whole games** were played to choose one, all to the line-up, none needing a second go at a universe. `film.py` goes through hard, easy and normal in the menu first, and knows about the levels (it stopped at the first universe without them).
- **The languages part company** in Star Trip: a Greek line takes a different time to write, there's a treble more or less, and the rest of the game goes another way. (Last time they were together to the end, but for the odd treble.) So from there on `videos/reverse.txt` has a list of cuts for each. The Greek one has Hans Duet and the mortgages where the English one has Duke Jaywalker and Dark Wader.

### After milestone 10: easy, normal and hard

- **The menu has a difficulty** where GP Weird's lungs were. It starts on normal, and keeps what was chosen until the machine is switched off. The numbers are in `ending.asm` (LEVEL_*) and `breath_here`, the points in `cards.asm`.

| | Breath | The local Thanos | A second breath | A spare second |
|---|---|---|---|---|
| Easy | a quarter more | wanders | with half the traps live | 5 points |
| Normal | what the universe's file says | wanders | with half the traps live | 10 |
| Hard | about a fifth less | comes to her room whenever he's next door | no | 20 |

- **Normal is as hard as it was** before what she's left live stayed live: the breath in the universes' files has been cut by 25 to 40 seconds (the mansion 200 to 170, BC 230 to 200, Martel 300 to 260, Doctor What 250 to 225, Star Trip and Star Skirmish 230 to 200, Christmas 230 to 195, the mansion reversed 225 to 190). Easy has slightly more than there was.
- **How hard it is,** by `play.py --level`, 16 games each. Breath left is the average of those who got out:

| | Normal, average: left | Normal, hopeless: left | Hard, average: out, left | Hard, hopeless: out, left |
|---|---|---|---|---|
| The mansion | 70 | 54 | 16, 28 | 14, 22 |
| BC | 58 | 39 | 15, 22 | 6, 15 |
| Martel | 76 | 37 | 15, 36 | 3, 34 |
| Doctor What | 74 | 52 | 15, 37 | 10, 23 |
| Star Trip | 58 | 48 | 16, 30 | 8, 16 |
| Star Skirmish | 50 | 37 | 12, 16 | 8, 9 |
| Christmas | 42 | 36 | 12, 21 | 5, 6 |
| The mansion, reversed | 70 | 51 | 16, 37 | 9, 24 |

  On normal everybody got out, 5 of the hopeless in Martel and 1 in BC on a second breath.
- **REVIVE8BIT - 2026 - VASPER** is on the bottom line of the menu, below where rooms reach. The rest of the title has moved up a row to make space.

### After milestone 10: the sound, and the menu

Found by playing it.

- **The sound dragged.** It took one step per turn of the game, so whenever a turn ran over a fiftieth of a second the tune waited: 46 steps a second instead of 50 in a busy room, and up to eight frames of nothing at all on the way into another. It's in the interrupt now (`sound_irq` in `sound.asm`): 50 a second whatever the game's doing, with no gaps. Between universes it's still one long held note, because the disk and the tape need the interrupts off.
- **The menu flickered,** because every key rubbed all of it out and wrote it again, for nearly a tenth of a second. Now only the lines that change are written, over what was there, and nothing's rubbed out first.
- **BC says where the Bath Cave is:** a sign, BATHCAVE, over the pole and over the ladder in the manor. It's in tiles, so it's the same in both languages, and orange, so it shows when the power's off. Its letters are in the places of seven of the last game's tiles that no room here used.
- **BC's twelve traps can all be reached** (somebody couldn't find them): checked again on the map and in the program (`tests/route_bc.txt`). Two are in the Fortress of Soup, which has only one way in, the small portal on the asylum's top floor.
- **What she's left live stays live.** The local Thanos used to tape one trap up as he left a room she wasn't in. Now he only does it in front of her, where she can stop him (`tests/left_live.txt`).
- **Traps are easier to see.** Whatever's taped up lets nothing show through from behind, the valve, the cushion and the drum have a proper X of tape on them, and all of it blinks: its colours the other way round, a third of a second in every one and a quarter (`glint_update` in `sense.asm`). So do the postcards and the letter. And so do his chairs.
- **It's easier now.** Everybody still gets out, by `play.py` (16 games each), and with more breath to spare than the last time (with Bambis in it, below). An average player's seconds left, before and after: the mansion 63, 100; BC 55, 88; Martel 48, 116; Doctor What 74, 99; Star Trip 63, 93; Star Skirmish 51, 80; Christmas 40, 77; the mansion reversed 65, 104. (The breath has been cut since, to make up for it: above.)
- **The videos were from before all this,** the old sound and the old traps, until they were filmed again (above).
- The test harness (`../tools/cpcrun.py`) makes interrupts, for a game with a `SOUND_IRQ`; the first two games run in it as they did.

### Milestone 10: out of the door

- **The manuals,** eleven pages each, checked against the source. `tools/shots.py` takes their screenshots by script, each in its manual's language.
- **Windows and Linux:** one file each, with Caprice32 and the disk inside, by the first game's launchers (`tools/mkwin.sh`, `tools/mklinux.sh`). Both have been run here, on Windows and on Linux, as far as the menu.
- **The videos:** five minutes each, in Greek and in English, and nothing about how it ends. `tools/film.py` plays the whole game, title to line-up, and films it. The same seeds give the same game in either language, turn for turn, so one list of cuts does for both (`videos/reverse.txt`). The cuts go with the game as it is now, and have to be found again after changing it; `tools/video.py ... --sheet` shows them at a glance.
- **Whole games:** choosing one to film took ten, end to end in one go, which nothing had played before. She got to the line-up in all ten, never needing a second go at a universe.
- **The game itself hasn't changed** since Bambis: the same disk and the same tape.
- **Relax Dangerous** couldn't be built from a clean checkout, since its manuals: six lines of its Makefile had picked up a stray number. Put right; it builds the same disk and tape as before.

### Bambis

- **The nephew** paces one floor of two rooms in every universe, dressed for the occasion: a top hat, ears, wings, a scarf, other ears, a hood, an elf's hat, and in the reversed mansion the top hat again, upside down. The same six pictures of him are in the program, and each universe brings what goes on his head.
- **A selfie:** if he gets to her she has to stand there for two seconds. Then it's posted, and he has another follower. One of them is the local Thanos, who comes straight to that room.
- **What she can do about it:** jump over him, use the handbag (*That's how you unfollow someone*), or give him the Look. He posts that, too. A live trap works on him as on anybody.
- **Fourteen followers** to begin with, and he keeps count for the whole game.
- **How hard it is with him in it,** by `play.py`, average (16 games) and hopeless (8). It doesn't jump over him, which a person will:

| Breath left | Hopeless | Average |
|---|---|---|
| The mansion, of 200 | 52 | 63 |
| BC, of 230 | 39 | 55 |
| Martel, of 300 | 39 | 48 |
| Doctor What, of 250 | 51 | 74 |
| Star Trip, of 230 | 44 | 63 |
| Star Skirmish, of 230 | 45 | 51 |
| Christmas, of 230 | 33 | 40 |
| The mansion, reversed, of 225 | 50 | 65 |

  Everybody got out.
- **An old bug came out with him.** When an Angel caught her the room was set up again in the middle of the loop that goes through everybody in it, and the loop went on past the end of the list. Since milestone 6 that could change what it shouldn't; with one more in a room it could stop the game. One of 24 games at the TARDY did. The loop keeps its place now, and the Angels' test looks for it.

- **Memory:** 30.4K of the 36K.

### Milestone 9: the title

- **The title** is one more file with rooms, words and a script, like the ending. The last game promised that the third would be *Vote Dangerous*, so that's what comes up; then there's a high C, a vortex takes VOTE, and out comes REVERSE. SPACE or M goes straight to the menu.
- **The menu:** start, how to play, the language, how much breath GP Weird has, and the music. Deep lungs are a quarter more, short ones a fifth less.
- **How it began** is shown the first time the game's started after loading: the recital, the chandelier, row F, seat 13. M goes past it.
- **The best score** is under the menu, until the machine's switched off.
- **The way back:** M in the interval, or when it's over. From tape that means rewinding, and it says so.
- **The words** have been gone over in both languages, all of them. Most stayed as they were.
- **The tape:** the loader is an ordinary file, and everything after it is one long record each. The menu is there in just under three minutes.
- **The harness's tape deck** used to be wound back four seconds after a bad patch, whatever the game was doing. Now it waits for the end of the record, as a person would.
- **How hard it is with short lungs,** by `play.py`, at the North Pole, the tightest place there is, 16 games each: hopeless 16 got out (11 on a second breath), average 16 (7), expert 16 (2).
- **Memory:** 29.5K of the 36K. The disk has 95K on it, of 178K.

### Milestone 8: the finale

- **The mansion, reversed:** the four rooms, mirrored, with their traps in other places, and the concert hall, where every seat's taken. Norms, the Bulk, an Angel and a Red Jumper have come over from their own universes. The plan was to have the program mirror the rooms, to save space; but each universe is a file of its own and there's room in it, so they're mirrored beforehand, and the program is none the wiser.
- **GP Weird runs flat,** every 16 to 26 seconds, for five and a half. The tune sags by about a semitone, everything in magenta goes green, and left is right.
- **The line-up** is a universe to the loader, and none to the game: rooms, words, people and a script. Seven inspectors in the same hard hat, dealt at random. Whoever she's nearest to is in the panel, four times the size. M is the Look. On hers, after a moment, the pixel goes: the same one as at the end of *Relax Dangerous*. SPACE takes him home, once she's sure.
- **The endings,** all of the plan's: his cellar, the ovation, home; the seventh postcard if she has the other six; the hair, if she never once squeezed through a portal that wasn't open; a card for each of the six wrong ones, and then back to the line, where everybody's still in the same place. Then who wrote the music, Monday at the office, and a new game.
- **Out of breath** and **out of curlers** have the plan's second line as well.
- **The music:** *La donna e mobile* (*Rigoletto*, Verdi, 1851), the whole tune but one repeat, from John Chambers's [transcription](http://trillian.mit.edu/~jc/music/abc/Italy/song/LaDonnaEMobile_F.abc), an octave up. The accompaniment is ours.
- **How hard it is,** by `play.py`, 16 games each. It takes up to a second and a half to notice that left is right, or isn't any more:

| Breath left | Hopeless | Average | Expert | Average, going for the clean sweep |
|---|---|---|---|---|
| The mansion, reversed, of 225 | 46 | 49 | 83 | 11 of 16 needed the second breath |

  Everybody got out. With 200 seconds, as the mansion has, all 16 clean sweeps came down to the last second or past it, so there are 225.

- **Memory:** 28.8K of the 36K. The ending is the biggest file, 6.4K of its 10K. The disk has 54K on it, of 178K.

### Milestone 7: Star Skirmish and Christmas

- **Norm Troopers always miss.** Whatever they fire goes straight through her if she hasn't moved, jumped or ducked for eight frames. Dodge, and she may get in its way. The handbag still works.
- **The Farce:** on the Debt Star the Look also takes the tape off a trap, the nearest one ahead of her on her storey, however far. There's no vignette, so it takes no time. Once each time she's in a room, and it still has to be worked up for ten seconds.
- **Duke Jaywalker** never looks where he's going. He's a Red Jumper, to the program.
- **The opening text** is on the hangar wall, going off into the distance. It can't be read. The **exhaust port** is a trap like the others, with something of its own to say.
- **Chimneys** go down like the Bath Pole, and up as well: a tap of UP at the bottom and she's on the roof. `route.py` knows about them.
- **The letter** in the post room, from 1712, takes three captions to read. It's worth what a postcard is, and doesn't count as a trap.
- **Ice** is wet paint with another picture. **Snowballs** are what elves throw.
- **The music:** the Soldiers' Chorus from *Faust*, as planned, from the MIDI file in [Project Gutenberg's edition](https://www.gutenberg.org/ebooks/45806). There was nothing to read the Evening Prayer from, so Christmas has another tune from *Hansel and Gretel*, "Brother, come and dance with me", all sixteen bars of it, from Frank Nordberg's [transcription](http://trillian.mit.edu/~jc/music/abc/mirror/musicaviva.com/humperdinck-engelbert/humperdinck-kjaere-kom-og.abc) at Musica Viva.
- **Put right:** milestone 6 had two telephone calls that weren't the plan's. They are now. And a sign in the workshop meant to say SHUT didn't, quite. It says NO!
- **How hard it is,** by `play.py`, 16 games each:

| Breath left | Hopeless | Average | Expert | Average, going for the clean sweep |
|---|---|---|---|---|
| Star Skirmish, of 230 | 40 | 52 | 56 | 9 of 16 needed the second breath |
| Christmas, of 230 | 31 | 48 | 76 | 11 of 16 needed the second breath |

  Everybody got out of both, after the player had been taught that SPACE does nothing on a ladder: at first half of them stood on one in the sleigh hangar until GP Weird ran out. The "?" doesn't come up on ladders any more. The player doesn't know about the Farce, or that Norms miss if she stands still; a person who does has it easier.

- **Memory:** 27.4K of the 36K; the two new ones are 5.6K each of their 10K. On the disk, everything together takes 45K of 178.

### Milestone 6: Doctor What and Star Trip

- **Time hiccups** in the TARDY. Every 26 to 47 seconds, the last five run backwards: the game keeps where she was, 64 places at four frames each, and walks her through them from the end, through doors and all. The breath comes back, and a trap set off in that time is taped up: it never happened. She keeps the points.
- **Sleeping Angels** come at her when she's on their floor and facing the other way. One that gets to her sends her back to where she came into the room. They have two pictures: standing still, and what they look like when she isn't looking. Only the player ever sees that one.
- **Dulleks** can't do stairs. No code was needed: nobody but Tasha can.
- **The ship is hit** every 13 to 23 seconds, and everybody slides the same way for a second and a half, whether it leans or not. That can take her into the next room.
- **Trebles.** One to a room, and twice as many whenever GP Weird comes to a long note, up to sixteen. They slow her down; the handbag clears a path. The plan had them as the first to go if it got too much. They stayed.
- **Red Jumpers** head for any live trap on their floor. The first time is worth points. There's always another one.
- **The transporter** is a pair of small portals, and her handbag gets there first: whoever's standing on that floor is flat out when she arrives.
- **The music isn't what the plan said,** because it had to be checked this time. No notes for Ponchielli's *Dance of the Hours* could be found to read. Doctor What has Offenbach's Barcarolle from *The Tales of Hoffmann* instead, whose words are about time flying and not coming back; the notes are from Frank Nordberg's transcription at Musica Viva (in John Chambers's [ABC collection](http://trillian.mit.edu/~jc/music/abc/mirror/musicaviva.com/offenbach-jaques/offenbach-barcarole.abc)), and the second half is ours. Star Trip has *The Flying Dutchman*, as planned, but the Sailors' Chorus and not the overture: the top line of the MIDI file in [Project Gutenberg's edition](https://www.gutenberg.org/ebooks/31963).
- **How hard it is,** by `play.py`, 16 games each:

| Breath left | Hopeless | Average | Expert | Average, going for the clean sweep |
|---|---|---|---|---|
| Doctor What, of 250 | 62 | 75 | 93 | 10 of 16 needed the second breath |
| Star Trip, of 230 | 53 | 66 | 89 | 9 of 16 needed the second breath |

  Everybody got out of both. (In Doctor What some of the breath comes back, with the hiccups.)

- **Memory:** 27.0K of the 36K; Doctor What and Star Trip are 5.3K and 5.6K of their 10K.

### Milestone 5: BC and Martel

- **BC** has its manor, asylum and Fortress of Soup. **Lights out** is a change of inks: the walls go black, white goes dark blue, and orange stays, so what can be seen is the floors, her hair, and tape. It lasts under five seconds, every twelve to seventeen. The Bath Pole takes her from the manor to the bottom of the cave without stopping, and doesn't take her up.
- **Martel** has six rooms, wet paint on the rainbow bridge (she slides), and **the Snap.** Two seconds after its Thanos walks in on two or more live traps, the oven glove goes up; three seconds later half of them are safe. The Look stops it, and so does the handbag: there's a test for each.
- **What a universe may have** is in its file: who's there and whether they throw or talk (`people`, up to four kinds), `rule dark` or `rule snap`, and a pair of small portals (`doors`). Rooms may have two things that look like traps and aren't: a decoy, which is a chair, and a postcard, worth 500 points and pinned to the curtain under GP Weird. Neither counts towards the danger.
- **The music** for Martel is the *Ride of the Valkyries*, Wagner, 1856. There was no score to be had that could be read by machine, so the famous four bars are **from memory and haven't been checked against one**. The four after them are ours. `music.py` does 9/8 now.
- **How hard it is,** by `play.py`, 16 games each:

| Breath left | Hopeless | Average | Expert | Average, going for the clean sweep |
|---|---|---|---|---|
| BC, of 230 | 43 | 62 | 81 | 11 of 16 needed the second breath |
| Martel, of 300 | 42 | 66 | 84 | 11 of 16 needed the second breath |

  Everybody got out of both. Hardly anyone needed a second breath just for that: 1 of 48 in BC, 4 of 48 in Martel.

- **The harness** can check that a picture is really on the screen (`shown`). It was needed: for a while every route test passed with a bar of soap where Tasha should have been.
- **Memory:** 25.6K of the 36K; BC and Martel are 5.5K and 5.6K of their 10K.

### Milestone 4: the mansion, with people in it

- **The locum.** The mansion had no Thanos of its own in the plan. It's a doctor's surgery, so it has a locum. He takes one floor of a room at a time; any live trap he passes, he sets off, to be sure, and tapes up. When Tasha isn't in the room he does one as he leaves, and she hears it. The portal can shrink again.
- **Everybody is the same kind of thing** (`people.asm`): the Look, the handbag and a live trap work on all of them. What's thrown can be ducked, jumped or, with the handbag, sent back.
- **Mrs Eternia** takes GP Weird's place in the panel, and rings once in each universe. The right answer is worth 100 points and about seven seconds.
- **Out of breath:** with half the traps live GP Weird snatches another, once, and there's no bonus. Otherwise that's that. The bonus is ten points a second, and a thousand for leaving nothing safe; there's none for squeezing through early.
- **How hard it is.** `play.py` plays the real program, with a person's hesitations and slips, from hopeless to expert. With 240 seconds in the mansion everybody got out with time to spare, and nobody had a reason to leave early. With 200, and a locum who's quicker about it, 16 games each:

| | Hopeless | Average | Expert |
|---|---|---|---|
| Got out | 16 | 16 | 16 |
| Breath left, of 200 | 42 | 68 | 85 |
| Traps taped up again | 6.0 | 4.2 | 3.2 |
| Going for the clean sweep: needed the second breath | | 9 of 16 | 2 of 16 |

  It knows the way, and a person doesn't, so for a person it's harder than that. How long the locum stays (`stay`) and how long the breath lasts are in the universe's file.
- **Memory:** 24.4K of the 36K; a universe is about 3.9K of its 10K, with its people in it.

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
