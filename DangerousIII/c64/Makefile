# Dangerous III: Reverse Dangerous, for the Commodore 64. Run from this directory. The game itself, its rooms, words and
# pictures are in ../common; the test harness is made out of the first game's.
PY   ?= python3
TASS ?= 64tass
B    := build
C    := ../common
GFX  := $(C)/assets/gfx
CONV := $(PY) $(C)/tools/convert.py
G64  := $(PY) tools/c64gfx.py

UNIVERSES := mansion bc martel what trip skirmish christmas finale ending title # in the order of UNIVERSES in convert.py
UNIFILES  := $(UNIVERSES:%=$(B)/%.uni)
# What's between some of them. Their programs come with the game's, so their files are made after it.
BONUSES   := plates cups flight
BONUSFILES := $(BONUSES:%=$(B)/%.uni)
STOPS     := $(UNIVERSES) $(BONUSES)
PLACES    := $(filter-out ending title,$(UNIVERSES))

FACES := $(B)/weird.bin $(B)/eyes.bin $(B)/mouths.bin $(B)/mother.bin $(B)/mother_mouths.bin
BINS  := $(FACES) $(patsubst %,$(B)/%.bin,portal portal_small vignettes acts bambis lost traps tiles font tasha duck) $(B)/vortex.zx0
TOOLS := tools/c64gfx.py ../spectrum/tools/zxgfx.py

all: $(B)/rv.d64 $(B)/rv.tap

$(B):
	mkdir -p $@

$(B)/tiles.bin $(B)/portal.bin $(B)/portal_small.bin $(STOPS:%=$(B)/tiles_%.bin): $(B)/%.bin: $(GFX)/%.png $(TOOLS) | $(B)
	$(G64) tiles $< $@

$(B)/font.bin: $(GFX)/font.png $(TOOLS) | $(B)
	$(G64) font $< $@

$(B)/tasha.bin: $(GFX)/tasha.png $(TOOLS) | $(B)
	$(G64) sprites $< $@ --mirror

$(B)/duck.bin $(B)/acts.bin $(B)/vignettes.bin $(B)/bambis.bin $(B)/lost.bin $(PLACES:%=$(B)/costume_%.bin) $(STOPS:%=$(B)/people_%.bin): $(B)/%.bin: $(GFX)/%.png $(TOOLS) | $(B)
	$(G64) sprites $< $@

$(B)/traps.bin $(PLACES:%=$(B)/thing_%.bin) $(BONUSES:%=$(B)/thing_%.bin): $(B)/%.bin: $(GFX)/%.png $(TOOLS) | $(B)
	$(G64) sprites8 $< $@

$(B)/thing_title.bin: $(GFX)/thing_title.png $(TOOLS) | $(B)
	$(G64) cells $< $@ 256

$(B)/thing_ending.bin: $(GFX)/thing_ending.png $(TOOLS) | $(B)
	$(G64) cells $< $@ 64

$(B)/vortex.bin: $(GFX)/vortex.png $(TOOLS) | $(B)
	$(G64) vortex $< $@

$(B)/vortex.zx0: $(B)/vortex.bin tools/packuni.py
	$(PY) tools/packuni.py --pack $< $@

$(FACES) &: $(wildcard $(GFX)/weird.png $(GFX)/mother*.png $(GFX)/eyes.png $(GFX)/mouths.png) $(TOOLS) | $(B)
	$(G64) faces $(GFX) $(B)

$(B)/text/%.txt: $(C)/assets/text/%.txt assets/text.txt ../spectrum/tools/zxtext.py
	mkdir -p $(B)/text
	$(PY) ../spectrum/tools/zxtext.py $* $@ assets/text.txt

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

BONUS_PARTS := $(B)/own_text.asm $(foreach n,$(BONUSES),$(B)/$(n).asm $(B)/tune_$(n).asm $(B)/tiles_$(n).bin $(B)/people_$(n).bin $(B)/thing_$(n).bin)

