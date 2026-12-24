; ---------------------------------------------------------------- the panel: GP Weird
; The eight columns to the right of the room, and hers for the whole game. From the top:
;   row 0       her name
;   rows 2-11   herself, 64x80 (common/tools/art.py weird)
;   row 12      the stage she's on
;   rows 14-16  her breath: a bar, and the seconds
;   rows 18-23  the curtain (postcards, and the Look, when there are any: milestones 3 and 4)
; She sings the tune: her mouth opens with every note of it, wider the higher it is, and at the
; top she shuts her eyes. As the breath goes she turns blue in the face, from the neck up: whatever's
; white in bytes BLUE_FROM to BLUE_TO of her picture goes to pen 2, which is blue here, and
; in other universes whatever colour the walls are.

PANEL_COL       equ MAP_W
PANEL_W         equ 8
FACE_ROW        equ 2
FACE_LINES      equ 80
FACE_BYTES      equ 16
STAGE_ROW       equ 12
BREATH_ROW      equ 14
BAR_ROW         equ 15
SECONDS_ROW     equ 16
CURTAIN_ROW     equ 18

MOUTH_X         equ 5               ; bytes (art.py MOUTH, EYES)
MOUTH_Y         equ 40
MOUTH_W         equ 6
MOUTH_H         equ 18
MOUTHS          equ 4
EYES_X          equ 4
EYES_Y          equ 28
EYES_W          equ 8
EYES_H          equ 8

BLUE_FROM     equ 4               ; bytes
BLUE_TO       equ 11
BLUE_NECK     equ 66              ; the first line down that never turns
BLUE_STEP     equ 13              ; sixteenths of a line per BREATH_PARTS: up to line 14

MOUTH_MID       equ 40              ; semitones over C2: from E5 it's half open,
MOUTH_WIDE      equ 46              ; and from Bb5 as wide as it goes

panel_init:
        ld a,BLUE_NECK
        ld (gw_blue),a
        xor a
        ld (gw_mouth),a
        ld (gw_eyes),a
        ld hl,weird_gfx
        ld de,0
        ld bc,FACE_LINES*256+FACE_BYTES
        call face_blit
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
        ld a,STR_PANEL_NAME         ; eight letters, in both
        call get_string
        ld de,PANEL_COL             ; (row 0)
        ld c,PEN1_MASK
        call print_str
        ld d,BREATH_ROW
        ld a,TILE_BLACK
        call panel_tiles
        ld a,STR_PANEL_BREATH
        call get_string
        push hl
        ld b,-1
