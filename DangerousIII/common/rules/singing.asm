; ---------------------------------------------------------------- GP Weird, singing
; Right after this, in the machine's own file: draw_mouth, by gw_mouth. And somewhere, draw_eyes, by gw_eyes.

; Every frame: what her mouth and her eyes should be doing. They're redrawn if that has changed.
panel_update:
        ld a,(gw_away)              ; she'll wait
        or a
        ret nz
        ld a,(breath_gasp)
        or a
        ld bc,2*256                 ; B = mouth, C = eyes (0 open, 1 shut)
        jr nz,.want
        ld a,(paused)
        or a
        ld b,0
        jr nz,.want
        ld a,(mus_off)              ; without the tune it's one long note
        or a
        jr z,.tune
        ld a,(tick)                 ; (a long one every so often, then)
        and 127
        jr nz,.hum
        inc a
        ld (long_note),a
.hum:   ld b,2
        jr .want
.tune:  ld a,(mus_pitch)
        or a
        ld b,0
        jr z,.want
        inc b
        cp MOUTH_MID
        jr c,.open
        inc b
        cp MOUTH_WIDE
        jr c,.open
        inc b
        inc c
.open:  ld a,(mus_len)              ; the end of a note
        dec a
        jr nz,.want
        dec b
        jr nz,.want
        inc b
.want:  ld hl,gw_eyes
        ld a,(hl)
        cp c
        jr z,.mouth
        ld (hl),c
        push bc
        call draw_eyes
        pop bc
.mouth: ld hl,gw_mouth
        ld a,(hl)
        cp b
        ret z
        ld (hl),b
        ; fall through
