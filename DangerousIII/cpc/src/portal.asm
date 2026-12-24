; ---------------------------------------------------------------- the way out
; Twelve tiles (PORTAL_TILES up) whose pictures are in memory of their own, so that their pens can go
; round, 1 to 2 to 3 to 1: with three colours in a spiral, that's a spiral turning.

PORTAL_FRAMES   equ 6               ; per third of a turn, or what looks like one

; It's as big as the place is dangerous (rules/traps.asm).
portal_shape:
        call danger_short
        ld hl,portal_big
        ld b,1
        or a
        jr z,.open
        ld hl,portal_small
        ld b,0
.open:  ld a,b
        ld (portal_open),a
        ld de,portal_gfx
        ld bc,PORTAL_W*PORTAL_H*16
        ldir
        ret

; Every frame.
portal_turn:
        ld a,(pl_state)
        or a                        ; (busy: she'd be drawn twice, or there's a box over it)
        ret nz
        ld hl,UNI_ADDR+UH_PORTAL
        ld a,(cur_room)
        cp (hl)
        ret nz
        ld de,portal_wait
        ld a,(de)
        inc a
        ld (de),a
        cp PORTAL_FRAMES
        ret nz
        xor a
        ld (de),a
        ld hl,portal_gfx
        ld b,PORTAL_W*PORTAL_H*16
.byte:  ld a,(hl)                   ; a pen's low bit is in the high nibble, its high bit in the low
        ld c,a                      ; new low = old high, new high = old low xor old high
        rrca
        rrca
        rrca
        rrca
        ld d,a
        ld a,c
        and #0f
        xor d
        ld (hl),a
        inc hl
        djnz .byte
        ld hl,UNI_ADDR+UH_PORTAL+1
        ld e,(hl)
        inc hl
        ld a,(hl)
        sub PORTAL_H-2
        ld d,a
        ld c,PORTAL_H
.row:   ld b,PORTAL_W
.cell:  push bc
        call draw_cell
        pop bc
        inc e
        djnz .cell
        ld a,e
        sub PORTAL_W
        ld e,a
        inc d
        dec c
        jr nz,.row
        jp people_draw              ; anybody may be in front of it

portal_big:     incbin "build/portal.bin"
portal_small:   incbin "build/portal_small.bin"
