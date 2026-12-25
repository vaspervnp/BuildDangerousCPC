; ---------------------------------------------------------------- HUD (rows 0-1, over the room)
; Row 0: curlers (Tasha's patience, two units to each), the danger (traps live, of how many), and the
; score.
; Row 1: what somebody says, typed out a few characters a frame, and gone after CAPTION_FRAMES.

CURLERS         equ 8
PATIENCE_MAX    equ 2*CURLERS
HUD_ROW         equ 0
CURLER_COL      equ 0
DANGER_COL      equ 11
SCORE_COL       equ 24
CAPTION_ROW     equ 1
CAPTION_FRAMES  equ 150
CAPTION_CPF     equ 2

hud_init:
        ld a,PATIENCE_MAX
        ld (patience),a
        ld hl,0
        ld (caption_ptr),hl
        call hud_draw_curlers
        ; fall through

hud_draw_score:
        ld d,HUD_ROW
        ld e,SCORE_COL
        ld c,PEN3_MASK
        ld hl,score
        ld b,3
        jp print_bcd_zeros

hud_draw_curlers:
        ld a,(patience)
        ld c,a
        ld d,HUD_ROW
        ld e,CURLER_COL
.one:   ld a,c
        cp 2
        ld a,TILE_CURLER
        jr nc,.draw
        dec c
        ld a,TILE_CURLER_HALF
        jr z,.last
        ld a,TILE_CURLER_LOST
.last:  ld c,2                  ; nothing after it
.draw:  dec c
        dec c
        push bc
        call draw_tile_at
        pop bc
        inc e
        ld a,e
        cp CURLER_COL+CURLERS
        jr nz,.one
        ret

; No danger: there's nothing left to be dangerous.
hud_no_danger:
        ld e,DANGER_COL
        ld b,7
        jr hud_blank
; Nor anything else.
hud_clear:
        ld e,0
        ld b,MAP_W
hud_blank:
        ld d,HUD_ROW
.blank: push bc
        xor a
        call draw_tile_at
        pop bc
        inc e
        djnz .blank
        ret

; The danger: orange until it's enough to open the way out, then white.
hud_draw_danger:
        ld d,HUD_ROW
        ld e,DANGER_COL
        ld a,TILE_DANGER
        call draw_tile_at
        ld b,6                  ; room for " 12/12", from its other end if it's less
.blank: inc e
        push bc
        xor a
        call draw_tile_at
        pop bc
        djnz .blank
        ld e,DANGER_COL+2
        call danger_short
        or a
        ld c,PEN1_MASK
        jr nz,.pen
        ld c,PEN3_MASK
.pen:   ld a,(danger_live)
        call print_small
        ld a,GLYPH_SLASH
        call print_char
        inc e
        ld a,(danger_all)
        ; fall through

; In: A = 0-99, D = row, E = col, C = pen mask. Out: E past it. Trashes AF,B,L.
print_small:
        ld b,GLYPH_0-1
.tens:  inc b
        sub 10
        jr nc,.tens
        add a,10+GLYPH_0
        ld l,a
        ld a,b
        cp GLYPH_0
        jr z,.unit
        call print_char
        inc e
.unit:  ld a,l
        call print_char
        inc e
        ret

; In: DE = BCD amount 0-9999. Stops at 999999. Trashes AF,BC,DE,HL.
score_add:
        ld hl,score+2
        ld a,(hl)
        add a,e
        daa
        ld (hl),a
        dec hl
        ld a,(hl)
        adc a,d
        daa
        ld (hl),a
        dec hl
        ld a,(hl)
        adc a,0
        daa
        ld (hl),a
        jp nc,hud_draw_score
        ld a,#99
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),a
        jp hud_draw_score

; In: A = STR_*. It appears over the next frames.
caption_show:
        push af
        ld d,CAPTION_ROW
        call clear_row
        pop af
        ld hl,caption_buf       ; a copy of its own, to type from
        call unpack_string
        ld (caption_ptr),hl
        xor a
        ld (caption_col),a
        ld a,CAPTION_FRAMES
        ld (caption_timer),a
        ret

; Whatever's being said, never mind. Trashes all but IX,IY.
caption_clear:
        ld hl,0
        ld (caption_ptr),hl
        xor a
        ld (caption_timer),a
        ld d,CAPTION_ROW
        jp clear_row

; Every frame.
hud_update:
        ld hl,(caption_ptr)
        ld a,h
        or l
        jr z,.timer
        ld a,(caption_col)
        ld e,a
        ld d,CAPTION_ROW
        ld bc,CAPTION_CPF*256+PEN3_MASK
.char:  ld a,(hl)
        cp #ff
        jr z,.typed
        call print_char
        inc hl
        inc e
        djnz .char
        ld (caption_ptr),hl
        ld a,e
        ld (caption_col),a
        ret
.typed: ld hl,0
        ld (caption_ptr),hl
        ret
.timer: ld hl,caption_timer
        ld a,(hl)
        or a
        ret z
        dec (hl)
        ret nz
        ld d,CAPTION_ROW
        jp clear_row
