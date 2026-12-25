; ---------------------------------------------------------------- where things are
; The game from #0040 up; a universe; variables; the stack, down from the screen.

LOAD_ADDR       equ #0040
UNI_ADDR        equ #9000           ; one at a time: 10K, less a little
UNI_END         equ #b700
VARS_ADDR       equ UNI_END
CREDIT_ROW      equ 24              ; who made it (rules/ending.asm): rooms don't reach it, and don't rub it out
