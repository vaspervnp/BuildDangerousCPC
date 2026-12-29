; ---------------------------------------------------------------- video
; Mode 1 screen at #C000: 25 character rows of 8 lines, 80 bytes per line. The room has the left 32
; columns; the right 8 are GP Weird's (panel.asm).
; Address of (row,line) = #C000 + row*80 + line*#800. 4 pixels per byte.

SCREEN          equ #c000
SCR_ROW_BYTES   equ 80

; Gate array hardware inks (already OR'ed with #40 = "set ink" command)
INK_BLACK       equ #54
INK_ORANGE      equ #4e
INK_SKYBLUE     equ #57
INK_BRWHITE     equ #4b
INK_RED         equ #4c
FLAT_WALLS      equ #56             ; the walls, when GP Weird's flat: green
PEN2_INK        equ 2               ; in ink_table: the walls'

video_init:
        call palette_black      ; the loading picture is in another mode
        ld bc,#7f8d             ; RMR: mode 1, lower + upper ROM disabled
        out (c),c
        call screen_clear
        call palette_normal
        ld a,INK_BLACK
        call set_border
        ld bc,#bc0c             ; CRTC R12/R13: screen base #C000, no scroll offset
        out (c),c
        ld bc,#bd30
        out (c),c
        ld bc,#bc0d
        out (c),c
        ld bc,#bd00
        out (c),c
        ret

; Pen order must match PENS in common/tools/convert.py
ink_table:
        db INK_BLACK, INK_ORANGE, INK_SKYBLUE, INK_BRWHITE
dark_table:                     ; what the Bath Signal lights up, and a hint of the rest
        db INK_BLACK, INK_ORANGE, INK_BLACK, #44
black_table:
        db INK_BLACK, INK_BLACK, INK_BLACK, INK_BLACK

; In: A = ink: the walls' (and so on) from now on.
set_walls:
        ld (ink_table+PEN2_INK),a
        ; fall through

palette_normal:
        ld a,(dark)             ; the power's off (rules/extras.asm)
        or a
        ld hl,dark_table
        jr nz,palette_set
        ld hl,ink_table
        jr palette_set
palette_black:
        ld hl,black_table
; In: HL = 4 hardware inks for pens 0-3. Trashes AF,BC,D,HL.
palette_set:
        ld b,#7f
        xor a
.ink:   out (c),a               ; select pen A
        ld d,(hl)
        out (c),d
        inc hl
        inc a
        cp 4
        jr nz,.ink
        ret

screen_clear:
        ld hl,SCREEN
        ld de,SCREEN+1
        ld bc,#3fff
        ld (hl),0
        ldir
        ret

; Wait for the start of the next vertical sync (PPI port B bit 0).
wait_vbl:
        nop                     ; (once a game loop: where the test harness stops)
vsync:  ld b,#f5
.end:   in a,(c)
        rra
        jr c,.end
.start: in a,(c)
        rra
        jr nc,.start
        ret

; In: D=row (0-24), E=col (0-39). Out: HL = screen address of the cell's top line.
; Trashes A.
cell_addr:
        push de
        ld l,d
        ld h,0
        add hl,hl
        ld de,row_scr
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        pop de
        ld a,e
        add a,a
        add a,l
        ld l,a
        ret nc
        inc h
        ret

; Zero one character row of the room's side of the screen. In: D = row. Preserves DE; trashes AF,BC,HL.
clear_row:
        push de
        ld e,0
        call cell_addr
        ld a,8
.line:  push hl
        ld d,h
        ld e,l
        inc de
        ld (hl),0
        ld bc,MAP_W*2-1
        ldir
        pop hl
        ld bc,#0800
        add hl,bc
        dec a
        jr nz,.line
        pop de
        ret

; In: A = tile. Out: HL = its picture: everybody's, the universe's, or the portal's, which turns.
; Trashes AF,BC.
tile_gfx:
        ld l,a
        ld h,0
        ld bc,tiles_gfx
        cp UNI_TILES
        jr c,.add
        ld bc,portal_gfx-PORTAL_TILES*16
        cp PORTAL_TILES
        jr nc,.add
        ld bc,(UNI_ADDR+UH_TILES)       ; (less UNI_TILES*16 already: tools/packuni.py)
.add:   add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,bc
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
        ld b,8
.line:  ld a,(de)               ; cell start is even, so the 2-byte span never crosses a page
        ld (hl),a
        inc de
        inc l
        ld a,(de)
        ld (hl),a
        inc de
        dec l
        ld a,h
        add a,#08
        ld h,a
        djnz .line
        pop de
        ret

; The cell of the screen at D=row, E=col, its colours the other way round. Preserves DE; trashes AF,B,HL.
invert_cell:
        call cell_addr
        ld b,8
.line:  ld a,(hl)
        cpl
        ld (hl),a
        inc l
        ld a,(hl)
        cpl
        ld (hl),a
        dec l
        ld a,h
        add a,#08
        ld h,a
        djnz .line
        ret

; The whole room, from its map: about six frames of work.
room_draw:
        ld d,HUD_ROWS
.row:   push de
        ld e,0
        call map_addr
        ld (rd_map),hl
        call cell_addr
        ld b,MAP_W
.cell:  push bc
        push hl
        ld hl,(rd_map)
        ld a,(hl)
        inc hl
        ld (rd_map),hl
        and #7f
        call tile_gfx
        ex de,hl                ; DE = tile
        pop hl
        push hl
        repeat 7
        ld a,(de)
        ld (hl),a
        inc de
        inc l
        ld a,(de)
        ld (hl),a
        inc de
        dec l
        ld a,h
        add a,#08
        ld h,a
        rend
        ld a,(de)
        ld (hl),a
        inc de
        inc l
        ld a,(de)
        ld (hl),a
        pop hl
        inc hl
        inc hl
        pop bc
        djnz .cell
        pop de
        inc d
        ld a,d
        cp MAP_H
        jp nz,.row
        ret

; Somebody else. In: A = kind and frame (rules/people.asm person_draw), D = row, E = col. Preserves DE;
; trashes AF,BC,HL.
draw_person:
        ld l,a
        ld h,0
        ld bc,(UNI_ADDR+UH_PEOPLE)
        jr draw_player.times_96

; The nephew. In: A = which of his frames (as anybody's, rules/people.asm), D = row, E = col. Preserves DE;
; trashes AF,BC,HL.
draw_bambis:
        push af
        ld l,a
        ld h,0
        ld bc,bambis_gfx
        call draw_player.times_96
        pop af
        cp 5                        ; flat on his back: it's come off
        ret z
        rrca                        ; and what they wear here: right, or left (frames 2 and 3)
        and 1
        ld l,a
        ld h,0
        push hl
        ld hl,(UNI_ADDR+UH_THING)   ; (after what's thrown)
        ld bc,48
        add hl,bc
        ld b,h
        ld c,l
        pop hl
        jr draw_player.times_96

; Lost property (rules/bonus.asm). In: A = which, D = row, E = col. Preserves DE; trashes AF,BC,HL.
draw_lost:
        ld l,a
        ld h,0
        ld bc,lost_gfx
        jr draw_player.times_96

; Tasha in trouble. In: A = VF_* (rules/vignette.asm), D = row, E = col. Trashes AF,BC,HL.
draw_frame:
        add a,PF_COUNT          ; (they come after the others)
        ; fall through

; Tasha. In: A = PF_* (rules/player.asm), D = row, E = col. Trashes AF,BC,HL.
draw_player:
        ld l,a
        ld h,0
        ld bc,tasha_gfx
.times_96:
        push bc
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld b,h
        ld c,l
        add hl,hl
        add hl,bc
        pop bc
        add hl,bc
        ; fall through

; Masked 16x16 sprite at cell D=row, E=col (tile aligned).
; In: HL = frame (16 lines x 2 x (mask,data,data)). Preserves DE; trashes AF,BC,HL.
draw_sprite16:
        ld (spr_ptr),hl
        call cell_addr
        push de
        ld de,(spr_ptr)
        ld b,2
        call blit_masked8
        ld (spr_ptr),de
        pop de
        inc d
        call cell_addr
        push de
        ld de,(spr_ptr)
        ld b,2
        call blit_masked8
        pop de
        dec d
        ret

; What this universe throws. In: A = 0 or 1: which way up; D = row, E = col. Preserves DE; trashes
; AF,BC,HL.
draw_thing:
        ld hl,(UNI_ADDR+UH_THING)
        or a
        jp z,draw_sprite8
        ld bc,24
        add hl,bc
        jp draw_sprite8

; A trap (type * 2, + 1 if it's live) or a particle. In: A = which, D = row, E = col. Preserves DE;
; trashes AF,BC,HL.
draw_small:
        ld l,a                  ; * 24
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld b,h
        ld c,l
        add hl,hl
        add hl,bc
        ld bc,traps_gfx
        add hl,bc
        ; fall through

; Masked 8x8 sprite at cell D=row, E=col.
; In: HL = frame (8 lines of mask,data,data). Preserves DE; trashes AF,BC,HL.
draw_sprite8:
        ld (spr_ptr),hl
        call cell_addr
        push de
        ld de,(spr_ptr)
        ld b,1
        call blit_masked8
        pop de
        ret

; 8 lines of masked bytes: screen = (screen AND mask) OR data.
; In: HL = screen, B = width in cells, DE = per cell and line: the mask, a bit a pixel, and two
; bytes of pixels. Out: DE past it all.
; Trashes AF,BC,HL.
blit_masked8:
        ld a,b
        ld (blit_w),a
        ld c,8
.line:  push hl
        ld a,(blit_w)
        ld b,a
.cell:  push bc
        ld a,(de)               ; mask
        inc de
        ld b,a
        and #f0                 ; each half of it twice over, for a byte
        ld c,a
        rrca
        rrca
        rrca
        rrca
        or c
        and (hl)
        ex de,hl
        or (hl)                 ; data
        ex de,hl
        ld (hl),a
        inc de
        inc hl
        ld a,b
        and #0f
        ld c,a
        rrca
        rrca
        rrca
        rrca
        or c
        and (hl)
        ex de,hl
        or (hl)
        ex de,hl
        ld (hl),a
        inc de
        inc hl
        pop bc
        djnz .cell
        pop hl
        ld a,h
        add a,#08
        ld h,a
        dec c
        jr nz,.line
        ret

; In: A = hardware ink for the border. Trashes BC.
set_border:
        ld bc,#7f10
        out (c),c
        out (c),a
        ret

; In: A = hardware ink for pen 0 (the background). Trashes BC.
set_pen0:
        ld bc,#7f00
        out (c),c
        out (c),a
        ret

row_scr:
rowi = 0
        repeat 25
        dw SCREEN + rowi*SCR_ROW_BYTES
rowi = rowi + 1
        rend

SHAKE_OFFSET    equ 40          ; CRTC start + one character row: the picture jumps up

; The screen jumps, or not. In: A = 0: the picture where it belongs, else jolted up a character row (CRTC R13). Trashes AF,BC.
jolt:
        or a
        jr z,.set
        ld a,SHAKE_OFFSET
.set:   ld bc,#bc0d
        out (c),c
        inc b
        out (c),a
        ret

fx_inks:                        ; pen 0 by FX_*: as it is, flash, bright red, blue, green, pastel cyan, grey
        db INK_BLACK, INK_BRWHITE, #4c, #44, #56, #5b, #40

; In: A = FX_* (rules/vignette.asm). Trashes AF,BC,HL.
set_fx:
        ld hl,fx_inks
        add a,l
        ld l,a
        adc a,h
        sub l
        ld h,a
        ld a,(hl)
        jp set_pen0

; The "?" over her head (rules/sense.asm). In: A = 0: white, else orange; sense_xy.
draw_sense:
        or a
        ld c,PEN3_MASK
        jr z,.pen
        ld c,PEN1_MASK
.pen:   ld de,(sense_xy)
        call cell_addr
        inc hl                  ; from the middle of the left cell
        ld de,sense_gfx
        ld b,8
.line:  push hl
        ld a,2
.byte:  push af
        ld a,(de)               ; screen AND mask, OR data in the pen
        and (hl)
        inc de
        ld (hl),a
        ld a,(de)
        and c
        or (hl)
        ld (hl),a
        inc de
        inc hl
        pop af
        dec a
        jr nz,.byte
        pop hl
        ld a,h
        add a,#08
        ld h,a
        djnz .line
        ret

; Masked, in pen 3; two bytes = 8 pixels a line:
;   oo####oo  o##oo##o  ooooo##o  ..oo##oo  ..o##oo.  ..oooo..  ..o##o..  ..oooo..
sense_gfx:
        db #00,#33,#00,#cc
        db #00,#66,#00,#66
        db #00,#00,#00,#66
        db #cc,#00,#00,#cc
        db #cc,#11,#11,#88
        db #cc,#00,#33,#00
        db #cc,#11,#33,#88
        db #cc,#00,#33,#00

; ---------------------------------------------------------------- the title's pictures
; They're where other universes have what's thrown (UH_THING): 256x24 each, a row at a time.
PICTURE_LINES   equ 24
PICTURE_BYTES   equ 64

; In: A = which, D = row, C = how many columns of it to show either side of the middle, 0 to 16: the rest
; is black. Trashes everything but IX,IY.
draw_picture:
        ld hl,(UNI_ADDR+UH_THING)
        push de
        ld de,PICTURE_LINES*PICTURE_BYTES
        inc a
.which: dec a
        jr z,.found
        add hl,de
        jr .which
.found: pop de
        ld a,MAP_W/2
        sub c
        add a,a
        ld b,a                      ; B = black bytes each side, C = bytes of it
        ld a,c
        add a,a
        add a,a
        ld c,a
        xor a
.line:  push af                     ; A = line, D = row, HL = its bytes
        push de
        push hl
        push bc
        ld c,a
        rrca
        rrca
        rrca
        and #1f
        add a,d
        ld d,a
        ld e,0
        push bc
        call cell_addr
        pop bc
        ld a,c
        and 7
        add a,a
        add a,a
        add a,a
        add a,h
        ld h,a
        ex de,hl
        pop bc
        pop hl
        call .black
        ld a,c
        or a
        jr z,.none
        push bc
        ld b,0
        ldir
        pop bc
.none:  call .black
        pop de
        pop af
        inc a
        cp PICTURE_LINES
        jr nz,.line
        ret
.black: ld a,b
        or a
        ret z
        push bc
        xor a
.byte:  ld (de),a
        inc de
        inc hl
        djnz .byte
        pop bc
        ret
