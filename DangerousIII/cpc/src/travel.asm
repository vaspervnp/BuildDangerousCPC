; ---------------------------------------------------------------- between universes
; Everything stops, the vortex opens over the room, GP Weird holds one long high note, and the next
; universe comes off the disk (disk.asm) or the tape (tape.asm). There's no firmware by now: the
; readers are our own.
;
; The vortex is a spiral in pens 1, 2 and 3, drawn once. It turns by the three inks going round,
; which costs so little that it can be done between two bits of a tape.
;
; A universe on the disk or the tape (tools/packuni.py):
;   db UNI_* : dw length : db sum, sum of the sums (of what follows) : the universe, packed (ZX0)
; It's read to UNI_ADDR, moved up against UNI_END, and unpacked from there down to UNI_ADDR.

MEDIA_DISK      equ 0
MEDIA_TAPE      equ 1

UF_ID           equ 0
UF_LENGTH       equ 1
UF_SUMS         equ 3
UF_DATA         equ 5

VORTEX_LINE     equ 32              ; bytes to a line of dots (2x2 pixels), as stored
VORTEX_LINES    equ 44              ; the top half, from the middle up
VORTEX_TOP      equ HUD_ROWS*8
TR_PACE         equ 100             ; the inks go round this often, in 2 ms: slowly enough not to flash
HOLD_PERIOD     equ 45              ; her note: F6
HOLD_VOL        equ 9

; In: A = UNI_*, C = STR_*: what's said on the way. Out: it's at UNI_ADDR. Trashes everything.
travel:
        ld (tr_id),a
        ld a,c
        ld (tr_says),a
        di
        call music_stop
        call sound_init
        ld hl,HOLD_PERIOD
        ld (snd_voice2+V_PERIOD),hl
        ld a,HOLD_VOL
        ld (snd_voice2+V_VOL),a
        call sound_write
        ld a,3                      ; as wide as it goes
        ld (gw_mouth),a
        ld a,1
        ld (gw_eyes),a
        call draw_mouth
        call draw_eyes
        call vortex_draw
        ld hl,ink_table+1           ; the three, and round again
        ld de,tr_inks
        ld bc,3
        ldir
        ld hl,tr_inks
        ld c,2
        ldir
        xor a
        ld (tr_phase),a
        ld a,TR_PACE
        ld (tr_count),a
        ld a,(tr_says)
        call tr_say
.load:  ld a,(media)
        or a
        push af
        call z,disk_load            ; (they come back whether they could or not)
        pop af
        call nz,tape_load
        call universe_check
        jr z,.good
        ld a,(media)
        or a
        ld a,STR_BAD_TAPE
        jr nz,.again
        ld a,STR_NO_DISK
        call tr_say
.space: call vsync
        ld a,10
        call tr_tick
        call input_scan             ; (input_read would let the interrupts in)
        call input_fold
        ld a,(keys_new)
        bit 4,a                     ; KEY_FIRE
        jr z,.space
        ld a,STR_TRAVEL
.again: call tr_say
        jr .load

.good:  ld bc,(UNI_ADDR+UF_LENGTH)  ; up out of the way
        ld hl,UNI_ADDR+UF_DATA-1
        add hl,bc
        ld de,UNI_END-1
        lddr
        inc de
        ex de,hl
        ld de,UNI_ADDR
        call unpack
        call sound_init
        ld d,CAPTION_ROW
        call clear_row
        ld hl,0
        ld (caption_ptr),hl
        ei
        ret

; Out: Z if what's at UNI_ADDR is the universe it should be, all of it. Trashes everything.
universe_check:
        ld a,(tr_id)
        ld hl,UNI_ADDR+UF_ID
        cp (hl)
        ret nz
        ld bc,(UNI_ADDR+UF_LENGTH)
        ld a,b                      ; too long to be true?
        cp (UNI_END-UNI_ADDR) >> 8
        jr c,.fits
        or 1
        ret
.fits:  ld hl,UNI_ADDR+UF_DATA
        ld de,0
.sum:   ld a,e
        add a,(hl)
        ld e,a
        add a,d
        ld d,a
        inc hl
        dec bc
        ld a,b
        or c
        jr nz,.sum
        ld hl,(UNI_ADDR+UF_SUMS)
        sbc hl,de                   ; (no carry: from the `or`)
        ret

; In: A = STR_*: said at once. Trashes all but IX,IY.
tr_say:
        push af
        ld d,CAPTION_ROW
        call clear_row
        pop af
        call get_string
        ld d,CAPTION_ROW
        ld c,PEN3_MASK
        jp print_centered

