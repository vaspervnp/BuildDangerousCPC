; ---------------------------------------------------------------- the line-up, and how it ends
; The last file on the disk isn't a universe. It has rooms, words and people, but nobody walks about in
; them, there's no clock, and the traps have all been set. First there's a row of seven inspectors, in the
; same hard hat: Tasha walks along underneath. Whoever she's under is in the panel, close up. M is the
; Look, and at the corner of one mouth one pixel goes. SPACE takes him home, whoever he is.
;
; Then it's a script (common/assets/scenes_ending.asm): what its header has in the place of her opinions
; (UH_SAYS) is a db STR_* and dw scripts, EN_*. UH_THING is his face.

EN_HELLO        equ 0               ; db STR_*
EN_ASK          equ 1               ; dw: is it him, then?
EN_WHO          equ 3               ; dw: it was hers; and then, the others', from BC's

; What a script says: a byte, and what goes with it.
ES_AGAIN        equ 0               ; from the beginning: a new game
ES_LINE         equ 1               ; back to the line-up
ES_ROOM         equ 2               ; db which
ES_SHOW         equ 3               ; db frame, col, row: somebody
ES_HIDE         equ 4               ; db col, row: nobody
ES_TASHA        equ 5               ; db PF_*, col, row
ES_PAGE         equ 6               ; db pen, STR_* three times (or 0): to read, until SPACE or seven seconds
ES_WAIT         equ 7               ; db 2 frames
ES_SFX          equ 8               ; db which (end_sfx)
ES_UNLESS       equ 9               ; db IF_*, dw where to go if not
ES_FACE         equ 10              ; db 0 GP Weird, 2 him
ES_SMILE        equ 11              ; db 0 or 1
ES_CROWD        equ 12              ; db row: the whole audience, on that row
ES_SMALL        equ 13              ; db a small picture (as draw_small), col, row
ES_CLOSE        equ 14              ; the box goes
ES_ASK          equ 15              ; SPACE goes on; M, or down, goes back to the line
ES_CHOSEN       equ 16              ; on with the script of whoever she's under
ES_GOTO         equ 17              ; dw

IF_CARDS        equ 0               ; she has all six postcards
IF_DANGER       equ 1               ; she never once squeezed through

LINE_Y          equ 14              ; where they stand,
LINE_X          equ 2               ; from which column,
LINE_WALK       equ 21              ; and where she does
LINE_LOOK       equ 130             ; frames of a look: when it starts,
LINE_SMILE      equ 95              ; when it's too much for one of them,
LINE_OVER       equ 1               ; and when he's himself again
END_BOX_ROW     equ 2
END_BOX_ROWS    equ 7
PAGE_LEAST      equ 12              ; 2 frames: before SPACE counts
PAGE_MOST       equ 175
CROWD_SIZE      equ 8
CROWD_FRAME     equ 5               ; the first of them, among the pictures

ending_start:
        call twists_start
        call panel_no_breath        ; nobody's counting
        call hud_no_danger
        ld hl,line_who              ; hers, and the six, as they come
        ld b,7
        xor a
.deal:  ld (hl),a
        inc hl
        inc a
        djnz .deal
        ld b,7                      ; and shuffled: each changes places with one no further along
.mix:   push bc
        call rand
        pop bc
.mod:   sub b
        jr nc,.mod
        add a,b
        ld e,a
        ld d,0
        ld hl,line_who
        add hl,de
        ex de,hl                    ; DE = that one
        ld a,b
        dec a
        ld l,a
        ld h,0
        push de
        ld de,line_who
        add hl,de                   ; HL = the last
        pop de
        ld a,(de)
        ld c,(hl)
        ld (hl),a
        ld a,c
        ld (de),a
        djnz .mix
        ld hl,LINE_WALK*256+LINE_X+1
        ld (pl_x),hl
        ; fall through

; The stage, and the row of them on it. She's where she was.
ending_line:
        xor a
        ld (end_on),a
        ld (pl_act),a
        ld (line_timer),a
        dec a
        ld (line_at),a
        ld hl,(pl_x)
        push hl
        call player_init
        pop hl
        ld (pl_x),hl
        xor a
        call stage_load
        ld b,7
        ld de,LINE_Y*256+LINE_X
.one:   push bc
        push de
        xor a
        call draw_person
        pop de
        pop bc
        inc e
        inc e
        inc e
        inc e
        djnz .one
        call player_draw
        xor a
        call panel_who
        ld hl,(UNI_ADDR+UH_SAYS)
        ld a,(hl)                   ; EN_HELLO
        ld (cur_says),a
        jp caption_show

