; Einar Saukas's ZX0 (v2), unpacked. In: HL = packed, DE = where to. Trashes everything.
;@ unpack uses h,l,d,e
zoff    = q2
zbits   = t0
zlen    = q3                    ; how many
zfrom   = q4
unpack  lda #$ff                ; the first "last offset": 1
        sta zoff
        sta zoff+1
        lda #$80
        sta zbits
        ldy #0
_literals
        jsr _elias
        lda zl
        sta zfrom
        lda zh
        sta zfrom+1
        jsr _copy
        lda zfrom
        sta zl
        lda zfrom+1
        sta zh
        jsr _bit
        bcs _new
        jsr _elias
_again  clc
        lda ze
        adc zoff
        sta zfrom
        lda zd
        adc zoff+1
        sta zfrom+1
        jsr _copy
        jsr _bit
        bcc _literals
_new    lda #$fe
        sta zlen
        lda #$ff
        sta zlen+1
        jsr _loop
        inc zlen
        beq _end
        lda (zl),y
        inc zl
        bne _low
        inc zh
_low    sta zoff
        lda zlen
        sec
        ror a
        sta zoff+1
        ror zoff
        php
        lda #1
        sta zlen
        sty zlen+1
        plp
        bcs _one
        jsr _back
_one    inc zlen
        bne _again
        inc zlen+1
        bne _again
_end    rts

_elias  lda #1
        sta zlen
        sty zlen+1
_loop   jsr _bit
        bcs _got
_back   jsr _bit
        rol zlen
        rol zlen+1
        jmp _loop
_got    rts

_bit    asl zbits
        bne _more
        lda (zl),y
        inc zl
        bne _r
        inc zh
_r      sec
        rol a
        sta zbits
_more   rts

; zlen bytes from zfrom to DE, both of which go past them.
_copy   ldx zlen
        beq _whole
        inc zlen+1
_whole  lda (zfrom),y
        sta (ze),y
        iny
        bne _same
        inc zfrom+1
        inc zd
_same   dex
        bne _whole
        dec zlen+1
        bne _whole
        tya
        clc
        adc zfrom
        sta zfrom
        bcc _f
        inc zfrom+1
_f      tya
        clc
        adc ze
        sta ze
        bcc _e
        inc zd
_e      ldy #0
        rts
