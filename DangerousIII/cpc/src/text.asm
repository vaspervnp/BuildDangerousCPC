; ---------------------------------------------------------------- text
; Font glyphs are stored as Mode 1 tiles drawn in pen 3, so printing in pen P is
; just AND-ing each byte with that pen's mask. Strings are glyph indices ending in #ff,
; generated from common/assets/text/*.txt, packed (convert.py pack_text): a code from TEXT_GLYPHS
; up stands for two others, in text_pairs, and they may be pairs too. One address per
; language and per sixteen strings; the rest are found by counting #ffs.

PEN1_MASK       equ #f0
PEN2_MASK       equ #0f
PEN3_MASK       equ #ff

LANG_EN         equ 0
LANG_GR         equ 1

; In: A = STR_* id. Out: HL = string in the current language, unpacked into text_buf: good
; until the next one. Trashes AF,DE.
get_string:
        ld hl,text_buf
; In: also HL = where to unpack it (TEXT_MAX+1 bytes). Out: HL the same.
unpack_string:
        push bc
        push hl
        ld hl,text              ; everybody's, or the universe's own
        cp TEXT_UNI
        jr c,.whose
        ld hl,(UNI_ADDR+UH_TEXT)
        sub TEXT_UNI
.whose: ld c,a
        push hl
        ld de,4
        add hl,de
        ld e,(hl)               ; its pairs
        inc hl
        ld d,(hl)
        ld (text_pairs_at),de
        pop hl
        ld a,(lang)
        or a
        jr z,.lang
        inc hl
        inc hl
.lang:  ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ld a,c
        and #f0                 ; its sixteen: an address each
        rrca
        rrca
        rrca
        ld e,a
        ld d,0
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl
        ld a,c
        and 15
        jr z,.found
        ld e,a
        ld a,#ff
.skip:  ld bc,0                 ; past the next #ff
        cpir
        dec e
        jr nz,.skip
.found: pop de
        push de
.code:  ld a,(hl)
        inc hl
        cp #ff
        jr z,.end
        call unpack_code
        jr .code
.end:   ld (de),a
        pop hl
        pop bc
        ret

; In: A = a glyph or a pair, DE = where to. Out: DE past it. Preserves BC,HL.
unpack_code:
        cp TEXT_GLYPHS
        jr nc,.pair
        ld (de),a
        inc de
        ret
.pair:  push hl
        sub TEXT_GLYPHS
        push de
        ld l,a
        ld h,0
        add hl,hl
        ld de,(text_pairs_at)
        add hl,de
        pop de
        ld a,(hl)
        inc hl
        call unpack_code
        ld a,(hl)
        pop hl
        jr unpack_code

; In: HL = string, D=row, E=col, C = pen mask. Out: E past the text. Trashes AF,HL.
print_str:
        ld a,(hl)
        cp #ff
        ret z
        call print_char
        inc hl
        inc e
        jr print_str

; In: HL = string, D = row, C = pen mask. Centres it on the row.
print_centered:
        push hl
        ld e,0
.len:   ld a,(hl)
        cp #ff
        jr z,.got
        inc hl
        inc e
        jr .len
.got:   ld a,MAP_W
        sub e
        srl a
        ld e,a
        pop hl
        jr print_str

; In: HL = 0-999, D = row, E = col, C = pen mask. Three figures, no zeros in front. Out: E past
; them. Trashes AF,B,HL.
print_number:
        xor a
        ld (bcd_lead),a         ; anything printed yet?
        ld a,100
        call .digit
        ld a,10
        call .digit
        ld a,l
        add a,GLYPH_0
        jr .put
.digit: push de
        ld e,a
        ld d,0
        ld b,-1
        or a
.times: inc b
        sbc hl,de
        jr nc,.times
        add hl,de
        pop de
        ld a,(bcd_lead)
        or b
        ld (bcd_lead),a
        ld a,0                  ; (glyph 0 is a space)
        jr z,.put
        ld a,b
        add a,GLYPH_0
.put:   call print_char
        inc e
        ret

; Print B BCD bytes from HL (most significant first) as 2*B digits at D,E in pen mask C.
; print_bcd blanks leading zeros (the last digit always shows); print_bcd_zeros keeps them.
; Out: E past the digits. Trashes AF,B,HL.
print_bcd_zeros:
        xor a
        jr print_bcd.go
print_bcd:
        ld a,1
.go:    ld (bcd_lead),a
.byte:  ld a,(hl)
        rrca
        rrca
        rrca
        rrca
        call .digit
        ld a,b
        dec a
        jr nz,.lo
        ld (bcd_lead),a         ; last byte: its low digit always shows
.lo:    ld a,(hl)
        call .digit
        inc hl
        djnz .byte
        ret
.digit: and #0f
        jr nz,.show
        ld a,(bcd_lead)
        or a
        jr z,.show              ; A is 0 again below: digit zero
        xor a                   ; glyph 0 is a space
        jr .put
.show:  push af
        xor a
        ld (bcd_lead),a
        pop af
        and #0f
        add a,GLYPH_0
.put:   call print_char
        inc e
        ret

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