; In: A = one of its rooms: drawn, with nobody in it and no way out. Trashes everything.
stage_load:
        ld (cur_room),a
        ld l,a
        ld h,0
        ld e,l
        ld d,h
        add hl,hl
        add hl,hl
        add hl,hl
        or a
        sbc hl,de                   ; * ROOM_REC_SIZE
        ld de,UNI_ADDR+UH_ROOMS+4
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        push hl
        ld hl,cur_exits
        ld b,4
.shut:  ld (hl),NO_EXIT
        inc hl
        djnz .shut
        ld hl,people
        ld b,PEOPLE_MAX*P_SIZE
.empty: ld (hl),0
        inc hl
        djnz .empty
        xor a
        ld (end_box),a
        ld (end_crowd),a
        ld (sense_on),a
        ld (th_on),a
        ld (trebles),a
        pop hl
        call room_load
        jp room_draw

; Every frame, in the place of everything else that goes on.
ending_update:
        ld a,(end_on)
        or a
        jp nz,script_update
        call .walk
        ld a,(end_on)               ; (she's made her mind up)
        or a
        ret nz
        jp player_update

.walk:  ld a,100                    ; what to do stays up there
        ld (caption_timer),a
        ld hl,pl_act                ; done looking
        ld a,(hl)
        or a
        jr z,.free
        ld hl,pl_act_left
        dec (hl)
        jr nz,.free
        xor a
        ld (pl_act),a
        ld de,(pl_x)
        call restore_2x2
        call player_draw
.free:  ld hl,line_timer            ; the Look, and what it does to him
        ld a,(hl)
        or a
        jr z,.who
        dec (hl)
        cp LINE_OVER+1
        ld c,0
        jr z,.mouth
        cp LINE_SMILE
        jr nz,.who
        call line_whose
        or a
        jr nz,.who
        ld c,1
.mouth: ld a,c
        call panel_smile
.who:   ld a,(pl_x)                 ; who's she under? They're four columns apart: the nearest
        srl a
        srl a
        cp 7
        jr c,.at
        ld a,6
.at:    ld hl,line_at
        cp (hl)
        jr z,.same
        ld (hl),a
        xor a
        ld (line_timer),a
        ld a,2
        jp panel_who
.same:  ld a,(pl_jump)
        ld hl,pl_act
        or (hl)
        ret nz
        ld a,(keys_new)
        bit 5,a                     ; KEY_MARK
        jr nz,.look
        bit 4,a                     ; KEY_FIRE
        ret z
        ld hl,(UNI_ADDR+UH_SAYS)
        ld de,EN_ASK
        jr script_from
.look:  ld a,(line_timer)
        or a
        ret nz
        ld a,LINE_LOOK
        ld (line_timer),a
        ld a,ACT_LOOK
        ld b,LOOK_FRAMES
        call act_start
        ld hl,sfx_look
        jp sfx_play

; Out: A = whose Thanos she's under. Trashes DE,HL.
line_whose:
        ld a,(line_at)
        ld e,a
        ld d,0
        ld hl,line_who
        add hl,de
        ld a,(hl)
        ret

; In: HL = the scripts' table, DE = which (EN_*): from its beginning.
script_from:
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ld (end_ptr),hl
        xor a
        ld (end_wait),a
        ld (end_page),a
        ld (line_timer),a
        inc a
        ld (end_on),a
        ld a,PS_CARD                ; (the language stays as it is)
        ld (pl_state),a
        jp caption_clear

script_update:
        ld hl,tick
        inc (hl)
        ld a,(end_page)
        or a
        jr z,.waiting
        ld b,a
        ld a,(end_wait)
        cp PAGE_MOST-PAGE_LEAST
        jr nc,.waiting              ; (that SPACE was for the last one)
        ld a,(keys_new)
        bit 4,a                     ; KEY_FIRE
        jr nz,.on
        dec b
        jr z,.waiting
        and %00100010               ; it was a question: M, or down
        ret z
        call end_shut               ; not him
        xor a
        ld (end_on),a
        ld (pl_state),a
        jp player_draw
.waiting:
        ld hl,end_wait
        ld a,(hl)
        or a
        jr z,.on
        ld a,(tick)
        rra
        ret c
        dec (hl)
        ret nz
        ld a,(end_page)             ; a question waits for ever
        cp 2
        jr nz,.on
        inc (hl)
        ret
.on:    xor a
        ld (end_wait),a
        ld (end_page),a
; One thing after another, until something takes time.
.next:  ld hl,(end_ptr)
        ld a,(hl)
        inc hl
        ld (end_ptr),hl
        ld de,.after
        push de
        add a,a
        ld e,a
        ld d,0
        ld hl,end_does
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        jp (hl)
.after: ld a,(end_on)
        or a
        ret z
        ld a,(end_wait)
        or a
        ret nz
        jr .next

end_does:
        dw does_again, ending_line_go, does_room, does_show, does_hide, does_tasha, does_page, does_wait, does_sfx, does_unless
        dw does_face, does_smile, does_crowd, does_small, end_shut, does_ask, does_chosen, does_goto

; Out: A = the script's next byte. Preserves BC,DE.
script_byte:
        ld hl,(end_ptr)
        ld a,(hl)
        inc hl
        ld (end_ptr),hl
        ret

; Out: E = the next, D = the one after.
script_xy:
        call script_byte
        ld e,a
        call script_byte
        ld d,a
        ret

ending_line_go:
        jp ending_line

does_again:
        xor a
        ld (end_on),a
        ld (cards),a
        ld (told),a
        ld (told_space),a
        ld (was_short),a
        ld (dark),a
        ld hl,score
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),a
        call hud_draw_score
        ld a,PATIENCE_MAX
        call patience_gain
        xor a
        call panel_who
        call panel_clear_cards
        ld a,UNI_MANSION
        ld c,STR_TRAVEL
        jp universe_go

