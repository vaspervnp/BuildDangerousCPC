; ---------------------------------------------------------------- everybody else
; Four at the most, in a room: the universe's own Thanos, when he's in it (local.asm), and two more
; from the room's data, each on a floor of their own: one who throws things, one who gets in the way. And
; in a room or two of every universe, Bambis.
; What can happen to one can happen to all of them: the Look, the handbag, and any live trap they
; walk past, which goes off. That's what live means.
;
; They all stand still while she's busy with a trap, a telephone or a card.

PEOPLE_MAX      equ 4               ; slot 0 is the Thanos's
P_KIND          equ 0               ; 0: nobody
P_X             equ 1
P_Y             equ 2
P_MIN           equ 3               ; where they turn round
P_MAX           equ 4
P_DIR           equ 5               ; 0 right, 1 left
P_ANIM          equ 6
P_STEP          equ 7               ; frames until the next
P_HOW           equ 8               ; HOW_*
P_OUT           equ 9               ; ... for this much longer, in 2 frames
P_TIMER         equ 10              ; dw, until the next throw, or a word
P_SKIP          equ 12              ; the column of a trap that's had them already, or #ff
P_ACT           equ 13              ; ACTS_*
P_SIZE          equ 14

KIND_LOCAL      equ 1               ; the order of a universe's pictures: 2 to 5 are the others
KIND_BAMBIS     equ 6               ; the nephew: he's the same everywhere, but for what's on his head

ACTS_LOCAL      equ 0               ; what they do all day: go round after her (local.asm),
ACTS_THROWS     equ 1               ; throw things at her,
ACTS_TALKS      equ 2               ; tell her about it;
ACTS_CREEPS     equ 3               ; come at her, when she isn't looking;
ACTS_KEEN       equ 4               ; look for a live trap to walk into;
ACTS_SELFIE     equ 5               ; or have their picture taken with her

HOW_WELL        equ 0
HOW_BUSY        equ 1               ; a thing in the air to throw; or taping something up
HOW_LOOKED_AT   equ 2
HOW_BAGGED      equ 3
HOW_CAUGHT      equ 4               ; by a trap

PEOPLE_FRAMES   equ 6               ; walking right (2), left (2), busy, out cold
PF_BUSY         equ 4
PF_OUT          equ 5

OUT_LOOK        equ 100             ; 4 s
OUT_BAG         equ 150             ; 6 s
OUT_TRAP        equ 200             ; 8 s
FLICKER         equ 30              ; ... of which, twitching

THROW_FIRST     equ 60              ; frames in the room before anything's thrown
THROW_WINDUP    equ 24              ; the warning
THROW_LOOK      equ 12              ; she isn't on this floor: look again
THROW_REST      equ 220             ; and up to 127 more
BUMP_REST       equ 300             ; before having another word
BUMP_FRAMES     equ 60              ; how long she has to listen
HIT_STUN        equ 28
SELFIE          equ 100             ; frames: hold it... hold it...
SELFIE_REST     equ 400             ; and before he wants another
FOLLOW_FIRST    equ 14              ; to begin with

THING_SPEED     equ 3               ; frames a cell

SCORE_VICTIM    equ #0200
SCORE_RETURN    equ #0200

; By ACTS_*: frames a step.
people_pace:    db 10, 14, 12, 8, 11, 9
KEEN_PACE       equ 6               ; when there is one
ROLL_PACE       equ 5               ; with the whole ship helping

; The test harness pokes this to 0 for scripts written without them.
people_on:      db 1
; And without Bambis.
bambis_on:      db 1

; In: B = which slot (0-2). Out: IX = it. Trashes AF,DE.
person_at:
        ld ix,people
        ld de,P_SIZE
        ld a,b
        or a
        ret z
.next:  add ix,de
        dec a
        jr nz,.next
        ret

; Out: HL = the room's data after its traps: how many floors the Thanos has here, and so on.
; In: HL = the room's trap list. Trashes AF,DE.
past_traps:
        ld a,(hl)
        inc hl
        add a,a
        add a,a
        ld e,a
        ld d,0
        add hl,de
        ret

