"""Construye la ROM del hack 2P de Ghosts'n Goblins (set gngb).

  python build.py [--zip gng.zip] [--src ../src/gng2p.asm] [--out ../build]

- Ensambla el fuente (secciones BANK FIJA / BANK 2 / BANK 3 / BANK 4).
- Comprueba que el código nuevo cae solo en ROM libre (relleno $FF) y lista
  todos los ganchos que tocan código original (con los bytes que había).
- Recalcula las sumas de control de la ROM (tabla del banco 3, $5FF0).
- Escribe gg3.bin, gg4.bin, gg5.bin en <out>/gngb/ y un listado.
"""
import argparse, hashlib, os, sys, zipfile, zlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from asm6809 import Asm

HERE = os.path.dirname(os.path.abspath(__file__))
FREE = {  # (banco, desde, hasta) zonas libres comprobadas (relleno $FF en el original)
    None: [(0xFF11, 0xFFF7)],
    1: [(0x4FE0, 0x4FFF), (0x57C8, 0x57FF), (0x5EB0, 0x5FE7)],
    'b2z': None,                     # relleno de ceros al final del banco 1 (sin lecturas salvo la suma de control)
    2: [(0x48C0, 0x4AFF), (0x5A82, 0x5C2F), (0x5C98, 0x5FFF)],   # $5C30-$5CBF se lee como tabla ($5C33-$5C94)
    3: [(0x5E02, 0x5FEF)],
    4: [(0x5E37, 0x5FFF)],
}


def load(zpath):
    z = zipfile.ZipFile(zpath)
    return {n: bytearray(z.read(n)) for n in ("gg3.bin", "gg4.bin", "gg5.bin")}


def locate(roms, bank, addr):
    """-> (fichero, desplazamiento)"""
    if bank is not None and addr >= 0x6000:
        raise SystemExit("ERROR: código del banco %d desbordado en %04X" % (bank, addr))
    if bank is None:
        if 0x6000 <= addr < 0x8000:
            return "gg4.bin", addr - 0x4000
        if addr >= 0x8000:
            return "gg3.bin", addr - 0x8000
        raise ValueError("dirección %04X sin banco" % addr)
    if not 0x4000 <= addr < 0x6000:
        raise ValueError("banco %d con dirección %04X" % (bank, addr))
    if bank == 4:
        return "gg4.bin", addr - 0x4000
    return "gg5.bin", bank * 0x2000 + addr - 0x4000


def is_free(bank, addr):
    b = None if (bank is None or addr >= 0x6000) else bank
    return any(lo <= addr <= hi for lo, hi in FREE.get(b, []))


def checksums(r):
    g3, g4, g5 = r["gg3.bin"], r["gg4.bin"], r["gg5.bin"]
    s = lambda buf, o, n: sum(buf[o:o + n]) & 0xFFFF
    def put(off, v): g5[off] = v >> 8; g5[off + 1] = v & 255
    put(0x7FF0, s(g4, 0, 0x2000))
    for n in range(3): put(0x7FF8 - 2 * n, s(g5, n * 0x2000, 0x2000))
    put(0x7FFA, s(g4, 0x2000, 0x2000)); put(0x7FFC, s(g3, 0, 0x4000)); put(0x7FFE, s(g3, 0x4000, 0x4000))
    put(0x7FF2, s(g5, 0x6000, 0x1FF0))


