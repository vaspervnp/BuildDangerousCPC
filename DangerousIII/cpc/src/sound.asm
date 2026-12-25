; ---------------------------------------------------------------- sound
; AY-3-8912 sound effects, stepped fifty times a second by the interrupt (sound_irq), however long the
; game takes over a frame. Two voices:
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
sfx_open:       db 4 : dw 119 : db 0, 0, #0c    ; up it goes
                db 4 : dw 95 : db 0, 0, #0c
                db 4 : dw 80 : db 0, 0, #0c
                db 24 : dw 60 : db -1, 0, #2d
                db 0
sfx_curler:     db 3 : dw 0 : db 0, 2, #0f      ; ping: there goes one
                db 14 : dw 50 : db 6, 0, #1d
                db 0

sfx_shut:       db 5 : dw 60 : db 0, 0, #0c     ; and down again
                db 5 : dw 95 : db 0, 0, #0c
                db 20 : dw 159 : db 2, 0, #2d
                db 0
sfx_rip:        db 5 : dw 0 : db 0, 3, #0b      ; tape, coming off a roll
                db 3 : dw 0 : db 0, 5, #0d
                db 6 : dw 0 : db 0, 2, #0c
                db 2 : dw 0 : db 0, 0, #0f
                db 0
sfx_boot:       db 3 : dw 1100 : db 40, 22, #1c ; clump
                db 0
sfx_throw:      db 10 : dw 0 : db 0, 4, #1a     ; whoosh
                db 0
sfx_talk:       db 5 : dw 260 : db 6, 0, #1b    ; and another thing...
                db 5 : dw 210 : db 6, 0, #1b
                db 7 : dw 290 : db 6, 0, #1b
                db 5 : dw 200 : db 6, 0, #1b
                db 9 : dw 250 : db 8, 0, #1b
                db 0
sfx_bag:        db 7 : dw 0 : db 0, 6, #1b      ; swoosh
                db 0
sfx_thud:       db 2 : dw 0 : db 0, 12, #0f     ; lipstick, keys, a brick
                db 10 : dw 700 : db 40, 0, #1e
                db 0
sfx_thwack:     db 2 : dw 0 : db 0, 1, #0f
                db 8 : dw 150 : db -8, 0, #1d
                db 0
sfx_look:       db 22 : dw 90 : db 9, 0, #2c    ; it gets colder
                db 20 : dw 290 : db 0, 0, #2a
                db 0
sfx_no:         db 5 : dw 400 : db 0, 0, #1a
                db 0
sfx_ring:       db 4 : dw 60 : db 0, 0, #0c     ; drring, drring
                db 4 : dw 50 : db 0, 0, #0c
                db 4 : dw 60 : db 0, 0, #0c
                db 4 : dw 50 : db 0, 0, #0c
                db 4 : dw 60 : db 0, 0, #0c
                db 14 : dw 0 : db 0, 0, #00
                db 4 : dw 60 : db 0, 0, #0c
                db 4 : dw 50 : db 0, 0, #0c
                db 4 : dw 60 : db 0, 0, #0c
                db 4 : dw 50 : db 0, 0, #0c
                db 4 : dw 60 : db 0, 0, #0c
                db 0
sfx_hangup:     db 2 : dw 0 : db 0, 3, #0e
                db 5 : dw 0 : db 0, 0, #00
                db 14 : dw 140 : db 0, 0, #0a
                db 0
sfx_door:       db 14 : dw 400 : db -24, 0, #0c ; whoop
                db 0
sfx_power:      db 3 : dw 0 : db 0, 2, #0f      ; clunk, and a sag
                db 30 : dw 200 : db 12, 0, #3b
                db 0
sfx_light:      db 3 : dw 0 : db 0, 2, #0e
                db 6 : dw 80 : db 0, 0, #1a
                db 0
sfx_glove:      db 60 : dw 800 : db -6, 0, #0c  ; it's gathering
                db 60 : dw 440 : db -3, 0, #0d
                db 0
sfx_snap:       db 2 : dw 0 : db 0, 1, #0f      ; click
                db 4 : dw 0 : db 0, 0, #00
                db 50 : dw 900 : db 10, 20, #4f
                db 0
