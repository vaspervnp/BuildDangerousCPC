; ---------------------------------------------------------------- a bonus: plates
; After Goth Town: a taverna. Tasha's on the table. Bathman and Robbin' are at either end of the place, throwing plates, some
; at her and some over her. LEFT and RIGHT turn her, SPACE swings the handbag, and with UP it's over her head.
; What's left of them stays on the floor.

        dw plates_init, plates_show, plates_update

PLATES          equ 24
PLATE_SLOTS     equ 4
PLATE_FAST      equ 14              ; from this one on they're quicker
PLATE_LOW       equ 13              ; rows: at her,
PLATE_HIGH      equ 11              ; and over her
PLATE_FLOOR     equ 20              ; where the pieces go
PLATE_FROM      equ 3               ; columns: from here, or going there
PLATE_TO        equ 27
PLATES_X        equ 15              ; hers
PLATE_REACH     equ 4               ; how far off, and nearer
PLATE_POINTS    equ #0050
BAT_FRAMES      equ 11
BAT_OVER        equ 3               ; no good any more

PLP_BATHMAN     equ 0               ; pictures: standing, throwing
PLP_ROBBIN      equ 2
PLP_PLATE       equ 4               ; two
PLP_SMASH       equ 6
PLP_UP          equ 7               ; Tasha, the handbag over her head: right, left
PLATE_PIECES    equ UNI_TILES       ; the first of its tiles: four sorts of pieces

PT_ON           equ 0               ; 0; 1: in the air; more: frames of smash left, and one
PT_WAIT         equ 1
PT_X            equ 2
PT_Y            equ 3
PT_DX           equ 4
PT_SIZE         equ 5

plates_all      equ bonus_own
plates_left     equ plates_all+PLATE_SLOTS*PT_SIZE  ; still to come
plates_next     equ plates_left+1
plates_arms     equ plates_left+2   ; two: frames of throwing left
bat_left        equ plates_left+4   ; frames of a swing
bat_up          equ plates_left+5   ; 1: over her head
plates_side     equ plates_left+6

plates_init:
        ld a,PLATES
        ld (bonus_of),a
        ld (plates_left),a
        ld a,30
        ld (plates_next),a
        ld a,2
        ld (bonus_w),a
        ld hl,PLATE_LOW*256+PLATES_X
        ld (pl_x),hl
        ret

plates_show:
        ld de,PLATE_LOW*256+1
        ld a,PLP_BATHMAN
        call draw_person
        ld de,PLATE_LOW*256+29
        ld a,PLP_ROBBIN
        call draw_person
        ; fall through

; As she is.
plates_her:
        ld de,(pl_x)
        call restore_2x2
        ld a,(bat_left)
        or a
        jp z,player_draw
        ld a,(bat_up)
        or a
        jp z,player_draw            ; (pl_act)
        ld a,(pl_dir)
        add a,PLP_UP
        ld de,(pl_x)
        jp draw_person

plates_update:
        ld hl,plates_arms           ; arms down again
        ld a,(hl)
        or a
        jr z,.other
        dec (hl)
        jr nz,.other
        push hl
        ld de,PLATE_LOW*256+1
        call restore_2x2
        ld de,PLATE_LOW*256+1
        ld a,PLP_BATHMAN
        call draw_person
        pop hl
.other: inc hl
        ld a,(hl)
        or a
        jr z,.bat
        dec (hl)
        jr nz,.bat
        ld de,PLATE_LOW*256+29
        call restore_2x2
        ld de,PLATE_LOW*256+29
        ld a,PLP_ROBBIN
        call draw_person

.bat:   ld hl,bat_left
        ld a,(hl)
        or a
        jr z,.keys
        dec (hl)
        jr nz,.throw
        xor a
        ld (pl_act),a
        call plates_her
        jr .throw
.keys:  ld a,(keys_new)
        bit 4,a                     ; KEY_FIRE
        jr nz,.swing
        ld a,(keys)
        ld hl,pl_dir
        bit 2,a                     ; KEY_LEFT
        jr z,.right
        ld a,(hl)
        or a
        jr nz,.throw
        ld (hl),1
        jr .turned
.right: bit 3,a                     ; KEY_RIGHT
        jr z,.throw
        ld a,(hl)
        or a
        jr z,.throw
        ld (hl),0
.turned:
        call plates_her
        jr .throw
.swing: ld (hl),BAT_FRAMES
        ld a,(keys)
        and 1                       ; KEY_UP
        ld (bat_up),a
        xor 1                       ; ACT_BAG, if it isn't
        ld (pl_act),a
        call plates_her
        ld hl,sfx_bag
        call sfx_play_b

.throw: ld a,(plates_left)
        or a
        jr z,.fly
        ld hl,plates_next
        dec (hl)
        call z,plate_new

.fly:   ld hl,plates_all
        ld b,PLATE_SLOTS
        ld c,0
.one:   push bc
        push hl
        ld a,(hl)
        or a
        call nz,plate_move
        pop hl
        pop bc
        ld a,(hl)
        or a
        jr z,.none
        inc c
