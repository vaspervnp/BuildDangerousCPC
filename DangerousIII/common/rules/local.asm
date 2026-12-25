; ---------------------------------------------------------------- this universe's Thanos
; He goes from room to room, every so often (UH_STAY, and up to five seconds more), and never straight back to the one he's come
; from. She hears his boots before he walks in. He takes one of the floors the room has for him (its
; data: local <min> <max> <row>), and any live trap he passes there he deals with the only way he
; knows: he sets it off, and then he tapes it up. When she isn't in the room he does the same with one,
; just as he leaves.
; The Look stops him, and so does a handbag: whatever he was in the middle of is off.
;
; In Martel (RULE_SNAP) he has an oven glove. A little after he's come into a room with two live traps
; or more in it, he raises it; three seconds later half of them are safe.

LT_WARN         equ 90              ; frames of boots before he comes in
LT_BOOT         equ 15              ; frames a boot
FIX_TIME        equ 45              ; in 2 frames, for the whole job
FIX_TAPE        equ 15              ; ... and the tape goes on with this much left
SNAP_FIRST      equ 90              ; frames in the room before the glove goes up
SNAP_TIME       equ 75              ; in 2 frames, that it's up

; When she arrives in the universe: he's in the last room.
local_start:
        ld a,#ff
        ld (lt_from),a
        xor a
        ld (lt_arrive),a
        ld a,(uni_rooms)
        dec a
        ld (lt_room),a
        call local_floor
        ; fall through

local_stay:
        call rand
        ld l,a
        ld h,0
        ld de,(UNI_ADDR+UH_STAY)
        add hl,de
        ld (lt_timer),hl
        ret

; Out: HL = the data of the room he's in, from its trap list. Trashes AF,DE.
local_room:
        ld a,(lt_room)
        ld e,a
        ld d,0
        ld l,e
        ld h,d
        add hl,hl
        add hl,hl
        add hl,hl
        or a
        sbc hl,de                   ; * ROOM_REC_SIZE (7)
        ld de,UNI_ADDR+UH_ROOMS+4
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        inc hl                      ; past the length
        ret

; Which floor of it he'll take: lt_min, lt_max, lt_y. Trashes everything but IX.
local_floor:
        call local_room
        call past_traps
        ld b,(hl)                   ; how many there are
        inc hl
        push hl
        call rand
        pop hl
.mod:   sub b
        jr nc,.mod
        add a,b
        ld e,a
        add a,a
        add a,e
        ld e,a
        ld d,0
        add hl,de
        ld de,lt_min
        ld bc,3
        ldir
        ret

; She's come into a room: is he in it?
local_init:
        xor a
        ld (lt_arrive),a
        ld a,(lt_room)
        ld hl,cur_room
        cp (hl)
        ret nz
; There he is.
local_appear:
        ld ix,people
        ld a,(lt_min)
        ld (ix+P_MIN),a
        ld a,(lt_max)
        ld (ix+P_MAX),a
        ld a,(lt_y)
        ld (ix+P_Y),a
        ld (ix+P_HOW),HOW_WELL
        call person_enter
        ld (ix+P_KIND),KIND_LOCAL
        ld (ix+P_ACT),ACTS_LOCAL
        xor a
        ld (lt_glove),a
        ld a,(UNI_ADDR+UH_RULES)
        and RULE_SNAP
        jr z,.meet
        ld a,SNAP_FIRST
        ld (lt_snap),a
        jr .glove
.meet:  xor a
        ld (lt_snap),a
.glove: ld hl,told_kinds
        bit KIND_LOCAL,(hl)
        ret nz
        set KIND_LOCAL,(hl)
        ld a,(UNI_ADDR+UH_LOCAL)
        jp caption_show

; Every frame she's on her feet: where he's going next.
local_update:
        ld a,(people_on)
        or a
        ret z
        ld a,(lt_arrive)
        or a
        jr nz,.coming
        ld a,(people+P_KIND)        ; not while he's in the middle of something, or flat on his back
        or a
        jr z,.count
        ld a,(people+P_HOW)
        or a
        ret nz
.count: ld hl,(lt_timer)
        dec hl
        ld (lt_timer),hl
        ld a,h
        or l
        ret nz
        ld ix,people                ; time to go
        ld a,(ix+P_KIND)
        or a
        jr z,.away
        ld (ix+P_KIND),0
        call person_redraw
        jr local_move
.away:  call local_fix_away
        jr local_move
.coming:
        dec a
        ld (lt_arrive),a
        jr nz,.boots
        call local_appear
        jp people_draw
.boots: sub LT_BOOT
        ret c
        jr nz,.boots
        ld hl,sfx_boot
        jp sfx_play_b

; Through one of its doors, not the one he came by if there's another.
local_move:
        call local_stay
        call rand
        and 3
        ld c,a                      ; C = the exit to try first
        ld a,(lt_room)
        ld e,a
        ld d,0
        ld l,e
        ld h,d
        add hl,hl
        add hl,hl
        add hl,hl
        or a
        sbc hl,de
        ld de,UNI_ADDR+UH_ROOMS+4+2
        add hl,de                   ; HL = its exits
        ld b,4
        ld e,#ff                    ; E = the way he came, for want of a better
.try:   push hl
        ld a,c
        add a,l
        ld l,a
        jr nc,.page
        inc h
