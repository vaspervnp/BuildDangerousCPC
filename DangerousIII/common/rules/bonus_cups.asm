; ---------------------------------------------------------------- a bonus: three hard hats
; After Doctor What: Here's Thanos, there's Thanos. He's under one of three hats, and Bambis moves them about. Tasha walks
; along in front, stands under the one she thinks, and presses SPACE. The ferret's under the others. Five rounds.

        dw cups_init, cups_show, cups_update

CUP_ROUNDS      equ 5
CUP_ROW         equ 11              ; where the hats are, on the table
CUP_FIRST       equ 4               ; the first one's column,
CUP_APART       equ 10              ; and how far to the next
CUP_W           equ 4
CUP_LIFT        equ 3               ; rows: up in the air
CUPS_HER_ROW    equ 20
CUPS_BAMBIS     equ 5*256+15        ; row, column

CUP_HAT         equ 0               ; pictures: two halves
CUP_HIM         equ 2
CUP_FERRET      equ 3
CUP_NEPHEW      equ 4               ; two

CS_WATCH        equ 0               ; cups_state: here he is,
CS_BETWEEN      equ 1               ; and now he isn't, or a breath between two moves,
CS_MOVE         equ 2               ; there they go,
CS_ASK          equ 3               ; so where is he?
CS_SEE          equ 4               ; there

cups_state      equ bonus_own
cups_wait       equ bonus_own+1
cups_round      equ bonus_own+2
cups_left       equ bonus_own+3     ; moves to go in this one
cups_pace       equ bonus_own+4     ; frames to a cell
cups_him        equ bonus_own+5     ; 0 to 2: which he's under
cups_pick       equ bonus_own+6     ; which she says
cups_pair       equ bonus_own+7     ; which two changed places last
cups_a          equ bonus_own+8     ; dw: where the one going right is,
cups_b          equ bonus_own+10    ; and the one going left
cups_to         equ bonus_own+12    ; the column the first one's going to
cups_leg        equ bonus_own+13    ; 0: apart, 1: across, 2: together
cups_step       equ bonus_own+14

cups_init:
        ld a,CUP_ROUNDS
        ld (bonus_of),a
        ld hl,CUPS_HER_ROW*256+15
        ld (pl_x),hl
        ld a,#ff
        ld (cups_pair),a
        ret

