#!/bin/bash
# Reverse Dangerous for Windows (run from WSL; `make windows`), the way the first game does it
# (../../tools/mkwin.sh), whose launcher and copy of Caprice32 it uses:
#   build/win/ReverseDangerous.exe        one file: the launcher, with Caprice32 (the
#                                         emulator), its ROMs and the game's disk inside
#   build/win/ReverseDangerous-win64.zip  that exe, how to play, the manuals, the licences
set -e
cd "$(dirname "$0")/.."
B=build/win
CAP=../../build/win/cap32-win64.zip
CAP_URL=https://github.com/ColinPitrat/caprice32/releases/download/latest/cap32-win64.zip
CSC=/mnt/c/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe

mkdir -p $B ../../build/win
[ -f $CAP ] || curl -sfL -o $CAP $CAP_URL

# The payload: Caprice32 as released, set up for the game, and the disk
rm -rf build/win/payload build/win/payload.zip
mkdir -p $B/payload
unzip -q $CAP -d $B/payload
mv $B/payload/cap32-win64/* $B/payload/
rmdir $B/payload/cap32-win64
rm -rf build/win/payload/resources/freedesktop build/win/payload/resources/Info.plist
cp build/rv.dsk $B/payload/rv.dsk
mkdir -p $B/payload/screenshots $B/payload/snap     # where F3 / Shift+F3 save
printf '\xef\xbb\xbf' > $B/README.txt               # (a BOM: it's partly in Greek)
cat tools/windows/README.txt >> $B/README.txt
sed -i 's/$/\r/' $B/README.txt
cp $B/README.txt $B/payload/ReverseDangerous.txt
python3 - $B/payload/cap32.cfg <<'EOF'
import re, sys
p = sys.argv[1]
cfg = open(p, encoding='latin-1').read()
for key, value in {
    'model': 2,                 # CPC6128: disk drive, RUN"RV
    'scr_scale': 3,             # 1152x810 window
    'scr_fps': 0,               # no FPS counter over the game
    'scr_led': 0,
    'auto_pause': 1,            # pause while the window is in the background
}.items():
    cfg, n = re.subn(rf'^{key}=.*$', f'{key}={value}', cfg, flags=re.M)
    assert n == 1, key
open(p, 'w', encoding='latin-1').write(cfg)
EOF
(cd $B/payload && zip -qr ../payload.zip .)

# The icon: Tasha
python3 - $B/icon.ico <<'EOF'
import sys
from PIL import Image
frame = Image.open('../common/assets/gfx/tasha.png').convert('RGBA').crop((0, 0, 16, 16))
frame.resize((256, 256), Image.NEAREST).save(sys.argv[1], sizes=[(16, 16), (32, 32), (48, 48), (256, 256)])
EOF

# The launcher: the first game's, with this one's names
sed -e 's/BuildDangerous/ReverseDangerous/g; s/Build Dangerous/Reverse Dangerous/g' \
    -e 's/run\\"bd/run\\"rv/; s/RUN"BD/RUN"RV/g; s/bd\.dsk/rv.dsk/' ../../tools/windows/Launcher.cs > $B/Launcher.cs
grep -q 'run\\"rv' $B/Launcher.cs && grep -q 'rv\.dsk' $B/Launcher.cs

# Compile on the Windows side (csc wants Windows paths, and local ones are safest)
WTMP=$(wslpath "$(cmd.exe /c 'echo %TEMP%' 2>/dev/null | tr -d '\r')")/rv-launcher
rm -rf "${WTMP:?}"
mkdir -p "$WTMP"
cp $B/Launcher.cs $B/payload.zip $B/icon.ico "$WTMP/"
(cd "$WTMP" && "$CSC" /nologo /optimize /target:winexe /out:ReverseDangerous.exe \
    /win32icon:icon.ico /resource:payload.zip,payload.zip \
    /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll \
    /r:System.Windows.Forms.dll Launcher.cs | tr -d '\r')
cp "$WTMP/ReverseDangerous.exe" $B/ReverseDangerous.exe
rm -rf "${WTMP:?}"

# The release zip
rm -rf build/win/release build/win/ReverseDangerous-win64.zip
mkdir -p $B/release/ReverseDangerous/licences
cp $B/ReverseDangerous.exe $B/README.txt manual.pdf manual_gr.pdf $B/release/ReverseDangerous/
cp $B/payload/COPYING.txt $B/release/ReverseDangerous/licences/Caprice32-GPL.txt
cp $B/payload/licenses/* $B/release/ReverseDangerous/licences/
(cd $B/release && zip -qr ../ReverseDangerous-win64.zip ReverseDangerous)
ls -l $B/ReverseDangerous.exe $B/ReverseDangerous-win64.zip
