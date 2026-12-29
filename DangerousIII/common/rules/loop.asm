; ---------------------------------------------------------------- the game, a frame at a time
; What it asks of a machine besides: wait_vbl, input_read, music_key, interval (ESC, or whatever does for it).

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
        ld a,(bonus_on)
        or a
        jr nz,.bonus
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
        ld a,(bonus_on)             ; (she's gone, and what's there now isn't a place)
        or a
        jr nz,.panel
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
        jr .hud
.bonus: call bonus_update
.hud:   call hud_update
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
