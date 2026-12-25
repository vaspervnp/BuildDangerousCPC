; ---------------------------------------------------------------- the clock: GP Weird's breath
; She can hold a note for so long (breath_max, seconds). panel_breath, the machine's, shows how it's
; going; when it's gone, so is the way home, unless the place is half dangerous already
; (and it isn't LEVEL_HARD). In the last BREATH_LAST seconds the music wobbles, and hurries.

FRAMES_PER_SECOND equ 50
BREATH_LAST     equ 30
GASP_FRAMES     equ 60              ; and then she's off again
BREATH_PARTS    equ 64              ; how finely it's shown

breath_start:
        ld hl,(breath_max)
        ld (breath_left),hl
        ld a,FRAMES_PER_SECOND
        ld (breath_frames),a
        xor a
        ld (breath_gasp),a
        jr breath_show

; Every frame.
breath_update:
        ld a,(pl_state)             ; (the clock doesn't run while she's reading)
        cp PS_CARD
        ret z
        cp PS_BACK
        ret z
        ld hl,breath_gasp           ; filling her lungs
        ld a,(hl)
        or a
        jr z,.singing
        dec (hl)
        ret nz
        jr breath_start
.singing:
        ld hl,breath_frames
        dec (hl)
        ret nz
        ld (hl),FRAMES_PER_SECOND
        ld hl,(breath_left)
        dec hl
        ld (breath_left),hl
        ld a,h
        or l
        jr nz,breath_show
        call breath_show
        ld a,(no_bonus)             ; half of it live, and it's worth another breath, once: but
        or a                        ; there'll be no bonus
        ld a,STR_NO_BREATH
        jp nz,game_over
        ld a,(level)
        cp LEVEL_HARD
        ld a,STR_NO_BREATH
        jp z,game_over
        ld a,(danger_live)
        add a,a
        ld hl,danger_all
        cp (hl)
        ld a,STR_NO_BREATH
        jp c,game_over
        ld a,1
        ld (no_bonus),a
        ld a,GASP_FRAMES
        ld (breath_gasp),a
        ld hl,sfx_gasp
        call sfx_play
        ld a,STR_GASP
        jp caption_show

; breath_part = how much is left, of BREATH_PARTS, rounded up. Then the machine shows it.
breath_show:
        ld hl,(breath_left)
        add hl,hl                   ; * 64
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,(breath_max)
        ld a,h
        or l
        ld b,0
        jr z,.got
        dec hl
        or a
.div:   inc b
        sbc hl,de
        jr nc,.div
.got:   ld a,b
        ld (breath_part),a
        jp panel_breath

; Out: carry if she's nearly out. Trashes A,HL.
breath_short:
        ld hl,(breath_left)
        ld a,h
        or a
        ret nz
        ld a,l
        cp BREATH_LAST+1
        ret
