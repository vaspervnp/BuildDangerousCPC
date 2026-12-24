; ---------------------------------------------------------------- HUD (rows 0-1, over the room)
; Row 0: curlers (Tasha's patience, two units to each), and the score.
; Row 1: what somebody says, typed out a few characters a frame, and gone after CAPTION_FRAMES.
; (How much danger there is goes between the two, once there is any: milestone 3.)

CURLERS         equ 8
PATIENCE_MAX    equ 2*CURLERS
HUD_ROW         equ 0
CURLER_COL      equ 0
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
