; ---------------------------------------------------------------- the machine: zero page, interrupts, keys
; The Z80's registers, two and two (tools/z80to6502.py), in what BASIC would have. The KERNAL's, from $90, are left alone.
zc      = $02
zb      = $03
ze      = $04
zd      = $05
zl      = $06
zh      = $07
zixl    = $08
zixh    = $09
ziyl    = $0a
ziyh    = $0b
zt      = $0c
zf      = $0d
ZREGS   = 12
q1      = $10                   ; these are nobody's: any routine here may have them,
q2      = $12
q3      = $14
q4      = $16
t0      = $18
t1      = $19
t2      = $1a
t3      = $1b
i1      = $20                   ; and these the interrupt's
i2      = $22

RASTER  = 250                   ; under the picture
CAPTION_FIX = 0

z_bits  .byte 1, 2, 4, 8, 16, 32, 64, 128

; (HL) to (DE), BC of them. Keeps A.
z_ldir  pha
        ldy #0
        ldx zc
        beq _whole
        inc zb
_whole  cpx #0
_byte   lda (zl),y
        sta (ze),y
        iny
        bne _same
        inc zh
        inc zd
_same   dex
        bne _byte
        dec zb
        bne _byte
        tya
        clc
        adc zl
        sta zl
        bcc _de
        inc zh
_de     tya
        clc
        adc ze
        sta ze
        bcc _done
        inc zd
_done   lda #0
        sta zc
        sta zb
        pla
        rts

; The same backwards, from their ends.
z_lddr  pha
        ldy #0
_byte   lda (zl),y
        sta (ze),y
        lda zl
        bne _l
        dec zh
_l      dec zl
        lda ze
        bne _e
        dec zd
_e      dec ze
        lda zc
        bne _c
        dec zb
_c      dec zc
        lda zc
        ora zb
        bne _byte
        pla
        rts

begin   sei
        cld
        ldx #$ff
        txs
        lda #<VARS_ADDR         ; variables start zeroed
        sta q1
        lda #>VARS_ADDR
        sta q1+1
        ldy #0
        tya
_page   sta (q1),y
        iny
        bne _page
        inc q1+1
        ldx q1+1
        cpx #>VARS_TOP
        bne _page
        lda $ba                 ; the drive it came from
        cmp #TAPE
        beq _drive
        cmp #8
        bcs _drive
        lda #8
_drive  sta device
        jsr video_init
        lda #$7f                ; no interrupts but the raster's
        sta $dc0d
        sta $dd0d
        lda $dc0d
        lda $dd0d
        lda #$ff
        sta $dc02
        lda #0
        sta $dc03
        lda #<irq               ; when there's RAM up there,
        sta $fffe
        lda #>irq
        sta $ffff
        lda #<nmi
        sta $fffa
        sta $0318
        lda #>nmi
        sta $fffb
        sta $0319
        lda #<irq_rom           ; and when there's the KERNAL
        sta $0314
        lda #>irq_rom
        sta $0315
        ldx #$35
        stx $01
        jsr tv_look
        lda #RASTER
        sta $d012
        lda $d011
        and #$7f
        sta $d011
        lda #1
        sta $d01a
        sta $d019
        jsr sound_init
        cli
        jmp go

; How many lines has it? 312 is PAL, and fifty a second.
tv_look ldx #0
_top    lda $d011
        bmi _top
_low    lda $d011
        bpl _low
_line   lda $d012
        cmp t0
        beq _line
        sta t0
        bit $d011
        bpl _got
        cmp #30                 ; past 256+30?
        bcc _line
        rts
_got    inc ntsc
        rts

nmi     rti

; The KERNAL has saved A, X and Y by the time it comes here, and will put them back.
irq_rom lda #1
        sta $d019
        cld
        jsr vortex_turn
        jmp $ea81

