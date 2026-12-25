; Dangerous III: Reverse Dangerous - Amstrad CPC (64K), Mode 1.
; Unpacked to #0040 (unpack.asm), then takes over the machine: firmware and ROMs off. Below #0040
; are the Z80's restart addresses (#0038 is ours: the interrupt handler).
;
; ../common/rules is the game, with nothing of the machine in it: the Spectrum's version will use the
; same files. What they expect of a machine (here, everything in this folder):
;   draw_cell       the map's cell at D = row, E = col, tile and all. Keeps DE
;   draw_player     A = PF_*, D = row, E = col
;   room_draw       the whole room, from its map
;   set_walls       A = a universe's colour
;   travel          A = UNI_*: fetch it, to UNI_ADDR, and make a show of it
;   draw_frame      A = VF_* (vignette.asm), D = row, E = col
;   draw_person     A = a frame of whoever's in this universe, D = row, E = col
;   draw_bambis     A = a frame of his, D = row, E = col
;   caption_buf     (a variable) the caption, before it's typed: for the numbers in it
;   draw_tile_at    A = TILE_*, D = row, E = col
;   get_string, print_str, print_centered, print_char, print_small, print_number, print_bcd,
;   print_bcd_zeros: see text.asm
;   panel_who, panel_mother, panel_look     whose portrait; her mother's mouth; the Look
;   draw_thing      A = 0 or 1: what this universe throws, one way up or the other, D = row, E = col
;   palette_normal  the colours, by `dark` as well
;   panel_cards     she has another postcard; panel_clear_cards: she has none
;   hud_no_danger   the danger's not shown; hud_clear: nor anything else on that line
;   draw_picture    A = which of the title's pictures, D = row, C = how many columns of it, either side of the middle
;   media, mus_off  (variables) where universes come from: 0 for a disk; 1: no music
;   panel_no_breath the clock's not shown
;   panel_smile     A = 0 or 1: one pixel of Thanos's face (panel_who 2)
;   FLAT_WALLS      a colour for set_walls
;   draw_small      A = a trap's picture, or a particle's, D = row, E = col
;   invert_cell     D = row, E = col: that cell of the screen, its colours the other way round
;   draw_sense      A = 0 or not: a "?" over her head, in one colour or another
;   set_fx, jolt    A = FX_*, or 0; A = 0, or not
;   portal_shape    danger_short may have changed: the way out as big as it should be
;   hud_draw_danger, hud_draw_curlers, hud_draw_score     that has changed: show it
;   score_add       DE = BCD
;   sfx_trap        A = a kind of trap: play its sound
;   panel_breath    breath_left or breath_part has changed: show it
;   caption_show    A = STR_*
;   caption_clear
;   caption_timer   frames until the caption goes
;   music_start     HL = the tune, in the universe's file
;   sfx_play, sfx_play_b    HL = an effect: sfx_step, sfx_jump, sfx_hum, sfx_gasp, sfx_open, sfx_curler and so on
;   long_note       (a variable) set to 1 whenever her tune comes to a long one
; and the bits of `keys` (input.asm KEY_UP, _DOWN, _LEFT, _RIGHT, _FIRE: 0 to 4).

        include "layout.asm"
        org LOAD_ADDR

; In: IXL = MEDIA_*, IXH = the drive: where this came from, and the universes will.
start:
        di
        ld sp,#c000
        ld bc,#fa7e                 ; disc drive motor off
        xor a
        out (c),a
        ld a,#c3                    ; RST #38: JP sound_irq (sound.asm). Not before `travel` says EI
        ld (#0038),a
        ld hl,sound_irq
        ld (#0039),hl
        im 1
        ld hl,vars_start            ; variables start zeroed
        ld de,vars_start+1
        ld bc,vars_end-vars_start-1
        ld (hl),0
        ldir
        ld a,ixl
        ld (media),a
        ld a,ixh
        ld (fdc_drive),a
        ld hl,#1790                 ; (rand can't start from nothing)
        ld (rnd_seed),hl
        call video_init             ; also pages out the ROMs, so #0038 now reads our RAM
        call sound_init
        call hud_init
        call panel_init
        ld a,(boot_universe)
        ld c,STR_TRAVEL
        call universe_go

main_loop:
        call wait_vbl
        call rand
        call input_read
        call music_key
        ld a,(keys_new)
        bit 6,a                     ; KEY_LANG
        call nz,language
        ld a,(keys_new)
        and KEY_PAUSE
        call nz,interval
        ld a,(paused)
        or a
        jr nz,.interval
        ld a,(UNI_ADDR+UH_ID)
        cp UNI_ENDING
        jr nc,.ending
        call portal_update
        call doors_update
        call dark_update
        call twists_update
        call acts_update
        call phone_check
        call player_update
        call people_update
        call glint_update
        call sense_update
        call portal_turn
        call breath_update
        call hud_update
.panel: call panel_update
        jr main_loop
.interval:
        ld a,(keys_new)             ; M: that's enough for tonight
        bit 5,a                     ; KEY_MARK
        jr z,.panel
        ld a,(UNI_ADDR+UH_ID)
        cp UNI_TITLE
        jr z,.panel
        xor a
        ld (paused),a
        call give_up
        jr .panel
.ending:
        call ending_update
        call hud_update
        jr .panel

; L: the other language.
language:
        ld a,(pl_state)             ; (not in the middle of something to read)
        cp PS_CARD
        ret nc
        ld a,(lang)
        xor 1
        ld (lang),a
        call panel_words
        ld a,(cur_says)
        jp caption_show

; ESC: everything stops, until ESC again.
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
        ret z
        ld a,STR_PAUSED
        call get_string
        ld d,CAPTION_ROW
        ld c,PEN2_MASK
        jp print_centered

boot_universe:  db UNI_TITLE        ; the test harness pokes this

        include "video.asm"
        include "input.asm"
        include "text.asm"
        include "hud.asm"
        include "panel.asm"
        include "portal.asm"
        include "travel.asm"
        include "disk.asm"
        include "tape.asm"
        include "sound.asm"
        include "music.asm"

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

        include "build/strings.asm"

tiles_gfx:      incbin "build/tiles.bin"
font_gfx:       incbin "build/font.bin"
tasha_gfx:      incbin "build/tasha.bin"
                incbin "build/duck.bin"
                incbin "build/acts.bin"
                incbin "build/vignettes.bin"
traps_gfx:      incbin "build/traps.bin"
weird_gfx:      incbin "build/weird.bin"
mouths_gfx:     incbin "build/mouths.bin"
eyes_gfx:       incbin "build/eyes.bin"
bambis_gfx:     incbin "build/bambis.bin"
mother_gfx:     incbin "build/mother.bin"
mother_mouths_gfx: incbin "build/mother_mouths.bin"

code_end:
        assert code_end <= UNI_ADDR, "the game runs into the universes"

        nocode
        org UNI_ADDR
universe:                           ; (for the tests)
        org VARS_ADDR
vars_start:
        include "../common/rules/vars.asm"
        include "vars.asm"
vars_end:
        code
        assert vars_end < #be00, "variables run into the stack"
