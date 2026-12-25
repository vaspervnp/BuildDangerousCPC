; ---------------------------------------------------------------- what's on the disk
; GAME.BIN: the game (main.asm's build/rv.bin) packed, ZX0. Loading must stay below #A600, where
; AMSDOS lives; the game itself may run past it. So: the packed game moves out of the way, up
; against PACK_END, and is unpacked from there down to where it belongs. The screen isn't used:
; the loading picture (Mode 1) stays up meanwhile. Unpacking ends where reading does: what's written never catches up
; with what's still to be read (../DangerousII/tools/checkpack.py runs it, to make sure).

GAME_ADDR       equ #0040           ; LOAD_ADDR in main.asm
PACK_END        equ #bf00           ; the packed game ends here; the unpacker runs from here

        org GAME_ADDR
        di
        ld ix,1                     ; for the game (main.asm): off a tape
        ifndef TAPE
        ld hl,(#be7d)               ; off a disk: AMSDOS's variables start with the drive in use
        ld a,(hl)
        ld ixh,a
        ld ixl,0
        endif
        ld bc,#7f8d                 ; mode 1, ROMs off
        out (c),c
        ld sp,#c000
        ld hl,unpacker_image
        ld de,PACK_END
        ld bc,unpacker_end-unpacker
        ldir
        ld hl,packed_end-1
        ld de,PACK_END-1
        ld bc,packed_end-packed
        lddr
        jp unpacker

unpacker_image:
        org PACK_END,unpacker_image  ; assembled to run up there
unpacker:
        ld hl,PACK_END-(packed_end-packed)
        ld de,GAME_ADDR
        ld bc,GAME_ADDR             ; then the game
        push bc

; Einar Saukas's ZX0 "standard" unpacker (v2). HL = packed, DE = where to.
        ld bc,#ffff                 ; the first "last offset": 1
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
        ret z                       ; the end: into the game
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
unpacker_end:
packed_at equ unpacker_image+unpacker_end-unpacker
        org packed_at

packed:         inczx0 "build/rv.bin"
packed_end:
        assert packed_end < #a600, "the packed game doesn't fit below AMSDOS"
        assert unpacker_end < #bff0, "the unpacker runs into its stack"
