; ---------------------------------------------------------------- what's wrong with this universe
; Three things that go on by themselves, by UH_RULES: time that hiccups, a ship that's being shot at, and
; Trebles. (Lights out is in extras.asm, the Snap in local.asm.)

; The test harness pokes this to 0 for scripts that need things to stay as they are.
twists_on:      db 1

; When she arrives in a universe.
twists_start:
        xor a
        ld (roll_dir),a
        ld (jolt_left),a
        ld (back_n),a
        ld (back_at),a
        ld (long_note),a
        ld hl,0
        ld (back_trap),hl
        call jolt                   ; (A = 0)
        call back_next
        jp hit_next

; Every frame, before she moves.
twists_update:
        ld hl,jolt_left             ; whatever else is going on
        ld a,(hl)
        or a
        jr z,.jolted
        dec (hl)
        ld a,0
        call z,jolt
.jolted:
        ld a,(twists_on)
        or a
        ret z
        ld a,(pl_state)
        or a
        ret nz
        ld a,(UNI_ADDR+UH_RULES)
        bit 2,a                     ; RULE_BACK
        jr nz,back_update
        push af
        bit 3,a                     ; RULE_HIT
        call nz,hit_update
        pop af
        bit 4,a                     ; RULE_TREBLES
        jp nz,trebles_update
        ret

; ---------------------------------------------------------------- five seconds, backwards
; The TARDY hiccups, and she walks back the way she came, through doors and all. GP Weird gets the
; breath back too; and a trap she's set off meanwhile is taped up. It never happened. (She keeps the
; points.)

BACK_PACE       equ 4               ; frames an entry: a power of two
BACK_KEPT       equ 64              ; how many: five seconds. A power of two
BACK_BREATH     equ 5
BACK_GAP        equ 1300            ; frames between hiccups, and up to 1023 more

back_next:
        call rand
        and 3
        ld h,a
        push hl
        call rand
        pop hl
        ld l,a
        ld de,BACK_GAP
        add hl,de
        ld (back_timer),hl
        ret

; In: A = which entry. Out: HL = it. Trashes AF,DE.
back_entry:
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        ld de,back_buf
        add hl,de
        ret

back_update:
        ld hl,back_tick
        inc (hl)
        ld a,(hl)
        and BACK_PACE-1
        jr nz,.timer
        ld hl,back_age
        inc (hl)
        jr nz,.age
        dec (hl)
.age:   ld a,(back_at)
        ld b,a
        call back_entry
        ld a,(cur_room)
        ld (hl),a
        inc hl
        ld de,(pl_x)
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ld a,(pl_dir)
        ld (hl),a
        ld a,b
        inc a
        and BACK_KEPT-1
        ld (back_at),a
        ld hl,back_n
        ld a,(hl)
        cp BACK_KEPT
        jr z,.timer
        inc (hl)
.timer: ld hl,(back_timer)
        dec hl
        ld (back_timer),hl
        ld a,h
        or l
        ret nz
        ld a,(pl_jump)              ; not in the air, and not in the middle of a swing
        ld hl,pl_act
        or (hl)
        jr z,.now
        ld hl,1
        ld (back_timer),hl
        ret
.now:   call sense_hide
        ld a,(th_on)                ; what's in the air stays in the past
        or a
        jr z,.clear
        xor a
        ld (th_on),a
        ld de,(th_x)
        ld a,e
        cp MAP_W
        call c,draw_cell
.clear: xor a
        ld (pl_duck),a
        ld (pl_climb),a
        ld (pl_wait),a
        ld (pl_slip),a
        ld a,PS_BACK
        ld (pl_state),a
        ld hl,sfx_back
        call sfx_play
        ld a,STR_BACK
        jp caption_show

; Every frame while it lasts: player_update.
back_play:
        ld hl,back_tick
        inc (hl)
        ld a,(hl)
        rra
        ret c