sfx_back:       db 40 : dw 900 : db -20, 0, #0d ; everything, the wrong way round
                db 40 : dw 700 : db -16, 0, #0c
                db 0
sfx_hit:        db 4 : dw 0 : db 0, 31, #0f     ; boom, and it goes on
                db 40 : dw 1400 : db 20, 28, #3f
                db 0
sfx_flat:       db 30 : dw 120 : db 3, 0, #0d   ; oh dear
                db 30 : dw 210 : db 5, 0, #1c
                db 0
sfx_shutter:    db 2 : dw 0 : db 0, 3, #0f      ; click
                db 14 : dw 0 : db 0, 0, #00
                db 3 : dw 0 : db 0, 5, #0e      ; and wind on
                db 0
sfx_high_c:     db 75 : dw 60 : db 0, 0, #0d    ; and hold
                db 30 : dw 60 : db 0, 0, #2d
                db 0
sfx_glass:      db 5 : dw 0 : db 0, 1, #0f      ; the windows, and the chandelier
                db 8 : dw 40 : db 9, 3, #0e
                db 40 : dw 0 : db 0, 5, #3f
                db 0
sfx_crowd:      db 100 : dw 0 : db 0, 6, #0c    ; ninety people
                db 100 : dw 0 : db 0, 9, #7d
                db 0
sfx_over:       db 14 : dw 319 : db 1, 0, #0c   ; wah, wah, wah, wahhh
                db 3 : dw 0 : db 0, 0, #00
                db 14 : dw 338 : db 1, 0, #0c
                db 3 : dw 0 : db 0, 0, #00
                db 14 : dw 358 : db 1, 0, #0c
                db 3 : dw 0 : db 0, 0, #00
                db 50 : dw 379 : db 2, 0, #4d
                db 0

; A syllable of Mrs Eternia, at some pitch or other: built in snd_babble. Trashes AF,DE,HL.
sfx_babble:
        call rand
        and 7
        add a,a
        ld e,a
        ld d,0
        ld hl,babble_pitches
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld hl,snd_babble
        ld (hl),4
        inc hl
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ld (hl),6                       ; it sags
        inc hl
        ld (hl),0
        inc hl
        ld (hl),#1a
        inc hl
        ld (hl),0
        ld hl,snd_babble
        jp sfx_play_b
babble_pitches: dw 120, 100, 140, 110, 160, 93, 130, 150

; traps, by kind, roughly following each vignette's beats
sfx_zap:        db 3 : dw 40 : db 0, 1, #0f     ; buzz...
                db 3 : dw 70 : db 0, 0, #0e
                db 3 : dw 40 : db 0, 1, #0f
                db 3 : dw 70 : db 0, 0, #0e
                db 3 : dw 40 : db 0, 1, #0f
                db 3 : dw 70 : db 0, 0, #0e
                db 3 : dw 40 : db 0, 1, #0f
                db 24 : dw 0 : db 0, 2, #2c     ; ...crackle
                db 0
sfx_bite:       db 3 : dw 0 : db 0, 6, #0f      ; snap
                db 5 : dw 0 : db 0, 0, #00
                db 3 : dw 0 : db 0, 6, #0f      ; snap
                db 5 : dw 0 : db 0, 0, #00
                db 3 : dw 0 : db 0, 6, #0f      ; snap
                db 6 : dw 0 : db 0, 0, #00
                db 14 : dw 45 : db 3, 0, #2e    ; yelp
                db 0
sfx_drown:      db 14 : dw 0 : db 0, 5, #2f     ; splash
                db 2 : dw 120 : db -12, 0, #0b  ; bubbles
                db 4 : dw 0 : db 0, 0, #00
                db 2 : dw 90 : db -9, 0, #0a
                db 3 : dw 0 : db 0, 0, #00
                db 2 : dw 150 : db -12, 0, #0b
                db 5 : dw 0 : db 0, 0, #00
                db 2 : dw 100 : db -10, 0, #0a
                db 3 : dw 0 : db 0, 0, #00
                db 2 : dw 130 : db -12, 0, #0a
                db 18 : dw 380 : db 8, 0, #2c   ; glug
                db 0
