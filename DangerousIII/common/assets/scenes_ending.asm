; What happens at the end. The scripts are common/rules/ending.asm's (ES_*, EN_*); the people are frames of
; common/tools/people.py ending(), the rooms in the order they come in assets/universes/ending.txt. The
; words go over the top of the room; whoever's there is on its middle floor, row 14.

ES_AGAIN        equ 0
ES_LINE         equ 1
ES_ROOM         equ 2
ES_SHOW         equ 3
ES_HIDE         equ 4
ES_TASHA        equ 5
ES_PAGE         equ 6
ES_WAIT         equ 7
ES_SFX          equ 8
ES_UNLESS       equ 9
ES_FACE         equ 10
ES_SMILE        equ 11
ES_CROWD        equ 12
ES_SMALL        equ 13
ES_CLOSE        equ 14
ES_ASK          equ 15
ES_CHOSEN       equ 16
ES_GOTO         equ 17
IF_CARDS        equ 0
IF_DANGER       equ 1

SHE             equ #f0             ; who's talking, by colour
IT              equ #ff             ; (nobody)
HE              equ #0f
STAGE           equ 0
CELLAR          equ 1
HALL            equ 2
STREET          equ 3
OFFICE          equ 4
F_HIM           equ 1
F_HIM_LEFT      equ 3
F_SOPRANO       equ 4
F_MAYOR         equ 13
F_MAYOR_HOLDS   equ 14
F_LAKIS         equ 15
F_CARD          equ 16
F_OTHERS        equ 16              ; + UNI_*
P_HAIR          equ 30              ; a small picture: one pixel of her hair
S_THUD          equ 0
S_SPRING        equ 1
S_CROWD         equ 2
S_OPEN          equ 3
S_WHOOP         equ 4
S_TALK          equ 5

uni_says:
        db STR_EN_HELLO
        dw is_it
        dw it_is, not_bc, not_martel, not_what, not_trip, not_skirmish, not_christmas

is_it:  db ES_ASK, SHE, STR_ASK1, STR_ASK2, STR_ASK3
        db ES_CHOSEN

it_is:  db ES_SMILE, 1
        db ES_SFX, S_OPEN
        db ES_PAGE, SHE, 0, STR_YES1, 0
        db ES_ROOM, STAGE
        db ES_SHOW, F_HIM, 13, 14
        db ES_TASHA, 4, 17, 14
        db ES_PAGE, HE, 0, STR_YES2, 0
        db ES_PAGE, SHE, 0, STR_YES3, 0
        db ES_ROOM, CELLAR
        db ES_SHOW, F_HIM, 15, 14
        db ES_WAIT, 40
        db ES_PAGE, IT, STR_CEL1, STR_CEL2, STR_CEL3
        db ES_PAGE, IT, STR_CEL4, STR_CEL5, STR_CEL6
        db ES_HIDE, 15, 14
        db ES_SHOW, F_CARD, 24, 14
        db ES_PAGE, IT, STR_CEL7, STR_CEL8, STR_CEL9
        db ES_ROOM, STAGE
        db ES_SHOW, F_HIM, 13, 14
        db ES_TASHA, 4, 17, 14
        db ES_PAGE, SHE, STR_SIX1, STR_SIX2, 0
        db ES_PAGE, HE, 0, STR_SIX3, 0
        db ES_PAGE, SHE, 0, STR_SIX4, 0

        db ES_ROOM, HALL
        db ES_FACE, 0
        db ES_SHOW, F_SOPRANO, 15, 14
        db ES_CROWD, 21
        db ES_WAIT, 40
        db ES_PAGE, IT, STR_OV1, STR_OV2, STR_OV3
        db ES_PAGE, IT, 0, STR_OV4, 0
        db ES_CLOSE
        db ES_WAIT, 120
        db ES_PAGE, IT, STR_OV5, STR_OV6, STR_OV7
        db ES_CLOSE
        db ES_WAIT, 15
        db ES_SFX, S_SPRING
        db ES_CROWD, 20
        db ES_WAIT, 2
        db ES_CROWD, 18
        db ES_WAIT, 2
        db ES_CROWD, 17
        db ES_WAIT, 12
        db ES_CROWD, 18
        db ES_WAIT, 2
        db ES_CROWD, 20
        db ES_WAIT, 2
        db ES_CROWD, 21
        db ES_SFX, S_CROWD
        db ES_WAIT, 80
        db ES_PAGE, IT, STR_OV8, STR_OV9, 0

        db ES_ROOM, STREET
        db ES_SHOW, F_HIM, 13, 14
        db ES_TASHA, 4, 9, 14
        db ES_FACE, 2
        db ES_WAIT, 40
        db ES_PAGE, IT, 0, STR_HOME1, 0
        db ES_UNLESS, IF_CARDS : dw .none
        db ES_HIDE, 13, 14
        db ES_SHOW, F_CARD, 13, 14
        db ES_SMILE, 1
        db ES_PAGE, IT, STR_HOME2, STR_HOME3, 0
