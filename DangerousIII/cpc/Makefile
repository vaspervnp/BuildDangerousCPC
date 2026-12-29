# Dangerous III: Reverse Dangerous, for the Amstrad CPC. Run from this directory. The art, the
# rooms, the text and the rules are in ../common; the test harness is the first game's.
RASM ?= rasm
IDSK ?= iDSK
PY   ?= python3
B    := build
C    := ../common
CONV := $(PY) $(C)/tools/convert.py
GFX  := $(C)/assets/gfx

UNIVERSES := mansion bc martel what trip skirmish christmas finale ending title # in the order of UNIVERSES in convert.py
UNIFILES  := $(UNIVERSES:%=$(B)/%.uni)
# What's between some of them. Their programs come with the game's, so their files are made after it.
BONUSES   := plates cups flight
BONUSFILES := $(BONUSES:%=$(B)/%.uni)
STOPS     := $(UNIVERSES) $(BONUSES)
# In the order they come on the tape, after the game
TAPE_UNIS := 9 0 1 10 2 3 11 4 5 12 6 7 8 9 0
# The ones to walk about in
PLACES    := $(filter-out ending title,$(UNIVERSES))

BINS := $(B)/portal.bin $(B)/portal_small.bin $(B)/vignettes.bin $(B)/acts.bin $(B)/bambis.bin $(B)/lost.bin $(B)/traps.bin $(B)/mother.bin $(B)/mother_mouths.bin $(B)/vortex.bin $(B)/tiles.bin $(B)/font.bin $(B)/tasha.bin $(B)/duck.bin $(B)/weird.bin $(B)/mouths.bin $(B)/eyes.bin
ASMS := $(B)/strings.asm

all: $(B)/rv.dsk $(B)/rv.cdt

$(B):
	mkdir -p $@

# Only needed after editing common/tools/art.py.
art:
	$(PY) $(C)/tools/art.py

$(B)/tiles.bin $(B)/font.bin $(B)/portal.bin $(B)/portal_small.bin $(STOPS:%=$(B)/tiles_%.bin): $(B)/%.bin: $(GFX)/%.png $(C)/tools/convert.py | $(B)
	$(CONV) tiles $< $@

$(B)/tasha.bin: $(GFX)/tasha.png $(C)/tools/convert.py | $(B)
	$(CONV) sprites $< $@ --mirror

$(B)/duck.bin $(B)/acts.bin $(B)/vignettes.bin $(B)/bambis.bin $(B)/lost.bin $(PLACES:%=$(B)/costume_%.bin) $(STOPS:%=$(B)/people_%.bin): $(B)/%.bin: $(GFX)/%.png $(C)/tools/convert.py | $(B)
	$(CONV) sprites $< $@

$(B)/traps.bin $(PLACES:%=$(B)/thing_%.bin) $(BONUSES:%=$(B)/thing_%.bin): $(B)/%.bin: $(GFX)/%.png $(C)/tools/convert.py | $(B)
	$(CONV) sprites8 $< $@

$(B)/weird.bin: W := 64
$(B)/mouths.bin: W := 24
$(B)/eyes.bin: W := 32
$(B)/vortex.bin: W := 128
$(B)/mother.bin: W := 64
$(B)/mother_mouths.bin: W := 24
$(B)/thing_ending.bin: W := 64
$(B)/thing_title.bin: W := 256
$(B)/weird.bin $(B)/mouths.bin $(B)/eyes.bin $(B)/vortex.bin $(B)/mother.bin $(B)/mother_mouths.bin $(B)/thing_ending.bin $(B)/thing_title.bin: $(B)/%.bin: $(GFX)/%.png $(C)/tools/convert.py | $(B)
	$(CONV) raw $< $@ $(W)

$(B)/strings.asm: $(C)/assets/text/strings.txt $(GFX)/font.png $(C)/tools/convert.py | $(B)
	$(CONV) text $< $@ $(GFX)/font.png

