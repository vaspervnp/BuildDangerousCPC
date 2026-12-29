; ---------------------------------------------------------------- the disk
; A file for each universe, called by its number, and the KERNAL's LOAD: from whichever drive the game came from.

;@ disk_load uses a
disk_load
        ora #"0"
        cmp #$3a                ; 0 to 9, a...
        bcc _name
        adc #$41-$3a-1
_name   sta disk_name
        lda irq_quiet
        pha
        sei
        lda #$36                ; the KERNAL, but not BASIC, which would be on top of where it's going
        sta $01
        lda #0
        sta $9d                 ; not a word
        lda #UNI_ADDR & 255     ; (so that what was there can't be taken for it)
        sta q1
        lda #$ff
        sta UNI_ADDR
        cli
        lda #1
        ldx device
        ldy #0
        jsr $ffba               ; SETLFS
        lda #1
        ldx #<disk_name
        ldy #>disk_name
        jsr $ffbd               ; SETNAM
        lda #0
        ldx #<UNI_ADDR
        ldy #>UNI_ADDR
        jsr $ffd5               ; LOAD
        sei
        lda #$35
        sta $01
        lda #$ff
        sta $dc02
        lda #0
        sta $dc03
        lda #1
        sta $d019
        cli
        pla
        sta irq_quiet
        rts
disk_name .text "0"

; ---------------------------------------------------------------- the title and the mansion
; Once they've been loaded they're kept, as they came, from the end of the variables to the picture, which is mostly under
; the I/O; and a little at the very top. So starting again never means the disk, or winding the tape back.
KEEP_TITLE = vars_end           ; (tools/mkdisk.py makes sure they fit)
KEEP_MANSION = KEEP_TITLE+2760
KEEP_TOP = BITMAP+8000          ; what's left over the picture

; Is universe (tr_id) kept? Then it's at UNI_ADDR. Out: Z if so.
;@ universe_kept gives z
universe_kept
        jsr keep_which
        bcs _no
        lda keep_have,x
        beq _no
        lda #0
        jsr keep_copy
        lda #0
        rts
_no     lda #1
        rts

; What's at UNI_ADDR, if it's one of the two and isn't there yet.
;@ universe_keep
universe_keep
        jsr keep_which
        bcs _no
        lda keep_have,x
        bne _no
        inc keep_have,x
        lda UNI_ADDR+1          ; (UF_LENGTH; and what's before the UF_DATA)
        clc
        adc #5
        sta keep_size,x
        lda UNI_ADDR+2
        adc #0
        sta keep_size+2,x
        lda #1
        jmp keep_copy
_no     rts

; Out: X = 0 for the title, 1 for the mansion; carry: neither.
keep_which
        ldx #0
        lda tr_id
        cmp #9
        beq _this
        inx
        cmp #1
        rts
_this   clc
        rts

; In: X, A = 0: from there to UNI_ADDR; 1: the other way.
keep_copy
        sta t0
        lda keep_low,x
        sta q1
        lda keep_high,x
        sta q1+1
        lda keep_size,x
        sta q3
        lda keep_size+2,x
        sta q3+1
        lda #<UNI_ADDR
        sta q2
        lda #>UNI_ADDR
        sta q2+1
        sei
        lda #$34                ; nothing but memory
        sta $01
        ldy #0
_byte   lda t0
        bne _put
        lda (q1),y
        sta (q2),y
        jmp _next
_put    lda (q2),y
        sta (q1),y
_next   inc q2
        bne _to
        inc q2+1
_to     inc q1
        bne _count
        inc q1+1
        lda q1+1
        cmp #>BITMAP
        bne _count
        lda #<KEEP_TOP
        sta q1
        lda #>KEEP_TOP
        sta q1+1
_count  lda q3
        bne _low
        dec q3+1
_low    dec q3
        bne _byte
        lda q3+1
        bne _byte
        lda #MOTOR_OFF
        sta $01
        cli
        rts
keep_low .byte <KEEP_TITLE, <KEEP_MANSION
keep_high .byte >KEEP_TITLE, >KEEP_MANSION

; ---------------------------------------------------------------- and the tape (tape.s), for travel.asm
TAPE = 1                        ; what the KERNAL calls it

; Block A, please.
;@ tape_open uses a
tape_open
        sei
        jsr tape_start
        lda #<tape_irq
        sta $fffe
        lda #>tape_irq
        sta $ffff
        cli
        rts
;@ tape_close
tape_close
        sei
        jsr tape_stop
        lda #<irq
        sta $fffe
        lda #>irq
        sta $ffff
        cli
        rts
; Out: A = 0 if there's a key down on it.
;@ tape_key
tape_key
        lda $01
        and #TAPE_SENSE
        rts
; Out: A = 0: nothing yet; 1: it's there; 2: it's come wrong; 3: something else came.
;@ tape_news
tape_news
        lda tp_state
        sec
        sbc #TS_DONE-1
        bcs _some
        lda #0
_some   rts
; How far along the tape is universe A? Out: A = 0: before all of them; the title's first, and then the others in their order.
;@ tape_place uses a
tape_place
        cmp #UNIVERSES
        bcs _none
        tax
        lda _places,x
        rts
_none   lda #0                  ; the loader's
        rts
_places .byte 2, 3, 5, 6, 8, 9, 11, 12, 13, 1, 4, 7, 10     ; by UNI_*: the bonuses are in between (tools/mktape.py ORDER)
;@ tape_other
tape_other
        lda tp_id
        rts
