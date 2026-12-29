; ---------------------------------------------------------------- a bonus: the flight of Lakis
; After Star Skirmish: the office tests a catapult. SPACE stops the angle, and SPACE stops the power, and Tasha does the
; rest, with the handbag. Three goes. It's the best of them that counts. Lakis has one more bandage every time.

        dw flight_init, flight_show, flight_update

FL_GOES         equ 3
FL_FROM_X       equ 2               ; where he sits,
FL_FROM_Y       equ 16
FL_LAND_Y       equ 18              ; and where the ground is, for him
FL_MOST_X       equ 30
FL_GOOD         equ 100             ; metres, four to a cell: that's perfect
FL_ANGLES       equ 13              ; 15 degrees to 75, five at a time
FL_POWERS       equ 16
FL_GRAVITY      equ 8               ; 256ths of a cell, twice for every frame it's worked out
FL_ARROW_X      equ FL_FROM_X+1     ; the middle of the circle the arrow goes round,
FL_ARROW_Y      equ FL_FROM_Y
FL_BAR_ROW      equ 4
FL_BAR_COL      equ 8
FL_POINTS       equ #0010           ; a metre

FLP_CATAPULT    equ 0               ; pictures: set, and let go
FLP_LAKIS       equ 2               ; four, going round; so many bandages times four further on
FLP_DOWN        equ 14              ; flat on his back, with one bandage, two, three
FLT_BAR         equ UNI_TILES       ; tiles: a bit of the bar, and none; a flag
FLT_NONE        equ UNI_TILES+1
FLT_FLAG        equ UNI_TILES+2

FS_ANGLE        equ 0
FS_POWER        equ 1
FS_FLY          equ 2
FS_DOWN         equ 3

fl_state        equ bonus_own
fl_go           equ bonus_own+1     ; 0 to 2
fl_wait         equ bonus_own+2
fl_angle        equ bonus_own+3
fl_power        equ bonus_own+4     ; 1 to FL_POWERS
fl_way          equ bonus_own+5     ; 1, or -1: which way it's going
fl_x            equ bonus_own+6     ; dw 256ths of a cell
fl_y            equ bonus_own+8
fl_vx           equ bonus_own+10
fl_vy           equ bonus_own+12    ; up
fl_at           equ bonus_own+14    ; dw where he's drawn
fl_turn         equ bonus_own+16
fl_bounced      equ bonus_own+17
fl_metres       equ bonus_own+18
fl_arrow        equ bonus_own+19    ; dw where that is
fl_best         equ bonus_own+21    ; metres, if that was the best so far
fl_flag         equ bonus_own+22    ; dw where that is,
fl_under        equ bonus_own+24    ; and the tile that was there

flight_init:
        ld hl,FL_LAND_Y*256
        ld (pl_x),hl
        ld a,2
        ld (bonus_w),a
        ret

flight_show:
        call player_draw
        ld hl,fl_marks              ; how far that is, on the ground
.mark:  ld e,(hl)
        inc hl
        ld a,e
        or a
        jr z,flight_ready
        ld a,(hl)
        inc hl
        push hl
        ld l,a
        ld h,0
        ld d,FL_LAND_Y+3
        ld c,PEN3_MASK
        call print_number
        pop hl
        jr .mark
fl_marks:       db 6,20, 11,40, 16,60, 21,80, 26,100, 0

; He's on it. Again.
flight_ready:
        ld de,FL_LAND_Y*256+FL_FROM_X
        push de
        call restore_2x2
        pop de
        ld a,FLP_CATAPULT
        call draw_person
        ld de,FL_FROM_Y*256+FL_FROM_X
        ld a,(fl_go)
        add a,a
        add a,a
        add a,FLP_LAKIS
        call draw_person
        xor a
        ld (fl_state),a
        ld (fl_angle),a
        ld (fl_bounced),a
        ld (fl_turn),a
        inc a
        ld (fl_way),a
        ld (fl_wait),a
        ld hl,FL_FROM_Y*256
        ld (fl_y),hl
        ld hl,FL_FROM_X*256
        ld (fl_x),hl
        ld hl,FL_FROM_Y*256+FL_FROM_X
        ld (fl_at),hl
        call flight_bar_none
        ld a,(bonus_page)           ; (nothing goes on behind the box)
        or a
        ret z
        ld hl,0
        ld (fl_arrow),hl
        call flight_arrow
        ld a,STR_FL_ANGLE
        jp caption_show