# A universe: its rooms, its words, its tune, its tiles; and all that as one packed file.
$(STOPS:%=$(B)/%.asm): $(B)/%.asm: $(C)/assets/universes/%.txt $(wildcard $(C)/assets/rooms/*.txt) $(C)/tools/convert.py | $(B)
	$(CONV) universe $< $@

$(STOPS:%=$(B)/text_%.asm): $(B)/text_%.asm: $(C)/assets/text/%.txt $(GFX)/font.png $(C)/tools/convert.py | $(B)
	$(CONV) text $< $@ $(GFX)/font.png uni

$(STOPS:%=$(B)/tune_%.asm): $(B)/tune_%.asm: $(C)/assets/music.txt $(C)/tools/music.py | $(B)
	$(PY) $(C)/tools/music.py $< $@ $*

$(PLACES:%=$(B)/%.uni): $(B)/%.uni: $(B)/costume_%.bin
$(UNIFILES): $(B)/%.uni: $(B)/%.asm $(B)/text_%.asm $(B)/tune_%.asm $(B)/tiles_%.bin $(B)/people_%.bin $(B)/thing_%.bin src/layout.asm tools/packuni.py $(wildcard $(C)/assets/scenes_*.asm) $(C)/rules/scripts.asm
	$(PY) tools/packuni.py $* $(B)

BONUS_PARTS := $(B)/own_text.asm $(foreach n,$(BONUSES),$(B)/$(n).asm $(B)/tune_$(n).asm $(B)/tiles_$(n).bin $(B)/people_$(n).bin $(B)/thing_$(n).bin)

# What the bonuses say, and what's only said in one universe, by name.
$(B)/own_text.asm: $(STOPS:%=$(B)/text_%.asm) $(C)/tools/bonusbin.py $(wildcard $(C)/assets/universes/*.txt $(C)/assets/rooms/*.txt)
	$(PY) $(C)/tools/bonusbin.py text $(B)

# The game. The bonuses' programs are at the end of it (../common/rules/bonus_files.asm), and go in their own files.
$(B)/rv.bin $(BONUSFILES) &: $(wildcard src/*.asm) $(wildcard $(C)/rules/*.asm) $(wildcard $(C)/sound/*.asm) $(BINS) $(ASMS) $(BONUS_PARTS) $(C)/tools/bonusbin.py tools/packuni.py
	$(RASM) src/main.asm -I. -Isrc -I../ -ob $(B)/all.bin -os $(B)/rv.sym -s -sl
	$(PY) $(C)/tools/bonusbin.py cut $(B) src/layout.asm
	set -e; for n in $(BONUSES); do $(PY) tools/packuni.py $$n $(B); done

# The game packed, and what unpacks it.
$(B)/disk/game.bin: $(B)/rv.bin src/unpack.asm
	mkdir -p $(B)/disk
	$(RASM) src/unpack.asm -I. -ob $@ -wc
	$(PY) ../../DangerousII/tools/checkpack.py $@ $(B)/rv.bin

# The loading picture, in Mode 1; its inks; and the disk's BASIC loader, which shows REVIVE8BIT's screen
# first (10 seconds, or SPACE), then calls src/loader.asm.
LOADPIC := ../loadscreen/loadscreen.jpg
$(B)/disk/screen.bin $(B)/disk/rv.bas $(B)/inks.bin &: $(LOADPIC) ../../assets/revive8b.txt ../../tools/loadscreen.py
	mkdir -p $(B)/disk
	$(PY) ../../tools/loadscreen.py $< $(B)/disk/screen.bin $(B)/disk/rv.bas --inks-out $(B)/inks.bin --mode 1 \
	    --crop 50,0,1950,1125 --inks 0,26,15,5 --dither fs --strength .55 --saturation 1.5 --contrast 1.45 --sharpen 150 \
	    --splash ../../assets/revive8b.txt --loader a600

$(B)/disk/loader.bin: src/loader.asm $(B)/inks.bin
	$(RASM) $< -I. -ob $@

# The disk: RUN"RV (RV.BAS: REVIVE8B.SCR, LOADER.BIN, SCREEN.BIN, GAME.BIN); and the universes, as files.
$(B)/rv.dsk: $(B)/disk/rv.bas $(B)/disk/loader.bin $(B)/disk/screen.bin $(B)/disk/game.bin $(UNIFILES) $(BONUSFILES) ../../assets/revive8b.scr
	rm -f $@
	cp ../../assets/revive8b.scr $(B)/disk/revive8b.scr
	$(IDSK) $@ -n
	$(IDSK) $@ -i $(B)/disk/rv.bas -t 0
	$(IDSK) $@ -i $(B)/disk/revive8b.scr -t 1 -c c000
	$(IDSK) $@ -i $(B)/disk/loader.bin -t 1 -c a600 -e a600
	$(IDSK) $@ -i $(B)/disk/screen.bin -t 1 -c c000
	$(IDSK) $@ -i $(B)/disk/game.bin -t 1 -c 0040 -e 0040
	cd $(B)/disk && rm -f universe.a universe.b universe.c && cp universe.10 universe.a && cp universe.11 universe.b && cp universe.12 universe.c && for f in universe.[0-9a-c]; do $(IDSK) ../rv.dsk -i $$f -t 2; done

# The tape: RUN"" loads the loader, as the firmware saves it; that reads the picture and the game, one record
# each; and the game reads the rest: the title, then the universes, in the order she's in them.
$(B)/tape_rv.bin: $(B)/rv.bin src/unpack.asm
	$(RASM) src/unpack.asm -I. -DTAPE=1 -ob $@ -wc

$(B)/tapeldr.bin: src/loader.asm $(B)/inks.bin $(B)/tape_rv.bin
	$(RASM) $< -I. -DTAPE=1 -DGAME_SIZE=$(shell stat -c %s $(B)/tape_rv.bin 2>/dev/null) -ob $@

$(B)/rv.cdt: $(B)/tapeldr.bin $(B)/tape_rv.bin $(B)/disk/screen.bin $(UNIFILES) $(BONUSFILES) ../../tools/mkcdt.py
	$(PY) ../../tools/mkcdt.py $@ "DANGEROUS III:$(B)/tapeldr.bin:0xA600" @$(B)/disk/screen.bin @$(B)/tape_rv.bin \
	    $(foreach n,$(TAPE_UNIS),%$(B)/disk/universe.$(n))

# A walk through every storey of a universe (common/tools/route.py).
tests/route_%.txt: $(C)/assets/universes/%.txt $(wildcard $(C)/assets/rooms/*.txt) $(C)/tools/route.py $(C)/tools/convert.py
	$(PY) $(C)/tools/route.py $< $@

# Headless runs of every tests/*.txt, from the disk; and of tests/tape/*.txt from the tape, on decks that
# run true, slow and fast. Screenshots go to build/shots.
RUN := $(PY) ../../tools/cpcrun.py $(B)/rv.bin --sym $(B)/rv.sym --out $(B)/shots

test: all $(PLACES:%=tests/route_%.txt)
	@set -e; for t in tests/*.txt; do echo "== $$t"; $(RUN) --disk $(B)/rv.dsk --script $$t; done
	@set -e; for t in tests/tape/*.txt; do for v in 1 0.94 1.06; do echo "== $$t, speed $$v"; \
	  $(RUN) --tape $(B)/rv.cdt --tape-speed $$v --script $$t; done; done

# How hard is it? (tools/play.py)
play: all
	for u in $(PLACES); do for s in 0.1 0.5 0.95; do $(PY) tools/play.py --games 16 --universe $$u --hands $$s --head $$s; done; done

# The manuals, English and Greek, as PDFs (needs: pip install markdown fpdf2). `make shots` takes their
# screenshots again (docs/shots.txt).
manual: manual.pdf manual_gr.pdf

manual.pdf manual_gr.pdf: %.pdf: %.md ../../tools/mkmanual.py $(wildcard docs/img/*.png docs/img/*/*.png)
	$(PY) ../../tools/mkmanual.py $< $@ 86

