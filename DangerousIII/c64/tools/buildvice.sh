#!/bin/bash
# VICE's C64 (x64sc) for the Linux package, from its source, with nothing it doesn't need for this: build/vice/linux/x64sc.
# For any x86-64, not just this one (VICE's own default is -march=native). Needs SDL2's headers, flex and bison.
# One job at a time: VICE's makefiles get in each other's way otherwise. Several minutes.
set -e
cd "$(dirname "$0")/.."
. tools/vice.sh
get_source
W=$PWD/$DL/linux
rm -rf build/vice/linux
mkdir -p $W/b $W/shim/include
tar -xzf $DL/vice-$VICE.tar.gz -C $W

# What its configure insists on, and this doesn't use
printf '#!/bin/sh\nfor f; do case $f in -*) ;; *) sed -i "s/\\r$//" "$f";; esac; done\n' > $W/shim/dos2unix
printf '#!/bin/sh\necho "no xa here: it is only for vsid" >&2\nexit 1\n' > $W/shim/xa
chmod +x $W/shim/dos2unix $W/shim/xa
cat > $W/shim/include/SDL_image.h <<'H'
/* In place of SDL2_image, which VICE only wants for its window's icon: there isn't one. */
#include <SDL.h>
#define IMG_INIT_PNG 0
#define IMG_Init(f) ((void)0)
#define IMG_Load(p) ((void)(p), (SDL_Surface *)NULL)
H
export PATH=$W/shim:$PATH SDL2_IMAGE_CFLAGS="-I$W/shim/include" SDL2_IMAGE_LIBS=-lm
cd $W/b
../vice-$VICE/configure --prefix=/usr --enable-arch=x86-64 --enable-sdl2ui --disable-html-docs --with-sdlsound --without-alsa \
    --without-pulse --without-png --without-libcurl --disable-openmp --disable-realdevice --disable-rs232 --disable-ipv6 \
    CFLAGS=-O2 CXXFLAGS=-O2 LDFLAGS="-static-libstdc++ -static-libgcc" > ../configure.log 2>&1
make -C src/lib/linenoise-ng > ../make.log 2>&1          # (it's needed, and its makefile doesn't say so)
make x64sc >> ../make.log 2>&1
strip -o ../x64sc src/x64sc
