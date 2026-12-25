; ---------------------------------------------------------------- music
; The tune (common/assets/music.txt, by music.py) on channel C, where nothing else is: that's GP
; Weird singing (panel.asm moves her mouth to it, by mus_pitch and mus_len). A bass on A and chords on
; B, one note of three a frame, whenever the sound effects of those channels (sound.asm's voices)
; have nothing to play. In the last of her breath she wobbles, and hurries (rules/breath.asm). She
; stops for the interval, and while she fills her lungs. S turns it off, or on.

MEL_VOL         equ 12              ; each starts this loud, and fades: the tune, down to
NOTE_LONG       equ 8           ; sixteenths: the Trebles are listening (rules/twists.asm)
MEL_FLOOR       equ 8               ; this
BASS_VOL        equ 12
CHORD_VOL       equ 9
MUS_SOFT        equ 3               ; the orchestra: this much less than she is
MUS_FADE        equ 3               ; frames per step down
MUS_FASTEST     equ 4               ; a tune that gets faster stops at this tempo
CHORD_BASE      equ 24              ; C4

; A tune's header (common/tools/music.py)
MT_TEMPO        equ 0
MT_BAR          equ 1
MT_BASS         equ 2
MT_CHORDS       equ 3
MT_BASE         equ 4
MT_BARS         equ 5

mus_lengths:    db 1, 2, 3, 4, 6, 8, 12, 16     ; sixteenths (LENGTHS in common/tools/music.py)

mus_periods:    dw 956, 902, 851, 804, 758, 716, 676, 638, 602, 568, 536, 506     ; C2 to B2

; In: HL = the tune. Trashes AF,DE,HL.
music_start:
        di                      ; (sound_irq plays it)
        ld (mus_tune),hl
        ld a,(hl)
        and #7f
        ld (mus_tempo),a
        ld a,1
        ld (mus_count),a
        call music_rewind
        ei
        ret

; Back to the beginning of it.
music_rewind:
        ld hl,(mus_tune)
        ld de,MT_BARS
        add hl,de
        ld e,(hl)
        inc hl
        ld (mus_chords),hl
        add hl,de
        ld (mus_mel),hl
        ld a,1
        ld (mus_len),a
        dec a
        ld (mus_step),a
        ret

music_stop:
        ld hl,0
        ld (mus_tune),hl
        ret

; S: music off, or on. Every frame, after input_read.
music_key:
        ld a,(kb_matrix+MUSIC_LINE)     ; (the machine's input.asm)
        and MUSIC_BIT           ; (0: down)
        ld hl,mus_key
        ld c,(hl)
        ld (hl),a
        ret nz
        or c
        ret z                   ; still down
        ld hl,mus_off
        ld a,(hl)
        xor 1
        ld (hl),a
        ret

; Every frame, from sound_update (so in the interrupt), after the effects: whatever they leave free.
; Trashes all.
music_tick:
        ld ix,snd_voice2
        ld (ix+V_VOL),0
        ld iy,(mus_tune)
        ld a,iyh
        or iyl
        ret z
        ld a,(mus_off)
        ld hl,breath_gasp
        or (hl)
        ld hl,paused
        or (hl)
        ret nz
        ld hl,mus_env           ; fade
        inc (hl)
        ld a,(hl)
        cp MUS_FADE
        jr nz,.faded
        ld (hl),0
        ld hl,mus_bvol
        ld b,2                  ; the bass and the chord, to nothing
.fade:  ld a,(hl)
        or a
        jr z,.gone
        dec (hl)
.gone:  inc hl
        djnz .fade
        ld a,(hl)               ; the tune (a rest is 0 already)
        cp MEL_FLOOR+1
        jr c,.faded
        dec (hl)
.faded: ld hl,mus_count
        dec (hl)
        call z,music_step
        call breath_short
        ld a,0
        jr nc,.steady
        ld a,(mus_wobble)       ; flat, sharp, flat...
        inc a
        ld (mus_wobble),a
        and 4
        dec a
.steady:
        ld e,a                  ; -1, 0 or 3 on the period
        rlca
        sbc a,a
        ld d,a
        ld hl,(mus_mper)
        add hl,de
        ld a,(flat)             ; a semitone out, near enough (rules/twists.asm)
        or a
        jr z,.true
        ld d,h
        ld e,l
        ld b,4
.sag:   srl d
        rr e
        djnz .sag
        add hl,de
.true:
        ld a,(mus_mvol)
        ld c,0
        call .voice             ; the tune
        ld c,MUS_SOFT
        ld ix,snd_voice0
        ld a,(mus_bvol)
        ld hl,(mus_bper)
        call .spare             ; the bass
        ld hl,mus_arp           ; the chord: one note, then another
        ld a,(hl)
        inc a
        cp 3
        jr c,.arp
        xor a
.arp:   ld (hl),a
        ld e,a
        ld d,0
        ld hl,mus_notes
        add hl,de
        ld a,(hl)
        call note_period
        ld ix,snd_voice1
        ld a,(mus_cvol)
; In: IX = voice, HL = period, A = volume, C = how much softer. .spare: unless an effect has it.
.spare: ld b,a
        ld a,(ix+V_PTR+1)
        or a
        ret nz
        ld a,b
.voice: ld (ix+V_PERIOD),l
        ld (ix+V_PERIOD+1),h
        sub c
        jr nc,.set
        xor a
.set:   ld (ix+V_VOL),a
        ret

; A sixteenth goes by. In: HL = mus_count, IY = the tune.
music_step:
        push hl
        call breath_short
        pop hl
        ld a,(mus_tempo)
        jr nc,.tempo
        dec a
.tempo: ld (hl),a
        ld hl,mus_len           ; the tune
        dec (hl)
        jr nz,.held
.next:  ld hl,(mus_mel)
        ld a,(hl)
        inc hl
        ld (mus_mel),hl
        cp #ff
        jr nz,.note
        ld hl,mus_tempo         ; again
        ld a,(iy+MT_TEMPO)
        rlca
        jr nc,.again
        ld a,(hl)
        cp MUS_FASTEST
        jr z,.again
        dec (hl)
.again: call music_rewind
        jr .next
.note:  ld c,a
        and 7
        ld e,a
        ld d,0
        ld hl,mus_lengths
        add hl,de
        ld a,(hl)
        ld (mus_len),a
        cp NOTE_LONG
        ld a,c
        jr c,.short
        cp 8                    ; (a rest isn't)
        jr c,.short
        ld a,1
        ld (long_note),a
        ld a,c
.short: rrca
        rrca
        rrca
        and #1f
        ld (mus_pitch),a
        jr z,.rest
        add a,(iy+MT_BASE)
        ld (mus_pitch),a
        call note_period
        ld (mus_mper),hl
        ld a,MEL_VOL
.rest:  ld (mus_mvol),a
.held:  ld a,(mus_step)
        or a
        jr nz,.beat
        ld (mus_alt),a          ; a new bar: its chord
        ld hl,(mus_chords)
        ld c,(hl)
        inc hl
        ld (mus_chords),hl
        ld a,c
        and #0f
        ld hl,mus_notes
        add a,CHORD_BASE
        ld (hl),a
        ld b,a
        inc hl
        add a,4
        bit 4,c
        jr z,.major
        dec a
.major: ld (hl),a
        inc hl
        ld a,b
        add a,7
        ld (hl),a
.beat:  ld a,(mus_step)
        rrca
        jr c,.odd               ; bass and chords go by eighths
        ld b,a
        inc b
        ld c,(iy+MT_BASS)
        ld d,(iy+MT_CHORDS)
.bit:   rrc c
        rrc d
        djnz .bit
        bit 7,d
        jr z,.bass
        ld a,CHORD_VOL
        ld (mus_cvol),a
.bass:  bit 7,c
        jr z,.odd
        ld hl,mus_alt           ; the root, then the fifth, and so on
        ld a,(hl)
        xor 7
        ld (hl),a
        xor 7
        ld hl,mus_notes
        add a,(hl)
        sub CHORD_BASE
        call note_period
        ld (mus_bper),hl
        ld a,BASS_VOL
        ld (mus_bvol),a
.odd:   ld hl,mus_step
        inc (hl)
        ld a,(hl)
        cp (iy+MT_BAR)
        ret nz
        ld (hl),0
        ret

; In: A = semitones over C2. Out: HL = its period. Trashes AF,B,DE.
note_period:
        ld b,0
.octave:
        sub 12
        jr c,.got
        inc b
        jr .octave
.got:   add a,12
        add a,a
        ld e,a
        ld d,0
        ld hl,mus_periods
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        inc b
.down:  dec b
        ret z
        srl h
        rr l
        jr .down