.next:  ld hl,back_n
        ld a,(hl)
        or a
        jr z,.done
        dec (hl)
        ld a,(back_at)
        dec a
        and BACK_KEPT-1
        ld (back_at),a
        call back_entry
        ld c,(hl)                   ; room
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld a,(hl)
        ld (pl_dir),a
        ld a,(cur_room)
        cp c
        jr nz,.room
        ld hl,(pl_x)
        or a
        sbc hl,de
        jr z,.next                  ; she stood about: that doesn't take any time at all
        push de
        ld de,(pl_x)
        call restore_2x2
        pop de
        ld (pl_x),de
        ld hl,pl_anim
        ld a,(hl)
        xor 1
        ld (hl),a
        jp people_draw
.room:  ld (pl_x),de
        ld a,c
        jp room_change

.done:  xor a                       ; PS_WALK
        ld (pl_state),a
        call back_next
        ld hl,(breath_left)         ; the breath as well
        ld de,BACK_BREATH
        add hl,de
        ld de,(breath_max)
        or a
        sbc hl,de
        jr c,.breath
        ld hl,0
.breath:
        add hl,de
        ld (breath_left),hl
        call breath_show
        ld hl,(back_trap)
        ld a,h
        or l
        jr z,.drawn
        ld a,(back_age)
        cp BACK_KEPT+1
        jr nc,.drawn
        push hl
        inc hl
        inc hl
        inc hl
        ld a,(hl)
        pop hl
        cp TRAP_LIVE                ; (unless somebody's seen to it already)
        jr nz,.drawn
        push hl
        call trap_tape
        pop hl
        ld de,(room_traps)          ; is it in this room?
        push hl
        or a
        sbc hl,de
        ld a,h
        ld b,l
        pop hl
        or a
        jr nz,.said
        ld a,b
        cp TRAP_SIZE*12+1
        jr nc,.said
        ld e,(hl)
        inc hl
        ld d,(hl)
        call draw_cell
.said:  ld a,STR_UNDONE
        call caption_show
.drawn: ld hl,0
        ld (back_trap),hl
        jp people_draw

; ---------------------------------------------------------------- the ship's hit
; Everybody throws themselves to one side, whether it leans or not. Every floor is a belt while it lasts
; (player.asm), and people.asm has them all going the same way.

HIT_GAP         equ 650             ; frames between, and up to 511 more
HIT_TIME        equ 70
HIT_JOLT        equ 7

hit_next:
        call rand
        and 1
        ld h,a
        push hl
        call rand
        pop hl
        ld l,a
        ld de,HIT_GAP
        add hl,de
        ld (hit_timer),hl
        ret

hit_update:
        ld hl,(hit_timer)
        dec hl
        ld (hit_timer),hl
        ld a,h
        or l
        ret nz
        ld hl,roll_dir
        ld a,(hl)
        or a
        ld (hl),0
        jr nz,hit_next              ; steady again
        push hl
        call rand
        pop hl
        rra
        ld a,TILEF_BELT_R
        jr nc,.way
        add a,a                     ; TILEF_BELT_L
.way:   ld (hl),a
        ld hl,HIT_TIME
        ld (hit_timer),hl
        ld a,HIT_JOLT
        ld (jolt_left),a
        call jolt
        ld hl,sfx_hit
        call sfx_play
        ld hl,told
        bit TOLD_HIT,(hl)
        ret nz
        set TOLD_HIT,(hl)
        ld a,STR_HIT
        jp caption_show

; ---------------------------------------------------------------- Trebles
; Small, round and furry. There's one in every room; and each time GP Weird holds a long note there are
; twice as many. They don't do anything. They're just very difficult to walk through. The handbag clears a
; path. They're tiles, on the feet row of a floor, wherever there's nothing else (TILE_BLACK).

TREBLES_MAX     equ 16
TREBLE_DELAY    equ 9               ; frames a step, through them

; She's come into a room.
trebles_enter:
        xor a
        ld (trebles),a
        ld (trebles_due),a
        ld (long_note),a
        ld a,(UNI_ADDR+UH_RULES)
        and RULE_TREBLES
        ret z
        ld a,(twists_on)
        ld (trebles_due),a          ; the one
        ret

trebles_update:
        ld hl,long_note
        ld a,(hl)
        ld (hl),0
        or a
        jr z,.come
        ld a,(trebles)
        or a
        ld b,a                      ; as many again
        jr z,.come
        add a,a
        cp TREBLES_MAX+1
        jr c,.room
        ld a,TREBLES_MAX
        sub b
        ld b,a
.room:  ld a,b
        ld (trebles_due),a
        ld hl,told
        bit TOLD_TREBLES,(hl)
        jr nz,.come
        ld a,(trebles)              ; (one's nothing to talk about)
        cp 2
        jr c,.come
        set TOLD_TREBLES,(hl)
        ld a,STR_TREBLES
        call caption_show
.come:  ld hl,trebles_due           ; one a frame
        ld a,(hl)
        or a
        ret z
        call rand
        and MAP_W-1
        ld e,a
        call rand
        and 3
        ret z                       ; (next time)
        ld d,HUD_ROWS-1
.storey:
        ld b,a
        ld a,d
        add a,7
        ld d,a
        ld a,b
        dec a
        jr nz,.storey
        call map_addr
        ld a,(hl)
        or a                        ; TILE_BLACK
        ret nz
        ld a,(pl_x)                 ; not on her
        sub e
        inc a
        cp 3
        ret c
        push hl
        ld bc,MAP_W
        add hl,bc
        ld a,(hl)
        pop hl
        cp TILE_FLOOR
        ret nz
        ld (hl),TILE_TREBLE
        ld hl,trebles
        inc (hl)
        ld hl,trebles_due
        dec (hl)
        call draw_cell
        jp people_draw

; Out: carry if she's up to her ankles in them. Trashes AF,DE,HL.
treble_under:
        ld a,(trebles)
        or a
        ret z
        ld de,(pl_x)
        inc d
        call map_addr
        ld a,(hl)
        cp TILE_TREBLE
        scf
        ret z
        inc hl
        ld a,(hl)
        cp TILE_TREBLE
        scf
        ret z
        or a
        ret

; The handbag's been round: from a cell behind her to as far as it reaches. Trashes everything.
trebles_sweep:
        ld a,(trebles)
        or a
        ret z
        ld de,(pl_x)
        inc d
        ld a,(pl_dir)
        or a
        ld a,e
        jr z,.from
        sub BAG_REACH
.from:  dec a
        ld e,a
        ld b,BAG_REACH+4
.cell:  ld a,e
        cp MAP_W
        jr nc,.next
        call map_addr
        ld a,(hl)
        cp TILE_TREBLE
        jr nz,.next
        ld (hl),TILE_BLACK
        ld hl,trebles
        dec (hl)
        push bc
        call draw_cell
        pop bc
.next:  inc e
        djnz .cell
        jp people_draw

; ---------------------------------------------------------------- the transporter
; She's come out of a small portal. In Star Trip (RULE_BAG) her handbag's there before her, and anybody
; on that floor within reach of it has met it.
bag_first:
        ld a,(UNI_ADDR+UH_RULES)
        and RULE_BAG
        ret z
        ld ix,people
        ld bc,PEOPLE_MAX*256        ; C: anybody?
.one:   push bc
        ld a,(ix+P_KIND)
        or a
        jr z,.no
        ld a,(ix+P_Y)
        ld hl,pl_y
        cp (hl)
        jr nz,.no
        ld a,OUT_BAG
        call person_bagged
        pop bc
        inc c
        push bc
.no:    ld de,P_SIZE
        add ix,de
        pop bc
        djnz .one
        ld a,c
        or a
        ret z
        ld a,STR_BAG_FIRST
        jp caption_show
