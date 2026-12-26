#!/bin/bash
# Reverse Dangerous for the Commodore 64, for Windows (`make windows`):
#   build/win/ReverseDangerousC64-win.zip   a folder: VICE's C64 as it's released, without its other machines; the disk, and
#                                           ReverseDangerousC64.bat, which starts one with the other; how to play, the
#                                           manuals, the tape, the licences
#   build/win/vice-3.10.tar.gz              VICE's source, to be put up wherever the zip is
# Not one .exe, for the Spectrum's reason (../spectrum/tools/mkwin.sh): Malwarebytes doesn't care for the look of it.
set -e
cd "$(dirname "$0")/.."
. tools/vice.sh
B=build/win
R=$B/release/ReverseDangerousC64
get_win
get_source

rm -rf build/win/release build/win/ReverseDangerousC64-win.zip
mkdir -p $R/licences $B/release
unzip -q $DL/SDL2VICE-$VICE-win64.zip -d $B/release
mv $B/release/SDL2VICE-$VICE-win64 $R/vice
(cd $R/vice                                         # the C64 and the 1541, and nothing else
 rm -rf msys-*.dll C128 C64DTV CBM-II PET PLUS4 SCPU64 VIC20 PRINTER doc
 find . -maxdepth 1 -name '*.exe' ! -name x64sc.exe -delete
 find DRIVES -type f ! -name 'dos1541*' -delete)
cp tools/rv.ini tools/rv.vjm $R/vice/
cp build/rv.d64 build/rv.tap manual.pdf manual_gr.pdf $R/
printf '\xef\xbb\xbf' > $R/README.txt               # (a BOM: it's partly in Greek)
cat tools/windows/README.txt >> $R/README.txt
sed -i 's/$/\r/' $R/README.txt $R/vice/rv.ini
printf '%s\r\n' '@echo off' 'setlocal' 'set "APPDATA=%~dp0vice"' \
    'start "" /d "%~dp0vice" "%~dp0vice\x64sc.exe" -config "%~dp0vice\rv.ini" -joymap "%~dp0vice\rv.vjm" -autostart "%~dp0rv.d64"' \
    > $R/ReverseDangerousC64.bat
cp $R/vice/COPYING $R/licences/VICE-GPL.txt
cp $R/vice/README $R/licences/VICE-README.txt
(cd $B/release && zip -qr9 ../ReverseDangerousC64-win.zip ReverseDangerousC64)
cp $DL/vice-$VICE.tar.gz $B/
ls -l $B/ReverseDangerousC64-win.zip
