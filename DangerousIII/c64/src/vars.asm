; ---------------------------------------------------------------- the C64's own variables
frame_new:      defs 1              ; 1: an interrupt since the last vsync
irq_quiet:      defs 1              ; 1: it leaves the sound alone
ntsc:           defs 1              ; 1: sixty of them a second, and one in six doesn't count
ntsc_count:     defs 1
walls:          defs 1
fx_now:         defs 1              ; what's behind everything
pens_now:       defs 16             ; the pens' colours, while a table's being made
kb_matrix:      defs 8
bcd_lead:       defs 1
text_pairs_at:  defs 2              ; text.asm: the pairs of whichever strings it's reading
text_buf:       defs TEXT_MAX+1
caption_buf:    defs TEXT_MAX+1
caption_ptr:    defs 2              ; next character to type, 0 when done
caption_col:    defs 1
caption_timer:  defs 1

gw_away:        defs 1              ; panel.asm: 1: it's Mrs Eternia's face, not hers
gw_mouth:       defs 1              ; which mouth, which eyes
gw_eyes:        defs 1
gw_blue:        defs 1              ; the first row of her that's blue

snd_babble:     defs 13
portal_gfx:     defs PORTAL_W*PORTAL_H*TILE_BYTES       ; portal.asm: its picture, whose pens go round
portal_wait:    defs 1

media:          defs 1              ; 0, for the rules: nobody has to rewind to get to the menu
device:         defs 1              ; which drive it came from; TAPE: it was the tape
irq_busy:       defs 1              ; 1: it's still turning the vortex
tr_id:          defs 1              ; travel.asm: where to
tr_says:        defs 1
tr_count:       defs 1
tape_at:        defs 1              ; the last thing that went by: how far along the tape that is
tape_down:      defs 1              ; 0: there's a key down on it
keep_have:      defs 2              ; load.s: is it there? The title, the mansion
keep_size:      defs 4
tr_on:          defs 1              ; 1: the vortex is turning
pic_half:       defs 1

snd_voice0:     defs V_SIZE
snd_voice1:     defs V_SIZE
snd_voice2:     defs V_SIZE
sid_vol:        defs 3              ; what each of the SID's has been given
sid_wave:       defs 3
        include "../common/sound/vars.asm"
