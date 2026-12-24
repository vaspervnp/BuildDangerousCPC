; ---------------------------------------------------------------- a feeling she gets
; With tape in reach (trap_in_reach: SPACE's own test) there's a "?" over her head, blinking. It sits
; on the two cells over her, and going away it puts them back. The first time, she's told about SPACE.
; Relax Dangerous's src/sense.asm; the machine's part is draw_sense.

SENSE_BLINK     equ 8               ; frames per colour

; Every frame, after she's moved.
sense_update:
        ld a,(pl_state)
        ld hl,pl_jump
        or (hl)
        ld hl,pl_onladder           ; (SPACE does nothing on one)
        or (hl)
        jr nz,sense_hide
        ld a,(pl_y)
        cp HUD_ROWS+1               ; room for it
        jr c,sense_hide
        call trap_in_reach
        jr nc,sense_hide
        ld a,(told_space)
        or a
        jr nz,.told
        inc a
        ld (told_space),a
        ld a,STR_SPACE
        call caption_show
.told:  ld de,(pl_x)
        dec d
        ld a,(sense_on)
        or a
        jr z,.new
        ld hl,(sense_xy)
        or a
        sbc hl,de
        jr z,.blink
        push de                     ; she's moved: and so does it
        call sense_hide
        pop de
.new:   ld (sense_xy),de
        ld a,1
        ld (sense_on),a
        xor a
        ld (sense_tick),a
        jr .paint
.blink: ld hl,sense_tick
        inc (hl)
        ld a,(hl)
        and SENSE_BLINK-1
        ret nz
.paint: ld a,(sense_tick)
        and SENSE_BLINK
        jp draw_sense

; Takes it away, if it's there, and puts her back over it if she's climbed into it. Preserves everything.
sense_hide:
        push af
        ld a,(sense_on)
        or a
        jr z,.done
        push bc
        push de
        push hl
        push ix
        xor a
        ld (sense_on),a
        ld de,(sense_xy)
        call draw_cell
        inc e
        call draw_cell
        ld a,(pl_state)             ; (a vignette draws her itself)
        or a
        call z,player_draw
        pop ix
        pop hl
        pop de
        pop bc
.done:  pop af
        ret
