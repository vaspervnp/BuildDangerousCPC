; ---------------------------------------------------------------- video
; 320x200 dots, two colours to a cell. The pictures (tools/c64gfx.py) don't have colours but pens, sixteen of them,
; ink * 16 + paper: 0 to 3 as the other machines' (black, yellow for the CPC's orange, the walls', white), and the rest are colours that stay as
; they are. PENMAP has every cell's, and PEN_TABLE what each pair looks like now. So when the power goes, or a room floods, or
; a vortex turns, it's a new table, and the room's colours over again from the map. Round the room there's another table,
; HUD_TABLE, where the power never goes.

PENS_WHITE = $30
PEN_FLESH = 4
PEN_BLUE = 10
PENS_KEEP = $ff                 ; in a sprite: there's nothing of it in this cell
FLAT_WALLS = 5                  ; the walls, when GP Weird's flat: green
PEN1_MASK = $f0                 ; the rules say what pen to print in with a CPC's masks: they do as names
PEN2_MASK = $0f
PEN3_MASK = $ff
TILE_BYTES = 9
SMALL_BYTES = 17
FRAME_BYTES = 4*SMALL_BYTES
PICTURE_ROWS = 3
PICTURE_BYTES = PICTURE_ROWS*32*TILE_BYTES

video_init
        lda #$0b                ; nothing to see yet
        sta $d011
        lda $dd02
        ora #3
        sta $dd02
        lda $dd00
        and #$fc                ; the VIC's bank: from $c000
        sta $dd00
        lda #$08                ; colours at $c000, picture at $e000
        sta $d018
        sta $d016
        lda #0
        sta $d020
        sta $d021
        sta $d015
        sta q1
        lda #>BITMAP
        sta q1+1
        ldy #0
        ldx #$1f
        tya
_page   sta (q1),y
        iny
        bne _page
        inc q1+1
        dex
        bne _page
