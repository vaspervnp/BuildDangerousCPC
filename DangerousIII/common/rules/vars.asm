; ---------------------------------------------------------------- the rules' variables
; Zeroed at the start.

room_map:       defs MAP_W*MAP_H
room_traps:     defs 2              ; -> the trap list in this room's data
cur_room:       defs 1
cur_exits:      defs 4              ; left, right, up, down
cur_says:       defs 1              ; STR_*

uni_rooms:      defs 1              ; uni_rooms, uni_start: in the data's order
uni_start:      defs 1
uni_seen:       defs 1              ; a bit for each room she's been in
portal_at:      defs 1              ; 1: standing in the way out

keys:           defs 1
keys_new:       defs 1              ; pressed this frame, not the one before
lang:           defs 1              ; LANG_EN, LANG_GR
paused:         defs 1
patience:       defs 1              ; curlers, in halves
score:          defs 3              ; BCD, most significant first

pl_x:           defs 1              ; pl_x/pl_y adjacent: `ld de,(pl_x)` gives E=x, D=y
pl_y:           defs 1
pl_state:       defs 1              ; PS_*
pl_dir:         defs 1              ; 0 right, 1 left
pl_anim:        defs 1
pl_climb:       defs 1
pl_wait:        defs 1
pl_onladder:    defs 1
pl_stair:       defs 1              ; tile flags of the step she stands on mid-flight, else 0
pl_stepped:     defs 1              ; 1: this step was along a flight (walking pose, not climbing)
pl_jump:        defs 1              ; steps of a jump still to go, 0 on the ground
pl_duck:        defs 1
pl_uphold:      defs 1              ; up held since a climb: let go before jumping
pl_belt:        defs 1              ; TILEF_BELT_* under her feet
pl_slip:        defs 1              ; cells she'd still slide on ice
belt_dir:       defs 1
roll_dir:       defs 1              ; TILEF_BELT_R/L while a ship leans, else 0
old_xy:         defs 2

breath_max:     defs 2              ; seconds
breath_left:    defs 2
breath_frames:  defs 1
breath_part:    defs 1              ; of BREATH_PARTS
breath_gasp:    defs 1              ; frames of breathing in still to go

danger_all:     defs 1              ; traps in this universe
danger_need:    defs 1              ; live ones that it takes to open the way out
danger_live:    defs 1              ; and that there are
portal_open:    defs 1
score_then:     defs 3              ; what it was when she arrived
over_timer:     defs 1
told_space:     defs 1

sense_on:       defs 1
sense_tick:     defs 1
sense_xy:       defs 2

vig_trap:       defs 2
vig_ptr:        defs 2
vig_timer:      defs 1
vig_particle:   defs 1
vig_col:        defs 1              ; vig_col, vig_row: where she was drawn last
vig_row:        defs 1
vig_spots:      defs 4              ; col, row twice: where the particles were; row #ff: nowhere
