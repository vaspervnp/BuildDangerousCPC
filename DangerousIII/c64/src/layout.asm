; ---------------------------------------------------------------- where things are
; The program from #0800 up, then a universe. From #c000 it's what the VIC looks at: its bank is the last one, with the
; picture under the KERNAL, which is only there while something's read off the disk.

LOAD_ADDR       equ #0800
UNI_ADDR        equ #a800           ; a universe, one at a time
UNI_END         equ #c000
COLOURS         equ #c000           ; two to a cell of the picture: the VIC's
PENMAP          equ #0400           ; what they were before they were colours (video.s): where BASIC's screen was
PEN_TABLE       equ #c400           ; a page: what every pair of pens looks like, in the room,
HUD_TABLE       equ #c500           ; and round it
VARS_ADDR       equ #c600
VARS_TOP        equ #d000
BITMAP          equ #e000

CREDIT_ROW      equ 24              ; who made it (rules/ending.asm): rooms don't reach it, and don't rub it out
