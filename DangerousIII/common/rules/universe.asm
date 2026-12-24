; ---------------------------------------------------------------- universe
; A stop: a set of rooms joined at their edges. Its data (common/assets/universes/*.txt, by
; convert.py):
;   db room count, start room, start x, start row
;   dw seconds of breath
;   db pen 2's ink (or whatever colours the walls), TUNE_*
;   per room: dw its data, db exit left, right, up, down (a room, or NO_EXIT), db STR_*: said the
;   first time she walks in

NO_EXIT         equ #ff
EXIT_LEFT       equ 0
EXIT_RIGHT      equ 1
EXIT_UP         equ 2
EXIT_DOWN       equ 3
ROOM_REC_SIZE   equ 7
MAX_ROOMS       equ 8               ; a bit each, in a byte

; In: HL = universe. Puts Tasha in it, and draws the room.
universe_start:
        ld de,uni_rooms
        ld bc,2                     ; how many rooms; the first
        ldir
        ld de,pl_x
        ld c,2                      ; pl_x, pl_y
        ldir
        ld de,breath_max
        ld c,2
        ldir
        ld a,(hl)
        inc hl
        push hl
        call set_walls
        pop hl
        ld a,(hl)
        inc hl
        ld (uni_room_list),hl
        call music_start
        xor a
        ld (uni_seen),a
        call player_init
        call breath_start
        ld a,(uni_start)
        ; fall through

; In: A = room; pl_x/pl_y where she'll be in it. Trashes everything.
room_change:
        ld (cur_room),a
        ld l,a                      ; HL = its record: * 7
        ld h,0
        ld e,l
        ld d,h
        add hl,hl
        add hl,hl
        add hl,hl
        or a
        sbc hl,de
        ld de,(uni_room_list)
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        push de
        ld de,cur_exits
        ld bc,4
        ldir
        ld a,(hl)
        ld (cur_says),a
        pop hl
        call room_load
        call room_draw
        ld de,(pl_x)
        ld (old_xy),de
        call player_draw
        ld a,(cur_room)             ; here before?
        ld b,a
        inc b
        ld a,#80
.bit:   rlca
        djnz .bit
        ld hl,uni_seen
        ld b,a
        and (hl)
        ret nz
        ld a,(hl)
        or b
        ld (hl),a
        ld a,(cur_says)
        jp caption_show
