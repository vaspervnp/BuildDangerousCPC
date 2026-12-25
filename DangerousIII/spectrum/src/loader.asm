; ---------------------------------------------------------------- what BASIC loads and runs
; REVIVE8BIT's screen, which is in here; then the loading picture, off the tape and straight on to the screen; then the
; game, packed (ZX0), up against the top of memory, from where it's unpacked down to where it belongs.

LOADER_ADDR     equ #6000
SCREEN_FLAG     equ #01             ; the first bytes of the two blocks (tools/mktap.py). Below #80 the tape
GAME_FLAG       equ #02             ; gives us five seconds before each
GAME_ADDR       equ #8000

        org LOADER_ADDR
        di
        ld sp,LOADER_ADDR
        xor a
        out (#fe),a
        ld hl,logo
        ld de,#4000
        call unpack
        ld b,7                      ; it's there for three and a half seconds, while the tape whistles: that goes on for
.half:  ld de,#ffff                 ; six, and the ROM wants to hear one or two of them
.look:  dec de
        ld a,d
        or e
        jr nz,.look
        djnz .half
        ld hl,#4000                 ; then nothing, or the picture would come up in the logo's colours
        ld de,#4001
        ld bc,#17ff
        ld (hl),l
        ldir
        ld bc,#2ff
        ld (hl),7
        ldir
        ld ix,#4000
        ld de,6912
        ld a,SCREEN_FLAG
        call load
        ld ix,-GAME_SIZE
        ld de,GAME_SIZE
        ld a,GAME_FLAG
        call load
        ld hl,-GAME_SIZE
        ld de,GAME_ADDR
        push de
        jr unpack

; Until it comes. In: IX, DE = where to, how many, A = the first byte.
load:   push ix
        push de
        push af
        inc d
        scf
        ex af,af'
        dec d
        ld a,#0f
        out (#fe),a
        call #0562                  ; the ROM's
        jr c,.good
        pop af
        pop de
        pop ix
        jr load
.good:  pop af
        pop de
        pop ix
        xor a
        out (#fe),a
        ret

; Einar Saukas's ZX0 "standard" unpacker (v2). HL = packed, DE = where to.
unpack:
        ld bc,#ffff
        push bc
        inc bc
        ld a,#80
.literals:
        call .elias
        ldir
        add a,a
        jr c,.new_offset
        call .elias
.copy:  ex (sp),hl
        push hl
        add hl,de
        ldir
        pop hl
        ex (sp),hl
        add a,a
        jr nc,.literals
.new_offset:
        pop bc
        ld c,#fe
        call .elias_loop
        inc c
        ret z
        ld b,c
        ld c,(hl)
        inc hl
        rr b
        rr c
        push bc
        ld bc,1
        call nc,.elias_backtrack
        inc bc
        jr .copy
.elias: inc c
.elias_loop:
        add a,a
        jr nz,.elias_skip
        ld a,(hl)
        inc hl
        rla
.elias_skip:
        ret c
.elias_backtrack:
        add a,a
        rl c
        rl b
        jr .elias_loop

logo:           inczx0 "build/revive8b.scr"
