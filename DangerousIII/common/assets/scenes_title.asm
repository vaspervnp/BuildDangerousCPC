; The title, and how it all began. Scripts for common/rules/ending.asm, in the words of scripts.asm.
; F_*: common/tools/people.py title(). P_*: the pictures, common/tools/art.py title().

        include "../common/rules/scripts.asm"

SHE             equ #f0             ; who's talking, by colour
HE              equ #0f
IT              equ #ff
SKY             equ 0
HALL            equ 1
P_VOTE          equ 0
P_REVERSE       equ 1
P_DANGEROUS     equ 2
F_HIM           equ 0
F_HIM_LEFT      equ 1
F_QUIET         equ 2
F_SINGING       equ 3
F_CHANDELIER    equ 4
F_HAT           equ 5
F_WHIRL         equ 6
S_THUD          equ 0
S_OPEN          equ 3
S_HIGH_C        equ 6
S_GLASS         equ 7
S_BACK          equ 8
LOGO            equ 3               ; rows
SEAT            equ 21              ; his column

uni_says:
        db STR_TI_START
        dw intro, menu, how, story, go

; The last game said the third would be Vote Dangerous.
intro:  db ES_SKIP, SKIP_ANY : dw menu
        db ES_ROOM, SKY
        db ES_TEXT, HE, 1, STR_TI_THREE
        db ES_PICTURE, P_VOTE, LOGO, 16
        db ES_PICTURE, P_DANGEROUS, LOGO+4, 16
        db ES_WAIT, 75
        db ES_SFX, S_HIGH_C
        db ES_WAIT, 15
        db ES_PICTURE, P_VOTE, LOGO, 7
        db ES_WAIT, 3
        db ES_PICTURE, P_VOTE, LOGO, 5
        db ES_WAIT, 3
        db ES_PICTURE, P_VOTE, LOGO, 3
        db ES_WAIT, 3
        db ES_PICTURE, P_VOTE, LOGO, 1
        db ES_WAIT, 3
        db ES_PICTURE, P_VOTE, LOGO, 0
        db ES_SHOW, F_WHIRL, 15, LOGO
        db ES_WAIT, 5
        db ES_SHOW, F_WHIRL+1, 15, LOGO
        db ES_WAIT, 5
        db ES_SHOW, F_WHIRL+2, 15, LOGO
        db ES_WAIT, 5
        db ES_SHOW, F_WHIRL+3, 15, LOGO
        db ES_WAIT, 5
        db ES_SHOW, F_WHIRL, 15, LOGO
        db ES_WAIT, 5
        db ES_SFX, S_OPEN
        db ES_PICTURE, P_REVERSE, LOGO, 1
        db ES_WAIT, 3
        db ES_PICTURE, P_REVERSE, LOGO, 3
        db ES_WAIT, 3
        db ES_PICTURE, P_REVERSE, LOGO, 6
        db ES_WAIT, 3
        db ES_PICTURE, P_REVERSE, LOGO, 9
        db ES_WAIT, 3
        db ES_PICTURE, P_REVERSE, LOGO, 16
        db ES_WAIT, 40
menu:   db ES_SKIP, 0 : dw 0
        db ES_ROOM, SKY
        db ES_TEXT, HE, 1, STR_TI_THREE
        db ES_PICTURE, P_REVERSE, LOGO, 16
        db ES_PICTURE, P_DANGEROUS, LOGO+4, 16
        db ES_MENU

how:    db ES_SKIP, SKIP_M : dw menu
        db ES_ROOM, SKY
        db ES_TASHA, 0, 15, 14
        db ES_HELP, IT, STR_HOW1, STR_HOW2, STR_HOW3
        db ES_SMALL, 0, 19, 13      ; one of his, and one of hers
        db ES_SMALL, 1, 21, 13
        db ES_HELP, IT, STR_HOW4, STR_HOW5, STR_HOW6
        db ES_SHOW, F_WHIRL, 23, 14
        db ES_SHOW, F_HIM, 6, 14
        db ES_HELP, IT, STR_HOW7, STR_HOW8, STR_HOW9
        db ES_HELP, IT, STR_HOW10, STR_HOW11, 0
        db ES_GOTO : dw menu

story:  db ES_SKIP, SKIP_M : dw go
        db ES_ROOM, HALL
        db ES_SHOW, F_CHANDELIER, SEAT-3, 10
        db ES_SHOW, F_QUIET, 5, 14
        db ES_SHOW, F_HIM_LEFT, SEAT, 14
        db ES_TASHA, 4, SEAT+4, 14
        db ES_WAIT, 40
        db ES_PAGE, IT, STR_WAS1, STR_WAS2, 0
        db ES_PAGE, IT, STR_WAS3, STR_WAS4, 0
        db ES_PAGE, HE, 0, STR_WAS5, 0
        db ES_PAGE, SHE, 0, STR_WAS6, 0
        db ES_PAGE, HE, 0, STR_WAS7, 0
        db ES_CLOSE
        db ES_WAIT, 20
        db ES_HIDE, 5, 14
        db ES_SHOW, F_SINGING, 5, 14
        db ES_SFX, S_HIGH_C
        db ES_WAIT, 40
        db ES_SFX, S_GLASS
        db ES_HIDE, SEAT-3, 10
        db ES_SHOW, F_CHANDELIER, SEAT-3, 12
        db ES_WAIT, 2
        db ES_HIDE, SEAT-3, 12
        db ES_SHOW, F_CHANDELIER, SEAT-3, 14
        db ES_WAIT, 40
        db ES_SFX, S_BACK
        db ES_SHOW, F_WHIRL, SEAT, 14
        db ES_SHOW, F_HAT, SEAT, 12
        db ES_WAIT, 6
        db ES_SHOW, F_WHIRL+1, SEAT, 14
        db ES_WAIT, 6
        db ES_SHOW, F_WHIRL+2, SEAT, 14
        db ES_WAIT, 6
        db ES_SHOW, F_WHIRL+3, SEAT, 14
        db ES_WAIT, 6
        db ES_HIDE, SEAT, 12
        db ES_SHOW, F_HAT, SEAT, 13
        db ES_SHOW, F_WHIRL, SEAT, 14
        db ES_WAIT, 6
        db ES_HIDE, SEAT, 13
        db ES_SHOW, F_WHIRL+1, SEAT, 14
        db ES_WAIT, 6
        db ES_SHOW, F_WHIRL+2, SEAT, 14
        db ES_WAIT, 6
        db ES_SHOW, F_WHIRL+3, SEAT, 14
        db ES_WAIT, 6
        db ES_HIDE, SEAT, 14
        db ES_HIDE, 5, 14
        db ES_SHOW, F_QUIET, 5, 14
        db ES_WAIT, 40
        db ES_PAGE, IT, STR_WAS8, STR_WAS9, 0
        db ES_PAGE, IT, STR_WAS10, STR_WAS11, 0
        db ES_PAGE, SHE, 0, STR_WAS12, 0
        db ES_PAGE, IT, 0, STR_WAS13, 0
        db ES_PAGE, IT, STR_WAS14, STR_WAS15, STR_WAS16
        db ES_PAGE, IT, STR_WAS17, STR_WAS18, 0
        db ES_PAGE, SHE, 0, STR_WAS19, 0
go:     db ES_GO, 0                 ; UNI_MANSION
