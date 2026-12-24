; ---------------------------------------------------------------- the tape, by ourselves
; Reads universes off a tape as the firmware would write them, at any speed near 2000 baud, except that
; each is one record (../tools/mkcdt.py %FILE): a leader of 1s, a 0, TAPE_SYNC, and the bytes. A bit
; is two pulses alike, a 1's twice as long as a 0's. How long that is, is measured on the leader.
;
; A pulse is timed in turns of tape_edge's loop: 11 us each. A 1 at 2000 baud is about 60, a 0 is 30.
; Between a bit and the next there's time for a little work, and no more.
;
; The signal is bit 7 of PPI port B; the motor, bit 4 of port C.

TAPE_SYNC       equ #55
TAPE_ALIKE      equ 200             ; so many pairs of pulses alike are a leader
TAPE_SLOWEST    equ 45              ; a pair that's shorter is 0s, not 1s
TAPE_TURN       equ 50              ; bytes between turns of the vortex: about 0.2 s
TAPE_QUIET      equ 3500            ; so many times 3 ms with nothing on it: is it playing?

; Reads universe (tr_id) to UNI_ADDR, passing over any others. Comes back with it: whether it's right,
; universe_check says. Trashes everything.
tape_load:
        ld (tape_sp),sp
        ld bc,#f610                 ; motor on
        out (c),c
tape_search:
        ld hl,TAPE_QUIET
        ld (tr_quiet),hl
.again: ld sp,(tape_sp)
        ld b,#f5
        in c,(c)                    ; C = the level it's at
.fresh: ld l,0                      ; L = how many alike; H = how long the last one was
.pair:  ld d,0
        call tape_edge
        jr c,.quiet
        call tape_edge
        jr c,.quiet
        ld a,d
        sub h
        ld h,d
        add a,3
        cp 7
        jr nc,.fresh
        ld a,d
        cp TAPE_SLOWEST
        jr c,.fresh
        inc l
        ld a,l
        cp TAPE_ALIKE
        jr nz,.pair
        ld a,h                      ; a leader. A 1 is H long: anything under three quarters
        srl a                       ; of that is a 0
        srl a
        ld l,a
        ld a,h
        sub l
        ld (tape_byte.short+1),a
        srl a                       ; and half that, for one pulse
        ld (.short+1),a
.leader:
        ld d,0
        call tape_edge
        jr c,.quiet
        ld a,d
.short: cp 0
        jr nc,.leader
        call tape_edge              ; the other half of the 0
        jr c,.quiet
        ld d,1
        call tape_byte
        cp TAPE_SYNC
        jp nz,.again

        ld hl,UNI_ADDR
        ld iy,UF_DATA               ; what comes first, and then as much as that says
        ld ixl,TAPE_TURN
        call .bytes
        ld a,(tr_id)
        ld hl,UNI_ADDR+UF_ID
        cp (hl)
        jr nz,.other
        ld iy,(UNI_ADDR+UF_LENGTH)
        ld a,iyh
        cp (UNI_END-UNI_ADDR) >> 8
        jr nc,.stop                 ; nonsense, and universe_check will say so
        ld hl,UNI_ADDR+UF_DATA
        ld d,6                      ; (that took a while)
        call .bytes
.stop:  ld bc,#f600                 ; motor off
        out (c),c
        ret
.other: ld a,STR_WRONG_TAPE
        call tr_say
        jp tape_search

; Nothing for 3 ms.
.quiet: ld a,2
        call tr_tick
        ld hl,(tr_quiet)
        dec hl
        ld (tr_quiet),hl
        ld a,h
        or l
        jp nz,.again
        ld a,STR_NO_TAPE
        call tr_say
        jp .again

; In: HL = where to, IY = how many, IXL = until the next turn, D = tape_byte's.
.bytes: call tape_byte
        ld (hl),a
        inc hl
        ld d,3                      ; what all this takes, in turns of the loop
        dec ixl
        jr nz,.count
        call tr_turn
        ld ixl,TAPE_TURN
        ld d,11
.count: dec iy
        ld a,iyh
        or iyl
        jr nz,.bytes
        ret

; A byte. In: D = how much of its first bit has gone by. Out: A. Trashes DE. If the tape goes quiet
; there's no coming back: it's not all there.
tape_byte:
        ld e,1
.bit:   call tape_edge
        jr c,.lost
        call tape_edge
        jr c,.lost
        ld a,d
.short: cp 0
        ccf                         ; long: 1
        ld d,1
        rl e
        jr nc,.bit                  ; until the 1 comes out at the top
        ld a,e
        ret
.lost:  ld sp,(tape_sp)
        ld a,STR_BAD_TAPE
        call tr_say
        jp tape_search

; Until the signal changes. In: C = its level, D = a count so far, B = #F5. Out: D = the count, C = the
; new level; carry if it never did. Trashes A.
tape_edge:
        inc d
        jr z,.never
        in a,(c)                    ; (only B matters: C can be anything)
        xor c
        jp p,tape_edge
        ld a,c
        cpl
        ld c,a
        ret
.never: scf
        ret
