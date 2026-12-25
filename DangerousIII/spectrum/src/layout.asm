; ---------------------------------------------------------------- where things are
; Under #8000 is where the ULA gets in the Z80's way: the screen, and what's only looked at. The game's above.
; A 128K's other banks come and go at #C000, so what fetches from them has to be below that, stack and all.

UNI_ADDR        equ #5b00           ; a universe, one at a time
UNI_END         equ #7300
PENMAP          equ UNI_END         ; the pens of every cell of the screen (video.asm): three whole pages,
PEN_TABLE       equ PENMAP+#300     ; and what they look like: the beginning of one
HUD_TABLE       equ PEN_TABLE+16    ; (and in the top two rows)
VARS_ADDR       equ HUD_TABLE+16
STACK_TOP       equ #7e00
IRQ_TABLE       equ #7e00           ; 257 bytes of #7f,
IRQ_JUMP        equ #7f7f           ; so this is where interrupts go
LOAD_ADDR       equ #8000

CREDIT_ROW      equ 23              ; who made it (rules/ending.asm)
