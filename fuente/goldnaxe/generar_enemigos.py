#!/usr/bin/env python3
"""Genera hack3j_enemigos.s y ganchos_enemigos.txt a partir del programa original.

Busca las 38 copias del bloque de 'elegir jugador objetivo' de los enemigos
(lea $c000.w,a5 / move.w #-D,d7 / cmp.b $ed5c.w,d0 ...) y sustituye el principio
de cada una por llamadas a prologo3 / elige3, que tienen en cuenta a P3.
"""
import os, sys
AQUI = os.path.dirname(os.path.abspath(__file__))
orig = sys.argv[1] if len(sys.argv) > 1 else os.path.join(AQUI, '..', 'programa_68000.bin')
d = open(orig, 'rb').read()
asm = ['; generado por generar_enemigos.py: 38 bloques de eleccion de objetivo de los enemigos']
ganchos = []
n = 0
for a in range(0x400, len(d) - 4, 2):
    if d[a:a + 4] != bytes.fromhex('b038ed5c'):
        continue
    S = a - 8
    if not (d[S:S + 4] == bytes.fromhex('4bf8c000') and d[S + 4:S + 6] == bytes.fromhex('3e3c')):
        continue                                   # el caso especial @1951E va aparte
    D = -int.from_bytes(d[S + 6:S + 8], 'big', signed=True)
    tgt = S + 0xC + 2 + int.from_bytes(d[S + 0xE:S + 0x10], 'big', signed=True)
    assert tgt == S + 0xC0 and d[S + 0x6A:S + 0x6E] == bytes.fromhex('4a740000'), hex(S)
    asm += ['            org $%X' % S,
            '            move.w  #$%X,d7' % D,
            '            jsr     prologo3',
            '            beq.w   $%X' % (S + 0xC0),
            '            jsr     elige3',
            '            bra.w   $%X' % (S + 0x6A)]
    ganchos.append('%X %s' % (S, d[S:S + 24].hex().upper()))
    n += 1
assert n == 38, n
open(os.path.join(AQUI, 'hack3j_enemigos.s'), 'w').write('\n'.join(asm) + '\n')
open(os.path.join(AQUI, 'ganchos_enemigos.txt'), 'w').write('\n'.join(ganchos) + '\n')
print('%d bloques de enemigos generados' % n)
