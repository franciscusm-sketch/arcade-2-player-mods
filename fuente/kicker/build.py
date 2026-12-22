"""Construye el hack: ensambla hack/kicker2p.asm sobre el programa original.

- El codigo nuevo solo puede caer en las zonas libres declaradas (FREE) o en ganchos: un ORG marcado
  con '; GANCHO' en el fuente permite cambiar bytes originales desde ahi hasta el siguiente ORG.
- Recalcula las tres sumas de ROM del arranque ($FC63/$FC65/$FC67) compensando con $FC69/$FC6A.
- Escribe out/roms/kicker/ (set completo para MAME, con las tres ROM de programa cambiadas) y
  out/programa.bin, e imprime SHA1, ganchos y espacio libre restante.
Uso: python3 build.py [--null]   (--null: sin hack, debe dar el original salvo nada)
"""
import hashlib
import os
import re
import shutil
import sys

from asm6809 import assemble
from kemu import load_program, split_program, ROMDIR, ROOT

B = 0x6000
# zonas libres confirmadas (inicio, fin inclusive)
FREE = [(0xF8E5, 0xFFEF),  # datos del modo de servicio ($F8E5) + textos de error de RAM y sumas + libre original
        (0xB453, 0xB7AE),  # modo de servicio (quitado con permiso del usuario; $BA24 ya no entra)
        (0xB7E1, 0xB852),  # subrutinas del chequeo de RAM del arranque (se salta desde $B8D0)
        (0xB8D3, 0xB96C),  # chequeo de RAM del arranque
        (0xB98F, 0xB9F0),  # comprobacion de sumas de ROM del arranque (se salta desde $B98D)
        (0xB9FE, 0xBA1C)]  # sus subrutinas (solo las usaba esa comprobacion)
SUMS = 0xFC63
PAD = (0xFC69, 0xFC6A)

HACK = os.path.join(ROOT, 'hack', 'kicker2p.asm')
OUT = os.path.join(ROOT, 'out')


def fix_sums(p):
    p = bytearray(p)
    s = lambda a, b: sum(p[a - B:b - B]) & 0xffff
    d9, d10 = s(0x6000, 0x8000), s(0x8000, 0xC000)
    p[SUMS - B:SUMS - B + 4] = bytes([d9 >> 8, d9 & 255, d10 >> 8, d10 & 255])
    if s(0xC000, 0x10000) == (p[0xFC67 - B] << 8) | p[0xFC68 - B]:
        return bytes(p)  # ya cuadra (por ejemplo, sin cambios)
    # D11: sum(C000-FFFF) == palabra en FC67 ; se ajustan FC67/FC68 y los dos bytes de relleno
    p[0xFC67 - B] = p[0xFC68 - B] = 0
    p[PAD[0] - B] = p[PAD[1] - B] = 0
    rest = s(0xC000, 0x10000)
    for hi in range(256):
        need = (255 * hi - rest) & 0xffff  # rest + pad + hi + lo == hi*256 + lo  ->  pad = 255*hi - rest
        if need <= 510:
            lo_pad = min(need, 255)
            p[PAD[0] - B] = lo_pad
            p[PAD[1] - B] = need - lo_pad
            w = (rest + need + hi) & 0xffff
            # w debe tener byte alto = hi; el bajo se fija y se suma
            lo = (w - (hi << 8)) & 0xffff
            # resolver: total = rest+pad+hi+lo = hi*256+lo  ->  se cumple por construccion si lo < 256
            if lo < 256:
                p[0xFC67 - B] = hi
                p[0xFC68 - B] = lo
                total = (rest + need + hi + lo) & 0xffff
                if total == (hi << 8) | lo:
                    break
    else:
        raise SystemExit('no se pudo compensar la suma de D11')
    assert s(0xC000, 0x10000) == (p[0xFC67 - B] << 8) | p[0xFC68 - B]
    return bytes(p)


def hook_ranges(src):
    """ORG ... ; GANCHO -> intervalos permitidos hasta el siguiente ORG."""
    return [int(m.group(1), 16) for m in re.finditer(r'^\s*ORG\s+\$([0-9A-Fa-f]{4})\s*;\s*GANCHO', src, re.M)]


MARK = '* ================= codigo nuevo'


def pack(src):
    """Coloca los trozos de codigo nuevo (cada uno empieza con '* --- ') en las zonas libres.
    Mide cada trozo ensamblandolo en una direccion de prueba y los reparte (primero los grandes)."""
    head, code = src.split(MARK, 1)
    code = code.split('\n', 1)[1]
    chunks, cur = [], []
    for ln in code.splitlines():
        if ln.startswith('* --- ') and cur:
            chunks.append('\n'.join(cur)); cur = []
        cur.append(ln)
    if cur:
        chunks.append('\n'.join(cur))
    test = head + '\n'.join('        ORG    $%04X\n__C%d\n%s\n__E%d' % (0x0100 + 0x400 * i, i, c, i) for i, c in enumerate(chunks)) + '\n'
    _, syms, _ = assemble(test, os.path.dirname(HACK))
    sizes = [syms['__E%d' % i] - syms['__C%d' % i] for i in range(len(chunks))]
    regions = [[lo, hi + 1] for lo, hi in FREE]   # [siguiente libre, fin]
    place = {}
    for i in sorted(range(len(chunks)), key=lambda i: -sizes[i]):
        for r in regions:
            if r[1] - r[0] >= sizes[i]:
                place[i] = r[0]; r[0] += sizes[i]; break
        else:
            raise SystemExit('no cabe el trozo %d (%d bytes): %s' % (i, sizes[i], chunks[i].splitlines()[0]))
    out = head + MARK + ' (colocado por build.py)\n'
    for i in sorted(place, key=lambda i: place[i]):
        out += '        ORG    $%04X\n%s\n        ASSERT *==$%04X,"el trozo %d ha cambiado de tamano"\n' % (place[i], chunks[i], place[i] + sizes[i], i)
    free_left = sum(r[1] - r[0] for r in regions)
    return out, sum(sizes), free_left, regions


def build(null=False, quiet=False):
    orig = load_program()
    p = bytearray(orig)
    report = []
    if not null:
        src0 = open(HACK).read()
        src, used_new, free_left, regions = pack(src0)
        open(os.path.join(OUT, 'kicker2p_colocado.asm'), 'w').write(src)
        out, syms, lst = assemble(src, os.path.dirname(HACK))
        open(os.path.join(OUT, 'kicker2p.lst'), 'w').write(lst)
        hooks = hook_ranges(src)
        # mapa de ORG para saber a que bloque pertenece cada byte
        orgs = sorted(int(m.group(1), 16) for m in re.finditer(r'^\s*ORG\s+\$([0-9A-Fa-f]{4})', src, re.M))
        bad = []
        for a, v in sorted(out.items()):
            if not (B <= a <= 0xFFFF):
                bad.append(a); continue
            if any(lo <= a <= hi for lo, hi in FREE):
                p[a - B] = v; continue
            blk = max([o for o in orgs if o <= a], default=None)
            if blk in hooks:
                p[a - B] = v; continue
            bad.append(a)
        if bad:
            raise SystemExit('bytes fuera de zona libre o gancho: ' + ' '.join('$%04X' % a for a in bad[:20]))
        # ganchos: listar cambios sobre el original
        a = B
        while a <= 0xFFFF:
            if p[a - B] != orig[a - B] and not any(lo <= a <= hi for lo, hi in FREE):
                b = a
                while b <= 0xFFFF and p[b - B] != orig[b - B] and not any(lo <= b <= hi for lo, hi in FREE):
                    b += 1
                report.append('  gancho $%04X-$%04X: %s -> %s' % (a, b - 1, orig[a - B:b - B].hex(), p[a - B:b - B].hex()))
                a = b
            else:
                a += 1
        free_total = sum(hi - lo + 1 for lo, hi in FREE)
        report.append('  codigo nuevo: %d bytes en %d zonas libres de %d bytes (quedan %d: %s)' % (
            used_new, len(FREE), free_total, free_left, ' '.join('$%04X:%d' % (r[0], r[1] - r[0]) for r in regions)))
    if null:
        p = fix_sums(bytes(p))  # sin hack: el original con sus sumas
    # con el hack el arranque ya no comprueba las sumas de ROM (ni la RAM)
    # salida
    os.makedirs(OUT, exist_ok=True)
    rdir = os.path.join(OUT, 'roms', 'kicker')
    os.makedirs(rdir, exist_ok=True)
    for f in os.listdir(ROMDIR):
        fp = os.path.join(ROMDIR, f)
        if os.path.isfile(fp):
            shutil.copy(fp, os.path.join(rdir, f))
    for name, data in split_program(p).items():
        open(os.path.join(rdir, name), 'wb').write(data)
    open(os.path.join(OUT, 'programa.bin'), 'wb').write(p)
    sha = hashlib.sha1(p).hexdigest()
    if not quiet:
        print('\n'.join(report))
        print('SHA1 programa: %s' % sha)
        for name, data in split_program(p).items():
            print('  %-11s SHA1 %s' % (name, hashlib.sha1(data).hexdigest()))
    return p


if __name__ == '__main__':
    build(null='--null' in sys.argv)
