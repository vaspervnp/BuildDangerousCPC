; ---------------------------------------------------------------- between universes
; Everything stops, the vortex opens over the room, and the next universe comes: out of another bank of memory on a
; 128K, off the tape on a 48K. The ROM's still there, so the ROM reads the tape.
;
; A universe on the tape is a block of its own, without a header. Its first byte is TAPE_FLAG + UNI_*; and then what
; tools/packuni.py puts there, as for the CPC:
;   db UNI_* : dw length : db sum, sum of the sums (of what follows) : the universe, packed (ZX0)
; It's read to UNI_ADDR, moved up against UNI_END, and unpacked from there down to UNI_ADDR.
;
; All of this has to be below #C000, where the banks are.

MEDIA_MEMORY    equ 0
MEDIA_TAPE      equ 1               ; (as rules/cards.asm has it)

UF_ID           equ 0
UF_LENGTH       equ 1
UF_SUMS         equ 3
UF_DATA         equ 5

UNIVERSES       equ 13
TAPE_FLAG       equ #10
ROM_LOAD        equ #0562           ; in the ROM: LD-BYTES, just after it's said where to come back to

PAGING          equ #7ffd
BANK_ROM        equ #10             ; the ROM with the tape in it, which is the 48K's

TR_FRAMES       equ 100             ; out of memory it would be over before it began
TR_PACE         equ 10              ; frames between turns: slowly enough not to flash
HOLD_PERIOD     equ 45              ; her note: F6
HOLD_VOL        equ 9

VORTEX_ROWS     equ 11              ; the top half of it

; In: A = UNI_*, C = STR_*: what's said on the way. Out: it's at UNI_ADDR. Trashes everything.
travel:
        ld (tr_id),a
        ld a,c
        ld (tr_says),a
        ld a,1
        ld (irq_quiet),a
        call music_stop
        call sound_init
        xor a
        ld (hud_labels),a
        ld (caption_timer),a
        ld (gw_away),a
        ld a,3                      ; as wide as it goes
        ld (gw_mouth),a
        ld a,1
        ld (gw_eyes),a
        call draw_mouth
        call draw_eyes
        call vortex_draw
        ld a,(tr_says)
        call caption_now
        ld a,(media)
        or a
        jr nz,.tape
        ld hl,HOLD_PERIOD
        ld (snd_voice2+V_PERIOD),hl
        ld a,HOLD_VOL
        ld (snd_voice2+V_VOL),a
        call sound_write
        ld b,TR_FRAMES/TR_PACE
        call tr_wait
        call bank_get
        jr .here
.tape:  ld a,(tape_on)              ; (from the game's own loading straight on to the title's: no time to talk)
        or a
        jr nz,.read
        ld b,8
        call tr_wait
        ld a,STR_PLAY_TAPE
        call caption_now
.read:  call tape_load
        ld a,STR_STOP_TAPE          ; or it'll go on without her
        call caption_now
        xor a
        ld (tape_on),a
        call tr_space
.here:  call universe_open
        call sound_init
        call caption_clear
        xor a
        ld (irq_quiet),a
        ret

; What's been read to UNI_ADDR: up out of the way, and unpacked. Trashes everything.
universe_open:
        ld bc,(UNI_ADDR+UF_LENGTH)
        ld hl,UNI_ADDR+UF_DATA-1
        add hl,bc
        ld de,UNI_END-1
        lddr
        inc de
        ex de,hl
        ld de,UNI_ADDR
        jp unpack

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

; ---------------------------------------------------------------- the tape

; Reads universe (tr_id) to UNI_ADDR, however many goes it takes. Interrupts off meanwhile. Trashes everything.
tape_load:
        di