; When a room has been loaded: who's in it?
people_init:
        ld hl,people
        ld de,people+1
        ld bc,PEOPLE_MAX*P_SIZE-1
        ld (hl),0
        ldir
        xor a
        ld (th_on),a
        ld a,(people_on)
        or a
        ret z
        ld hl,(room_traps)
        call past_traps
        ld a,(hl)                   ; his floors, 3 bytes each
        inc hl
        ld e,a
        add a,a
        add a,e
        ld e,a
        ld d,0
        add hl,de
        ld b,(hl)                   ; how many others
        inc hl
        ld ix,people+P_SIZE
        inc b
        jr .next
.one:   ld a,(hl)                   ; kind, min, max, row
        ld (ix+P_KIND),a
        push hl
        cp KIND_BAMBIS
        jr z,.nephew
        call kind_entry
        ld a,(hl)
        jr .act
.nephew:
        ld a,(bambis_on)
        or a
        jr nz,.here
        ld (ix+P_KIND),a
.here:  ld a,ACTS_SELFIE
.act:   pop hl
        ld (ix+P_ACT),a
        inc hl
        ld a,(hl)
        ld (ix+P_MIN),a
        inc hl
        ld a,(hl)
        ld (ix+P_MAX),a
        inc hl
        ld a,(hl)
        ld (ix+P_Y),a
        inc hl
        push hl
        call person_enter
        ld (ix+P_TIMER),THROW_FIRST
        pop hl
        ld de,P_SIZE
        add ix,de
.next:  djnz .one
        jp local_init

; In: A = kind, 2 to 5. Out: HL = its entry in the universe's header: db ACTS_*, STR_*. Trashes AF,DE.
kind_entry:
        sub KIND_LOCAL+1
        add a,a
        ld e,a
        ld d,0
        ld hl,UNI_ADDR+UH_KINDS
        add hl,de
        ret

; Out: Z, and A = STR_*, if IX's kind hasn't spoken in this universe yet. Trashes B,DE,HL.
kind_speaks:
        ld b,(ix+P_KIND)
        ld a,1
.bit:   rlca
        djnz .bit
        ld hl,told_kinds
        ld b,a
        and (hl)
        ret nz
        ld a,b
        or (hl)
        ld (hl),a
        ld a,(ix+P_KIND)
        call kind_entry
        inc hl
        ld a,(hl)
        cp a
        ret

; At the end of the floor that's further from her, walking her way. In: IX. Trashes AF.
person_enter:
        ld (ix+P_SKIP),#ff
        ld (ix+P_STEP),10
        ld a,(pl_x)
        cp MAP_W/2
        ld a,(ix+P_MIN)
        ld (ix+P_DIR),0
        jr nc,.put
        ld a,(ix+P_MAX)
        ld (ix+P_DIR),1
.put:   ld (ix+P_X),a
        ret

; Everyone, and then her, since she's in front. Trashes everything but IX.
people_draw:
        push ix
        ld ix,people
        ld b,PEOPLE_MAX
.one:   push bc
        ld a,(ix+P_KIND)
        or a
        call nz,person_draw
        ld de,P_SIZE
        add ix,de
        pop bc
        djnz .one
        pop ix
        ld a,(pl_state)
        dec a                       ; (a vignette draws her itself)
        ret z
        jp player_draw

person_draw:
        ld a,(ix+P_HOW)
        ld c,PF_BUSY
        cp HOW_BUSY
        jr z,.frame
        cp HOW_BAGGED
        ld c,PF_OUT
        jr z,.frame
        jr c,.walking
        ld a,(ix+P_OUT)             ; caught: twitching, then flat out
        cp OUT_TRAP-FLICKER
        jr c,.frame
        bit 1,a
        jr z,.frame
        ld c,PF_BUSY
        jr .frame
.walking:
        ld a,(ix+P_DIR)
        add a,a
        add a,(ix+P_ANIM)
        ld c,a
.frame: ld e,(ix+P_X)
        ld d,(ix+P_Y)
        ld a,(ix+P_KIND)            ; * PEOPLE_FRAMES
        cp KIND_BAMBIS
        ld b,a
        ld a,c
        jp z,draw_bambis
        ld a,b
        dec a
        ld b,a
        add a,a
        add a,b
        add a,a
        add a,c
        jp draw_person

; Every frame, after she's moved.
people_update:
        ld a,(pl_state)
        or a
        ret nz
        ld hl,tick
        inc (hl)
        call local_update
        ld ix,people
        ld b,PEOPLE_MAX
