; ---------------------------------------------------------------- Mrs Eternia
; Tasha's mother has the number in every universe, and rings once in each. Her portrait takes GP Weird's
; place, though not GP Weird's note, which goes on: so does the clock. She asks something. The right
; answer gets her off the line; the wrong one, or eight seconds of silence, doesn't.
; A universe's strings have the call as ten lines in a row (UH_CALL): the question (2), the right
; answer, the wrong one, what she says to the right one (2), and to the wrong one (2, and 2 more).

CALL_Q          equ 0
CALL_GOOD       equ 2
CALL_BAD        equ 3
CALL_YES        equ 4
CALL_NO         equ 6

CALL_FIRST      equ 30              ; seconds in, and up to 31 more
CALL_RING       equ 70              ; frames: finding it, in that bag
CALL_TALK       equ 54              ; saying two lines
CALL_HOLD       equ 60              ; and letting them sink in
CALL_WAIT       equ 200             ; in 2 frames: eight seconds to answer in
CALL_FLAP       equ 6
CALL_ROWS       equ 7
CALL_TOP        equ 2
CALL_BOTTOM     equ 17
CALL_COL        equ 2
CALL_ANSWER     equ 4
SCORE_CALL      equ #0100

CS_RING         equ 0
CS_TALK         equ 1
CS_HOLD         equ 2
CS_CHOOSE       equ 3

; The test harness pokes this to 0 for scripts written without her.
calls_on:       db 1

; When Tasha arrives: some time.
phone_start:
        call rand
        and 31
        add a,CALL_FIRST
        ld (call_at),a
        xor a
        ld (call_done),a
        ret

; Every frame she's on her feet: is it time?
phone_check:
        ld a,(pl_state)
        ld hl,call_done
        or (hl)
        ld hl,pl_jump
        or (hl)
        ld hl,pl_act
        or (hl)
        ld hl,th_on
        or (hl)
        ret nz
        ld a,(calls_on)
        or a
        ret z
        ld hl,(breath_max)          ; seconds since she came
        ld de,(breath_left)
        or a
        sbc hl,de
        ld a,h
        or a
        jr nz,.now
        ld a,(call_at)
        cp l
        jr z,.now
        ret nc
.now:   ld a,1
        ld (call_done),a
        call sense_hide
        ld a,PS_PHONE
        ld (pl_state),a
        xor a                       ; CS_RING
        ld (call_state),a
        ld (call_choice),a
        ld (call_mouth),a
        ld a,CALL_RING
        ld (call_timer),a
        ld a,(pl_y)                 ; the box goes where she isn't
        cp 12
        ld a,CALL_TOP
        jr nc,.row
        ld a,CALL_BOTTOM
.row:   ld (call_row),a
        ld hl,sfx_ring
        call sfx_play
        ld a,STR_RING
        jp caption_show

; Every frame of it, from player_update.
phone_update:
        ld a,(call_state)
        cp CS_CHOOSE
        jp z,phone_choose
        ld hl,call_timer
        dec (hl)
        jr z,.next
        cp CS_TALK
        ret nz
        ld a,(hl)
.mod:   sub CALL_FLAP
        jr z,.flap
        jr nc,.mod
        ret
.flap:  ld a,(call_mouth)
        xor 1
        ld (call_mouth),a
        call panel_mother
        jp sfx_babble
.next:  or a
        jr z,.answer
        cp CS_TALK
        jr nz,.held
        xor a                       ; said it
        ld (call_mouth),a
        call panel_mother
        ld a,(call_left)
        cp #ff
        jr z,.ask
        ld a,CS_HOLD
        ld (call_state),a
        ld a,CALL_HOLD
        ld (call_timer),a
        ret
.ask:   ld a,CS_CHOOSE
        ld (call_state),a
        ld a,CALL_WAIT
        ld (call_timer),a
        ld a,STR_ANSWER
        ld b,3
        ld e,CALL_COL
        ld c,PEN2_MASK
        call phone_line
        jp phone_answers
.held:  ld hl,call_left             ; anything else?
        ld a,(hl)
        or a
        jr z,phone_end
        dec (hl)
        ld a,(call_line)
        add a,2
        jr phone_say
