#!/bin/sh
# Reverse Dangerous for the Commodore 64, on Linux: this script with the game's disk and a C64 emulator (VICE, GPL)
# appended as a tar.xz. The first run unpacks it to ${XDG_DATA_HOME:-~/.local/share}/ReverseDangerousC64/<hash> - nothing is
# installed, and a new version unpacks beside the old one. Arguments go through to VICE. Built by tools/mklinux.sh.
set -e
HASH=@HASH@
DIR="${XDG_DATA_HOME:-$HOME/.local/share}/ReverseDangerousC64/$HASH"
if [ ! -f "$DIR/.unpacked" ]; then
    rm -rf "$DIR"
    mkdir -p "$DIR/config"
    echo "Reverse Dangerous: unpacking to $DIR"
    tail -n +@SKIP@ "$0" | xz -dc | tar -x -C "$DIR"
    touch "$DIR/.unpacked"
fi
cd "$DIR"
export LD_LIBRARY_PATH="$DIR/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export XDG_CONFIG_HOME="$DIR/config" XDG_CACHE_HOME="$DIR/config" XDG_STATE_HOME="$DIR/config"  # (its own, not an installed VICE's)
# (-config has to come first, or VICE passes it over)
exec "$DIR/x64sc" -config "$DIR/rv.ini" -directory "$DIR/data" -joymap "$DIR/rv.vjm" "$@" -autostart "$DIR/rv.d64"
# --- the payload follows; nothing below this line is shell ---
