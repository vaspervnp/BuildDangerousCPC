; ---------------------------------------------------------------- LOAD"*",8,1 and RUN; or LOAD and RUN
; BASIC's line, and what it starts: REVIVE8BIT's screen, which is right behind this; the loading picture, off the disk; the
; game, off the disk as well, and unpacked. It moves itself to HERE first, out of everybody's way.
; With ON_TAPE it's the tape's: REVIVE8BIT's screen comes after it, and it all comes by tape.s and not by the KERNAL.
; A picture (tools/mkpic.py): the screen, the colours, the dots; packed.

zl      = $06
zh      = $07
ze      = $04
zd      = $05
q2      = $12
q3      = $14
q4      = $16
t0      = $18
from    = $20
to      = $22

HERE    = $c800
SCREEN  = $c000
BITMAP  = $e000
STAGE   = $3000                 ; where a picture's unpacked to, and shown from there
PACKED  = $5800                 ; and where it's loaded: PIC_SIZE at the most
GAME    = $0800

* = $0801
        .word _end, 2026
        .null $9e, format("%d", boot)
_end    .word 0

boot    sei
        ldx #0
_move   lda body,x
        sta HERE,x
        lda body+$100,x
        sta HERE+$100,x
        lda body+$200,x
        sta HERE+$200,x
        lda body+$300,x
        sta HERE+$300,x
        inx
        bne _move
        cli
        jmp start

body    .logical HERE
start   lda #0
        sta $9d                 ; the KERNAL's not to say anything
        sta $d020
        .if ON_TAPE
        jsr vectors
        lda #"l"
        jsr fetch
        lda #<PACKED
        ldx #>PACKED
        jsr show
        .else
        lda $ba                 ; the drive this came from
        cmp #8
        bcs _drive
        lda #8
_drive  sta drive
        lda #<logo
        ldx #>logo
        jsr show
        .fi
        lda #"p"                ; the picture
        jsr fetch
        lda #<PACKED
        ldx #>PACKED
        jsr show
        lda #"g"                ; the game: it comes to where it'll be unpacked from, to below itself
        jsr fetch
        sei
        lda #$36                ; (there's some of it under BASIC)
        sta $01
        lda #<GAME_AT
        sta zl
        lda #>GAME_AT
        sta zh
        lda #<GAME
        sta ze
        lda #>GAME
        sta zd
        jsr unpack
        jmp GAME

        .if ON_TAPE
; No more KERNAL: just the tape.
vectors sei
        lda #$7f
        sta $dc0d
        lda $dc0d
        lda #MOTOR_OFF
        sta $01
        lda #<tape_irq
        sta $fffe
        lda #>tape_irq
        sta $ffff
        lda #<nmi
        sta $fffa
        lda #>nmi
        sta $fffb
        cli
        rts

; A block, to where it says it goes. In: A = which. Until it's there.
fetch   jsr tape_start
_wait   lda tp_state
        cmp #TS_DONE
        bcc _wait
        beq _got
        cmp #TS_OTHER
        beq _again
        lda #2                  ; (it came wrong: it's red until it's been wound back, and there it is)
        sta $d020
_again  jsr tape_more
        jmp _wait
_got    jsr tape_stop
        lda #0
        sta $d020
        rts

tape_not
        pla                     ; (nobody else)
nmi     rti
        .include "src/tape.s"
        .else
; A file, to where it says it goes. In: A = its name. Until it's there.
fetch   sta name
_again  lda #1
        ldx drive
        ldy #1
        jsr $ffba               ; SETLFS
        lda #1
        ldx #<name
        ldy #>name
        jsr $ffbd               ; SETNAM
        lda #0
        jsr $ffd5               ; LOAD
        bcc _got
        lda #2                  ; (no disk? It's red, and it keeps trying)
        sta $d020
        bne _again
_got    lda #0
        sta $d020
        rts
        .fi

; In: A, X = a picture. It's unpacked, and then it's there all at once.
show    sta zl
        stx zh
        lda #<STAGE
        sta ze
        lda #>STAGE
        sta zd
        jsr unpack
        lda #$0b                ; off
        sta $d011
        sei
        lda #<STAGE
        sta from
        lda #>STAGE
        sta from+1
        lda #<SCREEN
        ldx #>SCREEN
        ldy #4
        jsr copy
        lda #$00                ; the colours
        ldx #$d8
        ldy #4
        jsr copy
        lda #<BITMAP
        ldx #>BITMAP
        ldy #32                 ; (a little too much of it, but there's nothing there)
        jsr copy
        .if ON_TAPE
        jsr vectors             ; (they were in the way)
        .else
        cli
        .fi
        lda $dd02
        ora #3
        sta $dd02
        lda $dd00
        and #$fc
        sta $dd00
        lda #$08
        sta $d018
        lda #$18
        sta $d016
        lda #0
        sta $d021
        lda #$3b
        sta $d011
        rts

; Y pages, from (from), which goes on, to X, A.
copy    sta to
        stx to+1
        sty t0
        ldy #0
_byte   lda (from),y
        sta (to),y
        iny
        bne _byte
        inc from+1
        inc to+1
        dec t0
        bne _byte
        rts

        .include "src/unpack.s"

name    .byte 0
drive   .byte 8
        .cerror * > HERE+$400, "the loader's too long for how it moves itself"
        .here
        .if !ON_TAPE
logo    .binary "build/revive8b.zx0"
        .fi
        .cerror * > STAGE, "REVIVE8BIT's screen runs into where it's unpacked"
