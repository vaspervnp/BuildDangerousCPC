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

; ---------------------------------------------------------------- something catches her eye
; Whatever has tape on it (or is there to be picked up) blinks: its colours the other way round, for a third
; of a second in every one and a quarter. One of them a frame. Not while somebody's in front of it: their
; own drawing puts the cell right when they go.

GLINT_EVERY     equ 64              ; frames: a power of two
GLINT_FOR       equ 16              ; and more than a room's traps

glint_on:       db 1                ; (the tests put it out)

; Every frame, after everybody's moved.
glint_update:
        ld a,(pl_state)             ; PS_WALK: there's nothing over the room
        ld hl,glint_on
        dec (hl)
        inc (hl)
        ret z
        or a
        ret nz
        ld hl,glint_tick
        inc (hl)
        ld a,(hl)
        and GLINT_EVERY-1
        ld c,0                      ; C = 1: back as it was
        cp GLINT_FOR
        jr c,.which
        inc c
        sub GLINT_FOR
        cp GLINT_FOR
        ret nc
.which: ld hl,(room_traps)
        cp (hl)
        ret nc
        inc hl
        add a,a
        add a,a                     ; * TRAP_SIZE
        ld e,a
        ld d,0
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)                   ; D = its row, E = its column
        inc hl
        inc hl
        ld a,(hl)
        or a                        ; TRAP_TAPED
        ret nz
        ld hl,(pl_x)                ; L = x, H = y. The "?" is on the row above her
        ld a,d
        sub h
        inc a
        cp 3
        jr nc,.people
        ld a,e
        sub l
        cp 2
        ret c
.people:
        ld a,(th_on)
        or a
        jr z,.nobody
        ld hl,(th_x)                ; L = x, H = row
        sbc hl,de                   ; (no carry: from the `or`)
        ret z
.nobody:
        ld ix,people
        ld b,PEOPLE_MAX
.who:   ld a,(ix+P_KIND)
        or a
        jr z,.next
        ld a,d
        sub (ix+P_Y)
        cp 2
        jr nc,.next
        ld a,e
        sub (ix+P_X)
        cp 2
        ret c
.next:  push de
        ld de,P_SIZE
        add ix,de
        pop de
        djnz .who
        push bc
        call draw_cell
        pop bc
        dec c
        ret z
        jp invert_cell