sfx_head:       db 2 : dw 0 : db 0, 3, #0f      ; clonk
                db 16 : dw 160 : db 14, 0, #1f  ; bonnng
                db 6 : dw 0 : db 0, 0, #00
                db 4 : dw 45 : db 0, 0, #09     ; tweet tweet
                db 4 : dw 0 : db 0, 0, #00
                db 4 : dw 40 : db 0, 0, #09
                db 4 : dw 0 : db 0, 0, #00
                db 4 : dw 45 : db 0, 0, #09
                db 4 : dw 0 : db 0, 0, #00
                db 4 : dw 40 : db 0, 0, #09
                db 0
sfx_cut:        db 10 : dw 0 : db 0, 12, #08    ; doors rush in
                db 3 : dw 0 : db 0, 1, #0f      ; slam
                db 24 : dw 70 : db 0, 0, #2d    ; clanng
                db 0
sfx_impale:     db 6 : dw 0 : db 0, 4, #0b      ; pfff
                db 4 : dw 0 : db 0, 0, #00
                db 20 : dw 300 : db -13, 0, #1f ; boinng up
                db 0
sfx_squash:     db 18 : dw 0 : db 0, 31, #0c    ; walls rumble in
                db 6 : dw 0 : db 0, 20, #0f     ; crunch
                db 10 : dw 0 : db 0, 0, #00
                db 14 : dw 260 : db -16, 0, #1d ; spring back
                db 0
sfx_fire:       db 30 : dw 0 : db 0, 28, #2f    ; whoomp
                db 2 : dw 0 : db 0, 4, #09      ; crackles
                db 4 : dw 0 : db 0, 0, #00
                db 2 : dw 0 : db 0, 6, #08
                db 3 : dw 0 : db 0, 0, #00
                db 2 : dw 0 : db 0, 4, #09
                db 5 : dw 0 : db 0, 0, #00
                db 2 : dw 0 : db 0, 5, #08
                db 0
sfx_ice:        db 3 : dw 40 : db 0, 0, #0b     ; frost shimmer
                db 3 : dw 50 : db 0, 0, #0a
                db 3 : dw 36 : db 0, 0, #0b
                db 3 : dw 45 : db 0, 0, #0a
                db 3 : dw 33 : db 0, 0, #0b
                db 14 : dw 0 : db 0, 0, #00
                db 4 : dw 0 : db 0, 2, #0f      ; crack
                db 3 : dw 0 : db 0, 0, #00
                db 10 : dw 0 : db 0, 3, #1e     ; shatter
                db 2 : dw 30 : db 0, 0, #0a     ; tinkle
                db 2 : dw 38 : db 0, 0, #09
                db 2 : dw 27 : db 0, 0, #08
                db 0
sfx_poison:     db 6 : dw 200 : db 0, 0, #0b    ; wobble
                db 6 : dw 240 : db 0, 0, #0b
                db 6 : dw 200 : db 0, 0, #0b
                db 6 : dw 240 : db 0, 0, #0b
                db 36 : dw 160 : db 6, 0, #3c   ; deflate
                db 0
sfx_suck:       db 30 : dw 400 : db -11, 6, #0c ; vacuum winds up
                db 3 : dw 0 : db 0, 1, #0f      ; thwop
                db 20 : dw 0 : db 0, 0, #00
                db 24 : dw 40 : db 3, 0, #3c    ; falling whistle
                db 6 : dw 0 : db 0, 25, #1f     ; thud
                db 0
sfx_catapult:   db 6 : dw 500 : db 0, 0, #09    ; creak
                db 8 : dw 300 : db -30, 0, #0f  ; sproing
                db 30 : dw 30 : db 2, 0, #3c    ; up... and down
                db 12 : dw 0 : db 0, 20, #1f    ; crash
                db 0

; In: A = kind of trap (HAZARD_TYPES in convert.py). Trashes AF,DE,HL.
sfx_trap:
        add a,a
        ld l,a
        ld h,0
        ld de,trap_sfx
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        jp sfx_play

trap_sfx:
        dw sfx_zap, sfx_bite, sfx_drown, sfx_head, sfx_cut, sfx_impale, sfx_squash
        dw sfx_fire, sfx_ice, sfx_poison, sfx_suck, sfx_catapult, sfx_no, sfx_open, sfx_open