flight_update:
        ld a,(fl_state)
        or a
        jr z,flight_angle
        dec a
        jp z,flight_power
        dec a
        jp z,flight_fly
        ld hl,fl_wait               ; there he lies
        dec (hl)
        ret nz
        ld de,(fl_at)
        call restore_2x2
        call flight_flag
        ld hl,fl_go
        inc (hl)
        ld a,(hl)
        cp FL_GOES
        jr nz,flight_ready
        ld a,(bonus_got)
        cp FL_GOOD
        ld a,0
        jp c,bonus_end
        inc a
        jp bonus_end

flight_angle:
        ld a,(keys_new)
        bit 4,a                     ; KEY_FIRE
        jr nz,flight_set
        ld hl,fl_wait
        dec (hl)
        ret nz
        ld (hl),5
        ld hl,fl_angle
        ld a,(fl_way)
        add a,(hl)
        ld (hl),a
        jr z,.turn
        cp FL_ANGLES-1
        jr nz,flight_arrow
.turn:  ld hl,fl_way
        ld a,(hl)
        neg
        ld (hl),a
        ; fall through

; Which way he'd go, and the degrees. Trashes everything.
flight_arrow:
        ld de,(fl_arrow)
        ld a,d
        or a
        call nz,draw_cell
        ld a,(fl_angle)
        add a,a
        ld e,a
        ld d,0
        ld hl,fl_circle
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld (fl_arrow),de
        xor a
        call draw_thing
        ld a,(fl_angle)
        ld b,a
        add a,a
        add a,a
        add a,b
        add a,15
        ld l,a
        ld h,0
        ld d,FL_BAR_ROW
        ld e,FL_BAR_COL-4
        ld c,PEN1_MASK
        jp print_number

; That way, then. And how hard?
flight_set:
        ld a,1
        ld (fl_way),a
        ld (fl_power),a
        ld a,FS_POWER
        ld (fl_state),a
        ld a,4
        ld (fl_wait),a
        call flight_bar
        ld hl,sfx_light
        call sfx_play
        ld a,STR_FL_POWER
        jp caption_show

flight_power:
        ld a,(keys_new)
        bit 4,a                     ; KEY_FIRE
        jr nz,flight_off
        ld hl,fl_wait
        dec (hl)
        ret nz
        ld (hl),3
        ld hl,fl_power
        ld a,(fl_way)
        add a,(hl)
        ld (hl),a
        cp 1
        jr z,.turn
        cp FL_POWERS
        jr nz,flight_bar
.turn:  ld hl,fl_way
        ld a,(hl)
        neg
        ld (hl),a
        ; fall through

; As much of it as there's power.
flight_bar:
        ld a,(fl_power)
        jr flight_bar_none.so_far
flight_bar_none:
        xor a
.so_far:
        ld b,a
        ld d,FL_BAR_ROW
        ld e,FL_BAR_COL
        ld c,FL_POWERS
.cell:  ld a,b
        or a
        ld a,FLT_NONE
        jr z,.draw
        dec b
        ld a,FLT_BAR
.draw:  push bc
        call draw_tile_at
        pop bc
        inc e
        dec c
        jr nz,.cell
        ret

; Off he goes. How fast: the power, times the angle's two numbers.
flight_off:
        ld de,(fl_arrow)
        call draw_cell
        ld a,(fl_angle)
        ld e,a
        ld d,0
        ld hl,fl_sines
        add hl,de
        call .times
        ld (fl_vy),hl
        ld a,(fl_angle)             ; the other way round, it's the cosine
        ld e,a
        ld a,FL_ANGLES-1
        sub e
        ld e,a
        ld d,0
        ld hl,fl_sines
        add hl,de
        call .times
        ld (fl_vx),hl
        ld a,FS_FLY
        ld (fl_state),a
        ld a,2
        ld (fl_wait),a
        ld a,ACT_BAG                ; this is what it's waiting for
        ld (pl_act),a
        ld de,(pl_x)
        call restore_2x2
        call player_draw
        ld de,FL_LAND_Y*256+FL_FROM_X
        push de
        call restore_2x2
        pop de
        ld a,FLP_CATAPULT+1
        call draw_person
        call caption_clear
        ld hl,sfx_catapult
        jp sfx_play
; In: HL -> a sine. Out: HL = that times the power, over four.
.times: ld e,(hl)
        ld d,0
        ld hl,0
        ld a,(fl_power)
        ld b,a
