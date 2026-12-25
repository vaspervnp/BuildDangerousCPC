#!/bin/bash
# Reverse Dangerous for the Spectrum, for Windows (`make windows`):
#   build/win/ReverseDangerousZX-win.zip    a folder: Fuse as it's released, the tape, and ReverseDangerousZX.bat, which
#                                           starts one with the other; how to play, the manuals, the licences, Fuse's source
# It isn't one .exe with everything inside, like the CPC's (../cpc/tools/mkwin.sh): Malwarebytes takes that for malware by the
# look of it (Malware.AI: a program nobody's signed, that unpacks another and runs it). Here there's nothing hidden to suspect.
set -e
cd "$(dirname "$0")/.."
. tools/fuse.sh
B=build/win
R=$B/release/ReverseDangerousZX
get_win
get_source

rm -rf build/win/release build/win/ReverseDangerousZX-win.zip
mkdir -p $R/fuse $R/licences $R/source
unzip -q $DL/fuse-$FUSE-win32.zip -d $R/fuse
cp build/rv.tap manual.pdf manual_gr.pdf $R/
printf '\xef\xbb\xbf' > $R/README.txt               # (a BOM: it's partly in Greek)
cat tools/windows/README.txt >> $R/README.txt
sed -i 's/$/\r/' $R/README.txt
# (Fuse keeps its settings in %USERPROFILE%: it's given its own, not those of one that's installed)
printf '%s\r\n' '@echo off' 'setlocal' 'set "USERPROFILE=%~dp0fuse"' \
    "start \"\" /d \"%~dp0fuse\" \"%~dp0fuse\\fuse.exe\" $FUSE_ARGS --tape \"%~dp0rv.tap\"" > $R/ReverseDangerousZX.bat
cp $R/fuse/COPYING.txt $R/licences/Fuse-GPL.txt
cp $R/fuse/LICENSES.txt $R/licences/
cp $R/fuse/roms/README.copyright $R/licences/Spectrum-ROMs.txt
cp $DL/fuse-$FUSE.tar.gz $DL/libspectrum-$LIBSPECTRUM.tar.gz $R/source/
(cd $B/release && zip -qr ../ReverseDangerousZX-win.zip ReverseDangerousZX)
ls -l $B/ReverseDangerousZX-win.zip
