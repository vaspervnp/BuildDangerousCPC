#!/bin/bash
# Relax Dangerous for Windows (run from WSL; `make windows`), the way the first game does it
# (../tools/mkwin.sh), whose launcher and copy of Caprice32 it uses:
#   build/win/RelaxDangerous.exe          one file: the launcher, with Caprice32 (the
#                                         emulator), its ROMs and the game's disk inside
#   build/win/RelaxDangerous-win64.zip    that exe, how to play, the manuals, the licences
set -e
cd "$(dirname "$0")/.."
B=build/win
CAP=../build/win/cap32-win64.zip
CAP_URL=https://github.com/ColinPitrat/caprice32/releases/download/latest/cap32-win64.zip
CSC=/mnt/c/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe

mkdir -p $B ../build/win
[ -f $CAP ] || curl -sfL -o $CAP $CAP_URL

# The payload: Caprice32 as released, set up for the game, and the disk
rm -rf build/win/payload build/win/payload.zip
mkdir -p $B/payload
unzip -q $CAP -d $B/payload
mv $B/payload/cap32-win64/* $B/payload/
rmdir $B/payload/cap32-win64
rm -rf build/win/payload/resources/freedesktop build/win/payload/resources/Info.plist
cp build/rd.dsk $B/payload/rd.dsk
mkdir -p $B/payload/screenshots $B/payload/snap     # where F3 / Shift+F3 save
printf '\xef\xbb\xbf' > $B/README.txt               # (a BOM: it's partly in Greek)
cat tools/windows/README.txt >> $B/README.txt
sed -i 's/$/\r/' $B/README.txt
cp $B/README.txt $B/payload/RelaxDangerous.txt
python3 - $B/payload/cap32.cfg <<'EOF'
import re, sys
p = sys.argv[1]
cfg = open(p, encoding='latin-1').read()
for key, value in {
    'model': 2,                 # CPC6128: disk drive, RUN"RD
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

# The icon: Thanos, dressed for the beach
python3 - $B/icon.ico <<'EOF'
import sys
from PIL import Image
frame = Image.open('assets/gfx/thanos.png').convert('RGBA').crop((0, 0, 16, 16))
frame.resize((256, 256), Image.NEAREST).save(sys.argv[1], sizes=[(16, 16), (32, 32), (48, 48), (256, 256)])
EOF

# The launcher: the first game's, with this one's names
sed -e 's/BuildDangerous/RelaxDangerous/g; s/Build Dangerous/Relax Dangerous/g' \
    -e 's/run\\"bd/run\\"rd/; s/RUN"BD/RUN"RD/g; s/bd\.dsk/rd.dsk/' ../tools/windows/Launcher.cs > $B/Launcher.cs
grep -q 'run\\"rd' $B/Launcher.cs && grep -q 'rd\.dsk' $B/Launcher.cs

# Compile on the Windows side (csc wants Windows paths, and local ones are safest)
WTMP=$(wslpath "$(cmd.exe /c 'echo %TEMP%' 2>/dev/null | tr -d '\r')")/rd-launcher
rm -rf "${WTMP:?}"
mkdir -p "$WTMP"
cp $B/Launcher.cs $B/payload.zip $B/icon.ico "$WTMP/"
(cd "$WTMP" && "$CSC" /nologo /optimize /target:winexe /out:RelaxDangerous.exe \
    /win32icon:icon.ico /resource:payload.zip,payload.zip \
    /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll \
    /r:System.Windows.Forms.dll Launcher.cs | tr -d '\r')
cp "$WTMP/RelaxDangerous.exe" $B/RelaxDangerous.exe
rm -rf "${WTMP:?}"

# The release zip
rm -rf build/win/release build/win/RelaxDangerous-win64.zip
mkdir -p $B/release/RelaxDangerous/licences
cp $B/RelaxDangerous.exe $B/README.txt manual.pdf manual_gr.pdf $B/release/RelaxDangerous/
cp $B/payload/COPYING.txt $B/release/RelaxDangerous/licences/Caprice32-GPL.txt
cp $B/payload/licenses/* $B/release/RelaxDangerous/licences/
(cd $B/release && zip -qr ../RelaxDangerous-win64.zip RelaxDangerous)
ls -l $B/RelaxDangerous.exe $B/RelaxDangerous-win64.zip
