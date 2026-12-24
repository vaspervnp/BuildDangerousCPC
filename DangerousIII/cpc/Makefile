# Dangerous III: Reverse Dangerous, for the Amstrad CPC. Run from this directory. The art, the
# rooms, the text and the rules are in ../common; the test harness is the first game's.
RASM ?= rasm
IDSK ?= iDSK
PY   ?= python3
B    := build
C    := ../common
CONV := $(PY) $(C)/tools/convert.py
GFX  := $(C)/assets/gfx

UNIVERSES := mansion bc martel what trip skirmish christmas finale ending # in the order of UNIVERSES in convert.py
UNIFILES  := $(UNIVERSES:%=$(B)/%.uni)
# In the order they come on the tape, after the game
TAPE_UNIS := 0 1 2 3 4 5 6 7 8 0
# The ones to walk about in
PLACES    := $(filter-out ending,$(UNIVERSES))

BINS := $(B)/portal.bin $(B)/portal_small.bin $(B)/vignettes.bin $(B)/acts.bin $(B)/traps.bin $(B)/mother.bin $(B)/mother_mouths.bin $(B)/vortex.bin $(B)/tiles.bin $(B)/font.bin $(B)/tasha.bin $(B)/duck.bin $(B)/weird.bin $(B)/mouths.bin $(B)/eyes.bin
ASMS := $(B)/strings.asm

all: $(B)/rv.dsk $(B)/rv.cdt

$(B):
	mkdir -p $@

# Only needed after editing common/tools/art.py.
art:
	$(PY) $(C)/tools/art.py

$(B)/tiles.bin $(B)/font.bin $(B)/portal.bin $(B)/portal_small.bin $(UNIVERSES:%=$(B)/tiles_%.bin): $(B)/%.bin: $(GFX)/%.png $(C)/tools/convert.py | $(B)
	$(CONV) tiles $< $@

$(B)/tasha.bin: $(GFX)/tasha.png $(C)/tools/convert.py | $(B)
	$(CONV) sprites $< $@ --mirror

$(B)/duck.bin $(B)/acts.bin $(B)/vignettes.bin $(UNIVERSES:%=$(B)/people_%.bin): $(B)/%.bin: $(GFX)/%.png $(C)/tools/convert.py | $(B)
	$(CONV) sprites $< $@

$(B)/traps.bin $(PLACES:%=$(B)/thing_%.bin): $(B)/%.bin: $(GFX)/%.png $(C)/tools/convert.py | $(B)
	$(CONV) sprites8 $< $@

$(B)/weird.bin: W := 64
$(B)/mouths.bin: W := 24
$(B)/eyes.bin: W := 32
$(B)/vortex.bin: W := 128
$(B)/mother.bin: W := 64
$(B)/mother_mouths.bin: W := 24
$(B)/thing_ending.bin: W := 64
$(B)/weird.bin $(B)/mouths.bin $(B)/eyes.bin $(B)/vortex.bin $(B)/mother.bin $(B)/mother_mouths.bin $(B)/thing_ending.bin: $(B)/%.bin: $(GFX)/%.png $(C)/tools/convert.py | $(B)
	$(CONV) raw $< $@ $(W)

$(B)/strings.asm: $(C)/assets/text/strings.txt $(GFX)/font.png $(C)/tools/convert.py | $(B)
	$(CONV) text $< $@ $(GFX)/font.png

# A universe: its rooms, its words, its tune, its tiles; and all that as one packed file.
$(UNIVERSES:%=$(B)/%.asm): $(B)/%.asm: $(C)/assets/universes/%.txt $(wildcard $(C)/assets/rooms/*.txt) $(C)/tools/convert.py | $(B)
	$(CONV) universe $< $@

$(UNIVERSES:%=$(B)/text_%.asm): $(B)/text_%.asm: $(C)/assets/text/%.txt $(GFX)/font.png $(C)/tools/convert.py | $(B)
	$(CONV) text $< $@ $(GFX)/font.png uni

$(UNIVERSES:%=$(B)/tune_%.asm): $(B)/tune_%.asm: $(C)/assets/music.txt $(C)/tools/music.py | $(B)
	$(PY) $(C)/tools/music.py $< $@ $*

$(UNIFILES): $(B)/%.uni: $(B)/%.asm $(B)/text_%.asm $(B)/tune_%.asm $(B)/tiles_%.bin $(B)/people_%.bin $(B)/thing_%.bin src/layout.asm tools/packuni.py $(wildcard $(C)/assets/scenes_*.asm)
	$(PY) tools/packuni.py $* $(B)

$(B)/rv.bin: $(wildcard src/*.asm) $(wildcard $(C)/rules/*.asm) $(BINS) $(ASMS)
	$(RASM) src/main.asm -I. -Isrc -I../ -ob $@ -os $(B)/rv.sym -s -sl

# The disk: RUN"RV. The game packed, and what unpacks it; and the universes, as files.
$(B)/disk/rv.bin: $(B)/rv.bin src/unpack.asm
	mkdir -p $(B)/disk
	$(RASM) src/unpack.asm -I. -ob $@ -wc
	$(PY) ../../DangerousII/tools/checkpack.py $@ $(B)/rv.bin

$(B)/rv.dsk: $(B)/disk/rv.bin $(UNIFILES)
	rm -f $@
	$(IDSK) $@ -n
	$(IDSK) $@ -i $< -t 1 -c 0040 -e 0040
	cd $(B)/disk && for f in universe.*; do $(IDSK) ../rv.dsk -i $$f -t 2; done

# The tape: RUN"". The game as the firmware saves it, then the universes, in the order she's in them.
$(B)/tape_rv.bin: $(B)/rv.bin src/unpack.asm
	$(RASM) src/unpack.asm -I. -DTAPE=1 -ob $@ -wc

$(B)/rv.cdt: $(B)/tape_rv.bin $(UNIFILES) ../../tools/mkcdt.py
	$(PY) ../../tools/mkcdt.py $@ "DANGEROUS III:$<:0x40" $(foreach n,$(TAPE_UNIS),%$(B)/disk/universe.$(n))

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

clean:
	rm -rf $(B)

.PHONY: all art test play clean
