; ---------------------------------------------------------------- voices
; What plays the sound effects, fifty times a second, on whatever the machine has: its sound_write puts the
; voices' period, noise and volume (V_*) where they can be heard. In the units of a CPC's sound chip.
;
; An effect is a list of 6-byte steps ended by a 0:
;   db frames           ; how long the step lasts (1-255)
;   dw period           ; tone period: 62500/period Hz; 0 = no tone
;   db slide            ; signed, added to the period every frame after the first
;   db noise            ; noise period 1 (hiss) - 31 (rumble); 0 = no noise
;   db volume           ; low nibble: volume 0-15; high nibble: frames per volume step down
;                       ; (0 = steady)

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
        di                      ; (not half of it)
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ld (hl),0               ; V_FRAMES 0: the first step loads on the next update
        ei
        dec hl
        dec hl
        ex de,hl
        pop de
        ret

; Once a frame: sound_irq. Trashes everything.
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
