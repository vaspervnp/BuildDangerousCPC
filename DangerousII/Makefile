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
          $(B)/hazards.bin $(B)/people.bin $(B)/lakis.bin $(B)/strings.asm $(B)/title.asm $(B)/music.asm \
          $(OUTDOORS:%=$(B)/room_%.asm) $(BUILDINGS:%=$(B)/bld_%.asm)
SRC    := $(filter-out src/unpack.asm src/loader.asm,$(wildcard src/*.asm))
GFX    := $(PY) tools/cpcgfx.py

all: $(B)/rd.dsk $(B)/rd.cdt

$(B):
	mkdir -p $@

# The sheets: the first game's, redrawn for the holiday. Only needed after editing tools/art.py.
art:
	$(PY) tools/art.py

$(B)/tiles.bin $(B)/font.bin: $(B)/%.bin: assets/gfx/%.png tools/cpcgfx.py | $(B)
	$(GFX) tiles $< $@

$(B)/thanos.bin: assets/gfx/thanos.png tools/cpcgfx.py | $(B)
	$(GFX) sprites $< $@ 86--mirror

$(B)/vignettes.bin $(B)/people.bin: $(B)/%.bin: assets/gfx/%.png tools/cpcgfx.py | $(B)
	$(GFX) sprites $< $@

$(B)/hazards.bin: assets/gfx/hazards.png tools/cpcgfx.py | $(B)
	$(GFX) sprites8 $< $@

$(B)/lakis.bin: assets/gfx/lakis.png tools/cpcgfx.py | $(B)
	$(GFX) portrait $< $@ 86 22 8 8    # the mouth: MOUTH_* in src/phone.asm

$(B)/title.asm: assets/title.txt tools/cpcgfx.py | $(B)
	$(GFX) tilemap $< $@ 86title_logo

$(B)/room_%.asm: assets/rooms/%.txt tools/cpcgfx.py | $(B)
	$(GFX) room $< $@ 86room_$*

$(B)/strings.asm: assets/text/strings.txt assets/gfx/font.png tools/cpcgfx.py | $(B)
	$(GFX) text $< $@ 86assets/gfx/font.png

$(B)/music.asm: assets/music.txt tools/music.py | $(B)
	$(PY) tools/music.py $< $@

$(B)/bld_%.asm: assets/buildings/%.txt $(wildcard assets/rooms/*.txt) tools/cpcgfx.py | $(B)
	$(GFX) building $< $@ 86bld_$*

$(B)/rd.bin: $(SRC) $(ASSETS)
	$(RASM) src/main.asm -I. -ob $@ -os $(B)/rd.sym -s -sl

# GAME.BIN: the game packed, and what unpacks it.
$(B)/disk/game.bin: $(B)/rd.bin src/unpack.asm tools/checkpack.py
	mkdir -p $(B)/disk
	$(RASM) src/unpack.asm -I. -ob $@ -wc
	$(PY) tools/checkpack.py $@ $(B)/rd.bin

# The loading picture (a little off its edges, the inks picked by hand, and touched up at
# 160x200) -> a Mode 0 screen, its inks, and the disk's BASIC loader, which shows
# REVIVE8BIT's screen first (10 seconds, or Space), then calls src/loader.asm. The first
# game's tools.
$(B)/disk/screen.bin $(B)/disk/rd.bas $(B)/inks.bin &: assets/gfx/loadscreen.jpg assets/gfx/loadscreen_touchup.txt ../assets/revive8b.txt ../tools/loadscreen.py
	mkdir -p $(B)/disk
	$(PY) ../tools/loadscreen.py $< $(B)/disk/screen.bin $(B)/disk/rd.bas --inks-out $(B)/inks.bin \
	    --crop 30,10,1305,807 --saturation 1.45 --contrast 1.2 --inks 0,1,3,2,6,5,14,11,15,13,20,24,16,17,25,26 \
	    --touchup assets/gfx/loadscreen_touchup.txt --splash ../assets/revive8b.txt --loader a600 --preview $(B)/loadscreen.png

# Loads SCREEN and GAME, from disk or tape.
$(B)/disk/loader.bin: src/loader.asm $(B)/inks.bin
	$(RASM) $< -I. -ob $@

# The disk: RUN"RD (RD.BAS: REVIVE8B.SCR, LOADER.BIN, SCREEN.BIN, GAME.BIN).
$(B)/rd.dsk: $(B)/disk/rd.bas $(B)/disk/loader.bin $(B)/disk/screen.bin $(B)/disk/game.bin ../assets/revive8b.scr
	rm -f $@
	cp ../assets/revive8b.scr $(B)/disk/revive8b.scr
	$(IDSK) $@ -n
	$(IDSK) $@ -i $(B)/disk/rd.bas -t 0
	$(IDSK) $@ -i $(B)/disk/revive8b.scr -t 1 -c c000
	$(IDSK) $@ -i $(B)/disk/loader.bin -t 1 -c a600 -e a600
	$(IDSK) $@ -i $(B)/disk/screen.bin -t 1 -c c000
	$(IDSK) $@ -i $(B)/disk/game.bin -t 1 -c 0040 -e 0040

# The tape, for the CPC 464: RUN"" loads the loader, which reads the other two.
$(B)/tapeldr.bin: src/loader.asm $(B)/inks.bin $(B)/disk/game.bin
	$(RASM) $< -I. -DTAPE=1 -DGAME_SIZE=$(shell stat -c %s $(B)/disk/game.bin) -ob $@

$(B)/rd.cdt: $(B)/tapeldr.bin $(B)/disk/screen.bin $(B)/disk/game.bin ../tools/mkcdt.py
	$(PY) ../tools/mkcdt.py $@ "RELAX DANGEROUS:$(B)/tapeldr.bin:0xA600" \
	    @$(B)/disk/screen.bin @$(B)/disk/game.bin

# A planned clean run through each stop (tools/route.py), run by `make test`.
tests/route_%.txt: assets/buildings/%.txt $(wildcard assets/rooms/*.txt) tools/route.py tools/cpcgfx.py
	$(PY) tools/route.py $< $@

# Headless runs of every tests/*.txt script; screenshots go to build/shots/.
test: $(B)/rd.bin $(ROUTES)
	@set -e; for t in tests/*.txt; do \
	  echo "== $$t"; \
	  $(PY) ../tools/cpcrun.py $(B)/rd.bin --sym $(B)/rd.sym --script $$t --out $(B)/shots; \
	done

# The manuals, English and Greek, as PDFs (the first game's ../tools/mkmanual.py; needs: pip
# install markdown fpdf2). `make shots` takes their screenshots again (docs/shots.txt).
manual: manual.pdf manual_gr.pdf

manual.pdf manual_gr.pdf: %.pdf: %.md ../tools/mkmanual.py $(wildcard docs/img/*.png docs/img/*/*.png)
	$(PY) ../tools/mkmanual.py $< $@ 86

shots: $(B)/rd.bin
	$(PY) tools/shots.py

# Five minutes of it, cut (videos/trip_gr.txt) from a whole game that tools/play.py plays by
# itself, in Greek and in English (videos/trip_en.txt): build/video/relax_dangerous_{gr,en}.mp4,
# 1920x1080. Needs ffmpeg, a C compiler, and the caprice32 snap for the CPC's letters.
video: $(B)/video/relax_dangerous_gr.mp4 $(B)/video/relax_dangerous_en.mp4

$(B)/video/trip_gr.mkv: $(B)/rd.bin tools/play.py tools/route.py
	mkdir -p $(B)/video
	$(PY) tools/play.py $(B)/video/trip_gr --lang gr --wait 373

$(B)/video/trip_en.mkv: $(B)/rd.bin tools/play.py tools/route.py
	mkdir -p $(B)/video
	$(PY) tools/play.py $(B)/video/trip_en --lang en --wait 313

$(B)/ay: tools/ay.c
	$(CC) -O2 -o $@ $< -lm

$(B)/video/relax_dangerous_%.mp4: videos/trip_%.txt $(B)/video/trip_%.mkv $(B)/ay tools/video.py $(B)/loadscreen.png
	$(PY) tools/video.py $< $(B)/video/trip_$* $(B)/ay $@

# Windows: one .exe with the game and the Caprice32 emulator inside, and a release zip with the
# manuals (build/win/; run from WSL - the launcher is compiled by Windows' own csc.exe).
windows: $(B)/rd.dsk manual.pdf manual_gr.pdf
	tools/mkwin.sh

# Linux: one self-extracting RelaxDangerous.run with the game, Caprice32 (from the caprice32
# snap) and its libraries, and a release tar.gz with the manuals (build/linux/).
linux: $(B)/rd.dsk manual.pdf manual_gr.pdf
	tools/mklinux.sh

clean:
	rm -rf $(B)

.PHONY: all art test manual shots video windows linux clean
