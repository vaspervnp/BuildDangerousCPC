; ---------------------------------------------------------------- what a script can say
; For the title and the endings: ending.asm plays them; they're in common/assets/scenes_*.asm.

; A byte, and what goes with it.
ES_AGAIN        equ 0               ; from the beginning: a new game
ES_LINE         equ 1               ; back to the line-up
ES_ROOM         equ 2               ; db which
ES_SHOW         equ 3               ; db frame, col, row: somebody
ES_HIDE         equ 4               ; db col, row: nobody
ES_TASHA        equ 5               ; db PF_*, col, row
ES_PAGE         equ 6               ; db pen, STR_* three times (or 0): to read, until SPACE or seven seconds
ES_WAIT         equ 7               ; db 2 frames
ES_SFX          equ 8               ; db which (end_sfx)
ES_UNLESS       equ 9               ; db IF_*, dw where to go if not
ES_FACE         equ 10              ; db 0 GP Weird, 2 him
ES_SMILE        equ 11              ; db 0 or 1
ES_CROWD        equ 12              ; db row: the whole audience, on that row
ES_SMALL        equ 13              ; db a small picture (as draw_small), col, row
ES_CLOSE        equ 14              ; the box goes
ES_ASK          equ 15              ; SPACE goes on; M, or down, goes back to the line
ES_CHOSEN       equ 16              ; on with the script of whoever she's under
ES_GOTO         equ 17              ; dw
ES_MENU         equ 18              ; the title's menu, until something's chosen
ES_PICTURE      equ 19              ; db which, row, how many columns of it either side of the middle (0-16)
ES_TEXT         equ 20              ; db pen, row, STR_*: in the middle, over whatever's there
ES_GO           equ 21              ; db UNI_*: into the game
ES_SKIP         equ 22              ; db keys, dw: from now on, any of those goes straight there
ES_HELP         equ 23              ; as ES_PAGE, but only SPACE turns it

IF_CARDS        equ 0               ; she has all six postcards
IF_DANGER       equ 1               ; she never once squeezed through

SKIP_M          equ %00100000       ; for ES_SKIP: KEY_MARK, KEY_FIRE
SKIP_ANY        equ %00110000