.add:   add hl,de
        djnz .add
        srl h
        rr l
        srl h
        rr l
        ret

flight_fly:
        ld hl,fl_wait
        dec (hl)
        ret nz
        ld (hl),2
        ld hl,(fl_x)
        ld de,(fl_vx)
        add hl,de
        ld a,h
        cp FL_MOST_X
        jr c,.in
        ld hl,FL_MOST_X*256
.in:    ld (fl_x),hl
        ld de,(fl_vy)
        ld hl,(fl_y)
        or a
        sbc hl,de
        ld (fl_y),hl
        ld hl,(fl_vy)
        ld bc,-FL_GRAVITY
        add hl,bc
        ld (fl_vy),hl
        ld a,h                      ; on his way down?
        rla
        jr nc,.draw
        ld a,(fl_y+1)
        cp FL_LAND_Y
        jr nc,.ground
.draw:  ld a,(fl_x+1)
        ld e,a
        ld a,(fl_y+1)
        ld d,a
        ld hl,(fl_at)
        or a
        sbc hl,de
        ret z
        ld hl,(fl_at)
        ld (fl_at),de
        call bonus_trail
        ld hl,fl_turn
        inc (hl)
        ld a,(hl)
        rrca
        and 3
        ld b,a
        ld a,(fl_go)
        add a,a
        add a,a
        add a,b
        add a,FLP_LAKIS
        call draw_person
        ld a,(fl_at)                ; (he starts from right in front of her, and what throws him)
        cp FL_FROM_X+3
        ret nc
        jp player_draw

.ground:
        ld hl,FL_LAND_Y*256
        ld (fl_y),hl
        ld a,(fl_bounced)
        or a
        jr nz,.stays
        inc a
        ld (fl_bounced),a
        ld hl,(fl_x)                ; it's where he comes down first that's measured: metres are quarters of a cell
        ld de,-FL_FROM_X*256
        add hl,de
        add hl,hl
        add hl,hl
        ld a,h
        ld (fl_metres),a
        ld hl,100                   ; up again, a little
        ld (fl_vy),hl
        ld hl,(fl_vx)
        srl h
        rr l
        srl h
        rr l
        ld (fl_vx),hl
        ld hl,sfx_thud
        call sfx_play
        jr .draw

.stays: ld a,FS_DOWN
        ld (fl_state),a
        ld a,120
        ld (fl_wait),a
        xor a
        ld (pl_act),a
        ld de,(pl_x)
        call restore_2x2
        call player_draw
        ld a,(fl_x+1)
        ld e,a
        ld d,FL_LAND_Y
        ld hl,(fl_at)
        ld (fl_at),de
        call bonus_trail
        ld a,(fl_go)
        add a,FLP_DOWN
        call draw_person
        ld hl,sfx_thud
        call sfx_play
        ld hl,bonus_got             ; the best so far?
        ld a,(fl_metres)
        cp (hl)
        jr c,.not_best
        jr z,.not_best
        ld (hl),a
        ld (fl_best),a
.not_best:
        ld a,(fl_metres)            ; ten points a metre
        ld de,0
        or a
        jr z,.say
        ld b,a
.metre: ld a,e
        add a,FL_POINTS & #ff
        daa
        ld e,a
        ld a,d
        adc a,0
        daa
        ld d,a
        djnz .metre
        call bonus_score
.say:   ld a,(fl_go)
        add a,STR_FL_ONE
        jp caption_show

; The flag, if that was the best so far: from wherever it was to where he came down.
flight_flag:
        ld hl,fl_best
        ld a,(hl)
        or a
        ret z
        ld (hl),0
        srl a
        srl a
        add a,FL_FROM_X
        push af
        ld de,(fl_flag)
        ld a,d
        or a
        jr z,.first
        call map_addr
        ld a,(fl_under)
        ld (hl),a
        call draw_cell
.first: pop af
        ld e,a
        ld d,FL_LAND_Y+1
        ld (fl_flag),de
        call map_addr
        ld a,(hl)
        ld (fl_under),a
        ld (hl),FLT_FLAG
        jp draw_cell

fl_sines:                           ; 57.5 times the sine of 15 degrees, 20...
        db 15,20,24,29,33,37,41,44,47,50,52,54,56
fl_circle:                          ; column, row
        db 8,15, 8,14, 8,14, 7,13, 7,13, 7,12, 7,12, 6,12, 6,12, 6,12, 5,11, 5,11, 4,11
