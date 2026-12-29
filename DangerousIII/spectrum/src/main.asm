; Dangerous III: Reverse Dangerous - ZX Spectrum, 48K and 128K.
; Unpacked to #8000 by loader.asm. ../common/rules is the game, ../common/sound what it plays: the same files
; as the CPC's. What they expect of a machine is listed at the top of ../cpc/src/main.asm; here, it's everything in this
; folder.

        include "layout.asm"
        org LOAD_ADDR

start:
        di
        ld sp,STACK_TOP
        ld hl,vars_start            ; variables start zeroed
        ld de,vars_start+1
        ld bc,vars_end-vars_start-1
        ld (hl),0
        ldir
        ld hl,#1790                 ; (rand can't start from nothing)
        ld (rnd_seed),hl
        ld a,1
        ld (tape_on),a
        ld (irq_quiet),a
        call memory_look            ; a 128K?
        call video_init
        call irq_init
        ei
        call sound_init
        call stick_look
        call hud_init
        call panel_init
        ld a,(media)
        or a                        ; MEDIA_MEMORY
        call z,preload
        ld a,(boot_universe)
        ld c,STR_TRAVEL
        call universe_go

        include "../common/rules/loop.asm"

; ENTER, or BREAK: everything stops, until ENTER again.
interval:
        ld a,(paused)
        xor 1
        ld (paused),a
        jp z,caption_clear
        ld hl,0                     ; whatever was being said, that's what it says now
        ld (caption_ptr),hl
        ld a,1                      ; (and nobody's to write over it)
        ld (caption_timer),a
        ld a,STR_PAUSED
        jp caption_now

boot_universe:  db UNI_TITLE        ; the test harness pokes this

        include "travel.asm"        ; (first: it has to be below the banks)
        include "build/sizes.asm"
        include "video.asm"
        include "input.asm"
        include "text.asm"
        include "hud.asm"
        include "panel.asm"
        include "portal.asm"
        include "sound.asm"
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
lost_gfx:       incbin "build/lost.bin"
weird_gfx:      incbin "build/weird.bin"
eyes_gfx:       incbin "build/eyes.bin"
mouths_gfx:     incbin "build/mouths.bin"
mother_gfx:     incbin "build/mother.bin"
mother_mouths_gfx: incbin "build/mother_mouths.bin"

code_end:
        assert bank_copy+32 < #c000, "what pages the banks is under them"
        assert code_end <= #ffff, "too much of it"
        include "../common/rules/bonus_files.asm"

        nocode
        org UNI_ADDR
universe:                           ; (for the tests)
        org PENMAP
penmap_cells:                       ; (for the test harness)
        org VARS_ADDR
vars_start:
        include "../common/rules/vars.asm"
        include "vars.asm"
vars_end:
        code
        assert vars_end < STACK_TOP-#180, "variables run into the stack"
