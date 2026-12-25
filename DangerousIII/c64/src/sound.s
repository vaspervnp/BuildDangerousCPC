; ---------------------------------------------------------------- sound
; The interrupt steps the voices (../common/sound/voices.asm: two for effects, one for the tune, which has the others too
; when they're free), in a CPC's units, and this gives them to the SID: a voice each.
;   voice 1     effects, or a bass
;   voice 2     small effects, or the chords
;   voice 3     GP Weird
; A SID's volumes are its envelopes': each step of a voice's volume is where its envelope stays, and that can only go down. To
; go up, the note starts again.

V_PTR   = 0                     ; dw next step, 0 = silent
V_FRAMES = 2                    ; frames left in this step
V_PERIOD = 3                    ; dw
V_SLIDE = 5
V_NOISE = 6
V_VOL   = 7
V_RATE  = 8
V_COUNT = 9
V_SIZE  = 10

SID     = $d400
WAVE_TONE = $40                 ; a pulse
WAVE_BASS = $20                 ; a saw
WAVE_NOISE = $80

;@ sound_init
sound_init
        ldx #3*V_SIZE-1
        lda #0
_clear  sta snd_voice0,x
        dex
        bpl _clear
        ldx #24
_sid    sta SID,x
        dex
        bpl _sid
        ldx #2
_vol    sta sid_vol,x
        dex
        bpl _vol
        lda #15
        sta SID+24
        ; fall through

; The voices, to be heard.
;@ sound_write
sound_write
        ldx #0                  ; the voice,
        ldy #0                  ; and the SID's
        jsr sid_voice
        ldx #V_SIZE
        ldy #7
        jsr sid_voice
        ldx #2*V_SIZE
        ldy #14
        ; fall through

; In: X = the voice's place in snd_voice0, Y = its registers' in the SID. i1 = its number.
sid_voice
        tya
        lsr a
        lsr a
        lsr a
        sta i1                  ; 0, 0, 1: no: 7 / 8 = 0
        cpy #7
        bne _n
        inc i1
_n      cpy #14
        bne _m
        inc i1
_m      lda snd_voice0+V_VOL,x
        bne _on
        ldx i1                  ; let it go
        sta sid_vol,x
        lda sid_wave,x
        and #$fe
        sta sid_wave,x
        sta SID+4,y
        rts
_on     lda snd_voice0+V_NOISE,x
        beq _tone
        lda #31                 ; the rougher, the slower
        sec
        sbc snd_voice0+V_NOISE,x
        asl a
        asl a
        asl a
        ora #4
        sta SID+1,y
        lda #WAVE_NOISE
        bne _wave
_tone   lda snd_voice0+V_PERIOD+1,x
        ora snd_voice0+V_PERIOD,x
        bne _pitch
        ldx i1                  ; neither: a silence
        lda sid_wave,x
        and #$fe
        sta sid_wave,x
        sta SID+4,y
        lda #0
        sta sid_vol,x
        rts
_pitch  jsr sid_pitch
        lda i1
        beq _first
        cmp #2
        beq _her
        lda snd_voice0+V_PTR+1,x
        bne _square
        lda #3                  ; chords: thin
        bne _width
_her    lda mus_wobble
        and #1
        clc
        adc #5
        bne _width
_first  lda snd_voice0+V_PTR+1,x
        bne _square
        lda #WAVE_BASS
        bne _wave
_square lda #8
_width  sta SID+3,y
        lda #WAVE_TONE
_wave   sta i1+1
        lda snd_voice0+V_VOL,x
        tax
        lda sid_level,x
        ldx i1
        cmp sid_vol,x
        beq _same
        bcc _set                ; softer: that's only where it stays
        pha                     ; louder: again
        lda sid_wave,x
        and #$fe
        sta SID+4,y
        pla
_set    sta sid_vol,x
        asl a
        asl a
        asl a
        asl a
        sta SID+6,y
        lda #0
        cpx #2
        bne _ad
        lda #$28                ; (she takes a moment)
_ad     sta SID+5,y
_same   lda i1+1
        ora #1
        sta sid_wave,x
        sta SID+4,y
        rts

sid_level .byte 0, 1, 1, 2, 2, 3, 4, 5, 6, 7, 8, 10, 11, 13, 14, 15

; A CPC's period to the SID's: 1064250 over it. In: X, Y as above. Keeps them.
sid_pitch
        lda snd_voice0+V_PERIOD,x
        sta i2
        lda snd_voice0+V_PERIOD+1,x
        sta i2+1
        stx i1+1
        ldx #5                  ; how many times it has to be halved in the end
        lda i2+1
        beq _short
_down   lsr i2+1                ; until it's one byte
        ror i2
        inx
        lda i2+1
        bne _down
_short  lda i2
_up     bmi _is                 ; with its top bit set
        dex
        asl a
        bne _up
_is     sta i2
        and #$7f
        stx i2+1
        tax
        lda recip_lo,x
        sta i2
        lda recip_hi,x
        ldx i2+1                ; the table's are 8 times 1/4 of it: 3 halvings if it was 128 to 255
        dex
        dex
        dex
        beq _put
        bmi _more
_half   lsr a
        ror i2
        dex
        bne _half
        beq _put
_more   asl i2
        rol a
        bcs _top
        inx
        bne _more
        beq _put
_top    lda #$ff
_put    sta SID+1,y
        lda i2
        sta SID,y
        ldx i1+1
        rts
; 1064250 * 4 / (128 to 255)
recip_lo .byte <((4*1064250)/(128+range(128)))
recip_hi .byte >((4*1064250)/(128+range(128)))
