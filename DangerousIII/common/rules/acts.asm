; ---------------------------------------------------------------- what she does
; SPACE: whoever's in front of her, or whatever's coming at her, gets the handbag. Otherwise it's for
; tape (traps.asm). With neither in reach it's a swing at nothing, which is also good for the nerves.
; M: the Look. Everybody on her floor, in front of her, stops where they are. Then it has to be worked
; up again.

BAG_FRAMES      equ 14
BAG_REACH       equ 3               ; cells in front of her
LOOK_FRAMES     equ 22
LOOK_FULL       equ 250             ; in 2 frames: ten seconds
LOOK_PARTS      equ 64

ACT_BAG         equ 1
ACT_LOOK        equ 2

; Every frame, before she moves.
acts_update:
        ld a,(pl_state)
        or a
        ret nz
        ld a,(tick)
        and 1
        jr nz,.keys
        ld hl,look_left             ; working it up
        ld a,(hl)
        cp LOOK_FULL
        jr z,.keys
        inc (hl)
        ld a,(hl)
        and 3
        call z,panel_look
        ld a,(look_left)
        cp LOOK_FULL
        call z,panel_look
.keys:  ld hl,pl_act                ; busy with one
        ld a,(hl)
        or a
        jr z,.free
        ld hl,pl_act_left
        dec (hl)
        ret nz
        xor a
        ld (pl_act),a
        ld de,(pl_x)
        call restore_2x2
        jp people_draw
.free:  ld a,(pl_jump)
        ld hl,pl_onladder
        or (hl)
        ret nz
        ld a,(keys_new)
        bit 4,a                     ; KEY_FIRE
        jr nz,.fire
        bit 5,a                     ; KEY_MARK
        ret z

        ld a,(look_left)            ; the Look
        cp LOOK_FULL
        jr nz,.not_yet
        xor a
        ld (look_left),a
        call panel_look
        ld a,ACT_LOOK
        ld b,LOOK_FRAMES
        call act_start
        ld hl,sfx_look
        call sfx_play
        xor a
        ld (look_posted),a
        ld ix,people
        ld b,PEOPLE_MAX
.look:  push bc
        call person_ahead
        jr nc,.next
        ld a,(ix+P_HOW)
        cp HOW_LOOKED_AT
        jr nc,.next                 ; (as good as)
        ld (ix+P_HOW),HOW_LOOKED_AT
        ld (ix+P_OUT),OUT_LOOK
        ld a,(ix+P_KIND)
        cp KIND_BAMBIS
        jr nz,.next
        call followers_up           ; he's delighted
        ld a,1
        ld (look_posted),a
.next:  ld de,P_SIZE
        add ix,de
        pop bc
        djnz .look
        call people_draw
        call farce
        ret c
        ld a,(look_posted)
        or a
        ld a,STR_HASHTAG
        jp nz,followers_say
        ld hl,told
        bit TOLD_LOOK,(hl)
        ret nz
        set TOLD_LOOK,(hl)
        ld a,STR_LOOK
        jp caption_show
.not_yet:
        ld hl,sfx_no
        jp sfx_play_b

.fire:  call bag_wanted             ; the handbag first, if there's someone for it
        jr c,.bag
        call trap_in_reach
        jp c,vig_start
.bag:   ld a,ACT_BAG
        ld b,BAG_FRAMES
        call act_start
        ld hl,sfx_bag
        call sfx_play_b
        ld ix,people
        ld b,PEOPLE_MAX
.swing: push bc
        call bag_reaches
        ld a,OUT_BAG
        call c,person_bagged
        ld de,P_SIZE
        add ix,de
        pop bc
        djnz .swing
        jp trebles_sweep

; In: A = ACT_*, B = frames of it.
act_start:
        ld (pl_act),a
        ld a,b
        ld (pl_act_left),a
        ld (pl_wait),a
        xor a
        ld (pl_duck),a
        call sense_hide
        ld de,(pl_x)
        call restore_2x2
        jp people_draw

; Out: carry if IX is there, on her storey, in front of her and up to it (or on top of her). Trashes AF,C.
person_ahead:
        ld a,(ix+P_KIND)
        or a
        ret z
        ld a,(ix+P_Y)
        ld hl,pl_y
        sub (hl)
        add a,3
        cp 7
        ret nc
        ld a,(ix+P_X)
        ld hl,pl_x
        sub (hl)                    ; how far to her right
        ld c,a
        ld a,(pl_dir)
        or a
        ld a,c
        jr z,.right
        neg
.right: inc a                       ; (one behind her will do)
        cp MAP_W+1
        ret                         ; C = signed; A = how far ahead, + 1

; Out: carry if a handbag would do for IX.
bag_reaches:
        call person_ahead
        ret nc
        cp BAG_REACH+2
        ret nc
        ld a,(ix+P_HOW)
        cp HOW_BAGGED               ; (not when they're down)
        ret

; Out: carry if there's anybody, or anything, that wants one. Trashes everything.
bag_wanted:
        call thing_ahead
        ret c
        ld ix,people
        ld b,PEOPLE_MAX
.one:   push bc
        call bag_reaches
        pop bc
        ret c
        ld de,P_SIZE
        add ix,de
        djnz .one
        or a
        ret

; Out: carry if something thrown is about to get to her, from in front. Trashes AF,BC,HL.
thing_ahead:
        ld a,(th_on)
        or a
        ret z
        ld a,(th_hers)
        or a
        jr nz,.no
        ld a,(th_row)               ; head or feet
        ld hl,pl_y
        sub (hl)
        cp 2
        ret nc
        ld a,(th_x)
        ld hl,pl_x
        sub (hl)
        ld b,a
        ld a,(pl_dir)
        or a
        ld a,b
        jr z,.right
        ld a,1                      ; from her other column
        sub b
.right: cp 6
        ret
.no:    or a
        ret

; While the bag's in the air: does it meet anything?
bag_meets_thing:
        ld a,(pl_act)
        cp ACT_BAG
        ret nz
        call thing_ahead
        ret nc
        ld a,1
        ld (th_hers),a
        ld hl,th_dx
        ld a,(hl)
        neg
        ld (hl),a
        ld hl,sfx_thwack
        jp sfx_play
