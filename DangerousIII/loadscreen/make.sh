#!/bin/bash
# The loading picture, for a CPC in Mode 1 (320x200, black, white, orange and mauve): the user's
# illustration, with only the title left on it (loadscreen.jpg). Makes reverse_loading.dsk (RUN"REVERSE
# shows it, until SPACE), reverse.scr (the 16K at #C000) and loadscreen_cpc.png, to look at.
set -e
cd "$(dirname "$0")"
T=$(mktemp -d)
python3 ../../tools/loadscreen.py loadscreen.jpg "$T/screen.bin" "$T/reverse.bas" --mode 1 --crop 50,0,1950,1125 \
    --inks 0,26,15,5 --dither fs --strength .55 --saturation 1.5 --contrast 1.45 --sharpen 150 --preview loadscreen_cpc.png
cp "$T/screen.bin" reverse.scr
rm -f reverse_loading.dsk
iDSK reverse_loading.dsk -n
iDSK reverse_loading.dsk -i "$T/reverse.bas" -t 0
iDSK reverse_loading.dsk -i "$T/screen.bin" -t 1 -c c000
rm -r "$T"