shots: all
	$(PY) tools/shots.py

# Six minutes of it, cut (videos/reverse.txt) from a whole game that tools/film.py plays by itself, once in
# Greek and once in English: build/video/reverse_dangerous_{gr,en}.mp4, 1920x1080. Needs ffmpeg, a C
# compiler, and the caprice32 snap for the CPC's letters. The cuts go with the game as it was then: after
# changing it, find them again (build/video/film_en.events and film_gr.events).
video: $(B)/video/reverse_dangerous_gr.mp4 $(B)/video/reverse_dangerous_en.mp4

.PRECIOUS: $(B)/video/film_%.mkv
$(B)/video/film_%.mkv: $(B)/rv.dsk $(B)/rv.bin tools/film.py tools/play.py $(C)/tools/route.py
	mkdir -p $(B)/video
	$(PY) tools/film.py $(B)/video/film_$* --lang $* --seeds 15,15,15,15,15,15,15,15

$(B)/ay: ../../DangerousII/tools/ay.c | $(B)
	$(CC) -O2 -o $@ $< -lm

$(B)/video/reverse_dangerous_%.mp4: videos/reverse.txt $(wildcard $(C)/videos/*.txt) $(B)/video/film_%.mkv $(B)/ay tools/video.py ../../DangerousII/tools/video.py
	$(PY) tools/video.py $< $(B)/video/film_$* $(B)/ay $@

# Windows: one .exe with the game and the Caprice32 emulator inside, and a release zip with the manuals
# (build/win; run from WSL: the launcher is compiled by Windows' own csc.exe).
windows: $(B)/rv.dsk manual.pdf manual_gr.pdf
	tools/mkwin.sh

# Linux: one self-extracting ReverseDangerous.run with the game, Caprice32 (from the caprice32 snap) and
# its libraries, and a release tar.gz with the manuals (build/linux).
linux: $(B)/rv.dsk manual.pdf manual_gr.pdf
	tools/mklinux.sh

clean:
	rm -rf $(B)

.PHONY: all art test play manual shots video windows linux clean
