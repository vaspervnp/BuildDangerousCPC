; ---------------------------------------------------------------- the bonuses' own programs
; They're put together with the game, since they call it; but they aren't in it. Each goes in its own file, and they all run at
; the same place: common/tools/bonusbin.py takes them off the end of the game. Right after code_end, then.

bonus_at_0      equ $
        org BONUS_CODE,bonus_at_0
        include "../common/rules/bonus_plates.asm"
plates_end:
bonus_at_1      equ bonus_at_0+plates_end-BONUS_CODE
        org BONUS_CODE,bonus_at_1
        include "../common/rules/bonus_cups.asm"
cups_end:
bonus_at_2      equ bonus_at_1+cups_end-BONUS_CODE
        org BONUS_CODE,bonus_at_2
        include "../common/rules/bonus_flight.asm"
flight_end:
