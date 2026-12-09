# Dangerous II: Relax Dangerous

The sequel to [Build Dangerous](../README.md): Inspector Thanos on holiday, sworn not to work. Amstrad CPC 64K, Mode 1, English and Greek. The story: [English](../DangerousII_en.md), [Ελληνικά](../DangerousII.md).

## Status

**Milestone 6: all six stops, and the finale. The game plays from the title screen to the end**, in both languages. Build Dangerous's engine, copied and changed; new title, text, people, trap tells and rooms. Runs in Caprice32 from disk as a CPC 464.

| Stop | Rooms | |
|---|---|---|
| 1. Lower Nowhere Airport | 4 | Done |
| 2. The *Unsinkable II* | 6 | Done |
| 3. The All In Hotel | 6 | Done |
| 4. The Pharaoh's Tomb | 6 | Done |
| 5. The Avalanche | 6 | Done |
| 6. The Grand Volcano | 8 | Done |

The manuals: [English](manual.md) ([PDF](manual.pdf)), [Ελληνικά](manual_gr.md) ([PDF](manual_gr.pdf)).

## Build

    make            # build/rd.dsk: RUN"RD; build/rd.cdt, the tape: RUN"" (|TAPE first, with a disc drive)
    make windows    # build/win: RelaxDangerous.exe, with the emulator inside, and a zip of it (from WSL)
    make linux      # build/linux: RelaxDangerous.run, the same for Linux, and a tar.gz of it (caprice32 snap)
    make manual     # the manuals' PDFs (pip install markdown fpdf2)
    make shots      # their screenshots again, in both languages, from docs/shots.txt
    make video      # build/video: five minutes of it, in Greek and in English, 1920x1080, with sound (ffmpeg, caprice32 snap)
    make test       # headless runs of tests/*.txt; screenshots in build/shots
    make art        # redraw assets/gfx, after editing tools/art.py

Run from this directory. Needs rasm, iDSK, and Python with Pillow and z80. The test harness is the first game's, `../tools/cpcrun.py`.

## What's new in the engine

