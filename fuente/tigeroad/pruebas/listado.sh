#!/bin/bash
# desensambla el programa original en /tmp/tr_out/g.lst (no lo publiques: sale de la ROM). Despues: ./v 2bd00 2be00
cd "$(dirname "$0")"; mkdir -p /tmp/tr_out
python3 - <<'P'
import zipfile
from run import R0
z=zipfile.ZipFile(R0+'/tigeroad.zip'); d=bytearray(0x40000); d[0::2]=z.read('tre_02.6j'); d[1::2]=z.read('tre_04.6k'); open('/tmp/tr_out/main.bin','wb').write(d)
P
python3 dasm.py /tmp/tr_out/main.bin /tmp/tr_out/g.lst 36000 seeds
