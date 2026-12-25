; ---------------------------------------------------------------- letters
; The rules say what pen to print in with a CPC's masks: they do as names.

PEN1_MASK       equ #f0
PEN2_MASK       equ #0f
PEN3_MASK       equ #ff

        include "../common/rules/text.asm"

; In: A = glyph. Out: HL = its eight lines. Trashes AF,DE.
glyph_gfx:
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,font_gfx
        add hl,de
        ret

; In: A = glyph, D=row, E=col, C = pen mask. Preserves BC,DE,HL.
print_char:
        push hl
        push de
        push bc
        push de
        call glyph_gfx
        pop de
        push hl
        call cell_addr
        pop de
        ld b,8
.line:  ld a,(de)
        ld (hl),a
        inc de
        inc h
        djnz .line
        dec h
        ld a,c                      ; bit 7 is the pen's low bit, bit 0 its high one
        rlca
        and 3                       ; (rlca puts them in 0 and 1)
        call cell_pens
        pop bc
        pop de
        pop hl
        ret

; ---------------------------------------------------------------- narrow ones
; Everything's drawn six dots wide, so with one between them 32 characters go in 28 cells: the top right of the
; screen, next to GP Weird.

NARROW          equ 7
SAY_ROW         equ 1

; In: A = glyph, E = where: dots from the left of the screen. On row SAY_ROW, over what's there. Out: E past it.
; Preserves BC,HL. Trashes AF,D.
print_narrow:
        push hl
        push bc
        push de
        push de
        call glyph_gfx
        pop de
        ld a,e
        rrca
        rrca
        rrca
        and #1f
        or (SAY_ROW & 7) << 5
        ld c,a                      ; BC = the screen
        ld b,SCREEN >> 8
        ld a,e
        and 7
        ld (say_shift),a
        ld a,8
.line:  push af
        ld d,(hl)
        inc hl
        push hl
        ld e,0
        ld a,(say_shift)
        or a
        jr z,.put
.shift: srl d
        rr e
        dec a
        jr nz,.shift
.put:   ld h,b
        ld l,c
        ld a,(hl)
        or d
        ld (hl),a
        ld a,e
        or a
        jr z,.one
        inc l
        or (hl)
        ld (hl),a
.one:   inc b
        pop hl
        pop af
        dec a
        jr nz,.line
        pop de
        ld a,e
        add a,NARROW
        ld e,a
        pop bc
        pop hl
        ret

; In: HL = string, E = where (as print_narrow). Out: E past it. Trashes AF,D,HL.
say_narrow:
        ld a,(hl)
        cp #ff
        ret z
        call print_narrow
        inc hl
        jr say_narrow