- **Tasha** (`src/tasha.asm`, `tests/tasha.txt`) goes through to a neighbouring room every 8-13 seconds, at random. A second and a half before she walks in on Thanos he hears her flip-flops. If she is on his storey, and facing him or right beside him, as he sets a trap off, then it costs a hat once he's back on his feet. Behind her back or on another floor is safe. Room files: `tasha <xmin> <xmax> <feet row>`; without one she never appears in that room.
- **Alibis**: an ice cream (`hazard alibi <x> <row>`) is picked up with SPACE, shows in the HUD, and is used up the next time she sees him. It melts between stops.
- **Bambis's selfies** bring Tasha to the room (`tests/people.txt`).
- **Lakis on the phone** (`src/phone.asm`, `tests/lakis.txt`): one more bandage on his portrait, up to four, for every wrong answer, for the rest of the trip.
- **Siesta** (`src/siesta.asm`, `tests/siesta.txt`), in place of blackouts, from the second stop on: for 8 seconds everyone is asleep, but a trap wakes the place up and costs a hat.
- **The ship rolls** (`src/roll.asm`, `tests/ship.txt`; a building file with `rolls`): every 14-24 seconds she leans to one side for four. All floors slide that way, Down hangs on, and a barrel comes along his floor to be jumped.
- **The conga line** (`src/conga.asm`, `tests/hotel.txt`; a building file with `conga`): drums, then three dancers along Thanos's floor. Caught, he goes to the end of it, and into the next room if there is one. A jump goes over them.
- **The timeshare** (`hazard share <x> <row>`): a free gift that feels like a trap. Thirteen seconds of sales talk, and the gift is an ice cream, so an alibi. It needn't be touched for a postcard.
- **The Pharaoh's curse** (`src/curse.asm`, `tests/tomb.txt`; a building file with `curse`): every 25-45 seconds, for six, left is right. The Pharaoh's own traps (`hazard spikes|boulder|blade <x> <row>`) feel like traps but are safe, and needn't be touched for a postcard: Thanos passed them in 1374 BC. Reading that brings the curse on for ten seconds. A round T on the wall gives them away.
- **Mrs Eternia on skis** (`src/conga.asm`, `tests/ski.txt`; a building file with `skis`): the conga line with one dancer, three times as fast. She trips him up as she goes by, for half a hat; jump. At the same place, a trap going off brings an **avalanche** (`src/roll.asm`): a snowball along his floor.
- **Ice** (`"` in room files, `src/player.asm`): he slides four cells on after he stops walking. Down stops him.
- **The Grand Volcano** (`tests/volcano.txt`; a building file with `volcano`): **earthquakes** are the ship's rolling, with lumps of lava for barrels. **Lava** (`λ` in room files, `src/player.asm`) makes him hop, half a hat a hop; a jump takes him over it. Don Mustachio's **policies** (`hazard evidence <x> <row>`) are under the bar, which is what Lakis's call there is about. There's no exit door: once every postcard has gone, SPACE on **the cork** (`hazard cork <x> <row>`) is the way out.
- **The finale** (`src/finale.asm`, `tests/finale.txt`): round the world on a champagne cork, past all six stops backwards; the wedding; the twist. It ends one way with the policies and another without, and with no Misses on the whole trip there's a dance. Then Monday. Fire hurries it along rather than skipping it. Its words are a second page of `strings.txt`, after the `---`: string ids are bytes, and the first page is nearly full.
- **Music** (`assets/music.txt`, `tools/music.py`, `src/music.asm`, `tests/music.txt`; `music <tune>` in a building file): a tune for the title and one for every stop, each a melody and a chord a bar, about 80 bytes. The melody has channel C; a bass and arpeggiated chords use A and B whenever the effects leave them free. S turns it off. It stops for the siesta and the pause, and hurries through the last half minute. The tunes: two of our own (title, airport) and the tomb's; *Drunken Sailor* on the ship, *La Cucaracha* at the hotel, *The Blue Danube* on the ice, *In the Hall of the Mountain King*, faster and faster, in the volcano, and the *Bridal Chorus*: traditional, or long out of copyright.
- **Water slides**: the first game's escalators (`n` `N` down, `u` `U` up). At the hotel, one goes up.
- **A stop's own outdoor scene and opening lines**: `outdoor <room>` and `intro` with four strings, in the building file. The ship is boarded from a quay.
- **Baggage belts** (`>` and `<` in room files, `src/player.asm`, `tests/belt.txt`): floor that carries him along; quick to walk with, slow against.
- **A stop's own captions**: `caption <type> <STRING_ID>` in a building file replaces the usual excuse for that trap. At the airport the live socket is "just charging" rather than a jacuzzi.

Kept as they were, with new art and words: rooms, stairs, traps, the jump and the duck, the "?", the hint windows, the fun team (the workers, in the source), Don Mustachio (the owner; on the ship, in the theatre), pause, results.

`tools/art.py` builds every sheet: the first game's (`../assets/gfx`) with the new pictures drawn over them, so no Aseprite is needed.

## Video

`make video`: `build/video/relax_dangerous_gr.mp4` and `relax_dangerous_en.mp4`, five minutes exactly each, in Greek and in English, and not a word about how it ends. Each is cut from a game of its own: the words take longer or shorter to type, so from the first scene on the dice fall differently. `tools/play.py` plays a whole game, title to credits, with everyone switched on (18 minutes of it, recorded in five): it plans its way round with `tools/route.py`, waits for Tasha to look away, jumps, ducks, advises Lakis, and lets the funny things go wrong once each. `tools/ay.c` plays back the sound. `tools/video.py` makes the cuts listed in `videos/trip_gr.txt` and `videos/trip_en.txt`, by frame number; they go with this version of the game, and have to be found again after changing it (`video.py ... --sheet` shows them at a glance).

