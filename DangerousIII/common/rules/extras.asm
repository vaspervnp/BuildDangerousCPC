; ---------------------------------------------------------------- small portals, and the power
; A universe may have a pair of small portals (UH_DOORS), between rooms that aren't neighbours. UP, in
; front of one, and she's at the other.

; Every frame, before she moves.
doors_update:
        ld a,(pl_state)
        ld hl,pl_jump
        or (hl)
        ret nz
        ld hl,UNI_ADDR+UH_DOORS
        ld de,UNI_ADDR+UH_DOORS+3   ; DE = where it goes
        call .this_one
        jr c,.at
        ex de,hl
        call .this_one
        ret nc
.at:    ld a,(keys_new)
        bit 0,a                     ; KEY_UP
        jr nz,.go
        ld hl,told
        bit TOLD_DOOR,(hl)
        ret nz
        set TOLD_DOOR,(hl)
        ld a,STR_DOOR
        jp caption_show
.go:    call sense_hide
        ld a,(de)
        ld c,a
        inc de
        ld a,(de)
        ld (pl_x),a
        inc de
        ld a,(de)
        ld (pl_y),a
        ld a,1                      ; let go of UP before jumping
        ld (pl_uphold),a
        xor a
        ld (pl_wait),a
        ld hl,sfx_door
        call sfx_play
        ld a,c
        call room_change
        jp bag_first
; In: HL -> room, x, row. Out: carry if she's standing in it. Preserves DE,HL. Trashes A,BC.
.this_one:
        push hl
        ld a,(cur_room)
        cp (hl)
        jr nz,.no
        inc hl
        ld a,(pl_x)                 ; a cell either way will do
        sub (hl)
        inc a
        cp 3
        jr nc,.no
        inc hl
        ld a,(pl_y)
        cp (hl)
        jr nz,.no
        pop hl
        scf
        ret
.no:    pop hl
        or a
        ret

; ---------------------------------------------------------------- lights out
; In BC (RULE_DARK) the power goes, for a few seconds at a time. What can still be seen is what the Bath
; Signal lights up: anything orange. That's her hair, the floors, and tape.

DARK_GAP        equ 600             ; frames of light, and up to 255 more
DARK_TIME       equ 230

; When she arrives.
dark_start:
        xor a
        ld (dark),a
        call dark_next
        jp palette_normal

dark_next:
        call rand
        ld l,a
        ld h,0
        ld de,DARK_GAP
        add hl,de
        ld (dark_timer),hl
        ret

; Every frame.
dark_update:
        ld a,(UNI_ADDR+UH_RULES)
        and RULE_DARK
        ret z
        ld a,(pl_state)             ; not in the middle of a trap, or a call
        or a
        ret nz
        ld hl,(dark_timer)
        dec hl
        ld (dark_timer),hl
        ld a,h
        or l
        ret nz
        ld a,(dark)
        xor 1
        ld (dark),a
        push af
        call palette_normal
        pop af
        jr z,.light
        ld hl,DARK_TIME
        ld (dark_timer),hl
        ld hl,sfx_power
        call sfx_play
        ld hl,told
        bit TOLD_DARK,(hl)
        ret nz
        set TOLD_DARK,(hl)
        ld a,STR_DARK
        jp caption_show
.light: ld hl,sfx_light
        call sfx_play
        jr dark_next