.again: ld a,(tr_id)
        add a,a
        ld e,a
        ld d,0
        ld hl,universe_sizes
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld ix,UNI_ADDR
        ld a,(tr_id)
        add a,TAPE_FLAG
        scf                         ; (load, don't verify)
        call ld_bytes
        call nc,.what
        jr nc,.again
        call universe_check
        ld a,STR_BAD_TAPE
        jr z,.good
        call .say
        jr .again
.good:  xor a
        out (#fe),a
        ei
        ret
; It didn't come, or not all of it. Out: no carry.
.what:  ld de,UNI_ADDR
        push ix
        pop hl
        or a
        sbc hl,de
        ld a,STR_BAD_TAPE
        jr nz,.say
        ld a,STR_WRONG_TAPE         ; nothing at all: it was some other block
.say:   call caption_now
        or a
        ret

; As the ROM's own LD-BYTES (#0556) starts, except that BREAK comes back here and not to BASIC. In: IX = where to,
; DE = how many, A = the first byte, carry. Out: carry if it's all there.
ld_bytes:
        inc d
        ex af,af'
        dec d
        ld a,#0f
        out (#fe),a
        jp ROM_LOAD

; ---------------------------------------------------------------- the 128K's other banks
; Four universes to a bank, 4K each.

banks:  db BANK_ROM+1, BANK_ROM+3, BANK_ROM+4, BANK_ROM+6

; Is there anything to page? A 128K in 48K mode says no. Sets `media`. With interrupts off. Trashes AF,BC,DE,HL.
memory_look:
        ld hl,#c000
        ld d,(hl)
        ld a,(banks)
        call page
        ld e,(hl)
        ld a,d
        cpl
        ld (hl),a
        ld a,BANK_ROM
        call page
        ld a,(hl)
        cp d
        jr nz,.no                   ; it was the same byte
        ld a,(banks)                ; it wasn't: that one as it was
        call page
        ld (hl),e
        ld a,BANK_ROM
        call page
        xor a                       ; MEDIA_MEMORY
        jr .set
.no:    ld (hl),d
        ld a,MEDIA_TAPE
.set:   ld (media),a
        ret

; In: A = what goes to the port. Trashes BC.
page:
        ld bc,PAGING
        out (c),a
        ret

; Out: HL = where universe (tr_id) is, with its bank there. With interrupts off. Trashes AF,BC,DE.
bank_find:
        ld a,(tr_id)
        ld e,a
        rrca
        rrca
        and 3
        ld c,a
        ld b,0
        ld hl,banks
        add hl,bc
        ld a,(hl)
        call page
        ld a,e
        and 3
        add a,a
        add a,a
        add a,a
        add a,a
        or #c0
        ld h,a
        ld l,0
        ret

; (tr_id) from its bank to UNI_ADDR, as it was on the tape; and the other way. Trashes everything.
bank_get:
        di
        call bank_find
        ld de,UNI_ADDR
        jr bank_copy
bank_put:
        di
        call bank_find
        ex de,hl
        ld hl,UNI_ADDR
bank_copy:
        ld bc,#1000
        ldir
        ld a,BANK_ROM
        call page
        ei
        ret

; At the start, on a 128K: all of them, in the order they're on the tape. Trashes everything.
preload:
        ld b,UNIVERSES
.one:   push bc
        ld a,UNIVERSES
        sub b
        push af                     ; how many there are already
        ld e,a
        ld d,0
        ld hl,tape_order
        add hl,de
        ld a,(hl)
        ld (tr_id),a
        ld a,STR_PRELOAD
        call get_string
        pop af
        ld b,GLYPH_0-1
.tens:  inc b
        sub 10
        jr nc,.tens
        add a,10+GLYPH_0
        inc hl
        ld (hl),a
        dec hl
        ld (hl),b
        push hl
        call say_clear
        pop hl
        call caption_put
        call tape_load
        call bank_put
        pop bc
        djnz .one
        ret

tape_order:     db 9, 0, 1, 10, 2, 3, 11, 4, 5, 12, 6, 7, 8         ; (the Makefile's TAPE_UNIS)

; ---------------------------------------------------------------- the vortex

; B turns of it. Trashes everything.
tr_wait:
        push bc
        call tr_turn
        ld b,TR_PACE
.frame: push bc
        call vsync
        pop bc
        djnz .frame
        pop bc
        djnz tr_wait
        ret

; Until she presses SPACE. Trashes everything.
tr_space:
        ld b,1
        call tr_wait
        call input_read
        ld a,(keys)
        bit 4,a                     ; KEY_FIRE
        jr z,tr_space
        ret

; The three pens, one round; in the room only, or nothing could be read. Trashes AF,BC,DE,HL.
tr_turn:
        ld hl,pens_now+1
        ld d,h
        ld e,l
        ld a,(hl)
        inc hl
        ldi
        ldi
        ld (de),a
        ld de,PEN_TABLE
        call pens_table
        jp colours_room

; The spiral: a cell of the top half, and the one opposite, which is the same upside down.
vortex_draw:
        ld hl,vortex_packed
        ld de,UNI_ADDR              ; (nobody's there now)
        call unpack
        ld de,HUD_ROWS*256
.cell:  push de
        call cell_addr
        push hl
        ld a,d                      ; its eight lines are 32 bytes apart, and its row's 256
        sub HUD_ROWS
        add a,UNI_ADDR >> 8
        ld h,a
        ld l,e
        ld de,vortex_cell
        ld bc,31
        ld a,8
.fetch: ldi
        inc bc
        add hl,bc
        dec a
        jr nz,.fetch
        pop hl
        ld de,vortex_cell
        ld b,8
.down:  ld a,(de)
        ld (hl),a
        inc de
        inc h
        djnz .down
        dec h
        pop de
        push de
        push hl
        ld a,d                      ; its pens: after all the lines
        sub HUD_ROWS
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,l
        or e
        ld l,a
        ld bc,UNI_ADDR+VORTEX_ROWS*256
        add hl,bc
        ld a,(hl)
        pop hl
        ld c,a
        call cell_pens
        ld a,2*HUD_ROWS+2*VORTEX_ROWS-1 ; the opposite
        sub d
        ld d,a
        ld a,MAP_W-1
        sub e
        ld e,a
        push bc
        call cell_addr
        ld de,vortex_cell+7
        ld b,8
.up:    ld a,(de)
        ld c,a
        ld a,1                      ; back to front
.bit:   rr c
        rla
        jr nc,.bit
        ld (hl),a
        dec de
        inc h
        djnz .up
        dec h
        pop bc
        ld a,c
        call cell_pens
        pop de
        inc e
        bit 5,e
        jr z,.cell
        ld e,0
        inc d
        ld a,d
        cp HUD_ROWS+VORTEX_ROWS
        jr nz,.cell
        ret

vortex_packed:  inczx0 "build/vortex.bin"
