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
UH_PEOPLE       equ 16              ; dw their pictures (people.asm), its Thanos first
UH_THING        equ 18              ; dw what they throw, two pictures
UH_LOCAL        equ 20              ; db STR_*: who its Thanos is; what he says, taping
UH_FIX          equ 21
UH_KINDS        equ 22              ; the other four kinds of people: db ACT_*, STR_* each
UH_CALL         equ 30              ; db STR_*: her mother's first line; 1 if the right answer's on top
UH_STAY         equ 32              ; dw frames: how long its Thanos stays in a room, at least
UH_RULES        equ 34              ; db RULE_*
UH_DOORS        equ 35              ; the small portals: db room, x, row, twice; or #ff
UH_ROOMS        equ 41              ; db how many, the first, x and row in it; then a record each:
                                    ; dw its data, db exit left, right, up, down (a room, or
                                    ; NO_EXIT), db STR_*: said the first time she walks in

RULE_DARK       equ 1               ; the power goes, now and then (extras.asm)
RULE_SNAP       equ 2               ; its Thanos can do half a room at once (local.asm)
RULE_BACK       equ 4               ; time hiccups (twists.asm)
RULE_HIT        equ 8               ; the ship's hit
RULE_TREBLES    equ 16              ; there are Trebles
RULE_BAG        equ 32              ; the small portals send her handbag first (extras.asm)
RULE_MISS       equ 64              ; they can't hit her while she stands still (twists.asm)
RULE_FARCE      equ 128             ; the Look sets off a trap (twists.asm)

UNI_MANSION     equ 0               ; UNIVERSES in convert.py
UNI_BC          equ 1
UNI_MARTEL      equ 2
UNI_WHAT        equ 3
UNI_TRIP        equ 4
UNI_SKIRMISH    equ 5
UNI_CHRISTMAS   equ 6
UNI_FINALE      equ 7               ; the mansion, reversed
UNI_ENDING      equ 8               ; the line-up, and how it ends: not a place to play in (ending.asm)
UNI_TITLE       equ 9               ; nor is this
UNI_PLATES      equ 10              ; nor are these: what's between some of them (bonus.asm)
UNI_CUPS        equ 11
UNI_FLIGHT      equ 12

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
        ld a,(UNI_ADDR+UH_ID)
        cp UNI_PLATES
        jp nc,bonus_start
        ld a,(fall_due)
        or a
        jp nz,fall_start
universe_arrive:
        xor a                       ; nobody here's said anything yet
        ld (fall_due),a
        ld (told_kinds),a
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
        call breath_here
        ld (breath_max),hl
        ld hl,(UNI_ADDR+UH_TUNE)
        call music_start
        xor a
        ld (uni_seen),a
        ld (portal_at),a
        call player_init
        ld a,1                      ; UP is what brought her: let go of it before jumping
        ld (pl_uphold),a
        xor a
        ld (no_bonus),a
        ld (pl_act),a
        ld a,LOOK_FULL
        ld (look_left),a
        call panel_look
        call breath_start
        ld a,(UNI_ADDR+UH_ID)
        cp UNI_ENDING
        jp nc,ending_start
        call danger_start
        call local_start
        call phone_start
        call dark_start
        call twists_start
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
        ld hl,(pl_x)                ; (where an Angel sends her)
        ld (came_xy),hl
        call room_draw
        call traps_draw
        xor a
        ld (sense_on),a
        ld (pl_act),a
        call people_init
        call trebles_enter
        xor a
        ld (farce_used),a
        ld de,(pl_x)
        ld (old_xy),de
        call people_draw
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
        ld b,a
        ld a,STR_TIGHT
        jr nz,.squeeze
        ld a,(danger_live)
        ld hl,danger_all
        cp (hl)
        ld a,STR_TRAVEL
        jp nz,report
        ld a,STR_SWEEP              ; not a safe thing left in the place
        jp report
.squeeze:
        ld a,1                      ; (somebody will remember)
        ld (was_short),a
        ld a,b
        call patience_lose
        ld a,STR_NO_CURLERS
        jp z,game_over
        ld a,STR_TIGHT
        jp report
