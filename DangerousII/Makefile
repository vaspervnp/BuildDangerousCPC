# Dangerous II: Relax Dangerous. Run from this directory; the headless harness is the first
# game's (../tools/cpcrun.py).
RASM ?= rasm
IDSK ?= iDSK
PY   ?= python3
B    := build

BUILDINGS := airport ship hotel tomb ski volcano gallery
CAMPAIGN  := airport ship hotel tomb ski volcano
OUTDOORS  := outdoor outdoor_ship outdoor_tomb outdoor_ski outdoor_volcano
ROUTES    := $(CAMPAIGN:%=tests/route_%.txt)
ASSETS := $(B)/tiles.bin $(B)/font.bin $(B)/thanos.bin $(B)/vignettes.bin \
          $(B)/hazards.bin $(B)/people.bin $(B)/lakis.bin $(B)/strings.asm $(B)/title.asm \
          $(OUTDOORS:%=$(B)/room_%.asm) $(BUILDINGS:%=$(B)/bld_%.asm)
SRC    := $(filter-out src/unpack.asm,$(wildcard src/*.asm))
GFX    := $(PY) tools/cpcgfx.py

all: $(B)/rd.dsk

$(B):
	mkdir -p $@

# The sheets: the first game's, redrawn for the holiday. Only needed after editing tools/art.py.
art:
	$(PY) tools/art.py

$(B)/tiles.bin $(B)/font.bin: $(B)/%.bin: assets/gfx/%.png tools/cpcgfx.py | $(B)
	$(GFX) tiles $< $@

$(B)/thanos.bin: assets/gfx/thanos.png tools/cpcgfx.py | $(B)
	$(GFX) sprites $< $@ --mirror

$(B)/vignettes.bin $(B)/people.bin: $(B)/%.bin: assets/gfx/%.png tools/cpcgfx.py | $(B)
	$(GFX) sprites $< $@

$(B)/hazards.bin: assets/gfx/hazards.png tools/cpcgfx.py | $(B)
	$(GFX) sprites8 $< $@

$(B)/lakis.bin: assets/gfx/lakis.png tools/cpcgfx.py | $(B)
	$(GFX) portrait $< $@ 12 22 8 8    # the mouth: MOUTH_* in src/phone.asm

$(B)/title.asm: assets/title.txt tools/cpcgfx.py | $(B)
	$(GFX) tilemap $< $@ title_logo

$(B)/room_%.asm: assets/rooms/%.txt tools/cpcgfx.py | $(B)
	$(GFX) room $< $@ room_$*

$(B)/strings.asm: assets/text/strings.txt assets/gfx/font.png tools/cpcgfx.py | $(B)
	$(GFX) text $< $@ assets/gfx/font.png

$(B)/bld_%.asm: assets/buildings/%.txt $(wildcard assets/rooms/*.txt) tools/cpcgfx.py | $(B)
	$(GFX) building $< $@ bld_$*

$(B)/rd.bin: $(SRC) $(ASSETS)
	$(RASM) src/main.asm -I. -ob $@ -os $(B)/rd.sym -s -sl

# The file on the disk: the game packed, and what unpacks it.
$(B)/disk/rd.bin: $(B)/rd.bin src/unpack.asm tools/checkpack.py
	mkdir -p $(B)/disk
	$(RASM) src/unpack.asm -I. -ob $@ -wc
	$(PY) tools/checkpack.py $@ $(B)/rd.bin

# The disk: RUN"RD.
$(B)/rd.dsk: $(B)/disk/rd.bin
	rm -f $@
	$(IDSK) $@ -n
	$(IDSK) $@ -i $< -t 1 -c 0040 -e 0040

# A planned clean run through each stop (tools/route.py), run by `make test`.
tests/route_%.txt: assets/buildings/%.txt $(wildcard assets/rooms/*.txt) tools/route.py tools/cpcgfx.py
	$(PY) tools/route.py $< $@

# Headless runs of every tests/*.txt script; screenshots go to build/shots/.
test: $(B)/rd.bin $(ROUTES)
	@set -e; for t in tests/*.txt; do \
	  echo "== $$t"; \
	  $(PY) ../tools/cpcrun.py $(B)/rd.bin --sym $(B)/rd.sym --script $$t --out $(B)/shots; \
	done

clean:
	rm -rf $(B)

.PHONY: all art test clean
