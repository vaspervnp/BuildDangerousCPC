; ---------------------------------------------------------------- sound
; The interrupt steps the voices (../common/sound/voices.asm: two for effects, one for the tune, which has the
; others too when they're free) and puts them on what there is:
;   128K  the sound chip, a CPC's but for its clock, which is 1.7734 times as fast
;   48K   the beeper: for a few thousandths of a second each frame, whichever voice matters most. An effect,
;         if there is one, or else GP Weird. The louder it is, the longer it goes on.

V_PTR           equ 0           ; dw next step, 0 = silent
V_FRAMES        equ 2           ; frames left in this step
V_PERIOD        equ 3           ; dw
V_SLIDE         equ 5
V_NOISE         equ 6
V_VOL           equ 7
V_RATE          equ 8
V_COUNT         equ 9
V_SIZE          equ 10

SND_MIXER_OFF   equ %00111111
PSG_SELECT      equ #fffd
PSG_DATA        equ #bffd

BEEP_LENGTH     equ 28              ; 28 T each, for every step of the volume
BEEP_LOWEST     equ 150             ; half a wave, in the same: any longer and it goes up an octave

; Interrupts: IM 2, with a table that's all the same byte.
irq_init:
        ld hl,IRQ_TABLE
        ld de,IRQ_TABLE+1
        ld bc,256
        ld (hl),IRQ_JUMP >> 8
        ldir
        ld a,#c3
        ld (IRQ_JUMP),a
        ld hl,sound_irq
        ld (IRQ_JUMP+1),hl
        ld a,IRQ_TABLE >> 8
        ld i,a
        im 2
        ret

sound_irq:
        push af
        push bc
        push de
        push hl
        ld a,1
        ld (frame_new),a
        ld a,(irq_quiet)            ; (travel.asm has a note of its own)
        or a
        jr nz,.done
        push ix
        push iy
        call sound_update
        pop iy
        pop ix
.done:  pop hl
        pop de
        pop bc
        pop af
        ei
        ret

sound_init:
        ld hl,snd_voice0
        ld b,3*V_SIZE
.clear: ld (hl),0
        inc hl
        djnz .clear
        ; fall through: write the silent state

; The voices, to be heard. Trashes AF,BC,DE,HL.
sound_write:
        ld a,(media)
        or a                        ; MEDIA_TAPE: a 48K
        jp nz,beep
        ld hl,(snd_voice0+V_PERIOD)
        xor a
        call psg_write.period
        ld hl,(snd_voice1+V_PERIOD)
        ld a,2
        call psg_write.period
        ld hl,(snd_voice2+V_PERIOD)
        ld a,4
        call psg_write.period
        ld a,(snd_voice0+V_NOISE)       ; one noise generator: voice 0 has it first
        or a
        jr nz,.noise
        ld a,(snd_voice1+V_NOISE)
.noise: ld c,a                          ; * 1.75
        srl a
        ld b,a
        srl a
        add a,b
        add a,c
        cp 32
        jr c,.rumble
        ld a,31
.rumble:
        ld c,a
        ld a,6
        call psg_write
        ld e,SND_MIXER_OFF
        ld hl,snd_voice0+V_PERIOD
        ld d,%00001001                  ; channel A: tone bit 0, noise bit 3
        call psg_write.mix
        ld hl,snd_voice1+V_PERIOD
        ld d,%00010010                  ; channel B: tone bit 1, noise bit 4
        call psg_write.mix
        ld hl,snd_voice2+V_PERIOD
        ld d,%00000100                  ; channel C: tone bit 2
        call psg_write.mix
        ld a,7
        ld c,e
        call psg_write
        ld a,(snd_voice0+V_VOL)
        ld c,a
        ld a,8
        call psg_write
        ld a,(snd_voice1+V_VOL)
        ld c,a
        ld a,9
        call psg_write
        ld a,(snd_voice2+V_VOL)
        ld c,a
        ld a,10
        ; fall through

; In: A = register, C = value. Trashes AF,B.
psg_write:
        push bc
        ld bc,PSG_SELECT
        out (c),a
        pop bc
        ld a,c
        push bc
        ld bc,PSG_DATA
        out (c),a
        pop bc
        ret

; In: HL = period, in a CPC's units (0: none); A = its first register. * 1 + 1/2 + 1/4 + 1/64 + 1/128. Trashes AF,BC,DE,HL.
.period:
        push af
        ld a,h
        or l
        jr z,.fits
        ld d,h
        ld e,l
        srl d
        rr e
        add hl,de
        srl d
        rr e
        add hl,de
        repeat 4
        srl d
        rr e
        rend
        add hl,de
        srl d
        rr e
        add hl,de
        inc hl                      ; (what all those halves have lost)
        inc hl
        ld a,h
        cp #10
        jr c,.fits
        ld hl,#0fff
.fits:  pop af
        ld c,l
        call psg_write
        inc a
        ld c,h
        jr psg_write

; In: HL = voice+V_PERIOD, D = its tone and noise bits, E = mixer. Clears the bits in use.
.mix:   ld a,(hl)
        inc hl
        or (hl)
        jr z,.notone
        ld a,d
        and %00000111
        cpl
        and e
        ld e,a
.notone:
        inc hl
        inc hl                          ; V_NOISE
        ld a,(hl)
        or a
        ret z
        ld a,d
        and %00111000
        cpl
        and e
        ld e,a
        ret

; The beeper. Trashes AF,BC,DE,HL.
beep:
        ld hl,snd_voice0+V_PTR+1    ; an effect, if it's making any noise
        ld a,(hl)
        or a
        jr z,.second
        ld a,(snd_voice0+V_VOL)
        ld hl,snd_voice0+V_PERIOD
        or a
        jr nz,.this
.second:
        ld a,(snd_voice1+V_PTR+1)
        or a
        jr z,.tune
        ld a,(snd_voice1+V_VOL)
        ld hl,snd_voice1+V_PERIOD
        or a
        jr nz,.this
.tune:  ld a,(snd_voice2+V_VOL)
        ld hl,snd_voice2+V_PERIOD
        or a
        ret z
.this:  ld b,a                      ; DE = how long, by how loud
        push hl
        ld hl,0
        ld de,BEEP_LENGTH
.long:  add hl,de
        djnz .long
        ex de,hl
        pop hl
        ld c,(hl)
        inc hl
        ld b,(hl)                   ; BC = period
        inc hl
        inc hl
        ld a,(hl)                   ; V_NOISE
        or a
        jr nz,.noise
        ld h,b
        ld l,c
        ld a,h
        or l
        ret z
.octave:
        ld a,h                      ; not so low that there'd be nothing of it
        or a
        jr nz,.up
        ld a,l
        cp BEEP_LOWEST
        jr c,.high
.up:    srl h
        rr l
        jr .octave
.high:  ex de,hl                    ; HL = how long, E = half a wave: a whole number of whole ones
        ld d,0
        ld c,0
        or a
.waves: inc c
        sbc hl,de
        jr nc,.waves
        inc c
        res 0,c
        ld a,(border)
.half:  xor #10
        out (#fe),a
        ld b,e
.wait:  nop                         ; 28 T a time
        nop
        ld l,0
        djnz .wait
        dec c
        jr nz,.half
        ret

; Bits out of the ROM, which are as good as any. In: A = how rough (1 to 31), DE = how long.
.noise: add a,a
        ld c,a
        ld hl,(beep_noise)
        ld a,h
        and #1f
        ld h,a
        ex de,hl                    ; DE = the ROM, HL = how long
.bit:   ld a,(de)
        inc de
        and #10
        ld b,a
        ld a,(border)
        or b
        out (#fe),a
        ld b,c
.hold:  djnz .hold
        ld a,l                      ; (that was about half as many)
        sub c
        ld l,a
        jr nc,.bit
        dec h
        bit 7,h
        jr z,.bit
        ld (beep_noise),de
        ld a,(border)
        out (#fe),a
        ret

        include "../common/sound/voices.asm"
        include "../common/sound/effects.asm"
