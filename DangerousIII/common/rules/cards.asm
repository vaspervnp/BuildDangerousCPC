; ---------------------------------------------------------------- boxes, and cards
; A box goes over the whole width of the room, with bricks round it. A card is a box with something to
; read, that waits for SPACE: how she did, on her way out; or that that was that.

CARD_ROW        equ 7
CARD_ROWS       equ 10
CARD_LEFT       equ 6               ; columns of what's on it
CARD_RIGHT      equ 21
CARD_AT_LEAST   equ 25              ; frames before it can be dismissed

; In: D = top row, B = rows. Bricks round the edge, and nothing in it. Trashes everything.
box_open:
        ld a,TILE_BRICK
        call box_row
        dec b
.row:   inc d
        dec b
        jr z,.last
        push bc
        call box_clear_row
        ld e,0
        ld a,TILE_BRICK
        call draw_tile_at
        ld e,MAP_W-1
        ld a,TILE_BRICK
        call draw_tile_at
        pop bc
        jr .row
.last:  ld a,TILE_BRICK
; In: A = tile, D = row: all the way across. Preserves BC,D.
box_row:
        push bc
        ld e,0
.cell:  push af
        call draw_tile_at
        pop af
        inc e
        bit 5,e                     ; MAP_W
        jr z,.cell
        pop bc
        ret

; In: D = row: nothing between the bricks. Preserves D.
box_clear_row:
        ld e,1
.cell:  xor a                       ; TILE_BLACK
        call draw_tile_at
        inc e
        ld a,e
        cp MAP_W-1
        jr nz,.cell
        ret

; In: D = top row, B = rows. The room again, and everyone in it.
box_close:
        push bc
        ld e,0
.cell:  call draw_cell
        inc e
        bit 5,e
        jr z,.cell
        inc d
        pop bc
        djnz box_close
        jp people_draw

; In: HL = where to go after it's been read.
card_open:
        ld (card_then),hl
        ld a,PS_CARD
        ld (pl_state),a
        ld a,CARD_AT_LEAST
        ld (card_wait),a
        call sense_hide
        call caption_clear
        ld d,CARD_ROW
        ld b,CARD_ROWS
        jp box_open

; Every frame of it, from player_update.
card_update:
        ld hl,card_wait
        ld a,(hl)
        or a
        jr z,.read
        dec (hl)
        ret
.read:  ld a,(keys_new)
        bit 5,a                     ; KEY_MARK: she's had enough, if it's that sort of card
        jr z,.space
        ld hl,(card_then)
        ld de,game_again
        or a
        sbc hl,de
        jp z,give_up
        ret
.space: bit 4,a                     ; KEY_FIRE
        ret z
        ld hl,(card_then)
        jp (hl)

; In: A = STR_*, D = row, C = pen mask: in the middle.
card_line:
        push bc
        push de
        call get_string
        pop de
        pop bc
        jp print_centered

; In: A = STR_*, D = row: on the left. Out: E = where its number goes, C = its pen.
card_label:
        push de
        call get_string
        pop de
        ld e,CARD_LEFT
        ld c,PEN2_MASK
        call print_str
        ld e,CARD_RIGHT
        ld c,PEN3_MASK
        ret

; In: A = STR_*: why. Another go, then, at the same universe, with the score she came with.
game_over:
        push af
        ld hl,game_again
        call card_open
        ld hl,sfx_over
        call sfx_play
        pop af
        push af
        ld d,CARD_ROW+1
        ld c,PEN1_MASK
        call card_line
        pop af
        cp STR_NO_BREATH
        ld a,STR_NO_BREATH2
        jr z,.more
        ld a,STR_NO_CURLERS2
.more:  ld d,CARD_ROW+3
        ld c,PEN2_MASK
        call card_line
        ld a,STR_SCORE
        ld d,CARD_ROW+5
        call card_label
        ld hl,score
        ld b,3
        call print_bcd_zeros
        ld a,STR_AGAIN
        ld d,CARD_ROW+7
        ld c,PEN3_MASK
        jp card_line

; Back to the title.
give_up:
        ld c,STR_REWIND
        ld a,(media)
        or a
        jr nz,.tape
        ld c,STR_TRAVEL
.tape:  jp quit_game

game_again:
        ld hl,score_then
        ld de,score
        ld bc,3
        ldir
        call hud_draw_score
        ld a,PATIENCE_MAX
        call patience_gain
        jp universe_start

; She's on her way out. How dangerous it is, and points for every second of breath to spare: ten,
; five if it's easy, twenty if it's hard; but
; not if it was a tight fit, or GP Weird has had to breathe in. In: A = STR_*: what's said on the way.
report:
        ld (report_says),a
        ld hl,report_go
        call card_open
        ld a,STR_REPORT
        ld d,CARD_ROW+1
        ld c,PEN1_MASK
        call card_line
        ld a,STR_LIVE
        ld d,CARD_ROW+3
        call card_label
        ld a,(danger_live)
        call print_small
        ld a,GLYPH_SLASH
        call print_char
        inc e
        ld a,(danger_all)
        call print_small
        ld a,STR_LEFT
        ld d,CARD_ROW+4
        call card_label
        ld hl,(breath_left)
        call print_number
        ld de,0                     ; the bonus, BCD
        call danger_short
        ld hl,no_bonus
        or (hl)
        jr nz,.bonus
        ld bc,(breath_left)
        ld hl,level_points
        ld a,(level)
        add a,l
        ld l,a
        jr nc,.count
        inc h
        jr .count
.second:
        ld a,e
        add a,(hl)
        daa
        ld e,a
        ld a,d
        adc a,0
        daa
        ld d,a
        dec bc
.count: ld a,b
        or c
        jr nz,.second
        ld a,(danger_live)
        ld hl,danger_all
        cp (hl)
        jr nz,.bonus
        ld a,d
        add a,SCORE_SWEEP >> 8
        daa
        ld d,a
.bonus: ld a,d                      ; most significant first
        ld (report_bonus),a
        ld a,e
        ld (report_bonus+1),a
        call score_add
        ld a,STR_BONUS
        ld d,CARD_ROW+5
        call card_label
        ld hl,report_bonus
        ld b,2
        call print_bcd
        ld a,(UNI_ADDR+UH_PORTAL+3)
        cp UNI_ENDING
        ld a,STR_GO_STAGE
        jr z,.where
        ld a,STR_GO
.where: ld d,CARD_ROW+7
        ld c,PEN3_MASK
        jp card_line

level_points:   db #10,#20,#05      ; BCD, by LEVEL_*

report_go:
        ld a,(report_says)
        ld c,a
        ld a,(UNI_ADDR+UH_PORTAL+3)
        jp universe_go
