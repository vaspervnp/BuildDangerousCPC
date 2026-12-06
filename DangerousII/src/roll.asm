; ---------------------------------------------------------------- the ship rolls
; Afloat (building file: rolls), every 14-24 s the whole ship leans to one side for 4 s. All
; its floors run downhill, like a baggage belt (player.asm pl_belt): standing still he slides,
; uphill is slow, downhill quick - ducking, he holds on, and stairs and ladders have rails.
; And something that wasn't screwed down comes sliding along his floor from the high side:
; jump it, like anything the fun team throws at the feet (workers.asm pj_*).
; The picture leans too: the CRTC's horizontal sync moves by a character.

ROLL_GAP        equ 700             ; frames between rolls, plus up to 511
ROLL_LEN        equ 200
ROLL_AT         equ 170             ; with this many frames to go, here it comes
LOOSE_GFX       equ 42              ; hazard sheet: a barrel, two spin frames
LOOSE_SPEED     equ 3
R2_LEVEL        equ 46              ; CRTC register 2, as the firmware leaves it

; The test harness pokes this to 0 for scripts written without it.
rolls_enabled:  db 1

; Every play frame. Waits, like everyone, for traps and calls.
roll_update:
        ld a,(rolls_enabled)    ; (BF_ROLLS)
        ld hl,bld_flags
        and (hl)
        ret z
        ld a,(pl_state)
        or a
        ret nz
        ld hl,(roll_timer)
        ld a,h
        or l
        jr z,roll_schedule      ; just come aboard
        dec hl
        ld (roll_timer),hl
        ld a,(roll_dir)
        or a
        jr nz,.leaning
        ld a,(siesta)           ; (none begins in quiet hours: if it comes to 0, another is
        or h                    ; scheduled instead)
        or l
        ret nz
        call rand               ; over we go
        rlca
        ld a,TILEF_BELT_R
        ld b,R2_LEVEL-1
        ld c,STR_ROLL_R
        jr c,.lean
        ld a,TILEF_BELT_L
        ld b,R2_LEVEL+1
        ld c,STR_ROLL_L
.lean:  ld (roll_dir),a
        push bc
        ld a,b
        call roll_picture
        ld hl,sfx_roll
        call sfx_play
        pop bc
        ld hl,roll_seen         ; the first one: what to do about it
        ld a,(hl)
        ld (hl),1
        or a
        ld a,STR_ROLL_HINT
        jr z,.say
        ld a,c
.say:   call caption_show
        ld hl,ROLL_LEN
        ld (roll_timer),hl
        ret
.leaning:
        ld a,h
        or l
        jr z,.level
        ld a,l                  ; (ROLL_LEN fits in a byte)
        cp ROLL_AT
        ret nz
        jr roll_loose
.level: call roll_level
        ; fall through

roll_schedule:
        call rand
        and 1
        ld h,a
        call rand_low
        ld de,ROLL_GAP
        add hl,de
        ld (roll_timer),hl
        ret

; A building starts or ends: nothing scheduled, and on an even keel.
roll_reset:
        ld hl,0
        ld (roll_timer),hl
        ld a,l
        ld (roll_seen),a
roll_level:
        xor a
        ld (roll_dir),a
        ld a,R2_LEVEL
        ; fall through

; In: A = horizontal sync position. Trashes BC.
roll_picture:
        ld bc,#bc02
        out (c),c
        inc b
        out (c),a
        ret

; Something comes loose at the high side, on his floor, if nothing is flying already.
roll_loose:
        call on_floor           ; he's on the stairs, a ladder, or in the air: missed him
        ld hl,pl_jump
        or (hl)
        ld hl,pj_on
        or (hl)
        ret nz
        ld a,(pl_y)             ; at the feet
        inc a
        ld (pj_row),a
        ld d,a
        ld e,0
        ld c,1
        ld a,(roll_dir)
        rlca                    ; TILEF_BELT_L: from the right
        jr nc,.find
        ld e,MAP_W-1
        ld c,-1
.find:  call flags_at           ; in from the wall, if there is one
        and TILEF_SOLID
        jr z,.start
        ld a,e
        add a,c
        ld e,a
        cp MAP_W
        jr c,.find
        ret
.start: ld a,e                  ; (not out of thin air under his nose)
        ld hl,pl_x
        sub (hl)
        add a,4
        cp 9
        ret c
        ld a,e
        ld (pj_x),a
        ld a,c
        ld (pj_dx),a
        ld a,LOOSE_GFX
        ld (pj_gfx),a
        ld a,LOOSE_SPEED
        ld (pj_speed),a
        ld (pj_wait),a
        ld a,1
        ld (pj_on),a
        jp pj_enter
