; ---------------------------------------------------------------- GP Weird, in a corner
; The other machines have eight columns to spare for her. Here she has the top left of the screen, 32x16, and the
; rest of the two top rows is the game's (hud.asm):
;   columns 0-3      whoever it is: her, Mrs Eternia, or (in the line-up) Thanos
; Her mouth and her eyes are the middle two cells of each row. As her breath goes her face turns whatever colour the walls are,
; the chin first.

FACE_W          equ 4
FACE_BYTES      equ 2*FACE_W*8
MOUTH_BYTES     equ 16              ; two cells of a row: eight lines of two

MOUTH_MID       equ 40              ; semitones over C2: from E5 it's half open,
MOUTH_WIDE      equ 46              ; and from Bb5 as wide as it goes
CARD_GFX        equ 26              ; in the sheet with the traps

BLUE_CHIN       equ 36              ; of BREATH_PARTS: from here down it's her chin,
BLUE_BROW       equ 14              ; and from here all of her

panel_init:
        xor a
        ld (gw_mouth),a
        ld (gw_eyes),a
        ld (gw_blue),a
        ; fall through

; In: A = 0: GP Weird, 1: Mrs Eternia, 2: Thanos, whichever he is: the ending has him where others have what's
; thrown. Trashes everything.
panel_who:
        ld (gw_away),a
        or a
        ld hl,weird_gfx
        jr z,.face
        ld hl,mother_gfx
        dec a
        jr z,.face
        ld hl,(UNI_ADDR+UH_THING)
.face:  ld de,SCREEN                ; sixteen lines of four bytes, then eight cells' pens
        call .row
        ld de,SCREEN+32
        call .row
        ld de,0
.pens:  push hl
        ld a,(hl)
        push af
        call cell_addr
        pop af
        call cell_pens
        pop hl
        inc hl
        inc e
        bit 2,e                     ; FACE_W
        jr z,.pens
        ld e,0
        inc d
        bit 1,d
        jr z,.pens
        ld a,(gw_away)
        or a
        ret nz
        call draw_eyes              ; as she was
        call draw_mouth
        jp face_pens
.row:   ld a,8
.line:  push de
        ld bc,FACE_W
        ldir
        pop de
        inc d
        dec a
        jr nz,.line
        ret

; One dot of him, twice the size: at the corner of his mouth. In: A = 1: gone up, 0: as he always is. Trashes AF,HL.
SMILE_ADDR      equ SCREEN+32+2+4*256   ; cell 2 of the lower row, its fifth line and its sixth
SMILE_DOTS      equ %00000011

panel_smile:
        ld hl,SMILE_ADDR
        or a
        jr nz,.up
        set 0,(hl)
        set 1,(hl)
        inc h
        set 0,(hl)
        set 1,(hl)
        ret
.up:    ld a,(hl)
        and #ff-SMILE_DOTS
        ld (hl),a
        inc h
        ld a,(hl)
        and #ff-SMILE_DOTS
        ld (hl),a
        ret

        include "../common/rules/singing.asm"

draw_mouth:
        ld a,(gw_mouth)
        ld hl,mouths_gfx
.at:    ld de,SCREEN+32+1
; In: HL = pictures of two cells, A = which, DE = where.
face_part:
        add a,a
        add a,a
        add a,a
        add a,a                     ; * MOUTH_BYTES
        ld c,a
        ld b,0
        add hl,bc
        ld b,8
.line:  ld a,(hl)
        ld (de),a
        inc hl
        inc e
        ld a,(hl)
        ld (de),a
        inc hl
        dec e
        inc d
        djnz .line
        ret

draw_eyes:
        ld a,(gw_eyes)
        ld hl,eyes_gfx
        ld de,SCREEN+1
        jr face_part

; In: A = call_mouth: Mrs Eternia's.
panel_mother:
        ld hl,mother_mouths_gfx
        jr draw_mouth.at

; From rules/breath.asm, whenever there's less of it, or it's all back: breath_part of BREATH_PARTS.
panel_breath:
        call hud_breath
        ld a,(breath_part)
        ld b,0
        cp BLUE_CHIN
        jr nc,.got
        inc b
        cp BLUE_BROW
        jr nc,.got
        inc b
.got:   ld hl,gw_blue
        ld a,(hl)
        ld (hl),b
        cp b
        ret z
        ld a,(gw_away)              ; (when she's back, then)
        or a
        ret nz
        ; fall through

; The colour she is, by gw_blue.
face_pens:
        ld d,1
        ld a,(gw_blue)
        call .row
        ld d,0
        ld a,(gw_blue)
        srl a                       ; (1 is only the chin)
.row:   or a
        ld a,PENS_WHITE
        jr z,.pen
        ld a,2
.pen:   ld e,1
        push af
        call .cell
        pop af
        inc e
.cell:  push af
        call cell_addr
        pop af
        jp cell_pens
