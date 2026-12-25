; ---------------------------------------------------------------- the CPC's own variables
spr_ptr:        defs 2
blit_w:         defs 1
rd_map:         defs 2              ; room_draw
kb_matrix:      defs 10
joy_wait:       defs 1              ; input.asm: frames one joystick fire has been held
joy_last:       defs 1
joy_lock:       defs 1
bcd_lead:       defs 1
text_pairs_at:  defs 2              ; text.asm: the pairs of whichever strings it's reading
text_buf:       defs TEXT_MAX+1
caption_buf:    defs TEXT_MAX+1
caption_ptr:    defs 2              ; next character to type, 0 when done
caption_col:    defs 1
caption_timer:  defs 1

gw_away:        defs 1              ; panel.asm: 1: it's Mrs Eternia's face, not hers
gw_mouth:       defs 1              ; panel.asm: which mouth, which eyes
gw_eyes:        defs 1
gw_blue:        defs 1              ; the first line of her that's blue
gw_src:         defs 2              ; face_blit
gw_x:           defs 1              ; gw_x, gw_line and gw_w, gw_lines: in pairs
gw_line:        defs 1
gw_w:           defs 1
gw_lines:       defs 1

snd_babble:     defs 13
portal_gfx:     defs PORTAL_W*PORTAL_H*16   ; portal.asm: its picture, whose pens go round
portal_wait:    defs 1

media:          defs 1              ; travel.asm: MEDIA_*
tr_id:          defs 1              ; where to
tr_says:        defs 1
tr_count:       defs 1
tr_phase:       defs 1
tr_inks:        defs 5
tr_quiet:       defs 2
fdc_drive:      defs 1              ; disk.asm
fdc_track:      defs 1              ; where the head is
fdc_cmd:        defs 9
fdc_result:     defs 7
disk_blocks:    defs 16
tape_sp:        defs 2              ; tape.asm

irq_count:      defs 1              ; sound.asm: interrupts until the next frame's
snd_voice0:     defs V_SIZE
snd_voice1:     defs V_SIZE
snd_voice2:     defs V_SIZE
mus_tune:       defs 2
mus_mel:        defs 2              ; its next note
mus_len:        defs 1              ; sixteenths left of this one
mus_pitch:      defs 1              ; ... semitones over C2; 0 for a rest
mus_chords:     defs 2
mus_step:       defs 1
mus_tempo:      defs 1
mus_count:      defs 1
mus_env:        defs 1
mus_bvol:       defs 1              ; volumes: bass, chord, tune, in that order
mus_cvol:       defs 1
mus_mvol:       defs 1
mus_bper:       defs 2
mus_mper:       defs 2
mus_notes:      defs 3
mus_arp:        defs 1
mus_alt:        defs 1
mus_off:        defs 1
mus_key:        defs 1
mus_wobble:     defs 1
