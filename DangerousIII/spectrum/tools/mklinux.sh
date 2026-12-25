#!/bin/bash
# Reverse Dangerous for the Spectrum, for Linux (`make linux`):
#   build/linux/ReverseDangerousZX.run                  one file: the launcher (tools/linux/launch.sh), with Fuse (compiled
#                                                       here), SDL2 and what it needs, the ROMs and the tape as a tar.xz
#   build/linux/ReverseDangerousZX-linux-x86_64.tar.gz  that, the tape, the manuals, how to play, licences, Fuse's source
# SDL2 comes from the caprice32 snap, as in the CPC's (../cpc/tools/mklinux.sh): it's older than this system's, so it runs on more.
set -e
cd "$(dirname "$0")/.."
. tools/fuse.sh
B=build/linux
P=$B/payload
SNAP=/snap/caprice32/current
LIB=$SNAP/usr/lib/x86_64-linux-gnu
[ -f $LIB/libSDL2-2.0.so.0 ] || { echo "needs the caprice32 snap: snap install caprice32" >&2; exit 1; }
get_source

# Fuse, with nothing it doesn't need for this
if [ ! -x $DL/linux/fuse-$FUSE/fuse ]; then
    rm -rf build/fuse/linux
    mkdir -p $DL/linux
    tar -xzf $DL/fuse-$FUSE.tar.gz -C $DL/linux
    tar -xzf $DL/libspectrum-$LIBSPECTRUM.tar.gz -C $DL/linux
    TO=$PWD/$DL/linux/inst
    export CFLAGS="-O2 -std=gnu17"
    (cd $DL/linux/libspectrum-$LIBSPECTRUM && ./configure --prefix="$TO" --disable-shared --with-fake-glib --without-libgcrypt \
        --without-bzip2 --without-zlib && make -j8 && make install) > $DL/linux/libspectrum.log 2>&1
    (cd $DL/linux/fuse-$FUSE && PKG_CONFIG_PATH="$TO/lib/pkgconfig" ./configure --prefix=/usr --with-sdl --without-gtk --without-zlib \
        --without-png --without-libxml2 --disable-desktop-integration --disable-sockets --with-audio-driver=sdl &&
        make -j8 LIBS="$(sed -n 's/^LIBS = //p' Makefile) $TO/lib/libspectrum.a $(sdl2-config --libs) -lm") > $DL/linux/fuse.log 2>&1
fi

rm -rf build/linux/payload build/linux/payload.tar.xz
mkdir -p $P/lib $P/roms $P/ui/widget
F=$DL/linux/fuse-$FUSE
cp $F/fuse $P/ && strip $P/fuse
cp $F/roms/{48,128-0,128-1}.rom $F/roms/README.copyright $P/roms/
cp $F/lib/*.bmp $F/lib/keyboard.scr $P/lib/
cp $F/ui/widget/fuse.font $P/ui/widget/
for lib in libSDL2-2.0.so.0 libdecor-0.so.0 libsamplerate.so.0 libXss.so.1; do cp -L $LIB/$lib $P/lib/; done
cp $F/COPYING $P/Fuse-GPL.txt
cp build/rv.tap $P/
cp tools/linux/README.txt $P/ReverseDangerousZX.txt

tar -C $P -cf - . | xz -9 > $B/payload.tar.xz
HASH=$(sha1sum $B/payload.tar.xz | cut -c1-12)
SKIP=$(( $(wc -l < tools/linux/launch.sh) + 1 ))
sed -e "s/@HASH@/$HASH/; s/@SKIP@/$SKIP/; s/@ARGS@/$FUSE_ARGS/" tools/linux/launch.sh > $B/ReverseDangerousZX.run
cat $B/payload.tar.xz >> $B/ReverseDangerousZX.run
chmod +x $B/ReverseDangerousZX.run

# The release
rm -rf build/linux/release build/linux/ReverseDangerousZX-linux-x86_64.tar.gz
R=$B/release/ReverseDangerousZX
mkdir -p $R/licences $R/source
cp $B/ReverseDangerousZX.run build/rv.tap tools/linux/README.txt manual.pdf manual_gr.pdf $R/
cp $F/COPYING $R/licences/Fuse-GPL.txt
cp $F/roms/README.copyright $R/licences/Spectrum-ROMs.txt
for d in libsdl2-2.0-0:SDL2 libsamplerate0:libsamplerate libdecor-0-0:libdecor libxss1:libXss; do
    cp $SNAP/usr/share/doc/${d%%:*}/copyright $R/licences/${d#*:}.txt
done
cp $DL/fuse-$FUSE.tar.gz $DL/libspectrum-$LIBSPECTRUM.tar.gz tools/mklinux.sh $R/source/
tar -C $B/release -czf $B/ReverseDangerousZX-linux-x86_64.tar.gz ReverseDangerousZX
ls -l $B/ReverseDangerousZX.run $B/ReverseDangerousZX-linux-x86_64.tar.gz
