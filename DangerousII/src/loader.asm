; ---------------------------------------------------------------- the loader
; Mode 0 and the loading picture's inks, the picture onto the screen as it comes, the game
; (packed: unpack.asm) to #0040, and into it. With the firmware still on.
;
; On disk, BASIC (RD.BAS) loads and calls it, and they are SCREEN.BIN and GAME.BIN: RUN"GAME
; would wipe the picture. On tape (assembled with TAPE defined) it's the first file, what RUN""
; runs, and they are one long record each (../tools/mkcdt.py @FILE), without the firmware's
; stop and header every 2K.

CAS_NOISY       equ #bc6b
CAS_START_MOTOR equ #bc6e
CAS_STOP_MOTOR  equ #bc71
CAS_IN_OPEN     equ #bc77
CAS_IN_CLOSE    equ #bc7a
CAS_IN_DIRECT   equ #bc83
CAS_READ        equ #bca1
SCR_SET_MODE    equ #bc0e
SCR_SET_INK     equ #bc32
SCR_SET_BORDER  equ #bc38
BUFFER          equ #9000
GAME_ADDR       equ #0040           ; GAME_SIZE: from the Makefile

        org #a600

start:
        ld a,1                  ; no "Press PLAY" / "Loading" messages
        call CAS_NOISY
        xor a
        call SCR_SET_MODE
        ld bc,0
        call SCR_SET_BORDER
        ld hl,inks
        xor a
.ink:   push af
        push hl
        ld b,(hl)
        ld c,b
        call SCR_SET_INK
        pop hl
        pop af
        inc hl
        inc a
        cp 16
        jr nz,.ink

        ifdef TAPE
        call CAS_START_MOTOR    ; it keeps running from one record to the next
        ld hl,#c000
        ld de,#4000
        call read
        ld hl,GAME_ADDR
        ld de,GAME_SIZE
        call read
        call CAS_STOP_MOTOR
        jp GAME_ADDR

; In: HL = where to, DE = length. A read error starts the machine again.
read:   ld a,#16                ; a data record
        call CAS_READ
        ret c
        rst 0

        else
        ld hl,screen_name
        ld b,screen_name_end-screen_name
        call load
        ld hl,game_name
        ld b,game_name_end-game_name
        call load
        jp (hl)                 ; the game's entry point

; In: HL = file name, B = its length. Loads the file at its own address. Out: HL = its entry
; address. A read error starts the machine again.
load:
        ld de,BUFFER
        call CAS_IN_OPEN
        jr nc,.fail
        ex de,hl                ; DE = where the file goes
        call CAS_IN_DIRECT
        jr nc,.fail
        push hl
        call CAS_IN_CLOSE
        pop hl
        ret
.fail:  rst 0

screen_name:    db "SCREEN"
screen_name_end:
game_name:      db "GAME"
game_name_end:
        endif

inks:           incbin "build/inks.bin"     ; firmware colours for pens 0-15 (loadscreen.py)

        assert $ <= #a67b, "the loader must stay under HIMEM with a disc interface (#A67B)"
