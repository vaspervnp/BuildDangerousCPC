; ---------------------------------------------------------------- input
; The keyboard's eight half rows, and a Kempston joystick if there is one, folded into `keys`. A Sinclair or a
; cursor joystick is keys already: the cursor one's are here.

MUSIC_LINE      equ 1               ; S (sound/music.asm)
MUSIC_BIT       equ %00000010

KEY_UP          equ %00000001
KEY_DOWN        equ %00000010
KEY_LEFT        equ %00000100
KEY_RIGHT       equ %00001000
KEY_FIRE        equ %00010000
KEY_MARK        equ %00100000
KEY_LANG        equ %01000000
KEY_PAUSE       equ %10000000

KEMPSTON        equ #1f

; Is there a Kempston? With nothing there it's never quiet: what's read is #ff, or whatever the ULA's fetching.
; With interrupts on. Trashes AF,BC,HL.
stick_look:
        ld b,4
        ld c,0
.frame: call vsync
        in a,(KEMPSTON)
        or c
        ld c,a
        djnz .frame
        ld a,c
        or a
        ld a,1
        jr z,.there
        xor a
.there: ld (stick),a
        ret

input_read:
        ld hl,kb_matrix
        ld bc,#fefe
.row:   in a,(c)
        ld (hl),a
        inc hl
        rlc b
        jr c,.row
        ld a,(stick)
        or a
        ld a,#ff
        jr z,.none
        in a,(KEMPSTON)
        cpl                         ; 0 for pressed, like the rest
.none:  ld (hl),a

        ld hl,key_map
        ld c,0
.map:   ld a,(hl)               ; line, #ff ends the table
        cp #ff
        jr z,.done
        inc hl
        ld de,kb_matrix
        add a,e
        ld e,a
        adc a,d
        sub e
        ld d,a
        ld a,(de)
        and (hl)                ; bits are 0 when pressed
        inc hl
        jr nz,.skip
        ld a,c
        or (hl)
        ld c,a
.skip:  inc hl
        jr .map
.done:  ld a,(kb_matrix)            ; SPACE with CAPS SHIFT is BREAK: an interval, and not the handbag
        rra
        jr c,.edge
        bit 4,c
        jr z,.edge
        ld a,(kb_matrix+3)          ; (a 128K's arrow keys have CAPS SHIFT in them as well: that's no BREAK)
        and %10000                  ; 5
        jr z,.edge
        ld a,(kb_matrix+4)
        and %11100                  ; 6, 7, 8
        cp %11100
        jr nz,.edge
        ld a,c
        xor KEY_FIRE | KEY_PAUSE
        ld c,a
.edge:  ld a,(keys)              ; keys_new = pressed now but not last frame
        cpl
        and c
        ld (keys_new),a
        ld a,c
        ld (keys),a
        ret

; line, bit, KEY_* flag. Lines: 0 CAPS-V, 1 A-G, 2 Q-T, 3 1-5, 4 0-6, 5 P-Y, 6 ENTER-H, 7 SPACE-B, 8 the joystick
key_map:
        db 2,%00001,KEY_UP          ; Q
        db 4,%01000,KEY_UP          ; 7
        db 8,%01000,KEY_UP
        db 1,%00001,KEY_DOWN        ; A
        db 4,%10000,KEY_DOWN        ; 6
        db 8,%00100,KEY_DOWN
        db 5,%00010,KEY_LEFT        ; O
        db 3,%10000,KEY_LEFT        ; 5
        db 8,%00010,KEY_LEFT
        db 5,%00001,KEY_RIGHT       ; P
        db 4,%00100,KEY_RIGHT       ; 8
        db 8,%00001,KEY_RIGHT
        db 7,%00001,KEY_FIRE        ; SPACE
        db 4,%00001,KEY_FIRE        ; 0
        db 8,%10000,KEY_FIRE
        db 7,%00100,KEY_MARK        ; M
        db 8,%100000,KEY_MARK
        db 6,%00010,KEY_LANG        ; L
        db 6,%00001,KEY_PAUSE       ; ENTER
        db #ff
