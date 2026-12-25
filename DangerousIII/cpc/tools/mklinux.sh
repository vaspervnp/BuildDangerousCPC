#!/bin/bash
# Reverse Dangerous for Linux (`make linux`), the way the first game does it (../../tools/mklinux.sh,
# which says what's bundled and why; and libXss, which SDL2 can't start without and not every
# desktop has), with its launcher:
#   build/linux/ReverseDangerous.run          one file: the launcher, with Caprice32 (the
#                                             emulator), its libraries, the CPC ROMs and the
#                                             game's disk appended as a tar.xz
#   build/linux/ReverseDangerous-linux-x86_64.tar.gz that, the manuals, how to play, licences
set -e
cd "$(dirname "$0")/.."
B=build/linux
P=$B/payload
SNAP_DIR=/snap/caprice32/current
CORE=/snap/core24/current
LIB=usr/lib/x86_64-linux-gnu
CAP=../../build/win/cap32-win64.zip        # for its copy of the GPL
CAP_URL=https://github.com/ColinPitrat/caprice32/releases/download/latest/cap32-win64.zip
[ -x $SNAP_DIR/usr/bin/cap32 ] || { echo "needs the caprice32 snap: snap install caprice32" >&2; exit 1; }
[ -f $CAP ] || { mkdir -p ../../build/win; curl -sfL -o $CAP $CAP_URL; }

# The payload: Caprice32, set up for the game, and the disk
rm -rf build/linux/payload build/linux/payload.tar.xz
mkdir -p $P/lib $P/screenshots $P/snap              # where F3 / Shift+F3 save
cp $SNAP_DIR/usr/bin/cap32 $P/
cp -r $SNAP_DIR/usr/bin/rom $P/rom
cp -r $SNAP_DIR/usr/bin/resources $P/resources
rm -rf build/linux/payload/resources/freedesktop build/linux/payload/resources/Info.plist
for lib in libSDL2-2.0.so.0 libdecor-0.so.0 libfreetype.so.6 libsamplerate.so.0 libXss.so.1; do
    cp -L $SNAP_DIR/$LIB/$lib $P/lib/
done
for lib in libpng16.so.16 libbrotlidec.so.1 libbrotlicommon.so.1 libbz2.so.1.0; do
    cp -L $CORE/$LIB/$lib $P/lib/
done
cp build/rv.dsk $P/rv.dsk
cp tools/linux/README.txt $P/ReverseDangerous.txt
unzip -qjo $CAP cap32-win64/COPYING.txt -d $P
python3 - $SNAP_DIR/etc/cap32.cfg $P/cap32.cfg.in <<'EOF'
import re, sys
cfg = open(sys.argv[1], encoding='latin-1').read()
for key, value in {
    'model': 2,                 # CPC6128: disk drive, RUN"RV
    'scr_scale': 3,             # 1152x810 window
    'scr_fps': 0,               # no FPS counter over the game
    'scr_led': 0,
    'auto_pause': 1,            # pause while the window is in the background
    'resources_path': '@DIR@/resources',
    'rom_path': '@DIR@/rom',
    'sdump_dir': '@DIR@/screenshots',
    'snap_path': '@DIR@/snap',
    'dsk_path': '@DIR@',
    'tape_path': '@DIR@',
    'cart_path': '@DIR@',
    'printer_file': '@DIR@/printer.dat',
}.items():
    cfg, n = re.subn(rf'^{key}=.*$', f'{key}={value}', cfg, flags=re.M)
    assert n == 1, key
open(sys.argv[2], 'w', encoding='latin-1').write(cfg)
EOF

# The self-extracting file: the first game's launcher, with this one's names, then the
# payload from the line after it
tar -C $P -cf - . | xz -9 > $B/payload.tar.xz
HASH=$(sha1sum $B/payload.tar.xz | cut -c1-12)
SKIP=$(( $(wc -l < ../../tools/linux/launch.sh) + 1 ))
sed -e 's/BuildDangerous/ReverseDangerous/g; s/Build Dangerous/Reverse Dangerous/g' \
    -e 's/run"bd/run"rv/; s/RUN"BD/RUN"RV/g; s/bd\.dsk/rv.dsk/' \
    -e "s/@HASH@/$HASH/; s/@SKIP@/$SKIP/" ../../tools/linux/launch.sh > $B/ReverseDangerous.run
[ "$(grep -c 'rv\.dsk' $B/ReverseDangerous.run)" = 2 ] && grep -q "run\"rv" $B/ReverseDangerous.run
! grep -qi 'builddangerous\|bd\.dsk' $B/ReverseDangerous.run
cat $B/payload.tar.xz >> $B/ReverseDangerous.run
chmod +x $B/ReverseDangerous.run

# The release
rm -rf build/linux/release build/linux/ReverseDangerous-linux-x86_64.tar.gz
R=$B/release/ReverseDangerous
mkdir -p $R/licences
cp $B/ReverseDangerous.run tools/linux/README.txt manual.pdf manual_gr.pdf $R/
cp $P/COPYING.txt $R/licences/Caprice32-GPL.txt
for d in libsdl2-2.0-0:SDL2 libfreetype6:FreeType libsamplerate0:libsamplerate libdecor-0-0:libdecor libxss1:libXss; do
    cp $SNAP_DIR/usr/share/doc/${d%%:*}/copyright $R/licences/${d#*:}.txt
done
for d in libpng16-16t64:libpng libbrotli1:Brotli libbz2-1.0:bzip2; do
    cp $CORE/usr/share/doc/${d%%:*}/copyright $R/licences/${d#*:}.txt
done
tar -C $B/release -czf $B/ReverseDangerous-linux-x86_64.tar.gz ReverseDangerous
ls -l $B/ReverseDangerous.run $B/ReverseDangerous-linux-x86_64.tar.gz
