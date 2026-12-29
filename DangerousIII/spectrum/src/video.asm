; ---------------------------------------------------------------- video
; The screen at #4000, and its colours, a byte a cell, at #5800.
;
; The pictures (tools/zxgfx.py) don't have colours but pens, ink + 4 * paper, as the other machines' have:
; 0 black, 1 orange (here yellow), 2 the walls', 3 white. PENMAP has every cell's, and PEN_TABLE what all
; sixteen pairs look like now. So when the power goes, or a room floods, or a vortex turns, it's a new table
; and the screen's colours over again from the map, which is a third of a frame's work. The top two rows have
; a table of their own, where the power never goes, so there's always a score to read.

SCREEN          equ #4000
ATTRS           equ #5800
BRIGHT          equ #40
YELLOW          equ BRIGHT+6
WHITE           equ BRIGHT+7
FLAT_WALLS      equ BRIGHT+4        ; the walls, when GP Weird's flat: green

PENS_WHITE      equ 3
PENS_YELLOW     equ 1
PENS_KEEP       equ #ff             ; in a sprite: there's nothing of it in this cell

video_init:
        xor a
        ld (border),a
        out (#fe),a
        ld hl,SCREEN
        ld de,SCREEN+1
        ld bc,#17ff
        ld (hl),a
        ldir
        ld hl,PENMAP
        ld de,PENMAP+1
        ld bc,#2ff
        ld (hl),PENS_WHITE
        ldir
        ld a,BRIGHT+5               ; (the title's)
        ; fall through

; In: A = colour (BRIGHT + 0 to 7): the walls' (and so on) from now on.
set_walls:
        ld (walls),a
        ; fall through

palette_normal:
        ld hl,YELLOW*256            ; L = black, H = yellow
        ld (pens_now),hl
        ld a,(walls)
        ld l,a
        ld h,WHITE
        ld (pens_now+2),hl
        ld de,HUD_TABLE
        call pens_table
        ld a,(fx_now)
        ld (pens_now),a
        ld a,(dark)                 ; the power's off (rules/extras.asm)
        or a
        jr z,.lit
        ld hl,256*(BRIGHT+1)        ; what the Bath Signal lights up, and a hint of the rest
        ld (pens_now+2),hl
.lit:   ld de,PEN_TABLE
        call pens_table
        ; fall through

; Every cell's colours, from its pens. Trashes AF,BC,DE,HL.
colours_all:
        ld hl,PENMAP
        ld de,ATTRS
        ld b,HUD_TABLE >> 8
.hud:   ld a,(hl)
        or HUD_TABLE & #ff
        ld c,a
        ld a,(bc)
        ld (de),a
        inc l
        inc e
        ld a,l
        cp HUD_ROWS*32
        jr nz,.hud
        jr colours_from
; ... or only the room's.
colours_room:
        ld hl,PENMAP+HUD_ROWS*32
        ld de,ATTRS+HUD_ROWS*32
        ld b,PEN_TABLE >> 8
colours_from:
        ld a,3
        ex af,af'
.page:
        repeat 4
        ld c,(hl)
        ld a,(bc)
        ld (de),a
        inc l
        inc e
        rend
        jp nz,.page
        inc h
        inc d
        ex af,af'
        dec a
        ret z
        ex af,af'
        jr .page

; In: DE = PEN_TABLE or HUD_TABLE: it, from pens_now. Trashes AF,BC,DE,HL.
pens_table:
.pair:  ld a,e
        rrca
        rrca
        and 3
        ld c,a
        ld b,0
        ld hl,pens_now
        add hl,bc
        ld b,(hl)                   ; B = paper
        ld a,e
        and 3
        ld c,a
        ld a,b
        ld hl,pens_now
        ld b,0
        add hl,bc
        ld c,(hl)                   ; C = ink
        ld b,a
        xor c                       ; two alike? Then if one's the walls', it's black
        and 7
        jr nz,.two
        ld a,e
        and 3
        cp 2
        jr nz,.paper
        ld c,0
.paper: ld a,e
        and %1100
        cp 2 << 2
        jr nz,.two
        ld b,0
.two:   ld a,b
        and 7                       ; bright if the paper is; or, on black, if the ink is
        ld a,b
        jr nz,.whose
        ld a,c
.whose: and BRIGHT
        ld h,a
        ld a,b
        and 7
        add a,a
        add a,a
        add a,a
        or h
        ld h,a
        ld a,c
        and 7
        or h
        ld (de),a
        inc e
        ld a,e
        and 15
        jr nz,.pair
        ret

; Wait for the next frame, unless it's begun already.
wait_vbl:
        nop                         ; (once a game loop: where the test harness stops)
vsync:  ld hl,frame_new
.wait:  ld a,(hl)
        or a
        jr z,.wait
        ld (hl),0
        ret

; In: D = row (0-23), E = col (0-31). Out: HL = screen address of the cell's top line; the others are 256
; bytes apart. Trashes A.
cell_addr:
        ld a,d
        rrca
        rrca
        rrca
        and #e0
        or e
        ld l,a
        ld a,d
        and #18
        or SCREEN >> 8
        ld h,a
        ret

; In: A = a pair of pens, HL = address of any line of a cell. Trashes AF,HL.
cell_pens:
        push bc
        ld c,a
        ld a,h
        rrca
        rrca
        rrca
        and 3
        ld b,a
        add a,PENMAP >> 8
        ld h,a
        ld (hl),c
        ld a,b
        or ATTRS >> 8
        ld h,a
        ld a,b                      ; one of the top two rows?
        or a
        jr nz,.room
        ld a,l
        cp HUD_ROWS*32
        jr nc,.room
        set 4,c                     ; HUD_TABLE
.room:
        ld b,PEN_TABLE >> 8
        ld a,(bc)
        ld (hl),a
        pop bc
        ret

; Nothing on a whole row. In: D = row. Preserves DE; trashes AF,BC,HL.
clear_row:
        push de
        ld e,0
.cell:  xor a
        call draw_tile_at
        inc e
        bit 5,e
        jr z,.cell
        pop de
        ret

TILE_BYTES      equ 9

; In: A = tile. Out: HL = its picture: everybody's, the universe's, or the portal's, which turns.
; Trashes AF,BC.
tile_gfx:
        ld l,a
        ld h,0
        ld bc,tiles_gfx
        cp UNI_TILES
        jr c,.add
        ld bc,portal_gfx-PORTAL_TILES*TILE_BYTES
        cp PORTAL_TILES
        jr nc,.add
        ld bc,(UNI_ADDR+UH_TILES)       ; (less UNI_TILES*TILE_BYTES already: tools/packuni.py)
.add:   push de
        ld e,l
        ld d,h
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,de
        add hl,bc
        pop de
        ret

; Draw the room-map cell at D=row, E=col. Preserves DE; trashes AF,BC,HL.
draw_cell:
        call map_addr
        ld a,(hl)
        bit 7,a                 ; a trap over it?
        jr z,draw_tile_at
        and #7f
        call draw_tile_at
        call trap_find
        ret nc
        jp trap_draw

; Draw tile A at D=row, E=col. Preserves DE; trashes AF,BC,HL.
draw_tile_at:
        push de
        call tile_gfx
        push hl
        call cell_addr
        pop de
        repeat 7
        ld a,(de)
        ld (hl),a
        inc de
        inc h
        rend
        ld a,(de)
        ld (hl),a
        inc de
        ld a,(de)
        call cell_pens
        pop de
        ret

; The cell of the screen at D=row, E=col, its colours the other way round. Preserves DE; trashes AF,B,HL.
invert_cell:
        call cell_addr
        ld b,8
.line:  ld a,(hl)
        cpl
        ld (hl),a
        inc h
        djnz .line
        ret

; The whole room, from its map.
room_draw:
        ld d,HUD_ROWS
.row:   ld e,0
.cell:  call map_addr
        ld a,(hl)
        and #7f
        call draw_tile_at
        inc e
        bit 5,e
        jr z,.cell
        inc d
        ld a,d
        cp MAP_H
        jr nz,.row
        ret

; ---------------------------------------------------------------- sprites
; They're drawn at whole cells, so a cell of one is eight lines of (mask, dots) and its pens.

SMALL_BYTES     equ 17
FRAME_BYTES     equ 4*SMALL_BYTES

; Somebody else. In: A = kind and frame (rules/people.asm person_draw), D = row, E = col. Preserves DE;
; trashes AF,BC,HL.
draw_person:
        ld bc,(UNI_ADDR+UH_PEOPLE)
        jr draw_nth

; The nephew. In: A = which of his frames (as anybody's, rules/people.asm), D = row, E = col. Preserves DE;
; trashes AF,BC,HL.
draw_bambis:
        push af
        ld bc,bambis_gfx
        call draw_nth
        pop af
        cp 5                        ; flat on his back: it's come off
        ret z
        rrca                        ; and what they wear here: right, or left (frames 2 and 3)
        and 1
        ld hl,(UNI_ADDR+UH_THING)   ; (after what's thrown)
        ld bc,2*SMALL_BYTES
        add hl,bc
        ld b,h
        ld c,l
        jr draw_nth

; Lost property (rules/bonus.asm). In: A = which, D = row, E = col. Preserves DE; trashes AF,BC,HL.
draw_lost:
        ld bc,lost_gfx
        jr draw_nth

; Tasha in trouble. In: A = VF_* (rules/vignette.asm), D = row, E = col. Trashes AF,BC,HL.
draw_frame:
        add a,PF_COUNT          ; (they come after the others)
        ; fall through

; Tasha. In: A = PF_* (rules/player.asm), D = row, E = col. Trashes AF,BC,HL.
draw_player:
        ld bc,tasha_gfx
; In: BC = frames, A = which.
draw_nth:
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        push de
        ld d,h                      ; * 4
        ld e,l
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,de                   ; * 68
        pop de
        add hl,bc
        ld (spr_ptr),hl
        call sprite_cell
        inc e
        call sprite_cell
        inc d
        dec e
        call sprite_cell
        inc e
        call sprite_cell
        dec e
        dec d
        ret

; What this universe throws. In: A = 0 or 1: which way up; D = row, E = col. Preserves DE; trashes
; AF,BC,HL.
draw_thing:
        ld bc,(UNI_ADDR+UH_THING)
        jr draw_small.nth

; A trap (type * 2, + 1 if it's live) or a particle. In: A = which, D = row, E = col. Preserves DE;
; trashes AF,BC,HL.
draw_small:
        ld bc,traps_gfx
.nth:   ld l,a                  ; * 17
        ld h,0
        push de
        ld e,l
        ld d,h
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,de
        pop de
        add hl,bc
        ld (spr_ptr),hl
        ; fall through

; A cell of a sprite, from (spr_ptr), which goes on to the next. Preserves DE; trashes AF,BC,HL.
sprite_cell:
        push de
        call cell_addr
        ld de,(spr_ptr)
        ld b,8
.line:  ld a,(de)               ; screen AND mask, OR dots
        and (hl)
        ld c,a
        inc de
        ld a,(de)
        or c
        ld (hl),a
        inc de
        inc h
        djnz .line
        ld a,(de)
        inc de
        ld (spr_ptr),de
        cp PENS_KEEP
        jr z,.keep
        dec h
        call cell_pens
.keep:  pop de
        ret

; The "?" over her head (rules/sense.asm), in the middle of two cells. In: A = 0: white, else yellow; sense_xy.
draw_sense:
        or a
        ld a,PENS_WHITE
        jr z,.pen
        ld a,PENS_YELLOW
.pen:   push af
        ld de,(sense_xy)
        call cell_addr
        ld de,sense_gfx
        ld b,8
.line:  ld a,(de)
        and (hl)
        ld c,a
        inc de
        ld a,(de)
        or c
        ld (hl),a
        inc de
        inc l
        ld a,(de)
        and (hl)
        ld c,a
        inc de
        ld a,(de)
        or c
        ld (hl),a
        inc de
        dec l
        inc h
        djnz .line
        dec h
        pop af
        push hl
        push af
        call cell_pens
        pop af
        pop hl
        inc l
        jp cell_pens

; For each line, mask and dots of the left cell, then of the right. (o black, # the pen, . as it was)
;   oo####oo  o##oo##o  ooooo##o  ..oo##oo  ..o##oo.  ..oooo..  ..o##o..  ..oooo..
sense_gfx:
        db #f0,#03,#0f,#c0
        db #f0,#06,#0f,#60
        db #f0,#00,#0f,#60
        db #fc,#00,#0f,#c0
        db #fc,#01,#1f,#80
        db #fc,#00,#3f,#00
        db #fc,#01,#3f,#80
        db #fc,#00,#3f,#00

; ---------------------------------------------------------------- effects

fx_paper:                       ; what black becomes, by FX_*: as it is, flash, fire, water, gas, ice, dust
        db 0, WHITE, BRIGHT+2, BRIGHT+1, BRIGHT+4, BRIGHT+5, 7

; In: A = FX_* (rules/vignette.asm). Trashes AF,BC,DE,HL.
set_fx:
        ld hl,fx_paper
        add a,l
        ld l,a
        adc a,h
        sub l
        ld h,a
        ld a,(hl)
        ld hl,fx_now
        cp (hl)
        ret z
        ld (hl),a
        call palette_normal
        ld a,(fx_now)
        and 7
; In: A = colour.
set_border:
        ld (border),a
        out (#fe),a
        ret

; The screen can't jump on this machine, so it's the border that does something about it: it's blue meanwhile, which is
; the darkest there is, for some jolts come thick and fast. In: A = 0: as it should be, else jolted. Trashes AF.
jolt:
        or a
        jr z,.steady
        ld a,1
        jr set_border
.steady:
        ld a,(fx_now)
        and 7
        jr set_border

; ---------------------------------------------------------------- the title's pictures
; They're where other universes have what's thrown (UH_THING): 256x24 each, a line after another, then their
; cells' pens.
PICTURE_ROWS    equ 3
PICTURE_BYTES   equ PICTURE_ROWS*(256+32)

; In: A = which, D = row, C = how many columns of it to show either side of the middle, 0 to 16: the rest
; is black. Trashes everything but IX,IY.
draw_picture:
        push de
        ld hl,(UNI_ADDR+UH_THING)
        ld de,PICTURE_BYTES
        inc a
.which: dec a
        jr z,.found
        add hl,de
        jr .which
.found: ld (pic_at),hl
        ld de,PICTURE_ROWS*256
        add hl,de
        ld (pic_pens),hl
        pop de
        ld a,c
        ld (pic_half),a
        ld b,PICTURE_ROWS
.row:   push bc
        ld e,0
.cell:  ld a,e
        sub MAP_W/2
        jr nc,.right
        cpl
.right: ld hl,pic_half
        cp (hl)
        jr c,.show
        xor a                       ; TILE_BLACK
        call draw_tile_at
        jr .next
.show:  push de
        call cell_addr
        ld c,e
        ld b,0
        ex de,hl
        ld hl,(pic_at)
        add hl,bc
        ld bc,32
        ld a,8
.line:  ex af,af'
        ld a,(hl)
        ld (de),a
        add hl,bc
        inc d
        ex af,af'
        dec a
        jr nz,.line
        dec d
        pop hl
        push hl
        ld c,l
        ld hl,(pic_pens)
        add hl,bc
        ld a,(hl)
        ex de,hl
        call cell_pens
        pop de
.next:  inc e
        bit 5,e
        jr z,.cell
        inc d
        ld hl,pic_at+1
        inc (hl)
        ld hl,(pic_pens)
        ld bc,32
        add hl,bc
        ld (pic_pens),hl
        pop bc
        djnz .row
        ret
