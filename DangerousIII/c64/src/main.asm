; Dangerous III: Reverse Dangerous - Commodore 64.
; ../common/rules is the game, and it's a Z80's: tools/z80to6502.py makes a 6502's of it, and of what's in this folder's .asm
; files. The .s files are a 6502's to begin with: whatever there's a lot of, or has to do with the machine. What the rules
; expect of one is listed at the top of ../cpc/src/main.asm.


        include "layout.asm"
        org LOAD_ADDR

start:  native_line jmp begin
go:     xor a
        ld hl,#1790                 ; (rand can't start from nothing)
        ld (rnd_seed),hl
        call hud_init
        call panel_init
        ld a,(boot_universe)
        ld c,STR_TRAVEL
        call universe_go

        include "../common/rules/loop.asm"

; RUN/STOP: everything stops, until RUN/STOP again.
interval:
        ld a,(paused)
        xor 1
        ld (paused),a
        ld hl,0                     ; the caption goes: back to an empty line, or the word
        ld (caption_ptr),hl
        ld d,CAPTION_ROW
        push af
        call clear_row
        pop af
        or a
        ret z
        ld a,STR_PAUSED
        ld c,PEN2_MASK
        jp say_now

boot_universe:  db UNI_TITLE        ; the test harness pokes this

        native "src/sys.s"
        native "src/video.s"
        native "src/room.s"
        native "src/unpack.s"
        native "src/sound.s"
        native "src/load.s"
        native "src/tape.s"

        include "travel.asm"
        include "../common/rules/text.asm"
        include "../cpc/src/hud.asm"
        include "panel.asm"
        include "../spectrum/src/portal.asm"
        include "../common/sound/voices.asm"
        include "../common/sound/effects.asm"
        include "../common/sound/music.asm"

        include "../common/rules/tiles.asm"
        include "../common/rules/room.asm"
        include "../common/rules/universe.asm"
        include "../common/rules/player.asm"
        include "../common/rules/breath.asm"
        include "../common/rules/traps.asm"
        include "../common/rules/vignette.asm"
        include "../common/rules/sense.asm"
        include "../common/rules/people.asm"
        include "../common/rules/local.asm"
        include "../common/rules/acts.asm"
        include "../common/rules/phone.asm"
        include "../common/rules/cards.asm"
        include "../common/rules/extras.asm"
        include "../common/rules/twists.asm"
        include "../common/rules/ending.asm"
        include "../common/rules/bonus.asm"

        include "build/strings.asm"
        include "build/own_text.asm"

tiles_gfx:      incbin "build/tiles.bin"
font_gfx:       incbin "build/font.bin"
tasha_gfx:      incbin "build/tasha.bin"
                incbin "build/duck.bin"
                incbin "build/acts.bin"
                incbin "build/vignettes.bin"
traps_gfx:      incbin "build/traps.bin"
bambis_gfx:     incbin "build/bambis.bin"
lost_gfx:       incbin "build/lost.bin",0,204 ; (video.s draw_lost: only his. The others are the same, but yellow)
weird_gfx:      incbin "build/weird.bin"
eyes_gfx:       incbin "build/eyes.bin"
mouths_gfx:     incbin "build/mouths.bin"
mother_gfx:     incbin "build/mother.bin"
mother_mouths_gfx: incbin "build/mother_mouths.bin"

code_end:
        assert code_end <= UNI_ADDR, "too much of it"
        include "../common/rules/bonus_files.asm"

        org UNI_ADDR
universe:                           ; (for the tests)
        org PENMAP
penmap_cells:
        org VARS_ADDR
vars_start:
        include "../common/rules/vars.asm"
        include "vars.asm"
vars_end:
        assert vars_end <= VARS_TOP, "too many variables"
