; ---------------------------------------------------------------- traps, in reverse
; A room's trap list (convert.py load_room): how many, then x, row, type, state for each. They start
; taped up. SPACE takes the tape off, and there's only one way to see if it works: the type's
; vignette (vignette.asm). From then on it's live, and that's what opens the way out.
; The states are in the universe's own memory: they last as long as she's in it.

TRAP_X          equ 0
TRAP_ROW        equ 1
TRAP_TYPE       equ 2               ; HAZARD_TYPES in convert.py
TRAP_STATE      equ 3
TRAP_SIZE       equ 4
TRAP_KINDS      equ 15
TRAP_REAL       equ 12              ; from here up they aren't:
TRAP_DECOY      equ 12              ; something he's taped up that was only ever furniture
TRAP_CARD       equ 13              ; a postcard
TRAP_LETTER     equ 14              ; somebody else's post. No: hers

TRAP_TAPED      equ 0
TRAP_LIVE       equ 1
TRAP_DONE       equ 3               ; a decoy without its tape; a card, taken

; Reach: within one column of her, on the storey she's on.
REACH_LEFT      equ 1
REACH_W         equ 4
REACH_UP        equ 4
REACH_H         equ 6

SCORE_TRAP      equ #0100           ; BCD
SCORE_CARD      equ #0500
SCORE_SWEEP     equ #1000           ; for going with everything live

; By type: dw its vignette, db her opinion (STR_*).
TRAPT_SIZE      equ 3
trap_types:
        dw vig_electric
        db STR_ZAP
        dw vig_bite
        db STR_BITE
        dw vig_drown
        db STR_DROWN
        dw vig_head
        db STR_HEAD
        dw vig_cut
        db STR_CUT
        dw vig_impale
        db STR_IMPALE
        dw vig_squash
        db STR_SQUASH
        dw vig_fire
        db STR_FIRE
        dw vig_ice
        db STR_ICE
        dw vig_poison
        db STR_POISON
        dw vig_suck
        db STR_SUCK
        dw vig_catapult
        db STR_CATAPULT
        dw vig_decoy
        db STR_DECOY
        dw vig_card
        db STR_DECOY                ; (every universe with a card has its own words for it)
        dw vig_letter
        db STR_LETTER1
trap_types_end:
        assert trap_types_end-trap_types == TRAPT_SIZE*TRAP_KINDS, "trap_types must have one entry per type"

; In: A = type. Out: HL = its entry. Trashes AF,DE.
trap_type_entry:
        ld l,a
        ld h,0
        ld e,l
        ld d,h
        add hl,hl
        add hl,de
        ld de,trap_types
        add hl,de
        ret

; A universe may have its own words for a trap (its file: says <type> <STRING>).
; In: A = the usual ones, C = type. Out: A = the ones to use. Trashes BC,HL.
trap_opinion:
        ld b,a
        ld hl,(UNI_ADDR+UH_SAYS)    ; type, STR_*, ... #ff
.look:  ld a,(hl)
        inc hl
        cp #ff
        jr z,.usual
        cp c
        ld a,(hl)
        inc hl
        jr nz,.look
        ret
.usual: ld a,b
        ret

; The trap at D = row, E = col of this room. Out: carry, and HL = it. Preserves DE; trashes AF,B.
trap_find:
        ld hl,(room_traps)
        ld b,(hl)
        inc hl
        ld a,b
        or a
        ret z
.look:  ld a,(hl)
        inc hl
        cp e
        jr nz,.next
        ld a,(hl)
        cp d
        jr nz,.next
        dec hl
        scf
        ret
.next:  inc hl
        inc hl
        inc hl
        djnz .look
        or a
        ret

; Over the room, as it's drawn, or a cell of it (draw_cell, for a cell with bit 7 set).
traps_draw:
        ld hl,(room_traps)
        ld b,(hl)
        inc hl
        inc b
        jr .next
.trap:  push bc
        push hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        dec hl
        call trap_draw
        pop hl
        ld de,TRAP_SIZE
        add hl,de
        pop bc
.next:  djnz .trap
        ret

; In: HL = trap, D = row, E = col. Preserves DE; trashes AF,BC,HL.
trap_draw:
        inc hl
        inc hl
        ld b,(hl)
        inc hl
        ld a,(hl)                   ; two pictures each: taped, live (or done)
        and 1
        add a,b
        add a,b
        jp draw_small