.one:   push bc
        ld a,(ix+P_KIND)
        or a
        push ix                     ; (an Angel can put her in another room, with others in it)
        call nz,person_update
        pop ix
        ld de,P_SIZE
        add ix,de
        pop bc
        ld a,(pl_state)             ; (that was the last of her curlers)
        or a
        ret nz
        djnz .one
        call thing_update
        ld a,(pl_state)
        or a
        ret nz
        ; fall through

; If she's moved, and someone's close, she's rubbed some of them out.
people_touch_up:
        ld hl,(pl_x)
        ld de,(people_seen)
        ld (people_seen),hl
        or a
        sbc hl,de
        ret z
        ld ix,people
        ld b,PEOPLE_MAX
        ld de,P_SIZE
.near:  ld a,(ix+P_KIND)
        or a
        jr z,.next
        call person_near
        jp c,people_draw
.next:  add ix,de
        djnz .near
        ret

; Out: carry if IX is within three cells of her each way. Trashes A,C.
person_near:
        ld a,(pl_x)
        sub (ix+P_X)
        add a,3
        cp 7
        ret nc
        ld a,(pl_y)
        sub (ix+P_Y)
        add a,3
        cp 7
        ret

; One of them. In: IX.
person_update:
        ld a,(ix+P_HOW)
        or a
        jr z,.well
        ld a,(tick)                 ; indisposed
        rra
        ret c
        dec (ix+P_OUT)
        jr z,.better
        ld a,(ix+P_HOW)
        cp HOW_BUSY
        jp z,person_busy
        cp HOW_CAUGHT
        ret nz
        ld a,(ix+P_OUT)
        cp OUT_TRAP-FLICKER
        ret c
        rra
        ret c
        jr person_redraw
.better:
        ld a,(ix+P_HOW)
        ld (ix+P_HOW),HOW_WELL
        cp HOW_BUSY
        jr nz,.up
        ld a,(ix+P_ACT)
        cp ACTS_THROWS
        jp z,thing_throw
        or a                        ; ACTS_LOCAL
        jp z,local_done
        cp ACTS_SELFIE
        jp z,selfie_posted
        jr person_redraw
.up:    ld a,(ix+P_ACT)
        cp ACTS_KEEN
        jr nz,person_redraw
        ld (ix+P_SKIP),#ff          ; there's always another of those
        jr person_redraw

.well:  ld a,(ix+P_ACT)
        cp ACTS_CREEPS
        jp z,person_creeps
        call person_walk
        ld a,(ix+P_ACT)
        or a                        ; ACTS_LOCAL
        jp z,local_look
        ld c,TRAP_LIVE
        call person_trap            ; oh dear
        jp c,person_caught
        ld a,(ix+P_ACT)
        cp ACTS_THROWS
        jp z,person_throws
        cp ACTS_KEEN
        ret z
        cp ACTS_SELFIE
        jp z,person_selfie
        jp person_talks

; Where they are, again. In: IX.
person_redraw:
        ld e,(ix+P_X)
        ld d,(ix+P_Y)
        push ix
        call restore_2x2
        pop ix
        jp people_draw

; A step, when it's time for one; at either end they turn round.
person_walk:
        dec (ix+P_STEP)
        ret nz
        ld e,(ix+P_ACT)
        ld d,0
        ld hl,people_pace
        add hl,de
        ld a,(hl)
        ld (ix+P_STEP),a
        ld a,(roll_dir)
        or a
        jr z,.steady
        rlca                        ; TILEF_BELT_L: that way, everybody
        and 1
        ld (ix+P_DIR),a
        ld (ix+P_STEP),ROLL_PACE
        jr .step
.steady:
        ld a,(ix+P_ACT)
        cp ACTS_KEEN
        call z,keen_look
.step:  ld a,(ix+P_ANIM)
        xor 1
        ld (ix+P_ANIM),a
        ld e,(ix+P_X)
        ld d,(ix+P_Y)
        push de
        ld a,(ix+P_DIR)
        or a
        ld a,e
        jr nz,.left
        cp (ix+P_MAX)
        jr nc,.turn
        inc a
        jr .set
.left:  cp (ix+P_MIN)
        jr z,.turn
        jr c,.turn
        dec a
.set:   ld (ix+P_X),a
        jr .draw
