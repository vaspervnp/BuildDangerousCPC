; ---------------------------------------------------------------- sound
; AY-3-8912 sound effects, stepped once per game loop (sound_update). Two voices:
;   voice 0, channel A: events
;   voice 1, channel B: small things - footsteps, jumps
; Channel C is the music's, which borrows the other two as well when they're free (music.asm).
; A new effect replaces whatever its voice was playing.
;
; An effect is a list of 6-byte steps ended by a 0:
;   db frames           ; how long the step lasts (1-255)
;   dw period           ; tone period: 62500/period Hz; 0 = no tone
;   db slide            ; signed, added to the period every frame after the first
;   db noise            ; noise period 1 (hiss) - 31 (rumble); 0 = no noise
;   db volume           ; low nibble: volume 0-15; high nibble: frames per volume step down
;                       ; (0 = steady)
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

; In: HL = effect. sfx_play on voice 0, sfx_play_b on voice 1. Preserves all but AF.
sfx_play:
        push de
        ld de,snd_voice0
        jr sfx_start
sfx_play_b:
        push de
        ld de,snd_voice1
sfx_start:
        ex de,hl
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ld (hl),0               ; V_FRAMES 0: the first step loads on the next update
        dec hl
        dec hl
        ex de,hl
        pop de
        ret

; Once per game loop.
sound_update:
        ld ix,snd_voice0
        call voice_tick
        ld ix,snd_voice1
        call voice_tick
        call music_tick
        jp sound_write

; In: IX = voice. Trashes AF,DE,HL.
voice_tick:
        ld l,(ix+V_PTR)
        ld h,(ix+V_PTR+1)
        ld a,h
        or l
        jr z,.silent
        ld a,(ix+V_FRAMES)
        or a
        jr nz,.run
        ld a,(hl)               ; the next step
        or a
        jr z,.ended
        dec a
        ld (ix+V_FRAMES),a
        inc hl
        ld a,(hl)
        ld (ix+V_PERIOD),a
        inc hl
        ld a,(hl)
        ld (ix+V_PERIOD+1),a
        inc hl
        ld a,(hl)
        ld (ix+V_SLIDE),a
        inc hl
        ld a,(hl)
        ld (ix+V_NOISE),a
        inc hl
        ld a,(hl)
        and #0f
        ld (ix+V_VOL),a
        ld a,(hl)
        rrca
        rrca
        rrca
        rrca
        and #0f
        ld (ix+V_RATE),a
        ld (ix+V_COUNT),a
        inc hl
        ld (ix+V_PTR),l
        ld (ix+V_PTR+1),h
        ret
.run:   dec (ix+V_FRAMES)
        ld a,(ix+V_SLIDE)
        or a
        jr z,.decay
        ld e,a
        add a,a
        sbc a,a
        ld d,a                  ; DE = slide, sign-extended
        ld l,(ix+V_PERIOD)
        ld h,(ix+V_PERIOD+1)
        add hl,de
        ld a,h
        and #0f                 ; 12-bit period
        ld (ix+V_PERIOD+1),a
        ld (ix+V_PERIOD),l
.decay: ld a,(ix+V_RATE)
        or a
        ret z
        dec (ix+V_COUNT)
        ret nz
        ld (ix+V_COUNT),a
        ld a,(ix+V_VOL)
        or a
        ret z
        dec (ix+V_VOL)
        ret
.ended: ld (ix+V_PTR),a
        ld (ix+V_PTR+1),a
.silent:
        xor a
        ld (ix+V_VOL),a
        ld (ix+V_NOISE),a
        ld (ix+V_PERIOD),a
        ld (ix+V_PERIOD+1),a
        ret

; ---------------------------------------------------------------- effects
; Notes as periods: C3 477  G3 319  C4 239  E4 189  G4 159  A4 142  C5 119  E5 95
; G5 80  C6 60  E6 47  G6 40

; voice 1
sfx_step:       db 2 : dw 0 : db 0, 3, #16
                db 0
sfx_hum:        db 3 : dw 900 : db 0, 0, #06
                db 0
sfx_jump:       db 8 : dw 300 : db -28, 0, #1c  ; boing
                db 0
sfx_gasp:       db 45 : dw 0 : db 0, 12, #06    ; in it goes
                db 12 : dw 0 : db 0, 6, #0b
                db 0
