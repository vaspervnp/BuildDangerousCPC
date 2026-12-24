# Dangerous III: Reverse Dangerous, for the Amstrad CPC. Run from this directory. The art, the
# rooms, the text and the rules are in ../common; the test harness is the first game's.
RASM ?= rasm
IDSK ?= iDSK
PY   ?= python3
B    := build
C    := ../common
CONV := $(PY) $(C)/tools/convert.py
GFX  := $(C)/assets/gfx

BINS := $(B)/tiles.bin $(B)/font.bin $(B)/tasha.bin $(B)/duck.bin $(B)/weird.bin $(B)/mouths.bin $(B)/eyes.bin
ASMS := $(B)/strings.asm $(B)/music.asm $(B)/mansion.asm

all: $(B)/rv.dsk

$(B):
	mkdir -p $@

# Only needed after editing common/tools/art.py.
art:
	$(PY) $(C)/tools/art.py

$(B)/tiles.bin $(B)/font.bin: $(B)/%.bin: $(GFX)/%.png $(C)/tools/convert.py | $(B)
	$(CONV) tiles $< $@

$(B)/tasha.bin: $(GFX)/tasha.png $(C)/tools/convert.py | $(B)
	$(CONV) sprites $< $@ --mirror

$(B)/duck.bin: $(GFX)/duck.png $(C)/tools/convert.py | $(B)
	$(CONV) sprites $< $@

$(B)/weird.bin: W := 64
$(B)/mouths.bin: W := 24
$(B)/eyes.bin: W := 32
$(B)/weird.bin $(B)/mouths.bin $(B)/eyes.bin: $(B)/%.bin: $(GFX)/%.png $(C)/tools/convert.py | $(B)
	$(CONV) raw $< $@ $(W)

$(B)/strings.asm: $(C)/assets/text/strings.txt $(GFX)/font.png $(C)/tools/convert.py | $(B)
	$(CONV) text $< $@ $(GFX)/font.png

$(B)/music.asm: $(C)/assets/music.txt $(C)/tools/music.py | $(B)
	$(PY) $(C)/tools/music.py $< $@

$(B)/%.asm: $(C)/assets/universes/%.txt $(wildcard $(C)/assets/rooms/*.txt) $(C)/tools/convert.py | $(B)
	$(CONV) universe $< $@ uni_$*

$(B)/rv.bin: $(wildcard src/*.asm) $(wildcard $(C)/rules/*.asm) $(BINS) $(ASMS)
	$(RASM) src/main.asm -I. -Isrc -I../ -ob $@ -os $(B)/rv.sym -s -sl

# The disk: RUN"RV. The game packed, and what unpacks it.
$(B)/disk/rv.bin: $(B)/rv.bin src/unpack.asm
	mkdir -p $(B)/disk
	$(RASM) src/unpack.asm -I. -ob $@ -wc
	$(PY) ../../DangerousII/tools/checkpack.py $@ $(B)/rv.bin

$(B)/rv.dsk: $(B)/disk/rv.bin
	rm -f $@
	$(IDSK) $@ -n
	$(IDSK) $@ -i $< -t 1 -c 0040 -e 0040

# A walk through every storey of a universe (common/tools/route.py).
tests/route_%.txt: $(C)/assets/universes/%.txt $(wildcard $(C)/assets/rooms/*.txt) $(C)/tools/route.py $(C)/tools/convert.py
	$(PY) $(C)/tools/route.py $< $@

# Headless runs of every tests/*.txt; screenshots go to build/shots.
test: $(B)/rv.bin tests/route_mansion.txt
	@set -e; for t in tests/*.txt; do \
	  echo "== $$t"; \
	  $(PY) ../../tools/cpcrun.py $(B)/rv.bin --sym $(B)/rv.sym --script $$t --out $(B)/shots; \
	done

clean:
	rm -rf $(B)

.PHONY: all art test clean