.turn:  ld a,(roll_dir)             ; (up against the wall, until it's over)
        or a
        jr nz,.draw
        ld a,(ix+P_DIR)
        xor 1
        ld (ix+P_DIR),a
.draw:  pop de
        push ix
        call restore_2x2
        pop ix
        jp people_draw

; Is there a trap at hand? In: IX, C = TRAP_LIVE or TRAP_TAPED. Out: carry, and HL = it. Not the one
; that's had them before. Trashes AF,B,DE.
person_trap:
        ld hl,(room_traps)
        ld b,(hl)
        inc hl
        ld e,(ix+P_X)
        ld d,(ix+P_Y)
        ; fall through

; ... the same, for anyone at D = row, E = col, among the B traps at HL.
trap_at_hand:
        inc b
        jr .next
.look:  push hl
        ld a,(hl)                   ; one of their two columns
        cp (ix+P_SKIP)
        jr z,.no
        sub e
        cp 2
        jr nc,.no
        inc hl
        ld a,d                      ; from the feet to as high as they can reach
        inc a
        sub (hl)
        cp REACH_H
        jr nc,.no
        inc hl
        inc hl
        ld a,(hl)
        cp c
        jr nz,.no
        pop hl
        scf
        ret
.no:    pop hl
        inc hl
        inc hl
        inc hl
        inc hl
.next:  djnz .look
        or a
        ret

; It goes off. In: IX, HL = trap.
person_caught:
        ld a,(hl)
        ld (ix+P_SKIP),a            ; once bitten
        inc hl
        inc hl
        ld a,(hl)
        call sfx_trap
        ld (ix+P_HOW),HOW_CAUGHT
        ld (ix+P_OUT),OUT_TRAP
        call person_redraw
        ld a,(ix+P_ACT)
        cp ACTS_KEEN
        jr nz,.score
        ld a,(ix+P_TIMER+1)         ; the first is worth something. The others are only the others
        or a
        ret nz
        ld (ix+P_TIMER+1),1
        ld de,SCORE_VICTIM
        call score_add
        call kind_speaks
        jp z,caption_show
        ld a,STR_VICTIM
        jp caption_show
.score: ld de,SCORE_VICTIM
        call score_add
        ld a,STR_VICTIM
        jp caption_show

; ---------------------------------------------------------------- one who throws things
person_throws:
        call person_timer
        ret nz
        ld (ix+P_TIMER),THROW_LOOK
        ld a,(th_on)                ; one thing in the air at a time
        or a
        ret nz
        ld a,(ix+P_Y)               ; is she on this floor, or jumping on it?
        ld hl,pl_y
        sub (hl)
        cp 4
        ret nc
        ld (ix+P_HOW),HOW_BUSY      ; up it goes: that's the warning
        ld (ix+P_OUT),THROW_WINDUP/2
        call person_redraw
        call kind_speaks
        ret nz
        jp caption_show

person_busy:                        ; (the Thanos, taping: a thrower just holds it up)
        ld a,(ix+P_ACT)
        or a                        ; ACTS_LOCAL
        jp z,local_busy
        ret

; Counts P_TIMER down. Out: Z when it's nought.
person_timer:
        ld l,(ix+P_TIMER)
        ld h,(ix+P_TIMER+1)
        dec hl
        ld (ix+P_TIMER),l
        ld (ix+P_TIMER+1),h
        ld a,h
        or l
        ret

thing_throw:
        call person_redraw
        call rand
        and 127
        ld l,a
        ld h,0
        ld de,THROW_REST
        add hl,de
        ld (ix+P_TIMER),l
        ld (ix+P_TIMER+1),h
        ld a,(ix+P_X)               ; her way, from beside the thrower
        ld b,a
        ld a,(pl_x)
        cp b
        ld a,b
        ld c,-1
        dec a                       ; (keeps carry)
        jr c,.dir
        ld c,1
        add a,3
.dir:   ld (th_x),a
        ld a,c
        ld (th_dx),a
        call rand                   ; high, or low
        and 1
        add a,(ix+P_Y)
        ld (th_row),a
        ld a,THING_SPEED
        ld (th_wait),a
        xor a
        ld (th_hers),a
        inc a
        ld (th_on),a
        ld hl,sfx_throw
        call sfx_play
        jr thing_enter

; What's in the air: a cell every few frames, until a wall, the edge, or somebody.
thing_update:
        ld a,(th_on)
        or a
        ret z
        call bag_meets_thing
        ld hl,th_wait
        dec (hl)
        ret nz
        ld (hl),THING_SPEED
        ld de,(th_x)
        call draw_cell              ; off the cell it was on,
        call people_draw            ; whoever was there
        ld a,(th_dx)
        ld hl,th_x
        add a,(hl)
        ld (hl),a
        ld hl,th_spin
        ld a,(hl)
        xor 1
        ld (hl),a
thing_enter:
        ld de,(th_x)                ; E = col, D = row
        ld a,e
        cp MAP_W
        jr nc,.gone
        call flags_at
        and TILEF_SOLID
        jr nz,.gone
        ld a,(th_hers)
        or a
        jr nz,.back
        ld hl,pl_x                  ; her: her feet always, her head unless she's ducking
        call in_2x2
        jr nc,.draw
        call norm_misses
        jr c,.draw
        ld a,(pl_y)
        cp d
        jp nz,her_hit
        ld a,(pl_duck)
        or a
        jp z,her_hit
.draw:  ld a,(th_spin)
        jp draw_thing
.gone:  xor a
        ld (th_on),a
        ret
.back:  ld ix,people                ; hers now: anybody
        ld b,PEOPLE_MAX
.one:   push bc
        ld a,(ix+P_KIND)
        or a
        jr z,.next
        ld a,(ix+P_HOW)
        cp HOW_BAGGED               ; (not when they're down)
        jr nc,.next
        push ix
        pop hl
        inc hl                      ; P_X, P_Y
        call in_2x2
        jr c,.got
.next:  push de
        ld de,P_SIZE
        add ix,de
        pop de
        pop bc
        djnz .one
        jr .draw
.got:   pop bc
        xor a
        ld (th_on),a
        ld a,OUT_TRAP
        call person_bagged
        ld de,SCORE_RETURN
        call score_add
        ld a,STR_RETURN
        jp caption_show

; In: DE = a cell (E col, D row), HL -> x, y of someone. Out: carry if they're in it. Preserves DE.
in_2x2:
        ld a,e
        sub (hl)
        cp 2
        ret nc
        inc hl
        ld a,d
        sub (hl)
        cp 2
        ret

; It's hit her: half a curler, and a moment to think about it.
her_hit:
        xor a
        ld (th_on),a
        ld (pl_jump),a
        ld a,HIT_STUN
        ld (pl_wait),a
        ld a,STR_OUCH
        call caption_show
        ld a,1
        call patience_lose
        ld a,STR_NO_CURLERS
        jp z,game_over
        ret

; ---------------------------------------------------------------- one who has something to tell her
person_talks:
        call person_meets
        ret nc
        ld (ix+P_TIMER),BUMP_REST & #ff
        ld (ix+P_TIMER+1),BUMP_REST >> 8
        ld (ix+P_HOW),HOW_BUSY
        ld (ix+P_OUT),BUMP_FRAMES/2
        call person_redraw
        ld a,BUMP_FRAMES
        ld (pl_wait),a
        ld hl,sfx_talk
        call sfx_play_b
        ld a,(ix+P_KIND)            ; every time
        call kind_entry
        inc hl
        ld a,(hl)
        jp caption_show

; Out: carry if IX, rested, has her face to face. She can jump over them. Trashes AF,HL.
person_meets:
        ld a,(ix+P_TIMER)
        or (ix+P_TIMER+1)
        call nz,person_timer
        ld a,(ix+P_TIMER)
        or (ix+P_TIMER+1)
        jr nz,.no
        ld a,(pl_jump)
        or a
        jr nz,.no
        ld a,(pl_y)
        cp (ix+P_Y)
        jr nz,.no
        ld a,(pl_x)
        sub (ix+P_X)
        add a,2
        cp 5
        ret
.no:    or a
        ret

; ---------------------------------------------------------------- the nephew
; Bambis, influencer. If he gets to her it's a selfie, and she has to stand there for it. Then it's posted;
; and one of his followers is this universe's Thanos, who now knows exactly where she is.
person_selfie:
        call person_meets
        ret nc
        ld (ix+P_TIMER),SELFIE_REST & #ff
        ld (ix+P_TIMER+1),SELFIE_REST >> 8
        ld (ix+P_HOW),HOW_BUSY
        ld (ix+P_OUT),SELFIE/2
        call person_redraw
        ld a,SELFIE
        ld (pl_wait),a
        ld hl,sfx_shutter
        call sfx_play_b
        ld a,STR_SELFIE
        jp caption_show

selfie_posted:
        call person_redraw
        call followers_up
        call local_called
        ld a,STR_POSTED
; In: A = STR_* that starts with "00": of how many he has now.
followers_say:
        call caption_show
        ld a,(followers)
        add a,FOLLOW_FIRST
        ld hl,caption_buf
        ld (hl),GLYPH_0-1
.tens:  inc (hl)
        sub 10
        jr nc,.tens
        add a,10+GLYPH_0
        inc hl
        ld (hl),a
        ret

followers_up:
        ld hl,followers
        ld a,(hl)
        cp 99-FOLLOW_FIRST
        ret nc
        inc (hl)
        ret

; ---------------------------------------------------------------- one who isn't moving. Is it?
; A Sleeping Angel: on her floor, whenever she's facing the other way, it comes nearer. If it gets to
; her she's back where she came in, some time ago. One picture for standing still, one for coming.
person_creeps:
        ld a,(ix+P_Y)               ; on her floor, or she's over it
        ld hl,pl_y
        sub (hl)
        cp 4
        jp nc,.still
        call kind_speaks            ; the first time, she's warned
        call z,caption_show
        ld a,(pl_x)                 ; C = 1: she's to its left
        cp (ix+P_X)
        sbc a,a
        and 1
        ld c,a
        ld hl,pl_dir
        xor (hl)
        jp nz,.still                ; and she's looking
        dec (ix+P_STEP)
        ret nz
        ld a,(people_pace+ACTS_CREEPS)
        ld (ix+P_STEP),a
        ld (ix+P_ANIM),1
        ld (ix+P_DIR),c
        ld e,(ix+P_X)
        ld d,(ix+P_Y)
        ld a,e
        dec c
        jr z,.left
        cp (ix+P_MAX)
        jr nc,.reach
        inc a
        jr .set
.left:  cp (ix+P_MIN)
        jr z,.reach
        jr c,.reach
        dec a
.set:   ld (ix+P_X),a
        push ix
        call restore_2x2
        pop ix
        call people_draw
        ld c,TRAP_LIVE
        call person_trap
        jp c,person_caught
.reach: ld a,(pl_jump)
        or a
        ret nz
        ld a,(pl_y)
        cp (ix+P_Y)
        ret nz
        ld a,(pl_x)
        sub (ix+P_X)
        inc a
        cp 3
        ret nc
        ld hl,(came_xy)             ; back she goes
        ld (pl_x),hl
        xor a
        ld (pl_act),a
        ld (pl_climb),a
        ld a,HIT_STUN
        ld (pl_wait),a
        call sense_hide
        ld hl,sfx_back
        call sfx_play
        ld a,(cur_room)
        call room_change
        ld a,STR_SENT
        jp caption_show
.still: ld (ix+P_STEP),4
        ld a,(ix+P_ANIM)
        or a
        ret z
        ld (ix+P_ANIM),0
        jp person_redraw

; ---------------------------------------------------------------- one who'll go first
; A Red Jumper: if there's a live trap along their floor, that's the way they turn. In: IX. Trashes AF,BC,DE,HL.
keen_look:
        ld hl,(room_traps)
        ld b,(hl)
        inc hl
        inc b
        jr .next
.look:  ld e,(hl)
        inc hl
        ld a,(ix+P_Y)
        inc a
        sub (hl)
        inc hl
        inc hl
        cp REACH_H
        jr nc,.no
        ld a,(hl)
        cp TRAP_LIVE
        jr nz,.no
        ld a,e
        cp (ix+P_SKIP)
        jr z,.no
        cp (ix+P_MIN)
        jr c,.no
        ld a,(ix+P_MAX)
        inc a
        cp e
        jr c,.no
        ld a,e
        cp (ix+P_X)
        sbc a,a
        and 1
        ld (ix+P_DIR),a
        ld (ix+P_STEP),KEEN_PACE
        ret
.no:    inc hl
.next:  djnz .look
        ret

; ---------------------------------------------------------------- what she can do about them
; In: IX = whom, A = OUT_*: down they go.
person_bagged:
        ld (ix+P_OUT),a
        ld (ix+P_HOW),HOW_BAGGED
        ld a,(ix+P_KIND)
        cp KIND_BAMBIS
        ld a,STR_UNFOLLOW
        call z,caption_show
        ld hl,sfx_thud
        call sfx_play
        jp person_redraw
