#!/bin/bash
# Linux/WSL: saca la ROM original de ../1942.zip, compila el emulador, monta el hack y rehace ../1942_2P/roms
set -e
cd "$(dirname "$0")"; mkdir -p roms/1942 out/1942
python3 - ../1942.zip roms/1942 <<'P'
import zipfile,sys
z=zipfile.ZipFile(sys.argv[1])
for n in z.namelist():
    if '/' not in n: open(sys.argv[2]+'/'+n,'wb').write(z.read(n))
P
gcc -O2 -shared -fPIC -o tools/core.so tools/emu.c tools/z80/z80.c
python3 build.py roms/1942 out/1942
mkdir -p ../1942_2P/roms/1942; cp out/1942/* ../1942_2P/roms/1942/
