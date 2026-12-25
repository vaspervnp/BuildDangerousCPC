; ---------------------------------------------------------------- the disk
; A file for each universe, called by its number, and the KERNAL's LOAD: from whichever drive the game came from.

;@ disk_load uses a
disk_load
        ora #"0"
        sta disk_name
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
