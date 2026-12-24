; ---------------------------------------------------------------- universe
; A stop: a set of rooms joined at their edges, with its own tiles, words and tune. Only one is ever
; in memory, at UNI_ADDR, where the machine's `travel` puts it. How it starts (convert.py
; convert_universe):

UH_ID           equ 0               ; which it is: UNI_*
UH_TUNE         equ 1               ; dw
UH_TILES        equ 3               ; dw
UH_TEXT         equ 5               ; dw: its own strings (ids from TEXT_UNI up)
UH_PORTAL       equ 7               ; db room, x, row she stands on in it, where it goes
UH_BREATH       equ 11              ; dw seconds
UH_WALLS        equ 13              ; db pen 2's ink, or whatever colours the walls
UH_SAYS         equ 14              ; dw her own words for traps here (traps.asm)
UH_ROOMS        equ 16              ; db how many, the first, x and row in it; then a record each:
                                    ; dw its data, db exit left, right, up, down (a room, or
                                    ; NO_EXIT), db STR_*: said the first time she walks in

UNI_MANSION     equ 0               ; UNIVERSES in convert.py
UNI_BC          equ 1

NO_EXIT         equ #ff
EXIT_LEFT       equ 0
EXIT_RIGHT      equ 1
EXIT_UP         equ 2
EXIT_DOWN       equ 3
ROOM_REC_SIZE   equ 7
MAX_ROOMS       equ 8               ; a bit each, in a byte

CURLERS_BACK    equ 6               ; halves, for getting to the next one

; In: A = UNI_*, C = STR_*, what's said on the way. Off she goes, and there she is.
universe_go:
        call travel
        ld a,CURLERS_BACK
        call patience_gain
        ld hl,score
        ld de,score_then
        ld bc,3
        ldir
; ... or here she is again.
universe_start:
        ld a,(UNI_ADDR+UH_WALLS)
        call set_walls
        ld hl,UNI_ADDR+UH_ROOMS
        ld de,uni_rooms
        ld bc,2                     ; how many rooms; the first
        ldir
        ld de,pl_x
        ld c,2                      ; pl_x, pl_y
        ldir
        ld hl,(UNI_ADDR+UH_BREATH)
        ld (breath_max),hl
        ld hl,(UNI_ADDR+UH_TUNE)
        call music_start
        xor a
        ld (uni_seen),a
        ld (portal_at),a
        call player_init
        ld a,1                      ; UP is what brought her: let go of it before jumping
        ld (pl_uphold),a
        call breath_start
        call danger_start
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
        ld de,UNI_ADDR+UH_ROOMS+4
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
        call traps_draw
        xor a
        ld (sense_on),a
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

; Every frame, before she moves: is she standing in the way out? UP goes through it. Until the
; place is dangerous enough it's a tight fit, and costs her half a curler for every trap she's short.
portal_update:
        ld a,(pl_state)
        or a
        ret nz
        ld hl,UNI_ADDR+UH_PORTAL
        ld a,(cur_room)
        cp (hl)
        jr nz,.away
        inc hl
        ld a,(pl_x)                 ; two cells of her in three of it
        sub (hl)
        cp PORTAL_W-1
        jr nc,.away
        inc hl
        ld a,(pl_y)
        cp (hl)
        jr nz,.away
        ld a,(pl_jump)
        or a
        ret nz
        ld a,(keys_new)
        bit 0,a                     ; KEY_UP
        jr nz,.through
        ld hl,portal_at
        ld a,(hl)
        or a
        ret nz
        inc (hl)
        call danger_short
        or a
        jr z,.open
        push af
        ld a,STR_SHORT
        call caption_show
        pop af
        add a,GLYPH_0
        ld (caption_buf),a          ; "0 short": of how many it is
        ret
.open:  ld a,STR_PORTAL
        jp caption_show
.away:  xor a
        ld (portal_at),a
        ret

.through:
        call danger_short
        or a
        ld c,STR_TIGHT
        jr nz,.squeeze
        ld c,STR_TRAVEL
        ld a,(danger_live)
        ld hl,danger_all
        cp (hl)
        jr nz,.go
        ld de,SCORE_SWEEP           ; not a safe thing left in the place
        call score_add
        ld c,STR_SWEEP
        jr .go
.squeeze:
        push bc
        call patience_lose
        pop bc
        jr z,game_over
.go:    ld a,(UNI_ADDR+UH_PORTAL+3)
        jp universe_go

; ---------------------------------------------------------------- out of curlers
OVER_FRAMES     equ 200

game_over:
        ld a,PS_OVER
        ld (pl_state),a
        ld a,OVER_FRAMES
        ld (over_timer),a
        call sense_hide
        ld a,STR_NO_CURLERS
        jp caption_show

; Every frame of it, from player_update. Then another go at the same universe, with the score she
; came with. (There'll be a choice, and a title to go back to: milestone 4.)
over_update:
        ld hl,over_timer
        dec (hl)
        ret nz
        ld hl,score_then
        ld de,score
        ld bc,3
        ldir
        call hud_draw_score
        ld a,PATIENCE_MAX
        call patience_gain
        jp universe_start
