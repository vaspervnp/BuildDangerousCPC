# The emulator both packages have in them (mkwin.sh, mklinux.sh read this): Fuse, as it's released, by the Fuse project.
FUSE=1.10.2
LIBSPECTRUM=1.9.0
SITE=https://downloads.sourceforge.net/project/fuse-emulator
DL=build/fuse

# get FILE DIRECTORY-THERE MD5
get() {
    mkdir -p $DL
    [ -f $DL/$1 ] || curl -sfL -o $DL/$1 $SITE/$2/$1
    echo "$3  $DL/$1" | md5sum -c --quiet || { echo "$DL/$1 isn't what it should be" >&2; exit 1; }
}
get_win() { get fuse-$FUSE-win32.zip fuse/$FUSE d7215c9c0e21ac9d75b3fe237f083e8d; }
get_source() {
    get fuse-$FUSE.tar.gz fuse/$FUSE 5a813a4e434d902f4a473b9a64a55fb8
    get libspectrum-$LIBSPECTRUM.tar.gz libspectrum/$LIBSPECTRUM 45f4244d5ca0bff210e63de7c0bf1090
}

# How it's started: a 128K, which takes the whole tape at once and never asks for it again; the arrow keys without CAPS SHIFT;
# a gamepad is a Kempston, and its second button is M.
FUSE_ARGS="--machine 128 --graphics-filter 3x --no-confirm-actions --no-statusbar --no-autosave-settings --no-keyboard-arrows-shifted --kempston --joystick-1-output 2 --joystick-1-fire-2 109"