does_room:
        call script_byte
        jp stage_load

does_show:
        call script_byte
        push af
        call script_xy
        pop af
        jp draw_person

does_hide:
        call script_xy
        jp restore_2x2

does_tasha:
        call script_byte
        push af
        call script_xy
        pop af
        jp draw_player

does_small:
        call script_byte
        push af
        call script_xy
        pop af
        jp draw_small

does_wait:
        call script_byte
        ld (end_wait),a
        ret

does_goto:
        call script_xy
        ld (end_ptr),de
        ret

does_face:
        call script_byte
        jp panel_who

does_smile:
        call script_byte
        jp panel_smile

does_chosen:
        call line_whose
        add a,a
        add a,EN_WHO
        ld e,a
        ld d,0
        ld hl,(UNI_ADDR+UH_SAYS)
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ld (end_ptr),hl
        ret

does_unless:
        call script_byte
        push af
        call script_xy
        pop af
        or a                        ; IF_CARDS
        jr nz,.danger
        ld a,(cards)
        cp %00111111
        ret z
        jr .not
.danger:
        ld a,(was_short)
        or a
        ret z
.not:   ld (end_ptr),de
        ret

does_sfx:
        call script_byte
        add a,a
        ld e,a
        ld d,0
        ld hl,end_sfx
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        jp sfx_play
end_sfx:
        dw sfx_thud, sfx_catapult, sfx_crowd, sfx_open, sfx_door, sfx_talk

; Everybody in the audience goes from the row they were on to this one, all at once.
does_crowd:
        call script_byte
        ld hl,end_crowd
        ld c,(hl)                   ; from (0: nowhere)
        ld (hl),a
        ld b,CROWD_SIZE
        ld e,1
.one:   push bc
        ld a,c
        or a
        jr z,.new
        ld d,a
        push de
        call restore_2x2
        pop de
.new:   ld a,(end_crowd)
        ld d,a
        pop bc
        push bc
        ld a,CROWD_FRAME+CROWD_SIZE
        sub b
        push de
        call draw_person
        pop de
        pop bc
        inc e
        inc e
        inc e
        inc e
        djnz .one
        ret

; A question. SPACE, or M.
does_ask: call does_page
        ld a,2
        ld (end_page),a
        ret

does_page:
        ld a,(end_box)
        or a
        jr nz,.open
        inc a
        ld (end_box),a
        ld d,END_BOX_ROW
        ld b,END_BOX_ROWS
        call box_open
.open:  ld d,END_BOX_ROW+1
        ld b,END_BOX_ROWS-2
.clear: push bc
        call box_clear_row
        pop bc
        inc d
        djnz .clear
        call script_byte            ; the pen: a mask, already
        ld c,a
        ld d,END_BOX_ROW+1
        ld b,3
.line:  call script_byte
        or a
        jr z,.none
        push bc
        push de
        call card_line
        pop de
        pop bc
.none:  inc d
        inc d
        djnz .line
        ld a,1
        ld (end_page),a
        ld a,PAGE_MOST
        ld (end_wait),a
        ret

end_shut:
        ld a,(end_box)
        or a
        ret z
        xor a
        ld (end_box),a
        ld d,END_BOX_ROW
        ld b,END_BOX_ROWS
.row:   push bc
        ld e,0
.cell:  call draw_cell
        inc e
        bit 5,e                     ; MAP_W
        jr z,.cell
        inc d
        pop bc
        djnz .row
        ret
