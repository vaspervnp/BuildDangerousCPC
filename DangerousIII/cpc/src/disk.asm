; ---------------------------------------------------------------- the disk, by ourselves
; Reads universe.<n> off a disk in AMSDOS's DATA format: 40 tracks of nine 512-byte sectors, #C1 to
; #C9; the directory in the first four, 32 bytes an entry; files in blocks of 1K, whose numbers are
; in the entry. The file is found by name, so the disk may be copied in any way there is.
;
; The controller (a uPD765) is at #FB7E (status) and #FB7F (data), the motor at #FA7E.

FDC             equ #fb7e
FDC_MOTOR       equ #fa7e
DISK_SPINUP     equ 40              ; frames, for the motor
DISK_TRIES      equ 6
DISK_SPT        equ 9
DIR_SECTORS     equ 4
DIR_ENTRIES     equ 64

; Reads universe (tr_id) to UNI_ADDR. If it can't, there'll be something else there, which won't
; pass universe_check. Trashes everything.
disk_load:
        ld hl,UNI_ADDR
        ld (hl),#ff                 ; nobody
        ld bc,FDC_MOTOR
        ld a,1
        out (c),a
        ld b,DISK_SPINUP
.spin:  push bc
        call vsync
        ld a,10
        call tr_tick
        pop bc
        djnz .spin
        call fdc_home
        ld hl,0                     ; the directory
        ld de,UNI_ADDR
        ld b,DIR_SECTORS
        call disk_read
        jr nc,.none
        ld a,(tr_id)
        add a,'0'
        cp '9'+1                    ; universe.0 to universe.9, universe.a...
        jr c,.name
        add a,'A'-'9'-1
.name:  ld (disk_number),a
        ld hl,UNI_ADDR
        ld c,DIR_ENTRIES
.entry: push hl
        ld de,disk_name
        ld b,disk_name_end-disk_name
.char:  ld a,(de)
        inc de
        xor (hl)
        inc hl
        and #7f                     ; (the top bits: read-only and so on)
        jr nz,.next
        djnz .char
        jr .found
.next:  pop hl
        ld de,32
        add hl,de
        dec c
        jr nz,.entry
.none:  ld hl,UNI_ADDR
        ld (hl),#ff
        jr .stop
.found: pop hl
        ld de,16
        add hl,de
        ld de,disk_blocks
        ld bc,16
        ldir
        ld hl,disk_blocks
        ld de,UNI_ADDR
        ld b,(UNI_END-UNI_ADDR) >> 10       ; no more than there's room for
.block: ld a,(hl)
        inc hl
        or a
        jr z,.stop
        push hl
        push bc
        ld l,a                      ; two sectors each
        ld h,0
        add hl,hl
        ld b,2
        call disk_read
        pop bc
        pop hl
        jr nc,.none
        djnz .block
.stop:  ld bc,FDC_MOTOR
        xor a
        out (c),a
        ret

disk_name:      db 0,"UNIVERSE"     ; user 0
disk_number:    db "0  "
disk_name_end:

; In: HL = the first sector (0-359), B = how many, DE = where to. Out: carry if they're all there, DE
; past them.
disk_read:
.next:  push bc
        push hl
        ld bc,DISK_SPT
        ld a,-1
        or a
.track: inc a
        sbc hl,bc
        jr nc,.track
        add hl,bc
        ld (fdc_cmd+2),a
        ld a,l
        add a,#c1
        ld (fdc_cmd+4),a
        ld (fdc_cmd+6),a            ; the last to read, too
        ld b,DISK_TRIES
.try:   push bc
        push de
        call fdc_seek
        call fdc_sector
        ld a,20
        call tr_tick
        call fdc_ok
        pop hl
        pop bc
        jr z,.got
        ex de,hl                    ; back to where it started
        push bc
        bit 0,b                     ; every other time, find track 0 again first
        call z,fdc_home
        pop bc
        djnz .try
        pop hl
        pop bc
        or a
        ret
.got:   pop hl
        inc hl
        pop bc
        djnz .next
        scf
        ret

; Track 0, by its switch. Trashes AF,BC,HL.
fdc_home:
        ld a,#07
        call fdc_put
        ld a,(fdc_drive)
        call fdc_put
        call fdc_settle
        xor a
        ld (fdc_track),a
        ret

; To track (fdc_cmd+2). Trashes AF,BC,HL.
fdc_seek:
        ld a,(fdc_cmd+2)
        ld hl,fdc_track
        cp (hl)
        ret z
        ld (hl),a
        ld a,#0f
        call fdc_put
        ld a,(fdc_drive)
        call fdc_put
        ld a,(fdc_track)
        call fdc_put
; Until the head's there, and 20 ms more for it to stop shaking.
fdc_settle:
        ld a,#08                    ; what was that interrupt?
        call fdc_put
        call fdc_get
        ld a,(fdc_result)
        bit 5,a                     ; seek end (a drive that isn't there says so too)
        jr z,fdc_settle
        call vsync
        call vsync
        ld a,15
        jp tr_tick

; Read the sector fdc_cmd says to DE. Out: DE past it; fdc_result. Trashes AF,BC,HL.
fdc_sector:
        ld a,(fdc_drive)
        ld (fdc_cmd+1),a
        ld hl,fdc_cmd
        ld (hl),#46                 ; read data, MFM
        inc hl
        inc hl
        inc hl
        ld (hl),0                   ; side
        inc hl
        inc hl
        ld (hl),2                   ; 512 bytes
        inc hl
        inc hl
        ld (hl),#2a                 ; gap
        inc hl
        ld (hl),#ff
        ld hl,fdc_cmd
        ld a,9
.put:   push af
        ld a,(hl)
        inc hl
        call fdc_put
        pop af
        dec a
        jr nz,.put
        ex de,hl
.byte:  in a,(c)                    ; a byte every 32 us, and it won't wait: this takes 24
        jp p,.byte
        and #20                     ; still reading?
        jr z,.done
        inc c
        in a,(c)
        ld (hl),a
        dec c
        inc hl
        jp .byte
.done:  ex de,hl
        ; fall through

; What it has to say about it, to fdc_result. Trashes AF,BC,HL. BC = FDC after.
fdc_get:
        ld bc,FDC
        ld hl,fdc_result
.wait:  in a,(c)
        cp #c0
        jr c,.wait
        inc c
        in a,(c)
        dec c
        ld (hl),a
        inc hl
        ld a,5
.pause: dec a
        jr nz,.pause
        in a,(c)
        and #10                     ; more?
        jr nz,.wait
        ret

; Out: Z if fdc_result is that of a sector that was read. "End of cylinder" is normal: nobody tells the
; controller to stop on a CPC.
fdc_ok:
        ld hl,fdc_result
        ld a,(hl)
        and #08                     ; no disk
        inc hl
        ld b,(hl)
        res 7,b                     ; (that end of cylinder)
        or b
        inc hl
        or (hl)
        ret

; In: A = a byte for the controller. Out: BC = FDC. Trashes AF.
fdc_put:
        ld bc,FDC
        push af
.wait:  in a,(c)
        add a,a
        jr nc,.wait
        pop af
        inc c
        out (c),a
        dec c
        ld a,5
.pause: dec a
        jr nz,.pause
        ret
