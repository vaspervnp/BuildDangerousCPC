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
pl_rise:        defs 1              ; 1: on her way up a chimney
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
no_bonus:       defs 1              ; GP Weird's had to breathe in
told_space:     defs 1
told:           defs 1              ; what's been said once: a bit each, TOLD_*
told_kinds:     defs 1              ; who's spoken in this universe: a bit for each KIND_*
cards:          defs 1              ; the postcards she has: a bit for each UNI_*

sense_on:       defs 1
sense_tick:     defs 1
sense_xy:       defs 2
glint_tick:     defs 1

vig_trap:       defs 2
vig_ptr:        defs 2
vig_timer:      defs 1
vig_particle:   defs 1
vig_col:        defs 1              ; vig_col, vig_row: where she was drawn last
vig_row:        defs 1
vig_spots:      defs 4              ; col, row twice: where the particles were; row #ff: nowhere

tick:           defs 1
rnd_seed:       defs 2
people:         defs PEOPLE_MAX*P_SIZE
people_seen:    defs 2              ; where she was when they were last drawn
th_on:          defs 1              ; the thing in the air: 1 if there is one,
th_hers:        defs 1              ; and 1 if she's sent it back
th_x:           defs 1              ; th_x, th_row: adjacent
th_row:         defs 1
th_dx:          defs 1
th_wait:        defs 1
th_spin:        defs 1

lt_room:        defs 1              ; the Thanos: where he is, and was
lt_from:        defs 1
lt_timer:       defs 2
lt_arrive:      defs 1              ; frames of boots left
lt_min:         defs 1              ; lt_min, lt_max, lt_y: his floor there
lt_max:         defs 1
lt_y:           defs 1
lt_trap:        defs 2              ; what he's working on
lt_snap:        defs 1              ; frames until the glove goes up, 0 if it won't
lt_glove:       defs 1              ; 1: it's up
lt_shut:        defs 1              ; that last one shut the way out

pl_act:         defs 1              ; ACT_*
pl_act_left:    defs 1
look_left:      defs 1              ; how far the Look's worked up, to LOOK_FULL

card_then:      defs 2
card_wait:      defs 1
report_says:    defs 1
report_bonus:   defs 2

call_at:        defs 1              ; seconds in
call_done:      defs 1
call_state:     defs 1              ; CS_*
call_timer:     defs 1
call_row:       defs 1
call_line:      defs 1              ; what she's saying: CALL_*
call_left:      defs 1              ; pairs of lines still to come; #ff: it's a question
call_choice:    defs 1
call_mouth:     defs 1
call_happy:     defs 1

dark:           defs 1              ; 1: the power's off
dark_timer:     defs 2

came_xy:        defs 2              ; where she came into this room
back_timer:     defs 2              ; frames until time hiccups
back_tick:      defs 1
back_at:        defs 1              ; where in back_buf the next goes, and how many there are
back_n:         defs 1
back_trap:      defs 2              ; the last trap she set off, and how many entries ago
back_age:       defs 1
back_buf:       defs BACK_KEPT*4    ; room, x, y, dir

hit_timer:      defs 2              ; frames until the ship's hit, or steadies itself
jolt_left:      defs 1              ; ... and that the picture's jolted
trebles:        defs 1              ; how many there are in this room,
trebles_due:    defs 1              ; and on their way
pl_still:       defs 1              ; frames since she last did anything about it
farce_used:     defs 1              ; 1: in this room
long_note:      defs 1              ; 1: GP Weird's just begun one (the machine's music says)

flat:           defs 1              ; 1: GP Weird's flat, and left is right
flat_timer:     defs 2
was_short:      defs 1              ; 1: she's squeezed through a portal, once at least
end_on:         defs 1              ; 0: walking along the line; 1: end_ptr is saying what happens
end_ptr:        defs 2
end_wait:       defs 1              ; in 2 frames
end_page:       defs 1              ; 1: there's something to read, 2: something to answer
end_skip:       defs 2              ; where that goes (ES_SKIP), or 0
end_skip_keys:  defs 1
menu_at:        defs 1
menu_quiet:     defs 1              ; mus_off, as the menu has it
story_seen:     defs 1
level:          defs 1              ; LEVEL_*
best:           defs 3              ; BCD, as `score`
end_box:        defs 1              ; 1: the box is open
end_crowd:      defs 1              ; the row the audience is on
line_who:       defs 7              ; from the left: whose Thanos each is. UNI_*, or 0: hers
line_at:        defs 1              ; who she's in front of, 0 to 6, or #ff
line_timer:     defs 1              ; frames since the Look, counted down

bonus_on:       defs 1              ; BN_*
fall_due:       defs 1              ; 1: she falls to this one
breath_gift:    defs 1              ; seconds more of it here
followers:      defs 1              ; Bambis's, over FOLLOW_FIRST
look_posted:    defs 1

TOLD_DOOR       equ 0
TOLD_DARK       equ 1
TOLD_LOOK       equ 2
TOLD_HIT        equ 3
TOLD_TREBLES    equ 4
TOLD_MISSED     equ 5
TOLD_FLAT       equ 6
