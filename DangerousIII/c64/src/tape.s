; ---------------------------------------------------------------- the tape
; Not as the KERNAL has it, which would take a quarter of an hour. A bit is one wave: a short one for 0, a long one for 1. Every
; wave's an interrupt, which looks whether the first CIA's timer has run out since the last: it's set to half way between.
; That's all it takes, so the vortex goes on turning, and the note goes on.
; Both the loader (loader.s) and the game (load.s) have this. On the tape (tools/mktape.py), for each block:
;   a second and more of TAPE_PILOT, then TAPE_COUNT, one less, ... 1
;   what it is, how long (2), where it goes (2), high bytes first : it : the sum of it all
TAPE_HALF = 352                 ; cycles: the short ones are 240, the long 512
TAPE_PILOT = $02
TAPE_COUNT = 9
TAPE_HEAD = 5
MOTOR_ON = $15                  ; in $01: with no ROMs, and the I/O; MOTOR_OFF is just that
MOTOR_OFF = $35
TAPE_SENSE = $10                ; also in $01: 0 while a key's down on the thing

tp_byte = $24                   ; the last eight bits
tp_bits = $25                   ; how many are missing from this one; 1 before it's found where they start
tp_state = $26                  ; TS_*
tp_next = $27                   ; what it counts down to
tp_to   = $28
tp_left = $2a
tp_id   = $2c                   ; (these five in this order: the start of a block)
tp_sum  = $2d
tp_want = $2e                   ; which block
tp_y    = $2f
tp_ran  = $30                   ; 1: the timer had run out, and somebody else's interrupt has been told so

TS_HUNT = 0                     ; nothing yet
TS_PILOT = 1
TS_COUNT = 2
TS_HEAD = 3
TS_DATA = 4
TS_SUM = 5
TS_DONE = 6                     ; it's there
TS_BAD = 7                      ; it isn't
TS_OTHER = 8                    ; some other block: tp_id

; Reads a block. In: A = which. It's there when tp_state is TS_DONE, if ever: from TS_BAD and TS_OTHER, tape_more.
tape_start
        sta tp_want
        lda #0
        sta tp_ran
        lda #<TAPE_HALF
        sta $dc04
        lda #>TAPE_HALF
        sta $dc05
        lda #MOTOR_ON
        sta $01
        lda $dc0d
        lda #$90                ; the tape's line interrupts
        sta $dc0d
;@ tape_more
tape_more
        lda #1
        sta tp_bits
        lda #TS_HUNT
        sta tp_state
        rts

tape_stop
        lda #$10
        sta $dc0d
        lda $dc0d
        lda #MOTOR_OFF
        sta $01
        rts

; The interrupt. If it wasn't the tape, it goes on to tape_not, with A on the stack, and the timer's word for tp_ran in carry.
tape_irq
        pha
        lda $dc0d
        ora tp_ran
        lsr a                   ; the timer: has it run out?
        and #%1000              ; and the tape
        beq tape_not
        lda #%00011001          ; from the top, once
        sta $dc0e
        lda #0
        sta tp_ran
        rol tp_byte
        dec tp_bits
        beq _byte
        pla
        rti
_byte   lda tp_state
        cmp #TS_DATA
        bne _other
        sty tp_y
        ldy #0
        lda tp_byte
        sta (tp_to),y
        ldy tp_y
        clc
        adc tp_sum
        sta tp_sum
        inc tp_to
        bne _len
        inc tp_to+1
_len    lda tp_left
        bne _low
        dec tp_left+1
_low    dec tp_left
        bne _eight
        lda tp_left+1
        bne _eight
        lda #TS_SUM
_state  sta tp_state
_eight  lda #8
_bits   sta tp_bits
        pla
        rti

_other  cmp #TS_HEAD
        beq _head
        bcs _ended
        cmp #TS_COUNT
        beq _count
        cmp #TS_PILOT
        beq _pilot
        lda tp_byte             ; TS_HUNT
        cmp #TAPE_PILOT
        bne _one
        lda #TS_PILOT
        bne _state
_one    lda #TS_HUNT            ; bit by bit
        sta tp_state
        lda #1
        bne _bits

_pilot  lda tp_byte
        cmp #TAPE_PILOT
        beq _eight
        cmp #TAPE_COUNT
        bne _one
        lda #TAPE_COUNT-1
        sta tp_next
        lda #TS_COUNT
        bne _state

_count  lda tp_byte
        cmp tp_next
        bne _one
        dec tp_next
        bne _eight
        lda #TAPE_HEAD
        sta tp_next
        lda #0
        sta tp_sum
        lda #TS_HEAD
        bne _state

_head   sty tp_y
        ldy tp_next
        lda tp_byte
        sta tp_to-1,y           ; (backwards: how long, where to, and what)
        ldy tp_y
        clc
        adc tp_sum
        sta tp_sum
        dec tp_next
        bne _eight
        lda tp_id
        cmp tp_want
        bne _not
        lda #TS_DATA
        bne _state
_not    lda #TS_OTHER
        bne _state

_ended  cmp #TS_SUM
        bne _eight              ; (nobody's asked for any more)
        lda tp_byte
        cmp tp_sum
        beq _good
        lda #TS_BAD
        bne _state
_good   lda #TS_DONE
        bne _state