# What the bonuses say, and what's only said in one universe, by name.
$(B)/own_text.asm: $(STOPS:%=$(B)/text_%.asm) $(C)/tools/bonusbin.py $(wildcard $(C)/assets/universes/*.txt $(C)/assets/rooms/*.txt)
	$(PY) $(C)/tools/bonusbin.py text $(B)

# The rules, and the rest that's a Z80's, as a 6502's; and everything together.
$(B)/game.tas: $(wildcard src/*.asm src/*.s) $(wildcard $(C)/rules/*.asm $(C)/sound/*.asm) ../cpc/src/hud.asm ../spectrum/src/portal.asm $(B)/strings.asm $(B)/own_text.asm tools/z80to6502.py
	$(PY) tools/z80to6502.py src/main.asm $@

$(B)/rv.bin $(BONUSFILES) &: $(B)/game.tas $(BINS) $(BONUS_PARTS) $(C)/tools/bonusbin.py tools/packuni.py ../cpc/tools/packuni.py
	$(TASS) -q -a --long-branch --nostart -I . --labels=$(B)/rv.lab --vice-labels-numeric -L $(B)/rv.lst -o $(B)/all.bin $<
	cp $(B)/all.bin $(B)/rv.bin
	$(PY) tools/symbols.py $(B)/rv.lab $(B)/rv.sym $(B)/rv.bin
	$(PY) $(C)/tools/bonusbin.py cut $(B) src/layout.asm
	set -e; for n in $(BONUSES); do $(PY) tools/packuni.py $$n $(B); done

# Headless runs (tools/c64run.py): the CPC's scripts, for the rules are the same, except where this machine has its own in tests.
RUN := $(PY) tools/c64run.py $(B)/rv.bin --sym $(B)/rv.sym --out $(B)/shots
SAME := $(filter-out $(notdir $(wildcard tests/*.txt)),$(notdir $(wildcard ../cpc/tests/*.txt)))

test: all
	@set -e; for t in $(SAME:%=../cpc/tests/%) $(wildcard tests/*.txt); do echo "== $$t"; $(RUN) --script $$t; done
	@set -e; for t in tests/tape/*.txt; do echo "== $$t"; $(RUN) --tape 1 --script $$t; done
	@set -e; for v in 0.92 1.08; do echo "== a tape at $$v"; $(RUN) --tape $$v --script tests/tape/travel.txt; done
	@echo "== NTSC"; $(RUN) --ntsc --script ../cpc/tests/route_mansion.txt

# The whole game, by itself: a few minutes.
play: all
	$(PY) tools/playall.py $(B)/play --lang gr

# Two pictures to look at meanwhile; the game, packed; and the disk: LOAD"*",8,1 and RUN; and the tape.
$(B)/revive8b.pic: ../../assets/revive8b.scr tools/mkpic.py | $(B)
	$(PY) tools/mkpic.py $< $@ --crop 20,14,300,186 --strength .5 --contrast 1.2 --saturation 1.5 --preview $(B)/revive8b.png

$(B)/loading.pic: ../loadscreen/loadscreen.jpg tools/mkpic.py | $(B)
	$(PY) tools/mkpic.py $< $@ --crop 50,0,1950,1125 --saturation 1.8 --contrast 1.35 --sharpen 120 --strength .55 --preview $(B)/loading.png

$(B)/revive8b.zx0 $(B)/loading.zx0: $(B)/%.zx0: $(B)/%.pic tools/packuni.py
	$(PY) tools/packuni.py --pack $< $@

$(B)/game.zx0: $(B)/rv.bin $(B)/title.uni $(B)/mansion.uni tools/mkdisk.py tools/packuni.py
	$(PY) tools/mkdisk.py pack $(B)

$(B)/loader.prg $(B)/tapeload.prg: src/loader.s src/tape.s src/unpack.s $(B)/revive8b.zx0 $(B)/game.zx0
	(echo "ON_TAPE = $(if $(findstring tapeload,$@),1,0)"; cat $(B)/game_at.s src/loader.s) > $(@:.prg=.tas)
	$(TASS) -q -a --long-branch -I . -o $@ $(@:.prg=.tas)

$(B)/rv.tap: $(B)/tapeload.prg $(B)/revive8b.zx0 $(B)/loading.zx0 $(B)/game.zx0 $(UNIFILES) $(BONUSFILES) tools/mktape.py
	$(PY) tools/mktape.py $(B) $@

$(B)/rv.d64: $(B)/loader.prg $(B)/loading.zx0 $(B)/game.zx0 $(UNIFILES) $(BONUSFILES) tools/mkdisk.py
	$(PY) tools/mkdisk.py disk $(B) $@

# The manuals, English and Greek, as PDFs (needs: pip install markdown fpdf2). `make shots` takes their screenshots again, by the
# CPC's script (../cpc/docs/shots.txt).
manual: manual.pdf manual_gr.pdf

manual.pdf manual_gr.pdf: %.pdf: %.md ../../tools/mkmanual.py $(wildcard docs/img/*.png docs/img/*/*.png)
	$(PY) ../../tools/mkmanual.py $< $@ 80

shots: all
	cd ../cpc && $(PY) tools/shots.py --c64

# For PCs: VICE and the disk (build/win, from WSL, a zip; build/linux, one file, and an archive of it with the manuals). See tools/vice.sh.
windows linux: all manual
	tools/mk$(@:windows=win).sh

clean:
	rm -rf $(B)

# The video: a whole game that ../cpc/tools/film.py plays by itself, once in Greek and once in English, cut as videos/reverse.txt
# says: build/video/reverse_dangerous_c64_{gr,en}.mp4, 1920x1080. Needs ffmpeg, and VICE's source for its SID (tools/buildsid.sh).
video: $(B)/video/reverse_dangerous_c64_gr.mp4 $(B)/video/reverse_dangerous_c64_en.mp4

.PRECIOUS: $(B)/video/film_%.mkv
$(B)/video/film_%.mkv: $(B)/rv.d64 $(B)/rv.bin ../cpc/tools/film.py ../cpc/tools/play.py $(C)/tools/route.py
	mkdir -p $(B)/video
	$(PY) ../cpc/tools/film.py $(abspath $(B))/video/film_$* --on c64 --lang $* --seeds 15,15,15,15,15,15,15,15

$(B)/sid: tools/sid.cc tools/buildsid.sh
	tools/buildsid.sh

$(B)/video/reverse_dangerous_c64_%.mp4: videos/reverse.txt $(wildcard $(C)/videos/*.txt) $(B)/video/film_%.mkv $(B)/sid ../cpc/tools/video.py ../cpc/tools/boots.py ../../DangerousII/tools/video.py
	$(PY) ../cpc/tools/video.py --on c64 $< $(B)/video/film_$* $(B)/sid $@

.PHONY: all clean test play manual shots video windows linux
.SECONDARY:
