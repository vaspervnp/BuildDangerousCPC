#!/bin/sh
# Reverse Dangerous for the ZX Spectrum, on Linux: this script with the game's tape and a Spectrum emulator (Fuse, GPL)
# appended as a tar.xz. The first run unpacks it to ${XDG_DATA_HOME:-~/.local/share}/ReverseDangerousZX/<hash> - nothing is
# installed, and a new version unpacks beside the old one. Arguments go through to Fuse. Built by tools/mklinux.sh.
set -e
HASH=@HASH@
DIR="${XDG_DATA_HOME:-$HOME/.local/share}/ReverseDangerousZX/$HASH"
if [ ! -f "$DIR/.unpacked" ]; then
    rm -rf "$DIR"
    mkdir -p "$DIR/config"
    echo "Reverse Dangerous: unpacking to $DIR"
    tail -n +@SKIP@ "$0" | xz -dc | tar -x -C "$DIR"
    touch "$DIR/.unpacked"
fi
cd "$DIR"
export LD_LIBRARY_PATH="$DIR/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export XDG_CONFIG_HOME="$DIR/config"        # (its own settings, not those of a Fuse that's installed)
exec "$DIR/fuse" @ARGS@ "$@" --tape "$DIR/rv.tap"
# --- the payload follows; nothing below this line is shell ---
