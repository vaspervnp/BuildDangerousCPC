; ---------------------------------------------------------------- the interval: a bonus between universes
; GP Weird stops for breath, so there's no clock; and nothing in one costs a curler. There are four:
;   lost property   (here) falling down the vortex, after his things. It's always in memory, and it's played as soon as
;                   the next universe is, so nobody waits for it: on the way to BC, to Doctor What, to Star Skirmish and to
;                   the mansion, reversed.
;   the others      files of their own, UNI_PLATES and on, on the way to the rest. They have a room, words, pictures and a
;                   tune, as a universe does, and besides those their own program (rules/bonus_*.asm), which is part of
;                   the game's but goes in the file: at BONUS_CODE, dw to begin, to draw whoever's in it, and a frame of it.
; What each says first (bonus_text, STR_*): its name, what's counted, what's said if it's all of them, and if it isn't;
; and three lines of how it's played, and SPACE.
; All of it perfect is worth a curler; or if she wouldn't have had any use for one, GIFT_SECONDS seconds in the next universe.

BONUS_CODE      equ UNI_ADDR+64     ; (convert.py knows)
BT_NAME         equ 0
BT_WHAT         equ 1
BT_ALL          equ 2
BT_SOME         equ 3
BT_HOW          equ 4
BT_READY        equ 7

BN_NO           equ 0               ; bonus_on
BN_FILE         equ 1
BN_FALL         equ 2
BP_HOW          equ 0               ; bonus_page: how it's played,
BP_PLAY         equ 1               ; playing it,
BP_CARD         equ 2               ; and how it went

SCORE_PERFECT   equ #1000
GIFT_SECONDS     equ 20
BONUS_COUNT_COL equ DANGER_COL+1

bonuses_on:     db 1                ; the test harness pokes this

; What they need while they're on is where the last five seconds are kept, the rest of the time.
bonus_page      equ back_buf
bonus_text      equ back_buf+1      ; STR_*: the first of them
bonus_got       equ back_buf+2
bonus_of        equ back_buf+3      ; or 0: what's got isn't out of anything
bonus_points    equ back_buf+4      ; BCD, most significant first
bonus_w         equ back_buf+6      ; for bonus_trail
bonus_wait      equ back_buf+9
bonus_own       equ back_buf+10     ; and whatever each of them wants
BONUS_SPARE       equ 80              ; so many bytes

; On her way out of a universe, after its report: is it one of the files that's next? Out: A = UNI_*: where she's going.
bonus_next:
        xor a
        ld (breath_gift),a
        ld (fall_due),a
        ld a,(UNI_ADDR+UH_ID)
        cp UNI_FINALE
        jr nc,.none
        ld b,a
        ld a,(bonuses_on)
        or a
        jr z,.none
        ld a,b
        srl a
        jr nc,.fall
        add a,UNI_PLATES
        ret
.fall:  ld a,1
        ld (fall_due),a
.none:  ld a,(UNI_ADDR+UH_PORTAL+3)
        ret

; What they all start with. In: A = STR_*, its name; C = BN_*. Trashes everything.
bonus_begin:
        ld b,a
        ld hl,bonus_page
.none:  ld (hl),0
        inc hl
        ld a,l
        cp (bonus_own+BONUS_SPARE) & #ff
        jr nz,.none
        ld a,b
        ld (bonus_text),a
        ld (cur_says),a             ; (L says it again)
        ld a,c
        ld (bonus_on),a
        call dark_start
        call twists_start
        ld a,(UNI_ADDR+UH_WALLS)
        call set_walls
        ld hl,(UNI_ADDR+UH_TUNE)
        call music_start
        call player_init
        xor a
        ld (pl_act),a
        ld (breath_gasp),a
        ld (portal_open),a
        call panel_no_breath
        call hud_no_danger
        jp caption_clear

; From universe_go: one of the files.
bonus_start:
        ld a,TEXT_UNI
        ld c,BN_FILE
        call bonus_begin
        xor a
        call stage_load
        ld hl,(BONUS_CODE)
        call bonus_call
        call bonus_show
        call sense_hide
        ld d,CARD_ROW               ; how it's played
        ld b,CARD_ROWS
        call box_open
        ld a,BT_NAME
        ld d,CARD_ROW+1
        ld c,PEN1_MASK
        call bonus_line
        ld a,BT_HOW
        ld d,CARD_ROW+3
        ld c,PEN3_MASK
        call bonus_line
        ld a,BT_HOW+1
        ld d,CARD_ROW+4
        ld c,PEN3_MASK
        call bonus_line
        ld a,BT_HOW+2
        ld d,CARD_ROW+5
        ld c,PEN3_MASK
        call bonus_line
        ld a,BT_READY
        ld d,CARD_ROW+7
        ld c,PEN1_MASK
        call bonus_line
        ld a,PS_CARD                ; (the language stays as it is)
        ld (pl_state),a
        ld a,CARD_AT_LEAST
        ld (bonus_wait),a
        ret