; (the tape's interrupt comes here if it wasn't the tape: tape.s)
tape_not
        lda #0
        rol a
        sta tp_ran
        lda #1
        sta $d019
        cli                     ; (the tape doesn't wait)
        jmp irq_in

irq     pha
irq_in  txa
        pha
        tya
        pha
        cld
        lda #1
        sta $d019
        lda ntsc
        beq _frame
        dec ntsc_count
        bpl _frame
        lda #5
        sta ntsc_count
        bne _out
_frame  lda #1
        sta frame_new
        lda irq_quiet           ; (travel.asm has a note of its own)
        beq _sound
        lda irq_busy
        bne _out
        inc irq_busy
        cli                     ; (it takes a while, and the tape doesn't wait)
        jsr vortex_turn
        sei
        dec irq_busy
        beq _out
_sound  ldx #ZREGS
_save   lda zc-1,x
        pha
        dex
        bne _save
        jsr sound_update
        ldx #1
_back   pla
        sta zc-1,x
        inx
        cpx #ZREGS+1
        bne _back
_out    pla
        tay
        pla
        tax
        pla
        rti

; Wait for the next frame, unless it's begun already.
;@ wait_vbl
;@ vsync
wait_vbl nop                    ; (once a game loop: where the test harness stops)
vsync   lda frame_new
        beq vsync
        lda #0
        sta frame_new
        rts

; ---------------------------------------------------------------- input
; The keyboard's eight lines and either joystick, folded into `keys`. On a joystick, fire with it pulled down is the
; Look: there's only the one button.
MUSIC_LINE = 1                  ; S (sound/music.asm)
MUSIC_BIT = %00100000

KEY_UP  = %00000001
KEY_DOWN = %00000010
KEY_LEFT = %00000100
KEY_RIGHT = %00001000
KEY_FIRE = %00010000
KEY_MARK = %00100000
KEY_LANG = %01000000
KEY_PAUSE = %10000000

;@ input_read
input_read
        lda #$ff
        sta $dc00
        lda $dc00               ; port 2
        and $dc01               ; port 1, which the keys' lines come in by as well
        and #$1f
        eor #$1f
        sta t0
        lda $dc01
        cmp #$ff
        beq _keys
        lda #$ff                ; (then what the keyboard says can't be trusted)
        ldx #7
_none   sta kb_matrix,x
        dex
        bpl _none
        bmi _fold
_keys   ldx #7
        lda #$7f
        sta t1
_line   lda t1
        sta $dc00
        lda $dc01
        sta kb_matrix,x
        sec
        ror t1
        dex
        bpl _line
_fold   lda #$ff
        sta $dc00
        lda t0
        and #KEY_FIRE | KEY_DOWN
        cmp #KEY_FIRE | KEY_DOWN
        bne _stick
        lda t0
        eor #KEY_FIRE | KEY_DOWN | KEY_MARK
        sta t0
_stick  lda t0                  ; (up, down, left, right, fire: they're in the same order)
        sta t2
        ldx #KEY_COUNT*3-3
_key    ldy key_map,x
        lda kb_matrix,y
        and key_map+1,x
        bne _up
        lda key_map+2,x
        ora t2
        sta t2
_up     dex
        dex
        dex
        bpl _key
        lda kb_matrix           ; the cursor keys: the other two are with SHIFT
        and #%10000100
        cmp #%10000100
        beq _edge
        ldx #KEY_DOWN
        ldy #KEY_RIGHT
        lda kb_matrix+1
        bpl _shift
        lda kb_matrix+6
        and #%00010000
        bne _arrows
_shift  ldx #KEY_UP
        ldy #KEY_LEFT
_arrows lda kb_matrix
        bmi _across
        txa
        ora t2
        sta t2
_across lda kb_matrix
        and #%00000100
        bne _edge
        tya
        ora t2
        sta t2
_edge   lda keys                ; keys_new = pressed now but not last frame
        eor #$ff
        and t2
        sta keys_new
        lda t2
        sta keys
        rts

; line, bit, KEY_*
KEY_COUNT = 9
key_map .byte 7, %01000000, KEY_UP      ; Q
        .byte 1, %00000100, KEY_DOWN    ; A
        .byte 4, %01000000, KEY_LEFT    ; O
        .byte 5, %00000010, KEY_RIGHT   ; P
        .byte 7, %00010000, KEY_FIRE    ; SPACE
        .byte 4, %00010000, KEY_MARK    ; M
        .byte 5, %00000100, KEY_LANG    ; L
        .byte 7, %10000000, KEY_PAUSE   ; RUN/STOP
        .byte 0, %00010000, KEY_PAUSE   ; F1