.none:  db ES_UNLESS, IF_DANGER : dw .short
        db ES_CLOSE
        db ES_WAIT, 40
        db ES_SMALL, P_HAIR, 8, 14
        db ES_WAIT, 60
        db ES_PAGE, IT, STR_HAIR1, STR_HAIR2, STR_HAIR3
.short: db ES_CLOSE
        db ES_WAIT, 60
        db ES_FACE, 0
        db ES_PAGE, SHE, STR_CR1, STR_CR2, 0
        db ES_PAGE, IT, 0, STR_CR3, 0
        db ES_PAGE, IT, STR_CR4, STR_CR5, STR_CR6

        db ES_ROOM, OFFICE
        db ES_SHOW, F_LAKIS, 5, 14
        db ES_WAIT, 40
        db ES_PAGE, IT, 0, STR_MAY1, 0
        db ES_SFX, S_WHOOP
        db ES_SHOW, F_MAYOR, 20, 14
        db ES_PAGE, IT, STR_MAY2, STR_MAY3, 0
        db ES_HIDE, 20, 14
        db ES_SHOW, F_MAYOR_HOLDS, 20, 14
        db ES_PAGE, IT, STR_MAY4, STR_MAY5, 0
        db ES_PAGE, SHE, STR_MAY6, 0, STR_MAY7
        db ES_AGAIN

not_bc: db ES_ROOM, STREET
        db ES_SHOW, F_OTHERS+1, 13, 14
        db ES_TASHA, 4, 17, 14
        db ES_PAGE, IT, STR_NO_BC1, STR_NO_BC2, 0
        db ES_GOTO : dw a_card
not_martel:
        db ES_ROOM, STREET
        db ES_SHOW, F_OTHERS+2, 13, 14
        db ES_TASHA, 4, 17, 14
        db ES_PAGE, IT, STR_NO_MT1, STR_NO_MT2, 0
        db ES_GOTO : dw a_card
not_what:
        db ES_ROOM, STREET
        db ES_SHOW, F_OTHERS+3, 13, 14
        db ES_TASHA, 4, 17, 14
        db ES_PAGE, IT, STR_NO_WH1, STR_NO_WH2, 0
        db ES_GOTO : dw a_card
not_trip:
        db ES_ROOM, STREET
        db ES_SHOW, F_OTHERS+4, 13, 14
        db ES_TASHA, 4, 17, 14
        db ES_PAGE, IT, STR_NO_ST1, STR_NO_ST2, 0
        db ES_GOTO : dw a_card
not_skirmish:
        db ES_ROOM, STREET
        db ES_SHOW, F_OTHERS+5, 13, 14
        db ES_TASHA, 4, 17, 14
        db ES_PAGE, IT, STR_NO_SS1, STR_NO_SS2, 0
        db ES_GOTO : dw a_card
not_christmas:
        db ES_ROOM, STREET
        db ES_SHOW, F_OTHERS+6, 13, 14
        db ES_TASHA, 4, 17, 14
        db ES_PAGE, IT, STR_NO_XM1, STR_NO_XM2, 0
a_card: db ES_ROOM, CELLAR
        db ES_SHOW, F_CARD, 24, 14
        db ES_SFX, S_THUD
        db ES_PAGE, IT, STR_POST1, STR_POST2, 0
        db ES_LINE