def build(zpath, src, outdir, quiet=False):
    roms = load(zpath)
    orig = {k: bytes(v) for k, v in roms.items()}
    out, sym, lst = Asm().assemble(open(src, encoding="utf-8").read())
    # tablas del juego que el hack reutiliza: no van en el fuente, se copian de la ROM original
    COPIAS = [("FRTAB", 3, 0x5295, 16), ("ICTAB", 3, 0x52A5, 20), ("WPTAB", 3, 0x51FB, 40)]
    LIMITES = {"B1FIN": 0x5FE8, "B1BFIN": 0x5800, "B1CFIN": 0x5000, "B2NFIN": 0x4B00,
               "B2AFIN": 0x6000, "B2FIN": 0x5C30, "B3FIN": 0x5FF0, "B3HFIN": 0x5E37,
               "B4FIN": 0x6000, "TASKFIN": 0x7813}
    for nombre, bo, ao, n in COPIAS:
        fo, oo = locate(roms, bo, ao)
        for i in range(n):
            out[(2, sym[nombre] + i)] = orig[fo][oo + i]
    for k, lim in LIMITES.items():
        if k in sym and sym[k] > lim:
            raise SystemExit("ERROR: el tramo que acaba en %s se pasa de su hueco (%04X > %04X)" % (k, sym[k], lim))
    hooks = {}   # tramos de código original modificados
    used = {None: 0, 1: 0, 2: 0, 3: 0, 4: 0}
    for (bank, addr), v in sorted(out.items(), key=lambda kv: (kv[0][0] if kv[0][0] is not None else -1, kv[0][1])):
        f, o = locate(roms, bank, addr)
        if bank == 3 and 0x5FF0 <= addr <= 0x5FFF:
            raise SystemExit("ERROR: código del banco 3 sobre la tabla de sumas de control (%04X)" % addr)
        if is_free(bank, addr):
            if orig[f][o] != (0x00 if (bank == 1 or (bank == 2 and addr < 0x5000)) else 0xFF):
                raise SystemExit("ERROR: %s:%04X no está libre" % (bank, addr))
            used[None if (bank is None or addr >= 0x6000) else bank] += 1
        else:
            hooks.setdefault((bank, addr), (f, o, orig[f][o], v))
        roms[f][o] = v
    checksums(roms)
    os.makedirs(os.path.join(outdir, "gngb"), exist_ok=True)
    for n, d in roms.items():
        open(os.path.join(outdir, "gngb", n), "wb").write(d)
    open(os.path.join(outdir, "gng2p.lst"), "w", encoding="utf-8").write(lst)
    with open(os.path.join(outdir, "gng2p.sym"), "w") as f:
        for k, v in sorted(sym.items(), key=lambda kv: kv[1]):
            f.write("%-16s %04X\n" % (k, v))
    # informe de ganchos agrupados en tramos contiguos
    rep = []
    prev = None
    for (bank, addr) in sorted(hooks, key=lambda k: (k[0] if k[0] is not None else -1, k[1])):
        f, o, a, b = hooks[(bank, addr)]
        if prev and prev[0] == bank and prev[1] + prev[2] == addr:
            prev[2] += 1; prev[3].append(a); prev[4].append(b)
        else:
            prev = [bank, addr, 1, [a], [b]]; rep.append(prev)
    lines = ["Ganchos sobre código original (%d tramos):" % len(rep)]
    for bank, addr, n, a, b in rep:
        lines.append("  %s%04X  %-24s -> %s" % ("" if bank is None else "b%d:" % bank, addr,
                     " ".join("%02X" % x for x in a), " ".join("%02X" % x for x in b)))
    lines.append("ROM libre usada: fija %d/%d, banco2 %d, banco3 %d/%d, banco4 %d/%d" % (
        used[None], 0xFFF7 - 0xFF11 + 1, used[2], used[3], 0x5FEF - 0x5E02 + 1, used[4], 0x5FFF - 0x5E37 + 1))
    for n in ("gg3.bin", "gg4.bin", "gg5.bin"):
        lines.append("%s  CRC32 %08X  SHA1 %s" % (n, zlib.crc32(roms[n]) & 0xFFFFFFFF, hashlib.sha1(roms[n]).hexdigest()))
    rep_txt = "\n".join(lines)
    open(os.path.join(outdir, "ganchos.txt"), "w").write(rep_txt + "\n")
    if not quiet:
        print(rep_txt)
    return roms, sym


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--zip", default=os.environ.get("GNG_ZIP", os.path.join(HERE, "..", "..", "..", "gng.zip")))
    ap.add_argument("--src", default=os.path.join(HERE, "..", "src", "gng2p.asm"))
    ap.add_argument("--out", default=os.path.join(HERE, "..", "build"))
    a = ap.parse_args()
    build(a.zip, a.src, a.out)
