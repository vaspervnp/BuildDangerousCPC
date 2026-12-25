; ---------------------------------------------------------------- the way out
; Twelve tiles (PORTAL_TILES up) that are in memory of their own, so that their pens can go round, 1 to 2 to 3
; to 1: with three colours in a spiral, that's a spiral turning.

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
        ld bc,PORTAL_W*PORTAL_H*TILE_BYTES
        ldir
        ret

; Every frame.
portal_turn:
        ld a,(pl_state)
        or a                        ; (busy: she'd be drawn twice, or there's a box over it)
        ret nz
        ld hl,portal_wait
        inc (hl)
        ld a,(hl)
        cp PORTAL_FRAMES
        ret nz
        ld (hl),0
        ld a,(cur_room)
        ld hl,UNI_ADDR+UH_PORTAL
        cp (hl)
        jr nz,.doors
        inc hl
        push hl
        ld hl,portal_gfx+8
        ld b,PORTAL_W*PORTAL_H
        call pens_round
        pop hl
        ld e,(hl)
        inc hl
        ld a,(hl)
        sub PORTAL_H-2
        ld d,a
        ld bc,PORTAL_H*256+PORTAL_W
        call cells_draw
        call people_draw            ; anybody may be in front of it
.doors: ld hl,UNI_ADDR+UH_DOORS     ; and the small ones
        ld a,(cur_room)
        cp (hl)
        jr z,.door
        inc hl
        inc hl
        inc hl
        cp (hl)
        ret nz
.door:  inc hl
        push hl
        ld hl,tiles_gfx+DOOR_TILES*TILE_BYTES+8
        ld b,DOOR_W*DOOR_H
        call pens_round
        pop hl
        ld e,(hl)
        inc hl
        ld a,(hl)
        sub DOOR_H-2
        ld d,a
        ld bc,DOOR_H*256+DOOR_W
        call cells_draw
        jp people_draw

; In: HL = the pens of the first of B tiles: 1 to 2, 2 to 3, 3 to 1, ink and paper. Trashes AF,BC,DE,HL.
pens_round:
        ld a,(hl)
        and 3
        call .next
        ld c,a
        ld a,(hl)
        rrca
        rrca
        and 3
        call .next
        add a,a
        add a,a
        or c
        ld (hl),a
        ld de,TILE_BYTES
        add hl,de
        djnz pens_round
        ret
.next:  or a
        ret z
        inc a
        and 3
        ret nz
        inc a
        ret

; In: D = row, E = col, B = rows, C = columns, of the room to draw again. Trashes everything.
cells_draw:
        push bc
        push de
        ld b,c
.cell:  push bc
        call draw_cell
        pop bc
        inc e
        djnz .cell
        pop de
        pop bc
        inc d
        djnz cells_draw
        ret

portal_big:     incbin "build/portal.bin"
portal_small:   incbin "build/portal_small.bin"
