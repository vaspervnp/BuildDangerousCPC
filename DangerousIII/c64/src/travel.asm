; ---------------------------------------------------------------- between universes
; Everything stops, the vortex opens over the room, GP Weird holds one long high note, and the next universe comes off
; the disk (load.s), with the KERNAL's own LOAD.
;
; A universe (tools/packuni.py):
;   db UNI_* : dw length : db sum, sum of the sums (of what follows) : the universe, packed (ZX0)
; It's read to UNI_ADDR, moved up against UNI_END, and unpacked from there down to UNI_ADDR.

UF_ID           equ 0
UF_LENGTH       equ 1
UF_SUMS         equ 3
UF_DATA         equ 5

UNIVERSES       equ 10
HOLD_PERIOD     equ 45              ; her note: F6
HOLD_VOL        equ 9

; In: A = UNI_*, C = STR_*: what's said on the way. Out: it's at UNI_ADDR. Trashes everything.
travel:
        ld (tr_id),a
        ld a,c
        ld (tr_says),a
        ld a,1
        ld (irq_quiet),a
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
        call face_parts
        call vortex_draw
        ld a,(tr_says)
.load:  call tr_say
        ld a,1
        ld (tr_on),a                ; round it goes
        ld a,(tr_id)
        call disk_load
        call universe_check
        jr z,.good
        ld a,STR_NO_DISK
        call tr_say
.space: call vsync
        call input_read
        ld a,(keys_new)
        bit 4,a                     ; KEY_FIRE
        jr z,.space
        ld a,STR_TRAVEL
        jr .load
.good:  xor a
        ld (tr_on),a
        ld bc,(UNI_ADDR+UF_LENGTH)  ; up out of the way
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
        xor a
        ld (irq_quiet),a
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
.sum:   ld a,(hl)
        add a,e
        ld e,a
        add a,d
        ld d,a
        inc hl
        dec bc
        ld a,b
        or c
        jr nz,.sum
        ld a,(UNI_ADDR+UF_SUMS)
        cp e
        ret nz
        ld a,(UNI_ADDR+UF_SUMS+1)
        cp d
        ret

; In: A = STR_*: said at once. Trashes all but IX,IY.
tr_say:
        push af
        ld d,CAPTION_ROW
        call clear_row
        pop af
        ld c,PEN3_MASK
; ... and C = pen mask.
say_now:
        push bc
        call get_string
        pop bc
        ld d,CAPTION_ROW
        jp print_centered

; The spiral: the top half as it's packed, a cell after another, and the bottom half's the same upside down.
VORTEX_ROWS     equ 11

vortex_draw:
        ld hl,vortex_packed
        ld de,UNI_ADDR              ; (nobody's there now)
        call unpack
        ld hl,UNI_ADDR
        ld de,HUD_ROWS*256
        ld bc,VORTEX_ROWS*256+MAP_W
        call put_cells
        ld hl,UNI_ADDR
        jp vortex_rest

vortex_packed:  incbin "build/vortex.zx0"