; In: A = how long since the last time, in 2 ms. Trashes AF.
tr_tick:
        push hl
        ld hl,tr_count
        neg
        add a,(hl)
        ld (hl),a
        pop hl
        ret c                       ; (it was more than A: not yet)
        ld a,TR_PACE
        ld (tr_count),a
        ; fall through

; The three inks, one round. Trashes AF.
tr_turn:
        push hl
        push de
        push bc
        ld hl,tr_phase
        ld a,(hl)
        inc a
        cp 3
        jr c,.phase
        xor a
.phase: ld (hl),a
        ld e,a
        ld d,0
        ld hl,tr_inks
        add hl,de
        ld bc,#7f01                 ; pen 1...
.ink:   out (c),c
        ld a,(hl)
        out (c),a
        inc hl
        inc c
        ld a,c
        cp 4
        jr nz,.ink
        pop bc
        pop de
        pop hl
        ret

; The spiral, from the middle outwards. The bottom half is the top, turned round.
vortex_draw:
        ld hl,vortex_packed
        ld de,UNI_ADDR              ; (nobody's there now)
        call unpack
        ld hl,UNI_ADDR
        ld c,0
.line:  push bc
        ld de,vortex_up             ; 32 bytes of dots into 64 of pixels
        ld b,VORTEX_LINE
.byte:  push bc
        ld a,(hl)
        rrca
        rrca
        rrca
        rrca
        call .double                ; B = the high nibble doubled, all eight bits
        ld b,a
        ld a,(hl)
        call .double
        ld c,a
        inc hl
        rrca
        rrca
        rrca
        rrca
        xor b
        and #0f
        xor b
        ld (de),a                   ; high half of each
        inc de
        ld a,b
        rlca
        rlca
        rlca
        rlca
        xor c
        and #f0
        xor c
        ld (de),a                   ; low half
        inc de
        pop bc
        djnz .byte
        push hl
        ld hl,vortex_up             ; and backwards
        ld de,vortex_down+2*VORTEX_LINE-1
        ld b,2*VORTEX_LINE
.back:  push bc
        ld a,(hl)
        rrca
        rrca
        rrca
        rrca
        call .reverse
        ld c,a
        ld a,(hl)
        call .reverse
        rrca
        rrca
        rrca
        rrca
        xor c                       ; C's are both nibbles alike, and so are A's
        and #0f
        xor c
        ld (de),a
        dec de
        inc hl
        pop bc
        djnz .back
        pop hl
        pop bc
        push bc
        push hl
        ld a,c
        add a,a
        ld b,a                      ; B = twice how far out
        ld a,VORTEX_TOP+2*VORTEX_LINES-2
        sub b
        ld hl,vortex_up
        call .copy
        inc a
        call .copy
        ld a,VORTEX_TOP+2*VORTEX_LINES
        add a,b
        ld hl,vortex_down
        call .copy
        inc a
        call .copy
        pop hl
        pop bc
        inc c
        ld a,c
        cp VORTEX_LINES
        jp nz,.line
        ret
; In: A = a nibble (the rest is ignored). Out: A = aabbccdd of its abcd. Trashes nothing else.
.double:
        push hl
        ld hl,.doubled
        jr .look
; ... and here dcbadcba.
.reverse:
        push hl
        ld hl,.reversed
.look:  and #0f
        add a,l
        ld l,a
        jr nc,.page
        inc h
.page:  ld a,(hl)
        pop hl
        ret
; In: A = line of the screen, HL = 64 bytes for it. Preserves A,B,HL.
.copy:  push af
        push bc
        push hl
        push hl
        ld c,a
        rrca
        rrca
        rrca
        and #1f
        ld d,a
        ld e,0
        call cell_addr
        ld a,c
        and 7
        add a,a
        add a,a
        add a,a
        add a,h
        ld d,a
        ld e,l
        pop hl
        ld bc,2*VORTEX_LINE
        ldir
        pop hl
        pop bc
        pop af
        ret
.doubled:       db #00,#03,#0c,#0f,#30,#33,#3c,#3f,#c0,#c3,#cc,#cf,#f0,#f3,#fc,#ff
.reversed:      db #00,#88,#44,#cc,#22,#aa,#66,#ee,#11,#99,#55,#dd,#33,#bb,#77,#ff

vortex_up       equ UNI_ADDR+VORTEX_LINE*VORTEX_LINES
vortex_down     equ vortex_up+2*VORTEX_LINE

vortex_packed:  inczx0 "build/vortex.bin"
