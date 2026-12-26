#!/usr/bin/env python3
"""Monta Shinobi a 2 jugadores simultáneos con la ROM del que lo baja.

    python3 build.py shinobi.zip [carpeta_salida]

shinobi.zip: el set 'shinobi' de MAME (o una carpeta con sus ROM). Ensambla hack2j.s con asm68k.py
(incluido), lo coloca sobre el programa original y escribe en carpeta_salida (por defecto 'salida/')
las 4 ROM de programa cambiadas, con sus nombres originales. Imprime el CRC de cada una.
"""
import os, sys, zipfile, zlib
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from asm68k import Asm, AsmError

# (ROM, desplazamiento, carril: 0 = byte par, 1 = impar)
PROGRAMA = [('epr-12010.43', 0x00000, 0), ('epr-12008.26', 0x00000, 1),
            ('epr-12011.42', 0x20000, 0), ('epr-12009.25', 0x20000, 1)]
TAM = 0x10000
LIBRE = (0x39098, 0x3fc00)          # zona libre ($FF) al final del programa


def leer(origen, nombre):
    if os.path.isdir(origen):
        return open(os.path.join(origen, nombre), 'rb').read()
    z = zipfile.ZipFile(origen)
    return z.read(next(n for n in z.namelist() if n.split('/')[-1] == nombre))


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    origen, salida = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else 'salida')
    prog = bytearray(0x40000)
    for n, off, c in PROGRAMA:
        prog[off + c:off + 2 * TAM:2] = leer(origen, n)
    try:
        parche = Asm().assemble(open(os.path.join(AQUI, 'hack2j.s'), encoding='utf-8').read())
    except AsmError as e:
        sys.exit('ERROR %s' % e)
    for a, v in parche.items():
        if LIBRE[0] <= a < LIBRE[1] and prog[a] != 0xff:
            sys.exit('ERROR: $%X no está libre: ¿es el set shinobi correcto?' % a)
        prog[a] = v
    os.makedirs(salida, exist_ok=True)
    for n, off, c in PROGRAMA:
        d = bytes(prog[off + c:off + 2 * TAM:2])
        open(os.path.join(salida, n), 'wb').write(d)
        print('%-14s CRC %08x' % (n, zlib.crc32(d) & 0xffffffff))
    print('ROM en', os.path.abspath(salida))


if __name__ == '__main__':
    main()