## Loading

The loading picture is the user's illustration (`assets/gfx/loadscreen.jpg`). The first game's `../tools/loadscreen.py` makes it a Mode 0 screen, in 16 inks picked by hand; what's lost at 160x200 (the toaster's sparks, Tasha's eyes, the star on the cork) is drawn back in, pixel by pixel, from `assets/gfx/loadscreen_touchup.txt`. `src/loader.asm` shows it as it loads, then loads the game, and the picture stays up until the title screen. On disk it comes after REVIVE8BIT's screen. On tape the picture and the game are one long record each, with none of the firmware's stops every 2K: 3.3 minutes rather than 5.9.

## Memory

The file on the disk is the game packed (ZX0, 45K in 31K) with a small unpacker (`src/unpack.asm`): it loads below #A600, where AMSDOS lives, and in about a second it unpacks to #0040 and starts. `tools/checkpack.py` runs the unpacker at every build and checks what comes out. The tests run the unpacked game, `build/rd.bin`.

The game may go up to #B800, where its variables are. Two things stay packed in memory until they're used: the text (`pack_text` in `tools/cpcgfx.py`, `unpack_string` in `src/text.asm`), and each room's tiles (ZX0; `unpack` in `src/room.asm`). The sprites' masks are stored a bit a pixel. With all six stops, the finale and the test gallery, and the music, that leaves 0.9K.

## Log

- 2026-12-09: The video in English too.
- 2026-12-07: A five-minute video, cut from a game that plays itself.
- 2026-12-07: Linux: one self-extracting file with the game and Caprice32 in it (`tools/mklinux.sh`; the first game's launcher). Run here, unpacked from the tar.gz into a folder with a space in its name: REVIVE8BIT, the loading picture, the title and the first room seen. Its sound was recorded rather than heard.
- 2026-12-07: The manuals, in English and Greek, nine pages each, checked against the source. Their screenshots are taken by script (`tools/shots.py`), each in its manual's language.
- 2026-12-07: The music. Twenty-one test scripts, all passing; what the sound chip plays checked against the tunes, note by note.
- 2026-12-07: Windows: one exe with the game and Caprice32 in it (`tools/mkwin.sh`; the first game's launcher). Run on Windows: the loading picture, the title and the first scene seen.
- 2026-12-07: The user's loading picture, in place of the painted one.
- 2026-12-07: The loading picture, and the tape. Seen loading in Caprice32: from disk as a 464 and a 6128, from tape as a 464.
- 2026-12-07: Milestone 6, the Grand Volcano and the finale. Twenty test scripts, all passing; eight runs of random keys there, one from each room; the cork, the tour and the wedding seen in Caprice32 as a CPC 464.
- 2026-12-07: Rooms packed and sprite masks tightened, for 5K more room.
- 2026-12-06: Milestone 5, the Avalanche. Seventeen test scripts, all passing; six runs of random keys there; the rink, and Mrs Eternia, seen in Caprice32 as a CPC 464.
- 2026-12-06: The game packed, unpacking itself at boot, for 4.5K more room.
- 2026-12-06: Milestone 4, the Pharaoh's Tomb. Fifteen test scripts, all passing; ten runs of random keys there; its first room seen in Caprice32 as a CPC 464.
- 2026-12-06: Milestone 3, the All In Hotel. Thirteen test scripts, all passing; six runs of random keys there; the conga seen in Caprice32 as a CPC 464.
- 2026-12-06: The text packed, for 4K more room.
- 2026-12-06: Milestone 2, the *Unsinkable II*. Eleven test scripts, all passing; six runs of random keys aboard; the ship's first room seen rolling in Caprice32 as a CPC 464.
- 2026-12-06: Milestone 1. Nine test scripts, all passing; also six runs of random keys with everyone switched on.
