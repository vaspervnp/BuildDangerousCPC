# Dangerous III: Reverse Dangerous, for the ZX Spectrum, 48K and 128K. Run from this directory. The game itself, its
# rooms, words and pictures are in ../common; the test harness is made out of the first game's.
RASM ?= rasm
PY   ?= python3
B    := build
C    := ../common
GFX  := $(C)/assets/gfx
CONV := $(PY) $(C)/tools/convert.py
ZX   := $(PY) tools/zxgfx.py

UNIVERSES := mansion bc martel what trip skirmish christmas finale ending title # in the order of UNIVERSES in convert.py
UNIFILES  := $(UNIVERSES:%=$(B)/%.uni)
# What's between some of them. Their programs come with the game's, so their files are made after it.
BONUSES   := plates cups flight
BONUSFILES := $(BONUSES:%=$(B)/%.uni)
STOPS     := $(UNIVERSES) $(BONUSES)
# In the order they come on the tape, after the game. (A 128K takes the first thirteen.)
TAPE_UNIS := 9 0 1 10 2 3 11 4 5 12 6 7 8 9 0
PLACES    := $(filter-out ending title,$(UNIVERSES))

FACES := $(B)/weird.bin $(B)/eyes.bin $(B)/mouths.bin $(B)/mother.bin $(B)/mother_mouths.bin
BINS  := $(FACES) $(patsubst %,$(B)/%.bin,portal portal_small vignettes acts bambis lost traps vortex tiles font tasha duck)

all: $(B)/rv.tap

$(B):
	mkdir -p $@

$(B)/tiles.bin $(B)/portal.bin $(B)/portal_small.bin $(STOPS:%=$(B)/tiles_%.bin): $(B)/%.bin: $(GFX)/%.png tools/zxgfx.py | $(B)
	$(ZX) tiles $< $@

$(B)/font.bin: $(GFX)/font.png tools/zxgfx.py | $(B)
	$(ZX) font $< $@

$(B)/tasha.bin: $(GFX)/tasha.png tools/zxgfx.py | $(B)
	$(ZX) sprites $< $@ --mirror

$(B)/duck.bin $(B)/acts.bin $(B)/vignettes.bin $(B)/bambis.bin $(B)/lost.bin $(PLACES:%=$(B)/costume_%.bin) $(STOPS:%=$(B)/people_%.bin): $(B)/%.bin: $(GFX)/%.png tools/zxgfx.py | $(B)
	$(ZX) sprites $< $@

$(B)/traps.bin: $(GFX)/traps.png tools/zxgfx.py | $(B)
	$(ZX) traps $< $@

$(PLACES:%=$(B)/thing_%.bin) $(BONUSES:%=$(B)/thing_%.bin): $(B)/%.bin: $(GFX)/%.png tools/zxgfx.py | $(B)
	$(ZX) sprites8 $< $@

$(B)/thing_title.bin: $(GFX)/thing_title.png tools/zxgfx.py | $(B)
	$(ZX) raw $< $@ 256

$(B)/thing_ending.bin: $(GFX)/people_ending.png tools/zxgfx.py | $(B)
	$(ZX) closeup $< $@

$(B)/vortex.bin: $(GFX)/vortex.png tools/zxgfx.py | $(B)
	$(ZX) vortex $< $@

$(FACES) &: tools/faces.py | $(B)
	$(PY) $< $(B)

$(B)/text/%.txt: $(C)/assets/text/%.txt assets/text.txt tools/zxtext.py
	mkdir -p $(B)/text
	$(PY) tools/zxtext.py $* $@

$(B)/strings.asm: $(B)/text/strings.txt $(GFX)/font.png $(C)/tools/convert.py | $(B)
	$(CONV) text $< $@ $(GFX)/font.png

