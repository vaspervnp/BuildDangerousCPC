#!/bin/bash
# Reverse Dangerous for the Commodore 64, for Linux (`make linux`):
#   build/linux/ReverseDangerousC64.run                  one file: the launcher (tools/linux/launch.sh), with VICE's C64
#                                                        (tools/buildvice.sh), SDL2 and what it needs, the ROMs and the disk
#   build/linux/ReverseDangerousC64-linux-x86_64.tar.gz  that, the disk, the tape, the manuals, how to play, licences, source
# SDL2 comes from the caprice32 snap, as in the CPC's (../cpc/tools/mklinux.sh): it's older than this system's, so it runs on more.
set -e
cd "$(dirname "$0")/.."
. tools/vice.sh
B=build/linux
P=$B/payload
SNAP=/snap/caprice32/current
LIB=$SNAP/usr/lib/x86_64-linux-gnu
[ -f $LIB/libSDL2-2.0.so.0 ] || { echo "needs the caprice32 snap: snap install caprice32" >&2; exit 1; }
get_source
[ -x $DL/linux/x64sc ] || tools/buildvice.sh
V=$DL/linux/vice-$VICE

rm -rf build/linux/payload build/linux/payload.tar.xz
mkdir -p $P/lib $P/data/C64 $P/data/DRIVES
cp $DL/linux/x64sc $P/
cp $V/data/C64/{*.bin,*.vpl,*.vrs,c64mem.sym,sdl_sym.vkm,sdl_pos.vkm} $P/data/C64/
cp $V/data/DRIVES/dos1541*.bin $P/data/DRIVES/
mkdir $P/data/hotkeys && cp $V/data/hotkeys/*.vhk $P/data/hotkeys/
for lib in libSDL2-2.0.so.0 libdecor-0.so.0 libsamplerate.so.0 libXss.so.1; do cp -L $LIB/$lib $P/lib/; done
cp $V/COPYING $P/VICE-GPL.txt
cp tools/rv.ini tools/rv.vjm build/rv.d64 $P/
cp tools/linux/README.txt $P/ReverseDangerousC64.txt

tar -C $P -cf - . | xz -9 > $B/payload.tar.xz
HASH=$(sha1sum $B/payload.tar.xz | cut -c1-12)
SKIP=$(( $(wc -l < tools/linux/launch.sh) + 1 ))
sed -e "s/@HASH@/$HASH/; s/@SKIP@/$SKIP/" tools/linux/launch.sh > $B/ReverseDangerousC64.run
cat $B/payload.tar.xz >> $B/ReverseDangerousC64.run
chmod +x $B/ReverseDangerousC64.run

# The release
rm -rf build/linux/release build/linux/ReverseDangerousC64-linux-x86_64.tar.gz
R=$B/release/ReverseDangerousC64
mkdir -p $R/licences $R/source
cp $B/ReverseDangerousC64.run build/rv.d64 build/rv.tap tools/linux/README.txt manual.pdf manual_gr.pdf $R/
cp $V/COPYING $R/licences/VICE-GPL.txt
cp $V/README $R/licences/VICE-README.txt
for d in libsdl2-2.0-0:SDL2 libsamplerate0:libsamplerate libdecor-0-0:libdecor libxss1:libXss; do
    cp $SNAP/usr/share/doc/${d%%:*}/copyright $R/licences/${d#*:}.txt
done
cp $DL/vice-$VICE.tar.gz tools/{vice,buildvice,mklinux}.sh $R/source/
tar -C $B/release -czf $B/ReverseDangerousC64-linux-x86_64.tar.gz ReverseDangerousC64
ls -l $B/ReverseDangerousC64.run $B/ReverseDangerousC64-linux-x86_64.tar.gz