_last   sta (q1),y              ; (up to the interrupts' addresses)
        iny
        cpy #$40
        bne _last
        lda #PENS_WHITE
        ldx #0
_pens   sta PENMAP,x
        sta PENMAP+$100,x
        sta PENMAP+$200,x
        sta PENMAP+$2e8,x
        inx
        bne _pens
        lda #14                 ; (the title's)
        jsr set_walls
        ldx #0
_round  lda #$10
        sta COLOURS,x
        sta COLOURS+$100,x
        sta COLOURS+$200,x
        sta COLOURS+$2e8,x
        inx
        bne _round
        lda #$3b
        sta $d011
        rts

pen_colours .byte 0, 7, 14, 1, 10, 9, 8, 5, 12, 2, 14, 4, 11, 3, 6, 15    ; (PENS in tools/c64gfx.py)

; In: A = colour: the walls' (and so on) from now on.
;@ set_walls uses a
;@ palette_normal
set_walls
        sta walls
palette_normal
        ldx #15
_pen    lda pen_colours,x
        sta pens_now,x
        dex
        bpl _pen
        lda #>HUD_TABLE         ; (round the room nothing's ever another colour)
        jsr pens_table
        lda walls
        sta pens_now+2
        lda dark                ; the power's off (rules/extras.asm)
        beq _lit
        ldx #15                 ; what the Bath Signal lights up, and a hint of the rest
        lda #6
_dark   sta pens_now,x
        dex
        bne _dark
        lda #7
        sta pens_now+1
        lda #0
        sta pens_now+2
_lit    lda fx_now
        sta pens_now
        lda #>PEN_TABLE
        jsr pens_table
        ; fall through

; The room's colours, from its pens.
colours_room
        lda #<(COLOURS+80)
        sta q1
        sta q2
        lda #>(COLOURS+80)
        sta q1+1
        lda #>(PENMAP+80)
        sta q2+1
        ldx #22
        stx t0
_row    ldy #31
_cell   lda (q2),y
        tax
        lda PEN_TABLE,x
        sta (q1),y
        dey
        lda (q2),y
        tax
        lda PEN_TABLE,x
        sta (q1),y
        dey
        bpl _cell
        lda q1
        clc
        adc #40
        sta q1
        sta q2
        bcc _same
        inc q1+1
        inc q2+1
_same   dec t0
        bne _row
        rts

; In: A = the page it's for: every pair of pens_now.
pens_table
        sta q1+1
        lda #0
        sta q1
        tay
        sta t0
_ink    ldx t0
        lda pens_now,x
        asl a
        asl a
        asl a
        asl a
        sta t1
        ldx #0
_paper  lda pens_now,x
        ora t1
        sta (q1),y
        iny
        inx
        cpx #16
        bne _paper
        inc t0
        cpy #0
        bne _ink
        rts

row_lo  .byte <(BITMAP+range(25)*320)
row_hi  .byte >(BITMAP+range(25)*320)
col_lo  .byte <(range(40)*8)
col_hi  .byte >(range(40)*8)
pen_lo  .byte <(COLOURS+range(25)*40)
pen_hi  .byte >(COLOURS+range(25)*40)

; In: D = row, E = col. Out: q1 = the cell's picture, q2 = the row's colours. Trashes A,X,Y.
cell_at .macro
        ldx zd
        ldy ze
        clc
        lda row_lo,x
        adc col_lo,y
        sta q1
        lda row_hi,x
        adc col_hi,y
        sta q1+1
        lda pen_lo,x
        sta q2
        lda pen_hi,x
        sta q2+1
        .endmacro

; In: A = a pair of pens, q2 = the row's colours, E = col, D = row.
cell_pens
        tax
        ldy ze
        lda q2+1                ; PENMAP's a page for a page
        eor #>(PENMAP^COLOURS)
        sta q2+1
        txa
        sta (q2),y
        lda q2+1
        eor #>(PENMAP^COLOURS)
        sta q2+1
        cpy #32
        bcs _round
        lda zd
        cmp #2
        bcc _round
        lda PEN_TABLE,x
        sta (q2),y
        rts
_round  lda HUD_TABLE,x
        sta (q2),y
        rts

; Nothing on a whole row of the room's side. In: D = row. Keeps the registers but A, B, C, H, L.
;@ clear_row uses d
clear_row
        lda ze
        pha
        ldx #31
        stx ze
_cell   lda #0
        jsr draw_tile_at
        dec ze
        bpl _cell
        pla
        sta ze
        rts

; In: A = tile. Out: q3 = its picture: everybody's, the universe's, or the portal's, which turns.
tile_picture
        cmp #UNI_TILES
        bcs _own
        ldx #0
        stx q3+1
        sta q3                  ; * 9
        asl a
        asl a                   ; (under 80: * 2 is under 256; * 4 may not be)
        rol q3+1
        asl a
        rol q3+1
        clc
        adc q3
        bcc _a
        inc q3+1
        clc
_a      adc #<tiles_gfx
        sta q3
        lda q3+1
        adc #>tiles_gfx
        sta q3+1
        rts
_own    ldx #0
        stx q3+1
        sta q3
        asl a
        asl a
        rol q3+1
        asl a
        rol q3+1
        clc
        adc q3
        bcc _b
        inc q3+1
        clc
_b      ldx q3
        cpx #PORTAL_TILES
        bcs _portal
        adc UNI_ADDR+UH_TILES   ; (less UNI_TILES*TILE_BYTES already: tools/packuni.py)
        sta q3
        lda q3+1
        adc UNI_ADDR+UH_TILES+1
        sta q3+1
        rts
_portal clc
        adc #<(portal_gfx-PORTAL_TILES*TILE_BYTES)
        sta q3
        lda q3+1
        adc #>(portal_gfx-PORTAL_TILES*TILE_BYTES)
        sta q3+1
        rts

; Draw the room-map cell at D=row, E=col. Keeps DE; trashes AF,BC,HL.
;@ draw_cell uses d,e
draw_cell
        jsr map_addr
        ldy #0
        lda (zl),y
        bpl draw_tile_at        ; a trap over it?
        and #$7f
        jsr draw_tile_at
        lda zd                  ; (there's always one: but it knows it by carry, a Z80's)
        pha
        lda ze
        pha
        jsr trap_find_draw
        pla
        sta ze
        pla
        sta zd
        rts

; Draw tile A at D=row, E=col. Keeps every register but A.
;@ draw_tile_at uses a,d,e
draw_tile_at
        jsr tile_picture
        #cell_at
        .for i := 7, i >= 0, i -= 1
        .if i == 7
        ldy #7
        .endif
        lda (q3),y
        sta (q1),y
        .if i > 0
        dey
        .endif
        .endfor
        ldy #8
        lda (q3),y
        jmp cell_pens

; The cell of the screen at D=row, E=col, its colours the other way round.
;@ invert_cell uses d,e
invert_cell
        #cell_at
        ldy #7
_line   lda (q1),y
        eor #$ff
        sta (q1),y
        dey
        bpl _line
        rts

; The whole room, from its map.
;@ room_draw
room_draw
        lda zd
        pha
        lda ze
        pha
        lda #<(room_map+64)
        sta q4
        lda #>(room_map+64)
        sta q4+1
        lda #2
        sta zd
_row    lda #0
        sta ze
_cell   ldy ze
        lda (q4),y
        and #$7f
        jsr draw_tile_at
        inc ze
        lda ze
        cmp #32
        bne _cell
        clc
        adc q4
        sta q4
        bcc _same
        inc q4+1
_same   inc zd
        lda zd
        cmp #24
        bne _row
        pla
        sta ze
        pla
        sta zd
        rts

; ---------------------------------------------------------------- sprites
; They're drawn at whole cells, so a cell of one is eight masks, eight lines of dots, and its pens.

; Lost property (rules/bonus.asm). In: A = which, D = row, E = col. Keeps DE.
;@ draw_lost uses a,d,e
draw_lost
        ldx #PENS_WHITE
        cmp #3
        bcc _his
        sbc #3
        ldx #$10             ; yellow
_his    stx lost_gfx+16         ; every cell's pens
        stx lost_gfx+33
        stx lost_gfx+50
        stx lost_gfx+67
        stx lost_gfx+84
        stx lost_gfx+101
        stx lost_gfx+118
        stx lost_gfx+135
        stx lost_gfx+152
        stx lost_gfx+169
        stx lost_gfx+186
        stx lost_gfx+203
        ldx #<lost_gfx
        ldy #>lost_gfx
        jmp draw_nth

; Somebody else. In: A = kind and frame (rules/people.asm person_draw), D = row, E = col. Keeps DE.
;@ draw_person uses a,d,e
draw_person
        ldx UNI_ADDR+UH_PEOPLE
        ldy UNI_ADDR+UH_PEOPLE+1
        jmp draw_nth

; The nephew. In: A = which of his frames (as anybody's, rules/people.asm), D = row, E = col. Keeps DE.
;@ draw_bambis uses a,d,e
draw_bambis
        pha
        ldx #<bambis_gfx
        ldy #>bambis_gfx
        jsr draw_nth
        pla
        cmp #5                  ; flat on his back: it's come off
        beq _off
        lsr a                   ; and what they wear here: right, or left (frames 2 and 3)
        and #1
        pha
        lda UNI_ADDR+UH_THING   ; (after what's thrown)
        clc
        adc #2*SMALL_BYTES
        tax
        lda UNI_ADDR+UH_THING+1
        adc #0
        tay
        pla
        jmp draw_nth
_off    rts

; Tasha in trouble. In: A = VF_* (rules/vignette.asm), D = row, E = col.
; Tasha. In: A = PF_* (rules/player.asm), D = row, E = col.
;@ draw_frame uses a,d,e
;@ draw_player uses a,d,e
draw_frame
        clc
        adc #PF_COUNT           ; (they come after the others)
draw_player
        ldx #<tasha_gfx
        ldy #>tasha_gfx
; In: X, Y = frames, A = which.
draw_nth
        stx q3
        sty q3+1
        tax
        clc
        lda q3
        adc times68_lo,x
        sta q3
        lda q3+1
        adc times68_hi,x
        sta q3+1
        jsr sprite_cell
        inc ze
        jsr sprite_cell
        inc zd
        dec ze
        jsr sprite_cell
        inc ze
        jsr sprite_cell
        dec ze
        dec zd
        rts
times68_lo .byte <(range(64)*FRAME_BYTES)
times68_hi .byte >(range(64)*FRAME_BYTES)

; What this universe throws. In: A = 0 or 1: which way up; D = row, E = col. Keeps DE.
;@ draw_thing uses a,d,e
draw_thing
        ldx UNI_ADDR+UH_THING
        ldy UNI_ADDR+UH_THING+1
        jmp small_nth

; A trap (type * 2, + 1 if it's live) or a particle. In: A = which, D = row, E = col. Keeps DE.
;@ draw_small uses a,d,e
draw_small
        ldx #<traps_gfx
        ldy #>traps_gfx
small_nth
        stx q3
        sty q3+1
        sta t0                  ; * 17
        ldx #0
        stx t1
        asl a
        asl a
        rol t1
        asl a
        rol t1
        asl a
        rol t1
        clc
        adc t0
        bcc _s
        inc t1
        clc
_s      adc q3
        sta q3
        lda t1
        adc q3+1
        sta q3+1
        ; fall through

; A cell of a sprite, from q3, which goes on to the next. Trashes A,X,Y.
sprite_cell
        #cell_at
        lda q3                  ; its dots
        clc
        adc #8
        sta q4
        lda q3+1
        adc #0
        sta q4+1
        ldy #16
        lda (q3),y
        cmp #PENS_KEEP
        beq _next
        pha
        ldy #7
_line   lda (q1),y              ; screen AND mask, OR dots
        and (q3),y
        ora (q4),y
        sta (q1),y
        dey
        bpl _line
        pla
        jsr cell_pens
_next   lda q3
        clc
        adc #SMALL_BYTES
        sta q3
        bcc _same
        inc q3+1
_same   rts

; The "?" over her head (rules/sense.asm), in the middle of two cells. In: A = 0: white, else orange; sense_xy.
;@ draw_sense uses a
draw_sense
        cmp #0
        beq _white
        lda #$10
        .byte $2c
_white  lda #PENS_WHITE
        sta t2
        lda sense_xy
        sta ze
        lda sense_xy+1
        sta zd
        ldx #0
        jsr _half
        inc ze
        ldx #16
_half   stx t3
        #cell_at
        ldx t3
        ldy #0
_line   lda (q1),y
        and sense_gfx,x
        ora sense_gfx+8,x
        sta (q1),y
        inx
        iny
        cpy #8
        bne _line
        lda t2
        jmp cell_pens

; Masks and dots of the left cell, then of the right. (o black, # the pen, . as it was)
;   oo####oo  o##oo##o  ooooo##o  ..oo##oo  ..o##oo.  ..oooo..  ..o##o..  ..oooo..
sense_gfx
        .byte $f0,$f0,$f0,$fc,$fc,$fc,$fc,$fc
        .byte $03,$06,$00,$00,$01,$00,$01,$00
        .byte $0f,$0f,$0f,$0f,$1f,$3f,$3f,$3f
        .byte $c0,$60,$60,$c0,$80,$00,$80,$00

; ---------------------------------------------------------------- letters

; In: A = glyph, D=row, E=col, C = pen mask. Keeps every register but A.
;@ print_char uses a,c,d,e
print_char
        ldx #0
        stx q3+1
        asl a
        rol q3+1
        asl a
        rol q3+1
        asl a
        rol q3+1
        clc
        adc #<font_gfx
        sta q3
        lda q3+1
        adc #>font_gfx
        sta q3+1
        #cell_at
        ldy #7
_line   lda (q3),y
        sta (q1),y
        dey
        bpl _line
        ldx #$10
        lda zc                  ; bit 7 is the pen's low bit, bit 0 its high one
        lsr a
        bcc _pen
        ldx #$20
        asl a
        bpl _pen
        ldx #$30
_pen    txa
        jmp cell_pens

; ---------------------------------------------------------------- bigger pictures: cells, a row after another

; In: HL = them, D = row, E = col, B = rows, C = cols. In GP Weird's face, what's gone blue (panel.asm). Trashes everything.
;@ put_cells uses b,c,d,e,h,l
put_cells
        lda zl
        sta q3
        lda zh
        sta q3+1
        lda ze
        sta t0
_row    lda zc
        sta t1
        lda t0
        sta ze
_cell   #cell_at
        ldy #7
_line   lda (q3),y
        sta (q1),y
        dey
        bpl _line
        ldy #8
        lda (q3),y
        ldx ze
        cpx #PANEL_COL+PART_X
        bcc _pens
        cpx #PANEL_COL+PART_X+PART_W
        bcs _pens
        ldx gw_away
        bne _pens
        ldx zd
        cpx #FACE_ROW+BLUE_NECK+1
        bcs _pens
        dex
        dex
        cpx gw_blue
        bcc _pens
        tax                     ; whatever's flesh
        and #$f0
        cmp #PEN_FLESH*16
        bne _ink
        lda #PEN_BLUE*16
_ink    sta t2
        txa
        and #$0f
        cmp #PEN_FLESH
        bne _paper
        lda #PEN_BLUE
_paper  ora t2
_pens   jsr cell_pens
        lda q3
        clc
        adc #TILE_BYTES
        sta q3
        bcc _same
        inc q3+1
_same   inc ze
        dec t1
        bne _cell
        inc zd
        dec zb
        bne _row
        rts

; The bottom half of the vortex: the top half, back to front. In: HL = the top half's cells.
;@ vortex_rest uses h,l
vortex_rest
        lda zl
        sta q3
        lda zh
        sta q3+1
        lda #23
        sta zd
_row    lda #31
        sta ze
_cell   #cell_at
        ldy #0
_line   lda (q3),y
        ldx #7
        sta t0
_bit    lsr t0
        rol a
        dex
        bpl _bit
        sta t1
        tya
        eor #7
        tay
        lda t1
        sta (q1),y
        tya
        eor #7
        tay
        iny
        cpy #8
        bne _line
        lda (q3),y
        jsr cell_pens
        lda q3
        clc
        adc #TILE_BYTES
        sta q3
        bcc _same
        inc q3+1
_same   dec ze
        bpl _cell
        dec zd
        lda zd
        cmp #12
        bne _row
        rts

; From the interrupt: the three pens of it, one round, every so often. Slowly enough not to flash.
TR_PACE = 10
vortex_turn
        lda tr_on
        beq _no
        dec tr_count
        bpl _no
        lda #TR_PACE-1
        sta tr_count
        lda q1                  ; (what it's interrupted may be in the middle of something)
        pha
        lda q1+1
        pha
        lda q2
        pha
        lda q2+1
        pha
        lda t0
        pha
        lda t1
        pha
        lda pens_now+1
        ldx pens_now+2
        stx pens_now+1
        ldx pens_now+3
        stx pens_now+2
        sta pens_now+3
        lda #>PEN_TABLE
        jsr pens_table
        jsr colours_room
        pla
        sta t1
        pla
        sta t0
        pla
        sta q2+1
        pla
        sta q2
        pla
        sta q1+1
        pla
        sta q1
_no     rts

; ---------------------------------------------------------------- the title's pictures
; They're where other universes have what's thrown (UH_THING): 32x3 cells each.

; In: A = which, D = row, C = how many columns of it to show either side of the middle, 0 to 16: the rest
; is black. Trashes everything but IX,IY.
;@ draw_picture uses a,c,d
draw_picture
        tax
        lda UNI_ADDR+UH_THING
        sta q4
        lda UNI_ADDR+UH_THING+1
        sta q4+1
        cpx #0
        beq _found
_which  clc
        lda q4
        adc #<PICTURE_BYTES
        sta q4
        lda q4+1
        adc #>PICTURE_BYTES
        sta q4+1
        dex
        bne _which
_found  lda zc
        sta pic_half
        lda #PICTURE_ROWS
        sta zb
_row    lda #0
        sta ze
_cell   lda ze
        sec
        sbc #16
        bcs _right
        eor #$ff
_right  cmp pic_half
        bcc _show
        lda #0
        jsr draw_tile_at
        jmp _next
_show   #cell_at
        ldy #7
_line   lda (q4),y
        sta (q1),y
        dey
        bpl _line
        ldy #8
        lda (q4),y
        jsr cell_pens
_next   lda q4
        clc
        adc #TILE_BYTES
        sta q4
        bcc _same
        inc q4+1
_same   inc ze
        lda ze
        cmp #32
        bne _cell
        inc zd
        dec zb
        bne _row
        rts

; ---------------------------------------------------------------- effects

fx_colours                      ; what black becomes, by FX_*: as it is, flash, fire, water, gas, ice, dust
        .byte 0, 1, 2, 6, 5, 14, 11

; In: A = FX_* (rules/vignette.asm).
;@ set_fx uses a
set_fx  tax
        lda fx_colours,x
        cmp fx_now
        beq _same
        sta fx_now
        jmp palette_normal
_same   rts

; The picture jumps down half a cell, or doesn't. In: A = 0: where it belongs, else jolted.
;@ jolt uses a
jolt    tax
        beq _still
        lda #$3f
        .byte $2c
_still  lda #$3b
        sta $d011
        txa                     ; (they count on it)
        rts

; The way out turns by its pens going round (../spectrum/src/portal.asm). In: HL = the pens of the first of B tiles: 1 to 2, 2 to 3,
; 3 to 1, ink and paper.
;@ pens_round uses b,h,l
pens_round
        ldy #0
_tile   lda (zl),y
        lsr a
        lsr a
        lsr a
        lsr a
        tax
        lda round16,x
        sta t0
        lda (zl),y
        and #$0f
        tax
        lda round,x
        ora t0
        sta (zl),y
        lda zl
        clc
        adc #TILE_BYTES
        sta zl
        bcc _same
        inc zh
_same   dec zb
        bne _tile
        rts
round   .byte 0, 2, 3, 1, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15
round16 .byte $00, $20, $30, $10, $40, $50, $60, $70, $80, $90, $a0, $b0, $c0, $d0, $e0, $f0

; ---------------------------------------------------------------- the panel's

; A bar right across it. In: D = row, C = how much of it: 64 dots, one a part. Keeps DE,HL.
;@ panel_bar uses c,d
panel_bar
        lda ze
        pha
        lda zc
        sta t0
        lda #PANEL_COL
        sta ze
_cell   #cell_at
        ldx t0
        cpx #8
        bcc _some
        ldx #8
_some   lda bar_dots,x
        ldy #6
_line   sta (q1),y
        dey
        bne _line
        lda #0
        sta (q1),y
        ldy #7
        sta (q1),y
        lda #$1c
        jsr cell_pens
        sec
        lda t0
        sbc #8
        bcs _left
        lda #0
_left   sta t0
        inc ze
        lda ze
        cmp #PANEL_COL+PANEL_W
        bne _cell
        pla
        sta ze
        rts
bar_dots .byte $00, $80, $c0, $e0, $f0, $f8, $fc, $fe, $ff

; One pixel of him: he's a sprite, four times the size, so it's four dots across and four down. In: A = 1: gone up, 0: as he
; always is.
SMILE_X = 11                    ; in the sprite (common/tools/people.py THANOS). The same one as at the end of
SMILE_Y = 7                     ; Relax Dangerous
HIM_TOP = 8                     ; lines over him in the picture
SMILE_ROW = FACE_ROW+((HIM_TOP+SMILE_Y*4)>>3)
SMILE_COL = PANEL_COL+(SMILE_X>>1)

;@ panel_smile uses a
panel_smile
        eor #1                  ; 1: his face's colour
        tax
        lda PENMAP+SMILE_ROW*40+SMILE_COL
        and #$f0
        cmp #PEN_FLESH*16
        beq _ink                ; that's the dots; or else it's what's behind them
        txa
        eor #1
        tax
_ink    ldy #3
_line   lda BITMAP+SMILE_ROW*320+SMILE_COL*8+4,y
        and #$f0
        cpx #0
        beq _put
        ora #$0f
_put    sta BITMAP+SMILE_ROW*320+SMILE_COL*8+4,y
        dey
        bpl _line
        rts
