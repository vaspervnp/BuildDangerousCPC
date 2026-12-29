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

        include "../common/rules/scripts.asm"

LINE_Y          equ 14              ; where they stand,
LINE_X          equ 2               ; from which column,
LINE_WALK       equ 21              ; and where she does
LINE_LOOK       equ 130             ; frames of a look: when it starts,
LINE_SMILE      equ 95              ; when it's too much for one of them,
LINE_OVER       equ 1               ; and when he's himself again
END_BOX_ROW     equ 2
END_BOX_ROWS    equ 7
PAGE_READ       equ 1               ; end_page: something to read,
PAGE_ASK        equ 2               ; to answer,
PAGE_HELP       equ 3               ; to learn,
PAGE_MENU       equ 4               ; or to choose from
PAGE_LEAST      equ 12              ; 2 frames: before SPACE counts
PAGE_MOST       equ 175
CROWD_SIZE      equ 8
CROWD_FRAME     equ 5               ; the first of them, among the pictures

ending_start:
        call twists_start
        call panel_no_breath        ; nobody's counting
        call hud_no_danger
        ld a,(UNI_ADDR+UH_ID)
        cp UNI_TITLE
        jp z,title_start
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
        ld h,a
        ld l,a
        ld (end_skip),hl
        inc a
        ld (end_on),a
        ld a,PS_CARD                ; (the language stays as it is)
        ld (pl_state),a
        jp caption_clear

script_update:
        ld a,(end_page)
        cp PAGE_MENU
        jp z,menu_update
        ld hl,tick
        inc (hl)
        ld hl,(end_skip)            ; straight to the end of it?
        ld a,h
        or l
        jr z,.page
        ld a,(keys_new)
        ld b,a
        ld a,(end_skip_keys)
        and b
        jr z,.page
        ld (end_ptr),hl
        ld hl,0
        ld (end_skip),hl
        jr .on
.page:  ld a,(end_page)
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
        dec b
        ret nz                      ; PAGE_HELP: nothing else will do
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
        cp PAGE_ASK
        jr c,.on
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
        dw does_menu, does_picture, does_text, does_go, does_skip, does_help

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
        ld c,STR_TRAVEL
        ; fall through

; That's that: back to the title, and everything as it was, but for the best score there's been.
; In: C = STR_*: what's said on the way.
quit_game:
        push bc
        ld hl,score
        ld de,best
        ld b,3
.than:  ld a,(de)
        cp (hl)
        jr c,.better
        jr nz,.known
        inc hl
        inc de
        djnz .than
        jr .known
.better:
        ld hl,score
        ld de,best
        ld bc,3
        ldir
.known: xor a
        ld (end_on),a
        ld (bonus_on),a
        ld (fall_due),a
        ld (breath_gift),a
        ld (cards),a
        ld (told),a
        ld (told_space),a
        ld (was_short),a
        ld (dark),a
        ld (flat),a
        ld (followers),a
        ld hl,score
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),a
        ld a,PATIENCE_MAX
        ld (patience),a
        xor a
        call panel_who
        call panel_clear_cards
        pop bc
        ld a,UNI_TITLE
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
        dw sfx_thud, sfx_catapult, sfx_crowd, sfx_open, sfx_door, sfx_talk, sfx_high_c, sfx_glass, sfx_back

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

; Something to know before she goes.
does_help:
        call does_page
        ld a,PAGE_HELP
        ld (end_page),a
        ret

; A question. SPACE, or M.
does_ask: call does_page
        ld a,PAGE_ASK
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

does_skip:
        call script_byte
        ld (end_skip_keys),a
        call script_xy
        ld (end_skip),de
        ret

does_picture:
        call script_byte
        push af
        call script_byte
        ld d,a
        call script_byte
        ld c,a
        pop af
        jp draw_picture

does_text:
        call script_byte
        ld c,a
        call script_byte
        ld d,a
        call script_byte
        jp card_line

does_go:
        call script_byte
        push af
        xor a
        ld (end_on),a
        call hud_draw_score
        pop af
        ld c,STR_TRAVEL
        jp universe_go

; ---------------------------------------------------------------- the title
; Another file with rooms and scripts (scenes_title.asm). What it has at UH_SAYS: db the first of the
; menu's words, in the order below; dw scripts, TI_*.

TI_INTRO        equ 1
TI_MENU         equ 3
TI_HOW          equ 5
TI_STORY        equ 7               ; how it all began: the first time,
TI_GO           equ 9               ; and after that, without

M_START         equ 0               ; the words, from the first
M_HOW           equ 1
M_LANG          equ 2
M_LEVEL         equ 3               ; three of them: LEVEL_*
M_MUSIC         equ 6               ; two: on, off
M_TITLE         equ 8
M_BEST          equ 9
M_CREDIT        equ 10

LEVEL_NORMAL    equ 0               ; how hard it is: in the order the menu goes round them
LEVEL_HARD      equ 1
LEVEL_EASY      equ 2