# A universe: its rooms, its words, its tune, its pictures; and all that as one packed file.
$(STOPS:%=$(B)/%.asm): $(B)/%.asm: $(C)/assets/universes/%.txt $(wildcard $(C)/assets/rooms/*.txt) $(C)/tools/convert.py | $(B)
	$(CONV) universe $< $@

$(STOPS:%=$(B)/text_%.asm): $(B)/text_%.asm: $(B)/text/%.txt $(GFX)/font.png $(C)/tools/convert.py | $(B)
	$(CONV) text $< $@ $(GFX)/font.png uni

$(STOPS:%=$(B)/tune_%.asm): $(B)/tune_%.asm: $(C)/assets/music.txt $(C)/tools/music.py | $(B)
	$(PY) $(C)/tools/music.py $< $@ $*

$(PLACES:%=$(B)/%.uni): $(B)/%.uni: $(B)/costume_%.bin
$(UNIFILES): $(B)/%.uni: $(B)/%.asm $(B)/text_%.asm $(B)/tune_%.asm $(B)/tiles_%.bin $(B)/people_%.bin $(B)/thing_%.bin src/layout.asm tools/packuni.py ../cpc/tools/packuni.py $(wildcard $(C)/assets/scenes_*.asm) $(C)/rules/scripts.asm
	$(PY) tools/packuni.py $* $(B)

$(B)/sizes.asm: $(UNIFILES) tools/packuni.py
	$(PY) tools/packuni.py --sizes $(B)

BONUS_PARTS := $(B)/own_text.asm $(foreach n,$(BONUSES),$(B)/$(n).asm $(B)/tune_$(n).asm $(B)/tiles_$(n).bin $(B)/people_$(n).bin $(B)/thing_$(n).bin)

# What the bonuses say, and what's only said in one universe, by name.
$(B)/own_text.asm: $(STOPS:%=$(B)/text_%.asm) $(C)/tools/bonusbin.py $(wildcard $(C)/assets/universes/*.txt $(C)/assets/rooms/*.txt)
	$(PY) $(C)/tools/bonusbin.py text $(B)

# The game. The bonuses' programs are at the end of it (../common/rules/bonus_files.asm), and go in their own files.
$(B)/rv.bin $(BONUSFILES) &: $(filter-out src/loader.asm,$(wildcard src/*.asm)) $(wildcard $(C)/rules/*.asm) $(wildcard $(C)/sound/*.asm) $(BINS) $(B)/strings.asm $(B)/sizes.asm $(BONUS_PARTS) $(C)/tools/bonusbin.py tools/packuni.py
	$(RASM) src/main.asm -I. -Isrc -I../ -ob $(B)/all.bin -os $(B)/rv.sym -s -sl
	$(PY) $(C)/tools/bonusbin.py cut $(B) src/layout.asm
	set -e; for n in $(BONUSES); do $(PY) tools/packuni.py $$n $(B); done
	$(PY) $(C)/tools/bonusbin.py sizes $(B) tape

# The game packed, and checked: from the top of memory it has to unpack down to #8000 without catching up with itself.
$(B)/game.bin: $(B)/rv.bin tools/packgame.py
	$(PY) tools/packgame.py $< $@

$(B)/revive8b.scr: ../../assets/revive8b.scr tools/mkscr.py | $(B)
	$(PY) tools/mkscr.py $< $@ --crop 30,20,290,190 --strength .4 --contrast 1.4 --saturation 1.5 --pull 100000 --preview $(B)/revive8b.png

$(B)/loading.scr: ../loadscreen/loadscreen.jpg tools/mkscr.py | $(B)
	$(PY) tools/mkscr.py $< $@ --crop 50,0,1950,1125 --saturation 1.7 --contrast 1.5 --sharpen 120 --strength .5 --pull 120000 --preview $(B)/loading.png

$(B)/loader.bin: src/loader.asm $(B)/revive8b.scr $(B)/game.bin
	$(RASM) $< -I. -DGAME_SIZE=$$(stat -c %s $(B)/game.bin) -ob $@

$(B)/rv.tap: $(B)/loader.bin $(B)/loading.scr $(B)/game.bin $(UNIFILES) $(BONUSFILES) tools/mktap.py
	$(PY) tools/mktap.py $@ $(B)/rv.tzx "REVERSE" $(B)/loader.bin $(B)/loading.scr $(B)/game.bin $(foreach n,$(TAPE_UNIS),$(B)/tape/universe.$(n))

# Headless runs (tools/zxrun.py): the CPC's scripts, for the rules are the same, except where this machine has its own in
# tests; on a 128K. And tests/48, on a 48K, which gets its universes off the tape.
RUN := $(PY) tools/zxrun.py $(B)/rv.bin --sym $(B)/rv.sym --tap $(B)/rv.tap --out $(B)/shots
SAME := $(filter-out travel_disk.txt $(notdir $(wildcard tests/*.txt)),$(notdir $(wildcard ../cpc/tests/*.txt)))

test: all
	@set -e; for t in $(SAME:%=../cpc/tests/%) $(wildcard tests/*.txt); do echo "== $$t"; $(RUN) --script $$t; done
	@set -e; for t in tests/48/*.txt ../cpc/tests/smoke.txt; do echo "== $$t, 48K"; $(RUN) --48 --script $$t; done

# The whole game, by itself, on both: a few minutes each.
play: all
	$(PY) tools/playall.py $(B)/play128
	$(PY) tools/playall.py $(B)/play48 --48 --lang gr

# The manuals, English and Greek, as PDFs (needs: pip install markdown fpdf2). `make shots` takes their screenshots
# again, by the CPC's script (../cpc/docs/shots.txt).
manual: manual.pdf manual_gr.pdf

manual.pdf manual_gr.pdf: %.pdf: %.md ../../tools/mkmanual.py $(wildcard docs/img/*.png docs/img/*/*.png)
	$(PY) ../../tools/mkmanual.py $< $@ 80

shots: all
	cd ../cpc && $(PY) tools/shots.py --spectrum

# One file each, with Fuse inside, and an archive of it with the manuals (build/win, from WSL; build/linux). See tools/fuse.sh.
windows linux: all manual
	tools/mk$(@:windows=win).sh

clean:
	rm -rf $(B)

# The video: a whole game that ../cpc/tools/film.py plays by itself, once in Greek and once in English, cut as videos/reverse.txt
# says: build/video/reverse_dangerous_zx_{gr,en}.mp4, 1920x1080. Needs ffmpeg.
video: $(B)/video/reverse_dangerous_zx_gr.mp4 $(B)/video/reverse_dangerous_zx_en.mp4

.PRECIOUS: $(B)/video/film_%.mkv
$(B)/video/film_%.mkv: $(B)/rv.tap $(B)/rv.bin ../cpc/tools/film.py ../cpc/tools/play.py $(C)/tools/route.py
	mkdir -p $(B)/video
	$(PY) ../cpc/tools/film.py $(abspath $(B))/video/film_$* --on spectrum --lang $* --seeds 15,15,15,15,15,15,15,15

$(B)/ay: ../../DangerousII/tools/ay.c | $(B)
	$(CC) -O2 -DAY_HZ=1773400 -DFRAME_T=69888 -o $@ $< -lm

$(B)/video/reverse_dangerous_zx_%.mp4: videos/reverse.txt $(wildcard $(C)/videos/*.txt) $(B)/video/film_%.mkv $(B)/ay ../cpc/tools/video.py ../cpc/tools/boots.py ../../DangerousII/tools/video.py
	$(PY) ../cpc/tools/video.py --on spectrum $< $(B)/video/film_$* $(B)/ay $@

.PHONY: all clean test play manual shots video windows linux
.SECONDARY:
