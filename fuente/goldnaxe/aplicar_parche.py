#!/usr/bin/env python3
"""Aplica hack3j.srec sobre programa_68000.bin y genera programa_modificado.bin.

    python aplicar_parche.py [original.bin] [parche.srec] [salida.bin]

Comprueba que solo se escribe en los ganchos conocidos o en la zona libre de la ROM
($399BC-$3FFFF), y que esa zona estaba vacía ($FF) en el original.
"""
import os, sys

AQUI = os.path.dirname(os.path.abspath(__file__))
TRABAJO = os.path.normpath(os.path.join(AQUI, '..'))
orig = sys.argv[1] if len(sys.argv) > 1 else os.path.join(TRABAJO, 'programa_68000.bin')
srec = sys.argv[2] if len(sys.argv) > 2 else os.path.join(AQUI, 'hack3j.srec')
sal = sys.argv[3] if len(sys.argv) > 3 else os.path.join(TRABAJO, 'programa_modificado.bin')

# ganchos permitidos: dirección -> bytes originales que se sustituyen
GANCHOS = {
    0x1CC8: '21FC001100ECE088',
    0x1D4C: '11C0E0AD4E75',
    0x1E50: '11C0E01F11C1E09F',
    0x1E7C: '41F8E0806104',
    0x1706: '08380007EC1B',
    0x31B6: '103900C41001',
    0x321C: '080000076600011C',
    0x13AA: '1038EC290200001F',
    0x106E: '4238E0384238E0B8',
    0x19B6: '08380001EC28',
    0xC888: '41F8EC284DF8C000',
    0x13C6: '00110CB6', 0x1440: '00110CB7', 0x1480: '00110CB6', 0x1484: '700F',
    0x1492: '00110D395489', 0x1646: '00110CB7', 0x14DE: '00110CE0', 0x1554: '00110CE1',
    0x1594: '00110CDA', 0x1598: '700F', 0x15A8: '00110D61', 0x16EA: '00110CE1',
    0x2670: '41F900110CE0', 0x2688: '41F900110CB2', 0x2898: 'B8FCE000660E', 0x26A2: '43FA03EE', 0x2794: '41FA02FC700E',
}
LIBRE = (0x399BC, 0x40000)
GANCHOS.update({
    0xC2BE: '4DF8C400303C000F',
    0xC348: '4DF8C400303C000F',
    0xC3B0: '4DF8C400303C000F',
    0xAAEE: '1B7C0001005E',
    0xAEA8: '1B7C0001005E',
    0xA9F2: '1D7C0001005E',
    0x19762: '41F8E03A4A2E005E670441F8E0BA',
    0x19758: '0C380001EC29',
    0xA942: '0C380001EC29',
    0x4F1E: '0C05000167041238E0B7',
    0x4AE2: '4BF8FC0045FA0804',
    0x4D88: '9178C0B49178C1B4',
    0x4CD4: '6100FF746112',
    0x2352: '3C3C1050',
    0x2364: '3C3C10E8',
    0x241A: '386E003C3A6E',
    0x240C: '08380000EC29',
    0x2562: '4A6C00006A064A2C00486A12',
    0x2648: '326C003C4A2900486A14BE290022660E',
    0x0DC0: '11FC0015EC2C',
    0x0E2C: '61000F244EB900003E04',
    0x0E72: '41F9FFFFC04C',
    0x0EAC: '08F80006EC26',
    0x3227: '30',
    0x329A: '080000056700FF8C',
    0x753E: '08380000EC29',
    0x11BA: '08380006EC26',
    0x180AA: '4EB900004702',
    0xC0AE: '3038C02C3238C22C3438ED3261000108',
    0xC198: '3438ED36064200A061000022',
    0xCB9E: '386E0038422C0001',
    0xCC6C: '31C2ED5E4E75',
    0xAF22: '4BF9FFFFC2004A2D00006A0E',
    0xAAAC: '4BF9FFFFC2004A2D00006A687407600000F2',
    0x19530: 'B038ED5F6704',
    0xAE7A: '4A2D00006A2E',
    0xAACA: '4A2D00006A26',
    0xCB0A: '4BF8C2004A2D00006A0000844A2D0001667C0C2D0002002264000074',
    0xAEB6: '4BF9FFFFC2000C380004ED0965064BF9FFFFC0004A2D00006A0E343C00076100006A4A406702524330034E75',
    0x1892: '41F8C00043F8C20011E80070E03811E90070E0B8',
})
_ge = os.path.join(AQUI, 'ganchos_enemigos.txt')
if os.path.exists(_ge):
    for _ln in open(_ge):
        if _ln.strip():
            _a, _h = _ln.split()
            GANCHOS[int(_a, 16)] = _h


def leer_srec(path):
    bloques = []
    for ln in open(path):
        ln = ln.strip()
        if not ln or ln[0] != 'S' or ln[1] not in '123':
            continue
        alen = {'1': 2, '2': 3, '3': 4}[ln[1]]
        n = int(ln[2:4], 16)
        raw = bytes.fromhex(ln[4:4 + n * 2])
        addr = int.from_bytes(raw[:alen], 'big')
        bloques.append((addr, raw[alen:-1]))
    return bloques


d = bytearray(open(orig, 'rb').read())
assert len(d) == 0x80000, 'programa original de tamaño inesperado'
for addr, datos in leer_srec(srec):
    fin = addr + len(datos)
    if LIBRE[0] <= addr and fin <= LIBRE[1]:
        assert all(b == 0xFF for b in d[addr:fin]), 'zona libre ocupada en %06X' % addr
    else:
        g = [a for a in GANCHOS if a <= addr and fin <= a + len(GANCHOS[a]) // 2]
        assert g, 'escritura fuera de ganchos conocidos: %06X-%06X' % (addr, fin)
        a = g[0]
        assert d[a:a + len(GANCHOS[a]) // 2].hex().upper() == GANCHOS[a], 'gancho %06X ya modificado o distinto' % a
    d[addr:fin] = datos
open(sal, 'wb').write(d)
print('Generado %s (%d bloques de parche)' % (sal, len(leer_srec(srec))))