MENU_ITEMS      equ 5
MENU_ROW        equ 12
TITLE_ROW       equ 10
BEST_ROW        equ 22
BEST_COL        equ 10
; CREDIT_ROW: the very bottom, wherever that is (the machine's layout.asm)
CREDIT_COL      equ 3
MENU_LEFT       equ 4               ; no words before this column,
MENU_RIGHT      equ 28              ; or from this on

title_start:
        xor a
        ld (menu_at),a
        call panel_who
        ld de,TI_INTRO
title_script:
        push de
        call hud_clear
        ld d,CREDIT_ROW
        call clear_row
        pop de
        ld hl,(UNI_ADDR+UH_SAYS)
        jp script_from

does_menu:
        ld a,PAGE_MENU
        ld (end_page),a
        ld (end_wait),a             ; (that's all, for this frame)
        ; fall through

; All of it. Nothing's rubbed out first: every line is written over the one before, or it would flicker.
menu_draw:
        ld a,(mus_off)
        ld (menu_quiet),a
        ld a,M_TITLE
        ld d,TITLE_ROW
        ld c,PEN2_MASK
        call menu_line
        ld a,M_BEST
        call menu_word
        ld d,BEST_ROW
        ld e,BEST_COL
        ld c,PEN2_MASK
        call print_str
        xor a
        call print_char
        inc e
        ld hl,best
        ld b,3
        ld c,PEN3_MASK
        call print_bcd_zeros
        call menu_blank
        ld a,M_CREDIT
        call menu_word
        ld d,CREDIT_ROW
        ld e,CREDIT_COL
        ld c,PEN1_MASK
        call print_str
        ld b,0
.item:  call menu_item
        inc b
        ld a,b
        cp MENU_ITEMS
        jr nz,.item
        ret

; In: B = which: its words, and if that's where she is, a curler on either side of them. Preserves B.
menu_item:
        push bc
        ld a,b
        add a,a
        add a,MENU_ROW
        ld d,a
        ld a,(menu_at)
        cp b
        ld c,PEN3_MASK
        ld a,TILE_BLACK
        jr nz,.pen
        ld c,PEN1_MASK
        ld a,TILE_CURLER
.pen:   push bc
        push af
        ld e,MENU_LEFT-1
        call draw_tile_at
        pop af
        ld e,MENU_RIGHT
        call draw_tile_at
        pop bc
        ld a,b                      ; which words?
        cp 3
        jr c,.got
        jr z,.level
        ld a,(mus_off)
        add a,M_MUSIC
        jr .got
.level: ld a,(level)
        add a,M_LEVEL
.got:   call menu_line
        pop bc
        ret

; In: A = M_*, D = row, C = pen: in the middle, and spaces from there to the curlers. Preserves C,D.
menu_line:
        call menu_word
        push hl
        ld e,MAP_W
.len:   ld a,(hl)
        inc hl
        dec e
        cp #ff
        jr nz,.len
        inc e
        srl e
        ld b,e                      ; B = where it starts
        ld e,MENU_LEFT
.left:  ld a,e
        cp b
        jr nc,.text
        xor a
        call print_char
        inc e
        jr .left
.text:  pop hl
        call print_str
        ; fall through

; Spaces, from E on.
menu_blank:
        ld a,e
        cp MENU_RIGHT
        ret nc
        xor a
        call print_char
        inc e
        jr menu_blank

; In: A = M_*. Out: HL = it. Preserves BC,DE.
menu_word:
        push de
        ld hl,(UNI_ADDR+UH_SAYS)
        add a,(hl)
        call get_string
        pop de
        ret

menu_update:
        ld a,(mus_off)              ; (S)
        ld hl,menu_quiet
        cp (hl)
        ld (hl),a
        ld b,4
        call nz,menu_item
        ld a,(keys_new)
        ld c,a
        bit 6,c                     ; KEY_LANG
        jr nz,.lang
        ld hl,menu_at
        bit 0,c                     ; KEY_UP
        jr z,.down
        ld a,(hl)
        or a
        jr nz,.less
        ld a,MENU_ITEMS
.less:  dec a
        jr .moved
.down:  bit 1,c                     ; KEY_DOWN
        jr z,.fire
        ld a,(hl)
        inc a
        cp MENU_ITEMS
        jr c,.moved
        xor a
.moved: ld b,(hl)                   ; only these two change
        ld (hl),a
        ld hl,sfx_step
        call sfx_play
        call menu_item
        ld a,(menu_at)
        ld b,a
        jp menu_item
.fire:  bit 4,c                     ; KEY_FIRE
        ret z
        push hl
        ld hl,sfx_curler
        call sfx_play
        pop hl
        ld a,(hl)
        or a
        jr z,.start
        dec a
        ld de,TI_HOW
        jp z,title_script
        dec a
        jr z,.lang
        dec a
        jr z,.level
        ld hl,mus_off
        ld a,(hl)
        xor 1
        ld (hl),a                   ; (menu_quiet: the next frame shows it)
        ret
.lang:  ld a,(lang)
        xor 1
        ld (lang),a
        call panel_words
        jp menu_draw
.level: ld hl,level
        ld a,(hl)
        inc a
        cp LEVEL_EASY+1
        jr c,.set
        xor a
.set:   ld (hl),a
        ld b,3
        jp menu_item
.start: ld hl,story_seen
        ld a,(hl)
        ld (hl),1
        or a
        ld de,TI_STORY
        jp z,title_script
        ld de,TI_GO
        jp title_script

; Out: HL = the seconds she can hold it for here: a quarter more if it's easy, a fifth less if
; it's hard; and what a bonus was worth. Trashes AF,DE.
breath_here:
        call .level
        ld a,(breath_gift)
        ld e,a
        ld d,0
        add hl,de
        ret
.level:
        ld hl,(UNI_ADDR+UH_BREATH)
        ld a,(level)
        or a                        ; LEVEL_NORMAL
        ret z
        ld d,h
        ld e,l
        srl d
        rr e
        srl d
        rr e
        dec a                       ; LEVEL_HARD
        jr z,.short
        add hl,de
        ret
.short: srl d                       ; an eighth and a sixteenth
        rr e
        or a
        sbc hl,de
        srl d
        rr e
        or a
        sbc hl,de
        ret
