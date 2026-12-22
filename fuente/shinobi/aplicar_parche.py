#!/usr/bin/env python3
"""Aplica hack2j.srec sobre ../programa_68000.bin y escribe ../programa_modificado.bin.
Comprueba que el código nuevo cae en espacio libre ($FF) y avisa de cada parche al código original."""
import os, sys
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from asm68k import from_srec

orig = open(os.path.join(AQUI, '..', 'programa_68000.bin'), 'rb').read()
out = bytearray(orig)
parche = from_srec(open(os.path.join(AQUI, 'hack2j.srec')).read())
LIBRE = (0x39098, 0x3fc00)
bloques, ini, prev = [], None, None
for a in sorted(parche):
    if ini is None or a != prev + 1:
        if ini is not None: bloques.append((ini, prev))
        ini = a
    prev = a
if ini is not None: bloques.append((ini, prev))
for a, b in bloques:
    libre = LIBRE[0] <= a and b < LIBRE[1]
    if libre and any(orig[x] != 0xff for x in range(a, b + 1)):
        sys.exit('ERROR: el bloque $%X-$%X pisa datos que no son $FF' % (a, b))
    if not libre:
        print('  parche en código original $%06X-$%06X' % (a, b))
for a, v in parche.items():
    out[a] = v
open(os.path.join(AQUI, '..', 'programa_modificado.bin'), 'wb').write(out)
usado = sum(b - a + 1 for a, b in bloques if LIBRE[0] <= a)
print('programa_modificado.bin listo (%d bytes de código nuevo)' % usado)