bonus_show:
        ld hl,(BONUS_CODE+2)
bonus_call:
        jp (hl)

; In: A = BT_*, D = row, C = pen mask: in the middle.
bonus_line:
        ld hl,bonus_text
        add a,(hl)
        jp card_line

; Every frame of any of them, in the place of everything else that goes on.
bonus_update:
        ld hl,tick
        inc (hl)
        ld a,(bonus_page)
        cp BP_PLAY
        jr z,.play
        ld hl,bonus_wait
        ld a,(hl)
        or a
        jr z,.read
        dec (hl)
        ret
.read:  ld a,(keys_new)
        bit 4,a                     ; KEY_FIRE
        ret z
        ld a,(bonus_page)
        or a
        jr nz,bonus_over
        inc a
        ld (bonus_page),a
        xor a
        ld (pl_state),a
        ld (keys_new),a             ; (that one's been used)
        ld d,CARD_ROW
        ld b,CARD_ROWS
.row:   push bc
        ld e,0
.cell:  call draw_cell
        inc e
        bit 5,e                     ; MAP_W
        jr z,.cell
        inc d
        pop bc
        djnz .row
        call bonus_count
        jp bonus_show
.play:  ld a,(bonus_on)
        cp BN_FALL
        jp z,fall_update
        ld hl,(BONUS_CODE+4)
        jp (hl)

; On to the next universe; or if she's there already, in she goes.
bonus_over:
        ld a,(bonus_on)
        cp BN_FALL
        ld a,BN_NO
        ld (bonus_on),a
        jp z,universe_arrive
        ld a,(UNI_ADDR+UH_PORTAL+3)
        ld c,STR_TRAVEL
        jp universe_go

; That's one more of whatever it is. In: DE = points, BCD. Trashes everything.
bonus_one:
        ld hl,bonus_got
        inc (hl)
; ... or only the points.
bonus_score:
        ld hl,bonus_points+1
        ld a,(hl)
        add a,e
        daa
        ld (hl),a
        dec hl
        ld a,(hl)
        adc a,d
        daa
        ld (hl),a
        call score_add
; How many so far, where the danger would be.
bonus_count:
        ld a,(bonus_of)
        or a
        ret z
        ld d,HUD_ROW
        ld e,BONUS_COUNT_COL
; In: D, E = where. Trashes everything.
bonus_number:
        ld c,PEN3_MASK
        ld a,(bonus_of)
        or a
        jr z,.only
        ld a,(bonus_got)
        call print_small
        ld a,GLYPH_SLASH
        call print_char
        inc e
        ld a,(bonus_of)
        jp print_small
.only:  ld a,(bonus_got)
        ld l,a
        ld h,0
        jp print_number

; That's all of it: how she did. In: A = 1: perfect, or 0. Trashes everything.
bonus_end:
        push af
        ld a,BP_CARD
        ld (bonus_page),a
        ld a,PS_CARD
        ld (pl_state),a
        ld a,CARD_AT_LEAST
        ld (bonus_wait),a
        call caption_clear
        pop af
        push af
        or a
        ld de,SCORE_PERFECT
        call nz,bonus_score
        ld d,CARD_ROW
        ld b,CARD_ROWS
        call box_open
        ld a,BT_NAME
        ld d,CARD_ROW+1
        ld c,PEN1_MASK
        call bonus_line
        ld a,(bonus_text)
        add a,BT_WHAT
        ld d,CARD_ROW+3
        call card_label
        call bonus_number
        ld a,STR_BONUS
        ld d,CARD_ROW+4
        call card_label
        ld hl,bonus_points
        ld b,2
        call print_bcd
        ld a,STR_GO
        ld d,CARD_ROW+8
        ld c,PEN3_MASK
        call card_line
        pop af
        or a
        jr z,.some
        ld a,(patience)             ; would she have room for another?
        add a,CURLERS_BACK
        cp PATIENCE_MAX
        ld a,STR_GIFT_BREATH
        jr nc,.breath
        ld a,2
        call patience_gain
        ld a,STR_GIFT_CURLER
        jr .gift
.breath:
        ld hl,breath_gift
        ld (hl),GIFT_SECONDS
.gift:  ld d,CARD_ROW+7
        ld c,PEN1_MASK
        call card_line
        ld a,BT_ALL
        ld hl,sfx_open
.said:  push hl
        ld hl,bonus_text
        add a,(hl)
.line:  ld d,CARD_ROW+6
        ld c,PEN2_MASK
        call card_line
        pop hl
        jp sfx_play
.some:  ld hl,sfx_shut
        ld a,(bonus_of)
        ld b,a
        ld a,(bonus_got)
        cp b
        ld a,BT_SOME
        jr nz,.said
        push hl                     ; all of them, and somebody else's as well
        ld a,STR_FALL_WRONG
        jr .line

; Somebody's moved: the room again, where they were. All of it, since there's something to be seen through every picture.
; In: HL = where that was (H = row, L = col), (bonus_w) = how wide they are, two cells high. Preserves DE. Trashes AF,BC,HL.
bonus_trail:
        push de
        ex de,hl
        ld b,2
.row:   push bc
        push de
        ld a,(bonus_w)
        ld b,a
.cell:  push bc
        call draw_cell
        pop bc
        inc e
        djnz .cell
        pop de
        inc d
        pop bc
        djnz .row
        pop de
        ret

; Out: A = 0 to B-1, at random. Trashes HL.
bonus_rand:
        call rand
.less:  cp b
        ret c
        sub b
        jr .less

; ---------------------------------------------------------------- lost property
; She falls down the middle of the vortex, so everything else in it comes up: his things, which are white; and the
; other Thanoses', which are the same, but aren't. Left and right. It ends when there's nothing left to come up.

FALL_THINGS      equ 24
FALL_GOOD        equ 12
FALL_SLOTS      equ 5
FALL_KINDS      equ 3               ; a hat, sandals, a programme: his, and then somebody else's
FALL_LEFT       equ 6               ; the shaft: the first column of it,
FALL_WIDE       equ 20              ; and how many
FALL_ROW        equ 7               ; where she is
FALL_BOTTOM     equ MAP_H-2
FALL_STEP       equ 2               ; frames to a cell of hers
FALL_POINTS     equ #0100

FI_KIND         equ 0               ; 0: nothing; or a picture, and one
FI_WAIT         equ 1
FI_X            equ 2
FI_Y            equ 3
FI_SIZE         equ 4

fall_items      equ bonus_own       ; (bonus_one, caption_show and draw_lost keep IX)
fall_next       equ fall_items+FALL_SLOTS*FI_SIZE   ; frames until the next one
fall_total      equ fall_next+1     ; still to come
fall_his        equ fall_next+2     ; and how many of those are his
fall_wrong      equ fall_next+3     ; how many she's caught that weren't
fall_last       equ fall_next+4     ; the column of the last one
fall_move       equ fall_next+5
fall_pace       equ fall_next+6     ; frames to a cell of theirs
fall_gap        equ fall_next+7     ; and between one and the next

; From universe_go. The vortex is still there: all it needs is a hole.
fall_start:
        ld a,STR_FALL
        ld c,BN_FALL
        call bonus_begin
        ld a,BP_PLAY
        ld (bonus_page),a
        ld hl,room_map
        ld de,room_map+1
        ld bc,MAP_W*MAP_H-1
        ld (hl),TILE_BLACK
        ldir
        ld d,HUD_ROWS
.row:   ld e,FALL_LEFT
.cell:  call draw_cell
        inc e
        ld a,e
        cp FALL_LEFT+FALL_WIDE
        jr nz,.cell
        inc d
        ld a,d
        cp MAP_H
        jr nz,.row
        ld hl,FALL_ROW*256+FALL_LEFT+FALL_WIDE/2-1
        ld (pl_x),hl
        ld a,l
        ld (fall_last),a
        ld a,FALL_THINGS
        ld (fall_total),a
        ld a,FALL_GOOD
        ld (fall_his),a
        ld (bonus_of),a
        ld a,40
        ld (fall_next),a
        ld a,2
        ld (bonus_w),a
        ld a,(UNI_ADDR+UH_ID)       ; 1, 3, 5, 7: a little quicker every time
        srl a
        ld b,a
        ld a,5
        sub b
        ld (fall_pace),a            ; 5, 4, 3, 2
        ld a,b
        add a,a
        add a,a
        add a,a
        ld b,a
        ld a,72
        sub b
        ld (fall_gap),a             ; 72, 64, 56, 48
        ld a,STR_FALL_HOW
        call caption_show
        call bonus_count
        ; fall through
fall_her:
        ld a,VF_CAT_B
        ld de,(pl_x)
        jp draw_frame

fall_update:
        ld hl,fall_move             ; her
        ld a,(hl)
        or a
        jr z,.free
        dec (hl)
        jr .items
.free:  ld a,(keys)
        ld de,(pl_x)
        bit 2,a                     ; KEY_LEFT
        jr z,.right
        ld a,e
        cp FALL_LEFT
        jr z,.items
        dec e
        jr .go
.right: bit 3,a                     ; KEY_RIGHT
        jr z,.items
        ld a,e
        cp FALL_LEFT+FALL_WIDE-2
        jr z,.items
        inc e
.go:    ld (hl),FALL_STEP-1
        ld hl,(pl_x)
        ld (pl_x),de
        call bonus_trail
        call fall_her

.items: ld ix,fall_items
        ld b,FALL_SLOTS
        ld c,0                      ; C = how many there are
.item:  push bc
        ld a,(ix+FI_KIND)
        or a
        call nz,fall_item
        pop bc
        ld a,(ix+FI_KIND)
        or a
        jr z,.gone
        inc c
.gone:  ld de,FI_SIZE
        add ix,de
        djnz .item

        ld a,(fall_total)
        or a
        jr nz,.more
        ld a,c                      ; nothing coming, and nothing there?
        or a
        ret nz
        ld a,(fall_wrong)
        ld b,a
        ld a,FALL_GOOD
        add a,b
        ld hl,bonus_got
        sub (hl)                    ; all of his, and nobody else's
        jp z,.perfect
        xor a
        jp bonus_end
.perfect:
        inc a
        jp bonus_end

.more:  ld hl,fall_next
        dec (hl)
        ret nz
        ld a,(fall_gap)
        ld (hl),a
        ld ix,fall_items            ; somewhere to put it: there's always one
        ld de,FI_SIZE
.taken: ld a,(ix+FI_KIND)
        or a
        jr z,.new
        add ix,de
        jr .taken
.new:   ld hl,fall_total            ; is it his? So many of those that are left are
        ld b,(hl)
        dec (hl)
        call bonus_rand
        ld hl,fall_his
        cp (hl)
        ld c,FALL_KINDS+1
        jr nc,.whose
        dec (hl)
        ld c,1
.whose: ld b,FALL_KINDS
        call bonus_rand
        add a,c
        ld (ix+FI_KIND),a
        ld b,FALL_WIDE-1            ; no further from the last than half the way across: she can get there
        call bonus_rand
        add a,FALL_LEFT
        ld hl,fall_last
        add a,(hl)
        srl a
        ld (hl),a
        ld (ix+FI_X),a
        ld (ix+FI_Y),FALL_BOTTOM
        ld a,(fall_pace)
        ld (ix+FI_WAIT),a
        ; fall through

fall_draw:
        ld e,(ix+FI_X)
        ld d,(ix+FI_Y)
        ld a,(ix+FI_KIND)
        dec a
        jp draw_lost

; One of them. In: IX = it.
fall_item:
        ld e,(ix+FI_X)
        ld d,(ix+FI_Y)
        dec (ix+FI_WAIT)
        jr nz,.meets
        ld a,(fall_pace)
        ld (ix+FI_WAIT),a
        push de
        call restore_2x2
        pop de
        dec d
        ld (ix+FI_Y),d
        ld a,d
        cp HUD_ROWS-1               ; that's the last anyone sees of it
        jr z,.gone
        push de
        call fall_draw
        pop de
.meets: ld a,(pl_x)                 ; has she got it?
        sub e
        inc a
        cp 3
        ret nc
        ld a,(pl_y)
        sub d
        inc a
        cp 3
        ret nc
        call restore_2x2
        call fall_her
        ld a,(ix+FI_KIND)
        ld (ix+FI_KIND),0
        cp FALL_KINDS+1
        jr nc,.wrong
        ld hl,sfx_curler
        call sfx_play
        ld de,FALL_POINTS
        jp bonus_one
.wrong: ld hl,fall_wrong
        inc (hl)
        ld hl,sfx_no
        call sfx_play
        ld a,STR_FALL_WRONG
        jp caption_show
.gone:  ld (ix+FI_KIND),0
        ret