.len:   inc b
        ld a,(hl)
        inc hl
        inc a                       ; (#ff ends it)
        jr nz,.len
        pop hl
        ld a,PANEL_W
        sub b
        srl a
        add a,PANEL_COL
        ld e,a
        ld d,BREATH_ROW
        ld c,PEN3_MASK
        jp print_str

; In: A = tile, D = row: right across the panel. Preserves D.
panel_tiles:
        ld e,PANEL_COL
.tile:  push af
        call draw_tile_at
        pop af
        inc e
        push af
        ld a,e
        cp PANEL_COL+PANEL_W
        jr z,.done
        pop af
        jr .tile
.done:  pop af
        ret

; Every frame: what her mouth and her eyes should be doing. They're redrawn if that has changed.
panel_update:
        ld a,(breath_gasp)
        or a
        ld bc,2*256                 ; B = mouth, C = eyes (0 open, 1 shut)
        jr nz,.want
        ld a,(paused)
        or a
        ld b,0
        jr nz,.want
        ld a,(mus_off)              ; without the tune it's one long note
        or a
        ld b,2
        jr nz,.want
        ld a,(mus_pitch)
        or a
        ld b,0
        jr z,.want
        inc b
        cp MOUTH_MID
        jr c,.open
        inc b
        cp MOUTH_WIDE
        jr c,.open
        inc b
        inc c
.open:  ld a,(mus_len)              ; the end of a note
        dec a
        jr nz,.want
        dec b
        jr nz,.want
        inc b
.want:  ld hl,gw_eyes
        ld a,(hl)
        cp c
        jr z,.mouth
        ld (hl),c
        push bc
        call draw_eyes
        pop bc
.mouth: ld hl,gw_mouth
        ld a,(hl)
        cp b
        ret z
        ld (hl),b
        ; fall through

draw_mouth:
        ld a,(gw_mouth)
        ld hl,mouths_gfx
        ld de,MOUTH_W*MOUTH_H
        call .nth
        ld de,MOUTH_Y*256+MOUTH_X
        ld bc,MOUTH_H*256+MOUTH_W
        jr face_blit
.nth:   or a
        ret z
        add hl,de
        dec a
        jr .nth

draw_eyes:
        ld a,(gw_eyes)
        ld hl,eyes_gfx
        ld de,EYES_W*EYES_H
        call draw_mouth.nth
        ld de,EYES_Y*256+EYES_X
        ld bc,EYES_H*256+EYES_W
        ; fall through

; Part of her picture. In: HL = its bytes, D = line (0 to FACE_LINES-1), E = byte across, B = how
; many lines, C = how many bytes in each. From line gw_blue down to her neck, in blue.
; Trashes everything but IX and IY.
face_blit:
        ld (gw_src),hl
        ld (gw_x),de                ; and gw_line
        ld (gw_w),bc                ; and gw_lines
.line:  ld a,(gw_line)
        ld c,a
        rrca
        rrca
        rrca
        and #1f
        add a,FACE_ROW
        ld d,a
        ld e,PANEL_COL
        call cell_addr
        ld a,(gw_x)
        add a,l
        ld l,a
        jr nc,.page
        inc h
.page:  ld a,c                      ; the line within the cell: #800 apart
        and 7
        add a,a
        add a,a
        add a,a
        add a,h
        ld h,a
        ex de,hl                    ; DE = screen
        ld hl,(gw_src)
        ld a,c
        cp BLUE_NECK
        jr nc,.plain
        ld a,(gw_blue)
        dec a
        cp c
        jr c,.blue
.plain: ld a,(gw_w)
        ld c,a
        ld b,0
        ldir
        jr .next
.blue:
        ld a,(gw_x)
        ld c,a
        ld a,(gw_w)
        ld b,a
.byte:  ld a,c
        sub BLUE_FROM
        cp BLUE_TO+1-BLUE_FROM
        ld a,(hl)
        jr nc,.put
        push bc
        ld b,a
        rrca
        rrca
        rrca
        rrca
        and b
        ld c,a                      ; the white pixels: both bits of each
        cpl
        and b
        ld b,a                      ; everything else
        ld a,c
        and #0f                     ; pen 2
        or b
        pop bc
.put:   ld (de),a
        inc hl
        inc de
        inc c
        djnz .byte
.next:  ld (gw_src),hl
        ld hl,gw_line
        inc (hl)
        ld hl,gw_lines
        dec (hl)
        jr nz,.line
        ret

; From rules/breath.asm, whenever there's less of it, or it's all back: breath_part of BREATH_PARTS.
panel_breath:
        ld hl,(breath_left)         ; the seconds
        ld d,SECONDS_ROW
        ld e,PANEL_COL+2
        ld c,PEN3_MASK
        call print_number
        ld d,BAR_ROW                ; the bar: 64 pixels, one a part
        ld e,PANEL_COL
        call cell_addr
        ld a,(breath_part)
        ld c,a
        ld b,FACE_BYTES
.bar:   push bc
        ld a,c                      ; four pixels of it
        cp 4
        jr c,.some
        ld a,4
.some:  ld e,a
        ld d,0
        push hl
        ld hl,bar_bytes
        add hl,de
        ld c,(hl)
        pop hl
        push hl
        ld (hl),#ff                 ; between two white lines
        ld de,#0800
        ld b,6
.lines: add hl,de
        ld (hl),c
        djnz .lines
        add hl,de
        ld (hl),#ff
        pop hl
        inc hl
        pop bc
        ld a,c
        sub 4
        jr nc,.left
        xor a
.left:  ld c,a
        djnz .bar
        ld a,(breath_part)          ; her face: how far up it is
        ld b,a
        ld a,BREATH_PARTS
        sub b
        ld l,a
        ld h,0
        ld d,h
        ld e,l
        add hl,hl                   ; * BLUE_STEP (13)
        add hl,de
        add hl,hl
        add hl,hl
        add hl,de
        add hl,hl                   ; / 16
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,BLUE_NECK
        sub h
        ld hl,gw_blue
        ld b,(hl)
        ld (hl),a
        cp b
        ret z
        jr c,.up
        ld c,a                      ; back down: everything from the old line to the new
        ld a,b
        ld b,c
.up:    ld c,a                      ; lines C to B-1
        ld a,b
        sub c
        ld b,a
        push bc
        ld l,c
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,weird_gfx
        add hl,de
        ld d,c
        ld e,0
        ld c,FACE_BYTES
        call face_blit
        pop bc
        ld a,c                      ; over her eyes, or her mouth? Those again, then
        cp EYES_Y+EYES_H
        push bc
        call c,draw_eyes
        pop bc
        ld a,c
        cp MOUTH_Y+MOUTH_H
        jp c,draw_mouth
        ret

bar_bytes:      db #00, #80, #c0, #e0, #f0  ; none to four pixels, pen 1