; Out: carry, and IX = the first trap in reach with its tape still on. Trashes AF,BC,DE.
trap_in_reach:
        ld ix,(room_traps)
        ld b,(ix+0)
        inc ix
        ld a,b
        or a
        ret z
.look:  ld a,(ix+TRAP_STATE)
        or a
        jr nz,.next
        ld a,(pl_x)
        sub REACH_LEFT
        ld c,a
        ld a,(ix+TRAP_X)
        sub c
        cp REACH_W
        jr nc,.next
        ld a,(pl_y)
        sub REACH_UP
        ld c,a
        ld a,(ix+TRAP_ROW)
        sub c
        cp REACH_H
        ret c
.next:  ld de,TRAP_SIZE
        add ix,de
        djnz .look
        or a
        ret

; ---------------------------------------------------------------- how dangerous it is
; danger_live of danger_all; at danger_need, three quarters of them, the way out opens.

; When she arrives: counts them, and tapes up any that aren't.
danger_start:
        ld a,(uni_rooms)
        ld b,a
        ld c,0
        ld hl,UNI_ADDR+UH_ROOMS+4
.room:  push hl
        push bc
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        inc hl                      ; past the length
        ld b,(hl)
        inc hl
        ld c,0
        inc b
        jr .next
.trap:  inc hl
        inc hl
        ld a,(hl)
        inc hl
        ld (hl),TRAP_TAPED
        cp TRAP_REAL
        jr nc,.not
        inc c
.not:   cp TRAP_CARD                ; she may have that already
        jr nz,.got
        push hl
        call card_bit
        pop hl
        and e
        jr z,.got
        ld (hl),TRAP_DONE
.got:   inc hl
.next:  djnz .trap
        ld a,c
        pop bc
        add a,c
        ld c,a
        pop hl
        ld de,ROOM_REC_SIZE
        add hl,de
        djnz .room
        ld a,c
        ld (danger_all),a
        ld b,a                      ; three quarters, rounded up
        srl a
        srl a
        ld c,a
        ld a,b
        sub c
        ld (danger_need),a
        xor a
        ld (danger_live),a
        call portal_shape           ; (small)
        jp hud_draw_danger

; Out: A = how many more the way out wants, 0 if it's open. Trashes BC.
danger_short:
        ld a,(danger_live)
        ld b,a
        ld a,(danger_need)
        sub b
        ret nc
        xor a
        ret

; There's one more, or one fewer.
danger_changed:
        call hud_draw_danger
        call danger_short
        ld b,a
        ld a,(portal_open)
        or a
        ld a,b
        jr nz,.was_open
        or a
        ret nz
        call portal_shape           ; now it's dangerous enough
        ld hl,sfx_open
        call sfx_play
        ld a,STR_OPEN
        jp caption_show
.was_open:
        or a
        ret z
        call portal_shape           ; he's made it safe again
        ld a,1
        ld (lt_shut),a
        ld hl,sfx_shut
        call sfx_play
        ld a,STR_SHUT
        jp caption_show

; ---------------------------------------------------------------- her patience
; In: A = how many halves of a curler go. Out: Z if that was the last. Trashes everything.
patience_lose:
        ld b,a
        ld hl,patience
        ld a,(hl)
        sub b
        jr nc,.left
        xor a
.left:  ld (hl),a
        push af
        call hud_draw_curlers
        ld hl,sfx_curler
        call sfx_play
        pop af
        or a
        ret

; In: A = halves. Trashes everything.
patience_gain:
        ld hl,patience
        add a,(hl)
        cp PATIENCE_MAX
        jr c,.ok
        ld a,PATIENCE_MAX
.ok:    ld (hl),a
        jp hud_draw_curlers

; ---------------------------------------------------------------- postcards
; Out: A = this universe's bit, E = the ones she has (`cards`). Trashes HL.
card_bit:
        ld a,(UNI_ADDR+UH_ID)
        ld e,a
        ld a,#80                    ; (the mansion's would be bit 7: it hasn't one)
        inc e
.bit:   dec e
        jr z,.got
        rlca
        jr .bit
.got:   ld hl,cards
        ld e,(hl)
        ret
