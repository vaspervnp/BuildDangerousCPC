# The emulator both packages have in them (mkwin.sh, mklinux.sh read this): VICE, as it's released, by the VICE team.
VICE=3.10
SITE=https://downloads.sourceforge.net/project/vice-emu/releases
DL=build/vice

# get FILE DIRECTORY-THERE MD5
get() {
    mkdir -p $DL
    [ -f $DL/$1 ] || curl -sfL -o $DL/$1 $SITE/$2$1
    echo "$3  $DL/$1" | md5sum -c --quiet || { echo "$DL/$1 isn't what it should be" >&2; exit 1; }
}
get_win() { get SDL2VICE-$VICE-win64.zip binaries/windows/ 816a299c00ddd3c8c84216a9b5ce338e; }
get_source() { get vice-$VICE.tar.gz "" 881366b2fd01a5bb651973ee158908d9; }