.none:  ld de,PT_SIZE
        add hl,de
        djnz .one
        ld a,(plates_left)
        or c
        ld hl,bat_left
        or (hl)
        ret nz
        ld hl,bonus_got
        ld a,(bonus_of)
        sub (hl)
        jr z,.all
        xor a
        jp bonus_end
.all:   inc a
        jp bonus_end

; Another. Whoever's turn it is.
plate_new:
        ld hl,plates_all
        ld de,PT_SIZE
        ld b,PLATE_SLOTS
.free:  ld a,(hl)
        or a
        jr z,.here
        add hl,de
        djnz .free
        ld a,1
        ld (plates_next),a
        ret
.here:  push hl
        ld hl,plates_left
        dec (hl)
        ld a,(hl)                   ; 23 to 0: they come closer and closer together
        add a,34
        ld (plates_next),a
        call rand
        ld b,a
        and 1
        ld (plates_side),a
        ld c,PLATE_LOW
        bit 1,b
        jr z,.row
        ld c,PLATE_HIGH
.row:   pop hl
        ld (hl),1
        inc hl
        ld (hl),2
        inc hl
        or a
        ld e,PLATE_FROM
        ld b,1
        jr z,.from
        ld e,PLATE_TO
        ld b,-1
.from:  ld (hl),e
        inc hl
        ld (hl),c
        inc hl
        ld (hl),b
        ld d,c
        ld a,PLP_PLATE
        call draw_person
        ld a,(plates_side)
        or a
        ld hl,plates_arms
        ld de,PLATE_LOW*256+1
        ld a,PLP_BATHMAN+1
        jr z,.arm
        inc hl
        ld de,PLATE_LOW*256+29
        ld a,PLP_ROBBIN+1
.arm:   ld (hl),12
        push af
        call restore_2x2
        dec d                       ; (it leaves D a row on)
        pop af
        call draw_person
        ld hl,sfx_throw
        jp sfx_play_b

; In: HL = one that's in the air, or in pieces. Trashes everything.
plate_move:
        push hl
        pop ix
        ld e,(ix+PT_X)
        ld d,(ix+PT_Y)
        ld a,(ix+PT_ON)
        dec a
        jr z,.whole
        ld (ix+PT_ON),a
        dec a
        ret nz
        ld (ix+PT_ON),a             ; swept up
        push de
        call restore_2x2
        pop de
        ld a,(pl_y)                 ; she may have been standing in it
        cp d
        ret nz
        jp plates_her
.whole: call .hit
        ret c
        dec (ix+PT_WAIT)
        ret nz
        ld a,(plates_left)
        cp PLATES-PLATE_FAST
        ld a,3
        jr nc,.slow
        dec a
.slow:  ld (ix+PT_WAIT),a
        ld h,d                      ; along it goes
        ld l,e
        ld a,e
        add a,(ix+PT_DX)
        ld e,a
        cp PLATE_FROM-1
        jr z,.away
        cp PLATE_TO+1
        jr z,.away
        ld a,d
        cp PLATE_LOW
        jr nz,.over
        ld a,e                      ; or right into her
        sub PLATES_X-1
        cp 3
        jr c,.hair
.over:  ld (ix+PT_X),e
        call bonus_trail
        ld a,(ix+PT_X)
        rrca
        and 1
        add a,PLP_PLATE
        jp draw_person
.away:  ex de,hl                    ; somebody catches it
        ld (ix+PT_ON),0
        jp restore_2x2
.hair:  ex de,hl                    ; the hair's all right
        ld hl,sfx_thud
        jr .smash

; Is the handbag on its way through it? Out: carry if so.
.hit:   ld a,(bat_left)
        cp BAT_OVER
        ccf
        ret nc
        ld a,(bat_up)
        or a
        ld a,PLATE_LOW
        jr z,.low
        ld a,PLATE_HIGH
.low:   cp d
        jr nz,.no
        ld a,(pl_dir)
        or a
        ld a,e
        jr nz,.left
        sub PLATES_X-1              ; from right in front of her to as far as it goes
        jr .far
.left:  ld a,PLATES_X+1
        sub e
.far:   cp PLATE_REACH+2
        jr nc,.no
        push de
        push ix
        ld de,PLATE_POINTS
        call bonus_one
        pop ix
        pop de
        ld hl,sfx_glass
        call .smash
        scf
        ret
.no:    or a
        ret

; To pieces, at DE. In: HL = with what sound.
.smash: ld (ix+PT_ON),9
        push de
        call sfx_play               ; (it keeps IX)
        pop de
        push de
        call restore_2x2
        pop de
        push de
        ld a,PLP_SMASH
        call draw_person
        call plates_her
        ld b,24                     ; and some of it on the floor
        call bonus_rand
        add a,4
        ld e,a
        ld d,PLATE_FLOOR
        call map_addr
        ld a,(hl)
        or a                        ; (not where there's a leg, or some already)
        jr nz,.enough
        ld a,e
        and 3
        add a,PLATE_PIECES
        ld (hl),a
        call draw_cell
.enough:
        pop de
        ret
