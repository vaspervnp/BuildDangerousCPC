; ---------------------------------------------------------------- sound
; AY-3-8912 sound effects, stepped fifty times a second by the interrupt (sound_irq), however long the
; game takes over a frame. Two voices:
;   voice 0, channel A: events
;   voice 1, channel B: small things - footsteps, jumps
; Channel C is the music's, which borrows the other two as well when they're free (music.asm).
; A new effect replaces whatever its voice was playing.
;
; An effect: see ../common/sound/voices.asm.
;
; The PSG is reached through the PPI, like the keyboard: register number on port A,
; "select" on port C, then the value on port A, "write" on port C. Register 7 keeps
; bit 6 clear so PSG port A stays an input for the keyboard.

V_PTR           equ 0           ; dw next step, 0 = silent
V_FRAMES        equ 2           ; frames left in this step
V_PERIOD        equ 3           ; dw
V_SLIDE         equ 5
V_NOISE         equ 6
V_VOL           equ 7
V_RATE          equ 8
V_COUNT         equ 9
V_SIZE          equ 10

SND_MIXER_OFF   equ %00111111   ; every tone and noise off, PSG port A input

IRQ_FRAME       equ 6           ; interrupts to a frame

; The interrupt, 300 times a second: the one that comes just after the vertical sync has begun does the
; sound, when wait_vbl has already seen it (this takes longer than the sync does). If something kept it
; waiting until the sync was over, it's the sixth since the last. The alternate registers are its own.
sound_irq:
        ex af,af'
        exx
        ld hl,irq_count
        ld b,#f5                ; PPI port B: bit 0 is the sync
        in a,(c)
        rra
        jr c,.frame
        dec (hl)
        jr nz,.done
.frame: ld (hl),IRQ_FRAME
        push ix
        push iy
        call sound_update
        pop iy
        pop ix
.done:  exx
        ex af,af'
        ei
        ret

sound_init:
        ld hl,snd_voice0
        ld b,3*V_SIZE
.clear: ld (hl),0
        inc hl
        djnz .clear
        ; fall through: write the silent state

; Write the voices to the PSG. Trashes AF,BC,DE,HL.
sound_write:
        ld hl,(snd_voice0+V_PERIOD)
        xor a
        ld c,l
        call psg_write
        ld a,1
        ld c,h
        call psg_write
        ld hl,(snd_voice1+V_PERIOD)
        ld a,2
        ld c,l
        call psg_write
        ld a,3
        ld c,h
        call psg_write
        ld hl,(snd_voice2+V_PERIOD)
        ld a,4
        ld c,l
        call psg_write
        ld a,5
        ld c,h
        call psg_write
        ld a,(snd_voice0+V_NOISE)       ; one noise generator: voice 0 has it first
        or a
        jr nz,.noise
        ld a,(snd_voice1+V_NOISE)
.noise: ld c,a
        ld a,6
        call psg_write
        ld e,SND_MIXER_OFF
        ld hl,snd_voice0+V_PERIOD
        ld d,%00001001                  ; channel A: tone bit 0, noise bit 3
        call .mix
        ld hl,snd_voice1+V_PERIOD
        ld d,%00010010                  ; channel B: tone bit 1, noise bit 4
        call .mix
        ld hl,snd_voice2+V_PERIOD
        ld d,%00000100                  ; channel C: tone bit 2
        call .mix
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
        jp psg_write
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

; In: A = register, C = value. Trashes AF,B.
psg_write:
        ld b,#f4
        out (c),a
        ld b,#f6
        ld a,#c0                ; select register
        out (c),a
        xor a                   ; inactive
        out (c),a
        ld b,#f4
        out (c),c
        ld b,#f6
        ld a,#80                ; write
        out (c),a
        xor a
        out (c),a
        ret

        include "../common/sound/voices.asm"
        include "../common/sound/effects.asm"
