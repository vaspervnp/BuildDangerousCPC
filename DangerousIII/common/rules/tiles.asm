; ---------------------------------------------------------------- tile set
; Ids follow the order of common/assets/gfx/tiles.png and ROOM_LEGEND in common/tools/convert.py.

TILE_BLACK      equ 0
TILE_WALLPAPER  equ 1
TILE_FLOOR      equ 2
TILE_BRICK      equ 3
TILE_LADDER_L   equ 4
TILE_LADDER_R   equ 5
TILE_CURLER     equ 11          ; HUD: her patience, two to a curler
TILE_CURLER_LOST equ 12
TILE_CURLER_HALF equ 17
TILE_DANGER     equ 13
TILE_STAIR_R    equ 43          ; one step of a flight rising to the right
TILE_STAIR_L    equ 44          ; ... rising to the left
TILE_ESC_UP_R   equ 45          ; water slides (escalators): carry her up / down by themselves
TILE_ESC_UP_L   equ 46
TILE_ESC_DN_R   equ 47
TILE_ESC_DN_L   equ 48
TILE_BELT_R     equ 70          ; a baggage belt: floor that carries her along
TILE_BELT_L     equ 71
TILE_POLE_L     equ 19          ; goes down only
TILE_POLE_R     equ 20
TILE_WET        equ 21          ; wet paint: a floor she slides on
DOOR_TILES      equ 22          ; a small portal, 2 across and 3 down
DOOR_W          equ 2
DOOR_H          equ 3
TILE_CURTAIN    equ 74
TILE_TREBLE     equ 75
TILE_CHIMNEY_L  equ 76          ; down like a pole, and up like magic
TILE_CHIMNEY_R  equ 77
TILE_ICE        equ 78
UNI_TILES       equ 80          ; from here up, the universe's own (its file's `tiles` line); never solid
PORTAL_TILES    equ 116         ; and the last twelve are the way out of it, 3 across and 4 down
PORTAL_W        equ 3
PORTAL_H        equ 4
TILE_COUNT      equ 128

TILEF_SOLID     equ 1
TILEF_CLIMB     equ 2           ; ladder
TILEF_STAIR_R   equ 4           ; a step of a flight: holds her up from above, never blocks
TILEF_STAIR_L   equ 8
TILEF_ESC_UP    equ 16          ; with a STAIR_* bit: an escalator running up
TILEF_ESC_DOWN  equ 32          ; ... or down
TILEF_BELT_R    equ 64          ; with SOLID: a belt running right
TILEF_BELT_L    equ 128         ; ... or left
TILEF_ICE       equ TILEF_BELT_R+TILEF_BELT_L ; ... or both: ice

tile_flags:
        db 0                    ; BLACK
        db 0                    ; WALLPAPER
        db TILEF_SOLID          ; FLOOR
        db TILEF_SOLID          ; BRICK
        db TILEF_CLIMB          ; LADDER_L
        db TILEF_CLIMB          ; LADDER_R
        db 0                    ; WINDOW
        db 0                    ; DOOR_T
        db 0                    ; DOOR_B
        db 0                    ; LAMP
        db 0                    ; SOCKET
        db 0                    ; HAT_FULL
        db 0                    ; HAT_EMPTY
        db 0                    ; CHECK_EMPTY
        db 0                    ; CHECK_DONE
        db 0                    ; EXIT_T
        db 0                    ; EXIT_B
        db 0                    ; HAT_HALF
        db 0                    ; MISS
        ds 2,TILEF_CLIMB+TILEF_ESC_DOWN ; the pole
        db TILEF_SOLID+TILEF_ICE ; wet paint
        ds 6,0                  ; a small portal
        ds 4,0                  ; STAR, MOON, RIBBON, RIBBON_CUT
        ds 11,0                 ; decor and decoys
        db TILEF_STAIR_R        ; STAIR_R
        db TILEF_STAIR_L        ; STAIR_L
        db TILEF_STAIR_R+TILEF_ESC_UP
        db TILEF_STAIR_L+TILEF_ESC_UP
        db TILEF_STAIR_R+TILEF_ESC_DOWN
        db TILEF_STAIR_L+TILEF_ESC_DOWN
        ds 3,0                  ; title logo materials
        ds 3,0                  ; suitcase, poster, loudspeaker
        ds 8,0                  ; furniture
        ds 7,0                  ; bookcase, water cooler, reception desk
        db TILEF_SOLID+TILEF_BELT_R
        db TILEF_SOLID+TILEF_BELT_L
        ds 2,0                  ; 72, 73
        ds 2,0                  ; the curtain, a Treble
        ds 2,TILEF_CLIMB+TILEF_ESC_DOWN+TILEF_ESC_UP ; a chimney
        db TILEF_SOLID+TILEF_ICE ; ice
        ds TILE_COUNT-79,0      ; and everything a universe brings
tile_flags_end:
        assert tile_flags_end-tile_flags == TILE_COUNT, "one tile_flags entry per tile"