.page:  ld a,(hl)
        pop hl
        cp NO_EXIT
        jr z,.next
        ld d,a
        ld a,(lt_from)
        cp d
        ld a,d
        jr nz,.go
        ld e,a
.next:  ld a,c
        inc a
        and 3
        ld c,a
        djnz .try
        ld a,e
        cp #ff
        ret z                       ; nowhere to go
.go:    ld hl,lt_room
        ld b,(hl)
        ld (hl),a
        ld a,b
        ld (lt_from),a
        call local_floor
        ld a,(lt_room)
        ld hl,cur_room
        cp (hl)
        ret nz
        ld a,LT_WARN
        ld (lt_arrive),a
        ret

; In the room, on his feet: is there anything live at hand? In: IX.
local_look:
        ld hl,lt_snap
        ld a,(hl)
        or a
        jr z,.trap
        dec (hl)
        jr nz,.trap
        call live_here              ; is it worth it?
        cp 2
        jr c,.trap
        ld a,1
        ld (lt_glove),a
        ld (ix+P_HOW),HOW_BUSY
        ld (ix+P_OUT),SNAP_TIME
        ld hl,sfx_glove
        call sfx_play
        call person_redraw
        ld a,STR_GLOVE
        jp caption_show
.trap:  xor a
        ld (lt_glove),a
        ld (ix+P_SKIP),#ff
        ld c,TRAP_LIVE
        call person_trap
        ret nc
        ld (lt_trap),hl
        inc hl
        inc hl
        ld a,(hl)
        call sfx_trap               ; he has to be sure
        ld (ix+P_HOW),HOW_BUSY
        ld (ix+P_OUT),FIX_TIME
        jp person_redraw

; What he was busy with is over: person_update.
local_done:
        ld a,(lt_glove)
        or a
        jp z,person_redraw
        xor a
        ld (lt_glove),a
        push ix
        call person_redraw
        ld hl,sfx_snap
        call sfx_play
        call live_here              ; half of them, and half a one's a whole one
        inc a
        srl a
        ld b,a
        ld hl,(room_traps)
        inc hl
.look:  push bc
.next:  inc hl
        inc hl
        inc hl
        ld a,(hl)
        inc hl
        cp TRAP_LIVE
        jr nz,.next                 ; (there are that many: it was counted)
        push hl
        ld bc,-TRAP_SIZE
        add hl,bc
        push hl
        call trap_tape
        pop hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        call draw_cell
        pop hl
        pop bc
        djnz .look
        call people_draw
        pop ix
        ld a,STR_SNAP
        jp caption_show

; Out: A = how many live traps there are in this room. Trashes BC,DE,HL.
live_here:
        ld hl,(room_traps)
        ld b,(hl)
        inc hl
        inc hl
        inc hl
        inc hl
        ld de,TRAP_SIZE
        ld c,0
        inc b
        jr .next
.look:  ld a,(hl)
        cp TRAP_LIVE
        jr nz,.no
        inc c
.no:    add hl,de
.next:  djnz .look
        ld a,c
        ret

local_busy:
        ld a,(lt_glove)
        or a
        ret nz
        ld a,(ix+P_OUT)
        cp FIX_TAPE
        ret nz
        ld hl,(lt_trap)
        call trap_tape
        ld hl,(lt_trap)
        ld e,(hl)
        inc hl
        ld d,(hl)
        call draw_cell
        call people_draw
        ld a,(lt_shut)              ; (there may be something more to say)
        or a
        ret nz
        ld a,(UNI_ADDR+UH_FIX)
        jp caption_show

; In: HL = trap: it's as safe as he can make it. Out: lt_shut = 1 if that's shut the way out.
trap_tape:
        inc hl
        inc hl
        inc hl
        ld (hl),TRAP_TAPED
        ld hl,danger_live
        dec (hl)
        ld hl,sfx_rip
        call sfx_play
        xor a
        ld (lt_shut),a
        jp danger_changed

; Somewhere else, and he's just leaving: one live trap within his beat.
local_fix_away:
        call local_room
        ld b,(hl)
        inc hl
        inc b
        jr .next
.look:  push hl
        ld a,(lt_min)
        ld e,a
        ld a,(lt_max)
        inc a
        sub e
        ld d,a                      ; D = how far his reach goes, from E
        ld a,(hl)
        sub e
        cp d
        jr z,.across
        jr nc,.no
.across:
        inc hl
        ld a,(lt_y)
        inc a
        sub (hl)
        cp REACH_H
        jr nc,.no
        inc hl
        inc hl
        ld a,(hl)
        cp TRAP_LIVE
        jr nz,.no
        pop hl
        call trap_tape
        ld a,(lt_shut)
        or a
        ret nz
        ld a,STR_RIP
        jp caption_show
.no:    pop hl
        ld de,TRAP_SIZE
        add hl,de
.next:  djnz .look
        ret

; Somebody's told him where she is: if he's anywhere else, and on his feet, he's on his way.
local_called:
        ld a,(people+P_KIND)        ; (he's here)
        ld hl,lt_arrive
        or (hl)
        ret nz
        ld a,(cur_room)
        ld hl,lt_room
        ld b,(hl)
        ld (hl),a
        ld a,b
        cp (hl)
        jr z,.floor
        ld (lt_from),a
.floor: call local_floor
        call local_stay
        ld a,LT_WARN
        ld (lt_arrive),a
        ret
