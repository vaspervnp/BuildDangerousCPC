; ---------------------------------------------------------------- the Spectrum's own variables
frame_new:      defs 1              ; 1: an interrupt since the last vsync
irq_quiet:      defs 1              ; 1: it leaves the sound alone
border:         defs 1
pens_now:       defs 4              ; what colours the pens are: pens_now+2, the walls'
walls:          defs 1
fx_now:         defs 1              ; black's
spr_ptr:        defs 2
pic_at:         defs 2              ; draw_picture
pic_pens:       defs 2
pic_half:       defs 1
kb_matrix:      defs 9
stick:          defs 1              ; 1: there's a joystick
bcd_lead:       defs 1
text_pairs_at:  defs 2              ; text.asm: the pairs of whichever strings it's reading
text_buf:       defs TEXT_MAX+1
caption_buf:    defs TEXT_MAX+1
caption_ptr:    defs 2              ; next character to type, 0 when done
caption_at:     defs 1              ; where it goes, in dots
caption_timer:  defs 1
say_shift:      defs 1
hud_labels:     defs 1              ; 1: there's a clock, so row 1 says what's what

gw_away:        defs 1              ; panel.asm: 1: it's Mrs Eternia's face, not hers
gw_mouth:       defs 1              ; which mouth, which eyes
gw_eyes:        defs 1
gw_blue:        defs 1              ; 1: her chin, 2: all of her

snd_babble:     defs 13
beep_noise:     defs 2
portal_gfx:     defs PORTAL_W*PORTAL_H*TILE_BYTES       ; portal.asm: its picture, whose pens go round
portal_wait:    defs 1

media:          defs 1              ; travel.asm: MEDIA_*
tape_on:        defs 1              ; 1: it's playing already
tr_id:          defs 1              ; where to
tr_says:        defs 1
vortex_cell:    defs 8

snd_voice0:     defs V_SIZE
snd_voice1:     defs V_SIZE
snd_voice2:     defs V_SIZE
        include "../common/sound/vars.asm"
