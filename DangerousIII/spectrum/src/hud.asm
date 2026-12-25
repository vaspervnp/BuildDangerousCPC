; ---------------------------------------------------------------- HUD (rows 0-1, next to GP Weird)
; Row 0, from column 4: curlers (Tasha's patience, two units to each), the danger (traps live, of how many), the
; seconds of breath and a bar of it, how far the Look's been worked up, and the score.
; Row 1: what somebody says, typed out a few characters a frame, and gone after CAPTION_FRAMES. When nobody's
; saying anything it's the postcards, and what the bars above are.

CURLERS         equ 8
PATIENCE_MAX    equ 2*CURLERS
HUD_ROW         equ 0
HUD_LEFT        equ 4
CURLER_COL      equ 4               ; two to a cell
DANGER_COL      equ 8
SECONDS_COL     equ 15
BREATH_COL      equ 18              ; bars, three cells each
LOOK_COL        equ 22
SCORE_COL       equ 26
CARDS_COL       equ 4               ; on row 1
CAPTION_FRAMES  equ 150
CAPTION_CPF     equ 2
SAY_LEFT        equ HUD_LEFT*8      ; in dots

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

; Four dots each: whole, half, or what's left of one.
hud_draw_curlers:
        ld a,(patience)
        ld c,a
        ld de,HUD_ROW*256+CURLER_COL
.cell:  push de
        call .one
        push hl
        call .one
        pop ix                      ; IX = the left one, HL = the right one
        pop de
        push bc
        push hl
        call cell_addr
        ex (sp),hl
        ex de,hl
        ex (sp),hl                  ; (HL = where, DE = the right one; the cell's on the stack)
        ld b,8
.line:  ld a,(de)
        rrca
        rrca
        rrca
        rrca
        or (ix+0)
        ld (hl),a
        inc ix
        inc de
        inc h
        djnz .line
        dec h
        ld a,PENS_YELLOW
        call cell_pens
        pop de
        pop bc
        inc e
        ld a,e
        cp CURLER_COL+CURLERS/2
        jr nz,.cell
        ret
; In: C = units left. Out: HL = its picture, C = less. Trashes AF.
.one:   ld hl,curler_none
        ld a,c
        or a
        ret z
        dec c
        ld hl,curler_half
        ret z
        dec c
        ld hl,curler_whole
        ret
curler_whole:   db #00,#e0,#a0,#e0,#a0,#e0,#00,#00
curler_half:    db #00,#00,#00,#00,#a0,#e0,#00,#00
curler_none:    db #00,#00,#00,#00,#00,#40,#00,#00

; No danger: there's nothing left to be dangerous.
hud_no_danger:
        ld de,HUD_ROW*256+DANGER_COL
        ld b,SECONDS_COL-DANGER_COL
        jr hud_blank
; No clock.
panel_no_breath:
        ld de,HUD_ROW*256+SECONDS_COL
        ld b,LOOK_COL-SECONDS_COL
        call hud_blank
        xor a
        ld (hud_labels),a
        jp hud_row1
; Nor anything else.
hud_clear:
        ld de,HUD_ROW*256+HUD_LEFT
        ld b,MAP_W-HUD_LEFT
hud_blank:
        push bc
        xor a
        call draw_tile_at
        pop bc
        inc e
        djnz hud_blank
        ret

; The danger: yellow until it's enough to open the way out, then white.
hud_draw_danger:
        ld de,HUD_ROW*256+DANGER_COL
        ld a,TILE_DANGER
        call draw_tile_at
        inc e
        ld b,SECONDS_COL-DANGER_COL-1   ; room for "12/12", from its other end if it's less
        call hud_blank
        ld e,DANGER_COL+1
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

; Her breath: the seconds, and a bar. Trashes AF,BC,DE,HL.
hud_breath:
        ld a,(hud_labels)           ; the first time: with their names under them
        or a
        jr nz,.named
        inc a
        ld (hud_labels),a
        ld a,(caption_timer)
        or a
        call z,hud_row1
.named: ld hl,(breath_left)
        ld de,HUD_ROW*256+SECONDS_COL
        ld c,PEN3_MASK
        call print_number
        ld a,(breath_part)          ; * 3/8
        ld e,BREATH_COL
        ld b,PENS_YELLOW
        jr hud_bar

; The Look: look_left of LOOK_FULL.
panel_look:
        ld a,(look_left)
        cp LOOK_FULL
        ld b,LOOK_PARTS
        jr z,.full
        srl a
        srl a
        ld b,a
.full:  ld a,b
        ld e,LOOK_COL
        ld b,PENS_WHITE
        ; fall through

; A bar of three cells between two lines. In: A = how much of it, of 64; E = col, B = pens. Trashes AF,BC,DE,HL.
hud_bar:
        ld c,a
        add a,a
        add a,c
        rrca
        rrca
        rrca
        and #1f                     ; 0 to 24 dots
        ld c,a
        ld d,HUD_ROW
.cell:  push bc
        ld a,c
        cp 8
        jr c,.some
        ld a,8
.some:  ld hl,bar_dots
        add a,l
        ld l,a
        jr nc,.page
        inc h
.page:  ld c,(hl)
        call cell_addr
        ld (hl),0
        inc h
        ld (hl),#ff
        inc h
        ld a,4
.line:  ld (hl),c
        inc h
        dec a
        jr nz,.line
        ld (hl),#ff
        inc h
        ld (hl),a
        ld a,b
        call cell_pens
        pop bc
        ld a,c
        sub 8
        jr nc,.left
        xor a
.left:  ld c,a
        inc e
        ld a,e
        cp BREATH_COL+3
        ret z
        cp LOOK_COL+3
        jr nz,.cell
        ret
bar_dots:       db #00,#80,#c0,#e0,#f0,#f8,#fc,#fe,#ff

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

; ---------------------------------------------------------------- row 1

; Nothing on it, in white. Trashes AF,BC,HL.
say_clear:
        push de
        ld de,SAY_ROW*256+HUD_LEFT
        ld bc,256*(MAP_W-HUD_LEFT)+PEN3_MASK
.cell:  xor a                       ; (glyph 0 is a space)
        call print_char
        inc e
        djnz .cell
        pop de
        ret

; When nobody's talking: the postcards, and what the bars are. Trashes everything but IX,IY.
hud_row1:
        call say_clear
        call panel_cards
        ld a,(hud_labels)
        or a
        ret z
        ld a,STR_PANEL_BREATH
        call get_string
        ld e,SECONDS_COL*8
        call say_narrow
        ld a,STR_PANEL_LOOK
        call get_string
        ld e,LOOK_COL*8
        jp say_narrow

; Another language: they'll be right the next time they're wanted, unless that's now.
panel_words:
        ld a,(caption_timer)
        or a
        ret nz
        jr hud_row1

; The postcards she has: `cards`, a bit for each universe but the mansion. (If somebody's talking they'll wait.)
panel_cards:
        ld a,(caption_timer)
        or a
        ret nz
        ld a,(cards)
        ld de,SAY_ROW*256+CARDS_COL
        ld b,6
.card:  rrca
        push af
        jr nc,.next
        push bc
        ld a,CARD_GFX
        call draw_small
        pop bc
.next:  pop af
        inc e
        djnz .card
        ret

panel_clear_cards:
        ld a,(caption_timer)
        or a
        ret nz
        jr hud_row1

; In: A = STR_*. It appears over the next frames.
caption_show:
        push af
        call say_clear
        pop af
        ld hl,caption_buf       ; a copy of its own, to type from
        call unpack_string
        ld (caption_ptr),hl
        ld a,SAY_LEFT
        ld (caption_at),a
        ld a,CAPTION_FRAMES
        ld (caption_timer),a
        ret

; In: A = STR_*: said at once, in the middle. It stays until something else is. Trashes all but IX,IY.
caption_now:
        push af
        call say_clear
        pop af
        call get_string
caption_put:                        ; (In: HL = it)
        push hl
        ld bc,8*256*(MAP_W-HUD_LEFT)+#ff
.len:   ld a,(hl)
        inc hl
        cp c
        jr z,.got
        ld a,b
        sub NARROW
        ld b,a
        jr .len
.got:   ld a,b
        srl a
        add a,SAY_LEFT
        ld e,a
        pop hl
        jp say_narrow

; Whatever's being said, never mind. Trashes all but IX,IY.
caption_clear:
        ld hl,0
        ld (caption_ptr),hl
        xor a
        ld (caption_timer),a
        jp hud_row1

; Every frame.
hud_update:
        ld hl,(caption_ptr)
        ld a,h
        or l
        jr z,.timer
        ld a,(caption_at)
        ld e,a
        ld b,CAPTION_CPF
.char:  ld a,(hl)
        cp #ff
        jr z,.typed
        call print_narrow
        inc hl
        djnz .char
        ld (caption_ptr),hl
        ld a,e
        ld (caption_at),a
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
        jp hud_row1
