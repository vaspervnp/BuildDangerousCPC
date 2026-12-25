; ---------------------------------------------------------------- letters
; Font glyphs are stored as Mode 1 tiles drawn in pen 3, so printing in pen P is
; just AND-ing each byte with that pen's mask.

PEN1_MASK       equ #f0
PEN2_MASK       equ #0f
PEN3_MASK       equ #ff

        include "../common/rules/text.asm"

; In: A = glyph, D=row, E=col, C = pen mask. Preserves BC,DE,HL.
print_char:
        push hl
        push de
        push bc
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,font_gfx
        add hl,de
        pop bc
        pop de
        push de
        push bc
        push hl
        call cell_addr
        pop de
        ld b,8
.line:  ld a,(de)
        and c
        ld (hl),a
        inc de
        inc l
        ld a,(de)
        and c
        ld (hl),a
        inc de
        dec l
        ld a,h
        add a,#08
        ld h,a
        djnz .line
        pop bc
        pop de
        pop hl
        ret
