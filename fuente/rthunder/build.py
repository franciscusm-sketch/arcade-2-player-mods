#!/usr/bin/env python3
"""Monta Rolling Thunder a 2 jugadores simultaneos (set rthunder, rev 3) desde el ZIP original.

  python build.py [rthunder.zip] [carpeta_salida]

Comprueba los bytes originales de cada gancho (tras ';@', cuantos son y su CRC), que el codigo nuevo cae solo
en los huecos libres, clona las rutinas del original marcadas con ;@CLON cambiando las direcciones
de P1 por las de P2, y recalcula las sumas de arranque. El fuente no lleva nada de la ROM.
"""
import hashlib, os, re, sys, zipfile, zlib
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, 'tools'))
from asm6809 import assemble
from dis6809 import Disasm

CPU = {
    1: dict(rom='rt3_1b.9c', src='cpu1.asm', libre=(0xF3EC, 0xFFED), hueco=0xFFEE, slot=0x4400),
    2: dict(rom='rt3_2b.12c', src='cpu2.asm', libre=(0xED54, 0xFFED), hueco=0xFFEE, slot=0x0400),
}
MCU = 'rt3_4.6b'
DP = {0x14: 0x9A, 0x15: 0x9B, 0xC1: 0xDC, 0x14 + 0: 0x9A}


def clon(rom, slot, nombre, lo, hi):
    """Desensambla [lo,hi) y lo devuelve como fuente, con la ficha de P2 y su dano y energia."""
    d = Disasm(rom, 0x8000)
    a = lo
    from dis6809 import decode
    ins = []
    while a < hi:
        i = decode(d.mem, a)
        if i is None:
            raise SystemExit('clon %s: codigo no valido en %04X' % (nombre, a))
        ins.append(i); a += i.size
    if a != hi:
        raise SystemExit('clon %s: no acaba en %04X' % (nombre, hi))
    dirs = {i.addr for i in ins}
    # las tablas se siguen leyendo de su sitio; los saltos hacia fuera, absolutos
    out = []
    for i in ins:
        lab = nombre if i.addr == lo else '%s_%04X' % (nombre, i.addr)
        ops, mn = i.ops, i.mn
        if isinstance(i.target, int):
            if i.target in dirs:
                ops = nombre if i.target == lo else '%s_%04X' % (nombre, i.target)
            elif mn in ('BSR', 'LBSR'):
                mn, ops = 'JSR', '$%04X' % i.target
            elif mn in ('BRA', 'LBRA'):
                mn, ops = 'JMP', '$%04X' % i.target
            elif mn.startswith('B'):
                mn = 'L' + mn
        elif isinstance(i.ref, int) and slot <= i.ref < slot + 0x20:
            ops = ops.replace('$%04X' % i.ref, '$%04X' % (i.ref - slot + slot + 0x4E0))
        elif isinstance(i.ref, tuple):
            if i.ref[1] in DP:
                ops = '<$%02X' % DP[i.ref[1]]
            elif i.ref[1] not in (0xE0, 0xE4, 0xE6):
                raise SystemExit('clon %s: variable <%02X sin decidir' % (nombre, i.ref[1]))
        out.append('%s %s %s' % (lab, mn, ops))
    return '\n'.join(out)


def main():
    zp = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, '..', 'rthunder.zip')
    outd = sys.argv[2] if len(sys.argv) > 2 else os.path.join(HERE, '..', 'roms')
    z = zipfile.ZipFile(zp)
    datos = {n: z.read(n) for n in z.namelist() if '/' not in n}
    nuevo = {}
    informe = []
    for c, k in CPU.items():
        rom = datos[k['rom']]
        buf = bytearray(rom)
        txt = open(os.path.join(HERE, k['src'])).read()
        ganchos = []
        lin = []
        for l in txt.splitlines():
            m = re.match(r';@CLON (\S+) (\S+) (\S+)', l)
            if m:
                lin.append(clon(rom, k['slot'], m[1], int(m[2], 16), int(m[3], 16)))
                continue
            m = re.search(r'ORG\s+\$(\w+)\s+;@ (\d+) (\w{8})', l)
            if m:
                ganchos.append((int(m[1], 16), int(m[2]), m[3]))
                l = l.split(';')[0]
            lin.append(l)
        res = assemble('\n'.join(lin), basedir=HERE) if 'basedir' in assemble.__code__.co_varnames else assemble('\n'.join(lin))
        cod, sym = res[0], res[1]
        perm = set()
        for a, n, h in ganchos:
            if '%08x' % zlib.crc32(rom[a - 0x8000:a - 0x8000 + n]) != h:
                raise SystemExit('CPU%d gancho %04X: el original no coincide (%s)' % (c, a, 'es otra version de la ROM?'))
            perm |= set(range(a, a + n))
        lo, hi = k['libre']
        assert all(x == 0xFF for x in rom[lo - 0x8000:hi - 0x8000 + 1])
        uso = 0
        for a, v in cod.items():
            if lo <= a < hi:
                uso += 1
            elif a not in perm:
                raise SystemExit('CPU%d: byte en %04X fuera de los huecos y de los ganchos' % (c, a))
            buf[a - 0x8000] = v
        # suma de 8 bits del arranque: se compensa en un byte libre
        buf[k['hueco'] - 0x8000] = 0
        buf[k['hueco'] - 0x8000] = (sum(rom) - sum(buf)) & 0xFF
        assert sum(buf) & 0xFF == sum(rom) & 0xFF
        nuevo[k['rom']] = bytes(buf)
        informe.append('CPU%d: %d bytes nuevos, quedan %d; %d ganchos' % (c, uso, hi - lo - uso, len(ganchos)))
        with open(os.path.join(HERE, 'cpu%d.sym' % c), 'w') as f:
            for n, v in sorted(sym.items(), key=lambda x: (x[1], x[0])):
                f.write('%04X %s\n' % (v & 0xFFFF, n))
    # microcontrolador: el credito para entrar a mitad vale 1 (por defecto, 3). Una rutina de 9 bytes
    m = bytearray(datos[MCU])
    assert zlib.crc32(m[0x4107:0x410A]) == 0xef201ddf and all(x == 0xFF for x in m[0x7E50:0x7E60])
    m[0x4107:0x410A] = b'\xBD\xBE\x50'
    m[0x7E50:0x7E59] = bytes.fromhex('DEAE8601A7797E8456')
    m[0x7E5F] = 0
    m[0x7E5F] = (sum(datos[MCU]) - sum(m)) & 0xFF
    nuevo[MCU] = bytes(m)
    os.makedirs(outd, exist_ok=True)
    datos.update(nuevo)
    sal = os.path.join(outd, 'rthunder.zip')
    with zipfile.ZipFile(sal, 'w', zipfile.ZIP_DEFLATED) as o:
        for n in sorted(datos):
            zi = zipfile.ZipInfo(n, (1996, 12, 24, 23, 32, 0)); zi.compress_type = zipfile.ZIP_DEFLATED
            o.writestr(zi, datos[n])
    for n in sorted(nuevo):
        informe.append('%-12s CRC %08x  SHA1 %s' % (n, zlib.crc32(nuevo[n]), hashlib.sha1(nuevo[n]).hexdigest()))
    print('\n'.join(informe))


if __name__ == '__main__':
    main()