.answer:                            ; found it
        ld a,(call_row)
        ld d,a
        ld b,CALL_ROWS
        call box_open
        ld a,1
        call panel_who
        ld a,#ff                    ; a question
        ld (call_left),a
        ld a,CALL_Q
        ; fall through

; In: A = CALL_*: the first of two lines.
phone_say:
        ld (call_line),a
        ld a,(call_row)
        inc a
        ld d,a
        ld b,CALL_ROWS-2
.clear: push bc
        call box_clear_row
        pop bc
        inc d
        djnz .clear
        ld a,(call_line)
        ld b,1
        call .one
        ld a,(call_line)
        inc a
        ld b,2
        call .one
        ld a,CS_TALK
        ld (call_state),a
        ld a,CALL_TALK
        ld (call_timer),a
        ret
.one:   ld hl,UNI_ADDR+UH_CALL
        add a,(hl)
        ld e,CALL_COL
        ld c,PEN3_MASK
        ; fall through

; In: A = STR_*, B = line of the box, E = col, C = pen mask.
phone_line:
        push bc
        push de
        call get_string
        pop de
        pop bc
        ld a,(call_row)
        add a,b
        ld d,a
        jp print_str

phone_end:
        ld hl,sfx_hangup
        call sfx_play
        xor a
        ld (pl_state),a             ; PS_WALK
        call panel_who
        ld a,(call_row)
        ld d,a
        ld b,CALL_ROWS
        call box_close
        ld a,(call_happy)
        or a
        ld a,STR_CALL_GOOD
        jr nz,.say
        ld a,STR_CALL_BAD
.say:   jp caption_show

phone_choose:
        ld a,(keys_new)
        and 3                       ; KEY_UP, KEY_DOWN
        jr z,.fire
        ld a,(call_choice)
        xor 1
        ld (call_choice),a
        jr phone_answers
.fire:  ld a,(keys_new)
        bit 4,a
        jr nz,.chosen
        ld hl,tick
        inc (hl)
        bit 0,(hl)
        ret nz
        ld hl,call_timer
        dec (hl)
        ret nz
        jr .wrong
.chosen:
        ld a,(UNI_ADDR+UH_CALL+1)   ; 1: the right one's on top
        ld hl,call_choice
        xor (hl)
        jr z,.wrong
        ld de,SCORE_CALL
        call score_add
        ld a,1
        ld b,0
        ld c,CALL_YES
        jr .reply
.wrong: xor a
        ld b,1
        ld c,CALL_NO
.reply: ld (call_happy),a
        ld a,b
        ld (call_left),a
        ld a,c
        jp phone_say

; Both answers, the one she'd give in white.
phone_answers:
        ld a,(UNI_ADDR+UH_CALL+1)
        or a
        ld a,CALL_GOOD
        jr nz,.top
        inc a                       ; CALL_BAD
.top:   ld b,4
        call .one
        ld a,(UNI_ADDR+UH_CALL+1)
        or a
        ld a,CALL_BAD
        jr nz,.bottom
        dec a
.bottom:
        ld b,5
.one:   push af
        ld a,(call_row)
        add a,b
        ld d,a
        ld a,(call_choice)
        add a,4
        cp b
        ld c,PEN1_MASK
        ld a,0                      ; (a space)
        jr nz,.mark
        ld c,PEN3_MASK
        ld a,GLYPH_DASH
.mark:  ld e,CALL_COL
        call print_char
        pop af
        ld hl,UNI_ADDR+UH_CALL
        add a,(hl)
        ld e,CALL_ANSWER
        jp phone_line

; 16-bit xorshift, stirred once a frame (main loop). Out: HL = a new number, A = its low byte. Trashes F.
rand:
        ld hl,(rnd_seed)
        ld a,h
        rra
        ld a,l
        rra
        xor h
        ld h,a
        ld a,l
        rra
        ld a,h
        rra
        xor l
        ld l,a
        xor h
        ld h,a
        ld (rnd_seed),hl
        ld a,l
        ret
