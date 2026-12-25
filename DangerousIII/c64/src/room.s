; ---------------------------------------------------------------- what the rules do most of
; By hand, in place of ../common/rules/room.asm's and text.asm's.

; In: D=row, E=col. Out: HL = &room_map[row][col].
;@ map_addr uses d,e
map_addr
        ldx zd
        lda map_lo,x
        ora ze
        clc
        adc #<room_map
        sta zl
        lda map_hi,x
        adc #>room_map
        sta zh
        rts
map_lo  .byte <(range(256)*32)
map_hi  .byte (>(range(256)*32))&31

; In: D=row, E=col. Out: A = tile flags. Anything outside the play area is solid. Keeps every register but A.
;@ flags_at uses d,e
flags_at
        lda ze
        cmp #32
        bcs _solid
        lda zd
        cmp #2
        bcc _solid
        cmp #24
        bcs _solid
        tax
        lda map_lo,x
        clc
        adc #<room_map
        sta q1
        lda map_hi,x
        adc #>room_map
        sta q1+1
        ldy ze
        lda (q1),y
        and #$7f
        tax
        lda tile_flags,x
        rts
_solid  lda #1
        rts

; Two cells side by side. Out: B = flags(col), A = flags(col+1).
;@ flags_pair uses d,e
flags_pair
        jsr flags_at
        sta zb
        inc ze
        jsr flags_at
        dec ze
        cmp #0
        rts

; Two cells stacked. Out: A = flags(row,col) | flags(row+1,col). Trashes B.
;@ flags_col uses d,e gives z
flags_col
        jsr flags_at
        sta zb
        inc zd
        jsr flags_at
        dec zd
        ora zb
        rts

; Strings: see ../common/rules/text.asm. In: A = STR_* id. Out: HL = string in the current language, unpacked into
; text_buf. unpack_string: In: also HL = where to unpack it. Keeps BC, and HL.
;@ get_string uses a
;@ unpack_string uses a,h,l
get_string
        ldx #<text_buf
        stx zl
        ldx #>text_buf
        stx zh
unpack_string
        ldx #<text              ; everybody's, or the universe's own
        ldy #>text
        cmp #TEXT_UNI
        bcc _whose
        ldx UNI_ADDR+UH_TEXT
        ldy UNI_ADDR+UH_TEXT+1
        sbc #TEXT_UNI
_whose  stx q1
        sty q1+1
        sta t0
        ldy #4                  ; its pairs
        lda (q1),y
        sta text_pairs_at
        iny
        lda (q1),y
        sta text_pairs_at+1
        lda lang
        asl a
        tay
        lda (q1),y
        sta q2
        iny
        lda (q1),y
        sta q2+1
        lda t0                  ; its sixteen: an address each
        lsr a
        lsr a
        lsr a
        and #$1e
        tay
        lda (q2),y
        sta q1
        iny
        lda (q2),y
        sta q1+1
        ldy #0
        lda t0
        and #15
        beq _found
        tax
_skip   lda (q1),y              ; past the next $ff
        iny
        bne _s
        inc q1+1
_s      cmp #$ff
        bne _skip
        dex
        bne _skip
_found  tya
        clc
        adc q1
        sta q1
        bcc _p
        inc q1+1
_p      ldy #0
        sty t1                  ; where in the string it's being put
_code   ldy #0
        lda (q1),y
        inc q1
        bne _c
        inc q1+1
_c      cmp #$ff
        beq _end
        jsr _put
        jmp _code
_end    ldy t1
        sta (zl),y
        rts
_put    cmp #TEXT_GLYPHS
        bcs _pair
        ldy t1
        sta (zl),y
        inc t1
        rts
_pair   sbc #TEXT_GLYPHS
        ldx text_pairs_at+1
        asl a
        bcc _low
        inx
_low    clc
        adc text_pairs_at
        sta q2
        txa
        adc #0
        sta q2+1
        ldy #1
        lda (q2),y
        pha
        dey
        lda (q2),y
        jsr _put
        pla
        jmp _put
