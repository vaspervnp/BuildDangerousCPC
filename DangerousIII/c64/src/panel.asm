; ---------------------------------------------------------------- the panel: GP Weird
; The eight columns to the right of the room, as on the CPC (../cpc/src/panel.asm). From the top:
;   row 0       her name
;   rows 2-11   herself, 64x80
;   row 12      the stage she's on
;   rows 14-16  her breath: a bar, and the seconds
;   rows 18-19  the Look: how far it's been worked up
;   rows 21-23  the curtain, and the postcards pinned to it
; Her pictures are cells: eight lines and two pens each. As the breath goes she turns blue, a row at a time from the
; neck up: whatever's flesh from row gw_blue of her down to BLUE_NECK (video.s put_cells).

PANEL_COL       equ MAP_W
PANEL_W         equ 8
FACE_ROW        equ 2
FACE_H          equ 10
STAGE_ROW       equ 12
BREATH_ROW      equ 14
BAR_ROW         equ 15
SECONDS_ROW     equ 16
LOOK_ROW        equ 18
CURTAIN_ROW     equ 21
CARDS_ROW       equ 22
CARD_GFX        equ 26              ; in the sheet with the traps

PART_X          equ 2               ; her eyes and her mouth, in cells (tools/c64gfx.py)
PART_W          equ 4
EYES_Y          equ 3
EYES_H          equ 2
MOUTH_Y         equ 5
MOUTH_H         equ 3
CELL_BYTES      equ 9

BLUE_NECK       equ 8               ; the last row that ever turns
BLUE_NONE       equ BLUE_NECK+1

MOUTH_MID       equ 40              ; semitones over C2: from E5 it's half open,
MOUTH_WIDE      equ 46              ; and from Bb5 as wide as it goes

panel_init:
        ld a,BLUE_NONE
        ld (gw_blue),a
        xor a
        ld (gw_mouth),a
        ld (gw_eyes),a
        ld hl,weird_gfx
        call face_draw
        ld d,STAGE_ROW
        ld a,TILE_FLOOR
        call panel_tiles
        ld d,CURTAIN_ROW
.curtain:
        ld a,TILE_CURTAIN
        call panel_tiles
        inc d
        ld a,d
        cp MAP_H
        jr nz,.curtain
        ; fall through

; The words, in whichever language.
panel_words:
        call panel_name
        ld d,LOOK_ROW
        ld c,PEN3_MASK
        ld a,STR_PANEL_LOOK
        call panel_word
        ld d,BREATH_ROW
        ld c,PEN3_MASK
        ld a,STR_PANEL_BREATH
        ; fall through

; In: A = STR_*, D = row, C = pen mask: in the middle of the panel.
panel_word:
        push bc
        push af
        ld a,TILE_BLACK
        call panel_tiles
        pop af
        push de
        call get_string
        pop de
        push hl
        ld b,-1
.len:   inc b
        ld a,(hl)
        inc hl
        cp #ff
        jr nz,.len
        pop hl
        ld a,PANEL_W
        sub b
        srl a
        add a,PANEL_COL
        ld e,a
        pop bc
        jp print_str

; Whose face it is.
panel_name:
        ld a,(gw_away)
        or a
        ld a,STR_PANEL_NAME
        jr z,.who
        ld a,(gw_away)
        dec a
        ld a,STR_PANEL_MOTHER
        jr z,.who
        ld a,STR_PANEL_HIM
.who:   ld d,0
        ld c,PEN1_MASK
        jr panel_word

; In: A = 0: GP Weird, 1: Mrs Eternia, 2: Thanos, whichever he is. Trashes everything.
panel_who:
        ld (gw_away),a
        or a
        ld hl,weird_gfx
        jr z,.face
        ld hl,mother_gfx
        dec a
        jr z,.face
        ld hl,(UNI_ADDR+UH_THING)   ; the ending has him there
.face:  call face_draw
        call panel_name
        ld a,(gw_away)
        or a
        ret nz
        ; fall through

; Her eyes and her mouth, as they were.
face_parts:
        call draw_eyes
        jp draw_mouth

; In: HL = the whole of somebody.
face_draw:
        ld de,FACE_ROW*256+PANEL_COL
        ld bc,FACE_H*256+PANEL_W
        jp put_cells

; In: A = call_mouth: Mrs Eternia's.
panel_mother:
        ld hl,mother_mouths_gfx
        jr draw_mouth.at

; The Look: look_left of LOOK_FULL.
panel_look:
        ld a,(look_left)
        cp LOOK_FULL
        ld c,LOOK_PARTS
        jr z,.full
        srl a
        srl a
        ld c,a
.full:  ld d,LOOK_ROW+1
        jp panel_bar

; In: A = tile, D = row: right across the panel. Preserves D.
panel_tiles:
        ld e,PANEL_COL
.tile:  push af
        call draw_tile_at
        inc e
        ld a,e
        cp PANEL_COL+PANEL_W
        jr z,.done
        pop af
        jr .tile
.done:  pop af
        ret

; The postcards she has: `cards`, a bit for each universe but the mansion.
panel_cards:
        ld a,(cards)
        ld c,a
        ld d,CARDS_ROW
        ld e,PANEL_COL+1
        ld b,6
.card:  srl c
        jr nc,.next
        ld a,TILE_BLACK
        call draw_tile_at
        ld a,CARD_GFX
        call draw_small
.next:  inc e
        djnz .card
        ret

; The curtain, with nothing on it.
panel_clear_cards:
        ld d,CARDS_ROW
        ld a,TILE_CURTAIN
        jp panel_tiles

        include "../common/rules/singing.asm"

draw_mouth:
        ld a,(gw_mouth)
        ld hl,mouths_gfx
.at:    ld de,PART_W*MOUTH_H*CELL_BYTES
        call face_nth
        ld de,(FACE_ROW+MOUTH_Y)*256+PANEL_COL+PART_X
        ld bc,MOUTH_H*256+PART_W
        jp put_cells

draw_eyes:
        ld a,(gw_eyes)
        ld hl,eyes_gfx
        ld de,PART_W*EYES_H*CELL_BYTES
        call face_nth
        ld de,(FACE_ROW+EYES_Y)*256+PANEL_COL+PART_X
        ld bc,EYES_H*256+PART_W
        jp put_cells

face_nth:
        or a
        ret z
        add hl,de
        dec a
        jr face_nth

; From rules/breath.asm, whenever there's less of it, or it's all back: breath_part of BREATH_PARTS.
panel_breath:
        ld hl,(breath_left)         ; the seconds
        ld d,SECONDS_ROW
        ld e,PANEL_COL+2
        ld c,PEN3_MASK
        call print_number
        ld a,(breath_part)
        ld c,a
        ld d,BAR_ROW
        call panel_bar
        ld a,(breath_part)          ; how far up it's got: 64 is BLUE_NONE, 0 is 1
        add a,7
        rrca
        rrca
        rrca
        and #1f
        inc a
        ld hl,gw_blue
        cp (hl)
        ret z
        ld (hl),a
        ld a,(gw_away)              ; (when she's back, then)
        or a
        ret nz
        ld hl,weird_gfx
        call face_draw
        jp face_parts

; No clock: neither the bar nor the seconds.
panel_no_breath:
        ld d,SECONDS_ROW
        ld a,TILE_BLACK
        call panel_tiles
        ld d,BAR_ROW
        ld c,0
        jp panel_bar

; For video.s draw_cell: if there's a trap at D = row, E = col, it.
trap_find_draw:
        call trap_find
        ret nc
        jp trap_draw