cups_show:
        ld de,CUPS_BAMBIS
        ld a,CUP_NEPHEW
        call draw_person
        call player_draw
        ld a,(bonus_page)           ; (it's only to be seen, behind the box)
        or a
        jr nz,cups_deal
        ld a,CUP_FIRST
.hat:   push af
        ld e,a
        ld d,CUP_ROW
        call cups_hat
        pop af
        add a,CUP_APART
        cp CUP_FIRST+3*CUP_APART
        jr c,.hat
        ret

; A new round: he's under one of them, and there he is.
cups_deal:
        ld b,3
        call bonus_rand
        ld (cups_him),a
        ld a,(cups_round)
        add a,a
        ld e,a
        ld d,0
        ld hl,cups_rounds
        add hl,de
        ld a,(hl)
        ld (cups_left),a
        inc hl
        ld a,(hl)
        ld (cups_pace),a
        ld b,0
.hat:   push bc
        ld a,b
        call cups_where
        call cups_hat
        pop bc
        inc b
        ld a,b
        cp 3
        jr nz,.hat
        ld a,(cups_him)
        ld c,CUP_HIM
        call cups_lift
        ld a,CS_WATCH
        ld (cups_state),a
        ld a,70
        ld (cups_wait),a
        ld hl,sfx_open
        call sfx_play
        ld a,STR_CU_WATCH
        jp caption_show

cups_rounds:                        ; moves, frames to a cell
        db 3,4, 4,3, 5,3, 6,2, 8,2

; In: A = which. Out: DE = where it is.
cups_where:
        ld e,CUP_FIRST
        ld d,CUP_ROW
.next:  or a
        ret z
        dec a
        push af
        ld a,e
        add a,CUP_APART
        ld e,a
        pop af
        jr .next

; In: DE = where. Preserves DE.
cups_hat:
        ld a,CUP_HAT
        call draw_person
        inc e
        inc e
        ld a,CUP_HAT+1
        call draw_person
        dec e
        dec e
        ret

; Up it goes, and there's what's under it. In: A = which, C = a picture.
cups_lift:
        push bc
        call cups_where
        call cups_bare
        pop bc
        push de
        inc e
        ld a,c
        call draw_person
        pop de
        ld a,d
        sub CUP_LIFT
        ld d,a
        jr cups_hat

; Nothing there but the table. In: DE = where a hat was. Preserves DE.
cups_bare:
        push de
        call restore_2x2
        pop de
        push de
        inc e
        inc e
        call restore_2x2
        pop de
        ret

; And down. In: A = which.
cups_drop:
        call cups_where
        push de
        ld a,d
        sub CUP_LIFT
        ld d,a
        call cups_bare
        pop de
        call cups_bare
        jr cups_hat

cups_update:
        call player_update
        ld hl,cups_state
        ld a,(hl)
        cp CS_MOVE
        jp z,cups_moving
        cp CS_ASK
        jp z,cups_asking
        ld hl,cups_wait
        dec (hl)
        ret nz
        or a
        jr z,.down
        cp CS_SEE
        jp z,cups_seen
; Two of them change places: not the same two as the last time.
.again: ld b,3
        call bonus_rand
        ld hl,cups_pair
        cp (hl)
        jr z,.again
        ld (hl),a
        add a,a
        ld e,a
        ld d,0
        ld hl,cups_pairs
        add hl,de
        ld b,(hl)                   ; B = the one on the left, C = the one on the right
        inc hl
        ld c,(hl)
        ld hl,cups_him              ; he's in it, whether they see him or not
        ld a,(hl)
        cp b
        jr nz,.right
        ld (hl),c
        jr .set
.right: cp c
        jr nz,.set
        ld (hl),b
.set:   ld a,b
        push bc
        call cups_where
        ld (cups_a),de
        pop bc
        ld a,c
        call cups_where
        ld (cups_b),de
        ld a,e
        ld (cups_to),a
        xor a
        ld (cups_leg),a
        ld a,2
        ld (cups_step),a
        ld a,CS_MOVE
        ld (cups_state),a
        ld a,1
        ld (cups_wait),a
        ld hl,sfx_step
        jp sfx_play
.down:  ld a,(cups_him)
        call cups_drop
        ld a,CS_BETWEEN
        ld (cups_state),a
        ld a,20
        ld (cups_wait),a
        ld hl,sfx_thud
        jp sfx_play_b

cups_pairs:     db 0,1, 1,2, 0,2

; A cell further: one up, along and down again; the other down, along and up.
cups_moving:
        ld hl,cups_wait
        dec (hl)
        ret nz
        ld a,(cups_pace)
        ld (hl),a
        ld a,CUP_W
        ld (bonus_w),a
        ld hl,(cups_a)
        ld d,h
        ld e,l
        ld a,(cups_leg)
        or a
        jr z,.up
        dec a
        jr z,.along
        inc d
        jr .a
.along: inc e
        jr .a
.up:    dec d
.a:     ld (cups_a),de
        call bonus_trail
        call cups_hat
        ld hl,(cups_b)
        ld d,h
        ld e,l
        ld a,(cups_leg)
        or a
        jr z,.down
        dec a
        jr z,.back
        dec d
        jr .b
.back:  dec e
        jr .b
.down:  inc d
.b:     ld (cups_b),de
        call bonus_trail
        call cups_hat
        ld hl,cups_leg
        ld a,(hl)
        dec a
        jr z,.there
        ld a,(cups_step)
        dec a
        ld (cups_step),a
        ret nz
        ld a,2
        ld (cups_step),a
        inc (hl)
        ld a,(hl)
        cp 3
        ret nz
        ld hl,cups_left             ; that's those two
        dec (hl)
        ld a,CS_BETWEEN
        ld b,4
        jr nz,.state
        ld a,STR_CU_WHERE
        call caption_show
        ld a,CS_ASK
        ld b,0
.state: ld (cups_state),a
        ld a,b
        ld (cups_wait),a
        ret
.there: ld a,(cups_a)
        ld b,a
        ld a,(cups_to)
        cp b
        ret nz
        inc (hl)                    ; as far across as it goes
        ret

; Where does she say he is?
cups_asking:
        ld a,(pl_jump)
        or a
        ret nz
        ld a,(keys_new)
        bit 4,a                     ; KEY_FIRE
        ret z
        ld a,(pl_x)
        ld b,0
        cp CUP_FIRST+CUP_APART-4
        jr c,.this
        inc b
        cp CUP_FIRST+2*CUP_APART-4
        jr c,.this
        inc b
.this:  ld a,b
        ld (cups_pick),a
        ld hl,cups_him
        cp (hl)
        jr nz,.wrong
        ld c,CUP_HIM
        call cups_lift
        ld de,#0100                 ; a hundred, two hundred...
        ld a,(cups_round)
        add a,d
        ld d,a
        call bonus_one
        ld hl,sfx_curler
        ld a,STR_CU_HIM
        jr .say
.wrong: ld c,CUP_FERRET
        call cups_lift
        ld a,(cups_him)
        ld c,CUP_HIM
        call cups_lift
        ld de,CUPS_BAMBIS
        call restore_2x2
        ld de,CUPS_BAMBIS
        ld a,CUP_NEPHEW+1
        call draw_person
        ld hl,sfx_no
        ld a,STR_CU_FERRET
.say:   push hl
        call caption_show
        pop hl
        call sfx_play
        ld a,CS_SEE
        ld (cups_state),a
        ld a,110
        ld (cups_wait),a
        ret

; And again; or that was the last.
cups_seen:
        ld a,(cups_him)
        call cups_drop
        ld a,(cups_pick)
        call cups_drop
        ld de,CUPS_BAMBIS
        call restore_2x2
        ld de,CUPS_BAMBIS
        ld a,CUP_NEPHEW
        call draw_person
        ld hl,cups_round
        inc (hl)
        ld a,(hl)
        cp CUP_ROUNDS
        jp nz,cups_deal
        ld hl,bonus_got
        sub (hl)
        jr z,.all
        xor a
        jp bonus_end
.all:   inc a
        jp bonus_end
