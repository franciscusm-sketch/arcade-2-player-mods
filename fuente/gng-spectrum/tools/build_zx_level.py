#!/usr/bin/env python3
"""Convierte el nivel 1 del arcade al formato del port de Spectrum.

Tubería (genérica, sirve también para mapas editados):
  1. Imagen del nivel con colores del arcade (franja visible y=64..239, 176 px)
     + lápidas (en el arcade son sprites) ajustadas a la rejilla de 16 px.
  2. Conversión de cada celda 8x8 a Spectrum (ink/paper/bright + bitmap).
  3. Corte en 'stiles' de 16x16 (4 chars + 4 atributos + 1 byte de flags),
     deduplicados.
  4. Bloques de 2x2 stiles (32x32) deduplicados y mapa de bloques 112x6.

Flags de stile:  b0-b4 altura del suelo (0 = no es suelo, 1..16 píxeles desde abajo)
                 b5 escalera   b6 sólido (pared + suelo, p.ej. lápida)   b7 agua/muerte

Salida (en zx/data/): stpix.bin, stattr.bin, sflags.bin, blocks.bin, levelmap.bin, level_info.asm
                      preview_spectrum.png, preview_arcade.png
Uso: python build_zx_level.py [--project nivel.json] salida_dir
"""
import json
import os
import pickle
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from gngmachine import load_regions, decode_all          # noqa: E402
from gngmap import world, chunk_tiles, MAIN               # noqa: E402

TOP = 64            # primera línea del nivel visible en Spectrum
ROWS16 = 11         # 176 px
TOMB_COL = 3
WALL_T = MAIN[0x43C0:0x44C0]      # banco 4 $43C0: tabla de paredes
LADDER_MIN, LADDER_MAX = 0x40, 0x7D   # el arcade reconoce escaleras por código (par izq., impar der.)
LADDER = {0x1E, 0x1F, 0x40, 0x41, 0x4E, 0x4F, 0x50, 0x51, 0x52, 0x53, 0x54, 0x55}
FLOOR_T = MAIN[0x42C0:0x43C0]      # banco 4 $42C0: altura de suelo por código de tile

ZX = []
for br in (0, 1):
    v = 0xFF if br else 0xD7
    for i in range(8):
        ZX.append(((i >> 1 & 1) * v, (i >> 2 & 1) * v, (i & 1) * v))
ZX = np.array(ZX, dtype=np.int32)   # índice = bright*8 + color (b0 azul b1 rojo b2 verde)


def zx_color_index(rgb):
    """Color Spectrum (0-15, b3 = bright) por tono/saturación/valor.

    Los colores del arcade son oscuros: los grises van a blanco, los marrones y
    naranjas a amarillo, y sólo lo muy oscuro a negro."""
    rgb = rgb.astype(np.float32) / 255.0
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    d = np.maximum(mx - mn, 1e-6)
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    # tono -> color Spectrum (b0 azul, b1 rojo, b2 verde)
    hue_col = np.select([h < 15, h < 75, h < 160, h < 200, h < 255, h < 320],
                        [2, 6, 4, 5, 1, 3], 2)
    col = np.where(sat < 0.25, 7, hue_col)
    col = np.where(mx < 0.20, 0, col)
    bright = (mx > 0.80).astype(np.int32)
    return np.where(col == 0, 0, col + bright * 8)


def convert_cell(cell):
    """cell: (8,8,3) RGB -> (bitmap 8 bytes, attr).

    Si la celda tiene negro: paper negro, ink = color no negro más frecuente y
    todos los píxeles no negros a 1 (se conserva la silueta).
    Si no tiene negro: los dos colores más frecuentes, píxel al más cercano."""
    idx = zx_color_index(cell)
    col = idx & 7
    bright = idx >= 8
    nonblack = col != 0
    br = 1 if nonblack.any() and bright[nonblack].mean() >= 0.5 else 0
    counts = np.bincount(col.ravel(), minlength=8)
    if counts[0] == 64:
        return bytes(8), 0
    nb = [c for c in np.argsort(-counts) if counts[c] > 0 and c != 0]
    if counts[0] > 0:
        ink, paper = nb[0], 0
        bits = nonblack
    elif len(nb) == 1:
        ink, paper = nb[0], 0
        bits = nonblack
    else:
        ink, paper = nb[0], nb[1]
        # el más claro como ink para que los sprites (ink) contrasten mejor
        ci = ZX[br * 8 + ink]
        cp = ZX[br * 8 + paper]
        rgb = cell.astype(np.int32)
        bits = ((rgb - ci) ** 2).sum(-1) <= ((rgb - cp) ** 2).sum(-1)
    bm = bytes(int("".join("1" if v else "0" for v in row), 2) for row in bits)
    attr = (br << 6) | (int(paper) << 3) | int(ink)
    return bm, attr


def arcade_level(main=MAIN, chunks=None):
    """Devuelve (imagen RGB 256 x W, rejilla de tiles [(code,attr)] 16 x W/16)."""
    _, c, t, s = load_regions()
    chars, tiles, spr = decode_all(c, t, s)
    pal = np.load(os.path.join(HERE, "analisis", "pal_stage1.npy"))
    if chunks is None:
        chunks = list(world()[0:14])
    grid = [[None] * (16 * len(chunks)) for _ in range(16)]
    for ci, cid in enumerate(chunks):
        g = chunk_tiles(cid, main)
        for r in range(16):
            for cc in range(16):
                grid[r][ci * 16 + cc] = g[r][cc]
    W = 16 * len(grid[0])
    img = np.zeros((256, W, 3), dtype=np.uint8)
    for r in range(16):
        for cc in range(len(grid[0])):
            code, attr = grid[r][cc]
            full = code + ((attr & 0xC0) << 2)
            tl = tiles[full]
            if attr & 0x10:
                tl = tl[:, ::-1]
            if attr & 0x20:
                tl = tl[::-1, :]
            img[r * 16:r * 16 + 16, cc * 16:cc * 16 + 16] = pal[tl + (attr & 7) * 8]
    return img, grid, spr, pal


def derive_coll(full):
    """Colisión que el arcade da a un código de tile (misma codificación que el editor):
    b0-4 altura de suelo, b5 escalera, b6 lado derecho, b7 pared."""
    c = 0
    if full < 256:
        if FLOOR_T[full]:
            c |= min(16, FLOOR_T[full] + 1)
        if WALL_T[full]:
            c |= 0x80
    if LADDER_MIN <= full <= LADDER_MAX:
        c |= 0x20 | (0x40 if full & 1 else 0)
    return c


def rom_objects(main=MAIN):
    """Listas de objetos del nivel 1 (banco 2 $4B00: +0 enemigos, +2 fijos)."""
    b2 = main[0x14000:0x16000]
    rd = lambda a: b2[a - 0x4000] << 8 | b2[a - 0x4000 + 1]
    objs = []
    for lst, ptr in (("A", rd(0x4B02)), ("B", rd(0x4B00))):
        o = ptr - 0x4000
        for i in range(b2[o]):
            e = b2[o + 1 + i * 6:o + 7 + i * 6]
            objs.append({"list": lst, "type": e[0], "sub": e[1], "x": e[2] << 8 | e[3], "y": e[4] << 8 | e[5]})
    objs += [{"k": "zomb", "list": "Z", "x": 0, "y": 62, "w": 1700},
             {"k": "chk", "list": "S", "x": 1792, "y": 62},
             {"k": "goal", "list": "S", "x": 3440, "y": 62}]
    return objs


def rom_palette(idx, main=MAIN):
    """Paleta de fondo n (banco 3 $4000 + n*$80) como array 64x3."""
    b3 = main[0x16000:0x18000]
    p = np.zeros((64, 3), dtype=np.uint8)
    for i in range(64):
        e, b = b3[idx * 0x80 + i], b3[idx * 0x80 + 0x40 + i]
        p[i] = ((e >> 4) * 17, (e & 15) * 17, (b >> 4) * 17)
    return p


def load_level(project=None, level=None):
    """Devuelve (code[16][W], attr[16][W], coll[16][W], objetos, paleta, info).
    Sin proyecto: el nivel 1 de la ROM. Con proyecto: el JSON del editor
    (formato de un nivel o del mundo completo; en este caso la franja horizontal
    del nivel elegido, en la fila de chunks donde empieza)."""
    pal1 = np.load(os.path.join(HERE, "analisis", "pal_stage1.npy"))
    info = {"start_x": 96, "start_y": 64}
    if project:
        import base64
        j = json.load(open(project, encoding="utf-8"))
        if j.get("format") == "gng-world":
            lv = j.get("zx_level", 0) if level is None else level
            w, h = j["width"], j["height"]
            code = np.frombuffer(base64.b64decode(j["code"]), dtype="<u2").reshape(h, w)
            attr = np.frombuffer(base64.b64decode(j["attr"]), dtype=np.uint8).reshape(h, w)
            coll = np.frombuffer(base64.b64decode(j["coll"]), dtype=np.uint8).reshape(h, w)
            L = j["levels"][lv]
            objs = [o for o in j["objs"] if o.get("lv", 0) == lv]
            st = next((o for o in objs if o.get("k") == "start"), None)
            R = (st["y"] >> 8) if st else min(r for c, r in L["cells"])
            cols = sorted(c for c, r in L["cells"] if r == R)
            # tramo contiguo que contiene el inicio
            c_st = (st["x"] >> 8) if st else cols[0]
            c0 = c1 = c_st
            while c0 - 1 in cols:
                c0 -= 1
            while c1 + 1 in cols:
                c1 += 1
            rows = j["rows"]
            y0 = (rows - 1 - R) * 16
            sl = (slice(y0, y0 + 16), slice(c0 * 16, (c1 + 1) * 16))
            out = []
            for o in objs:
                if o.get("list") in ("A", "B", "S", "Z") and (o["y"] >> 8) == R or o.get("list") == "Z":
                    q = dict(o)
                    q["x"] = o["x"] - c0 * 256
                    q["y"] = o["y"] - R * 256
                    out.append(q)
            pal = pal1 if (lv == 0 and L["pal"] == 0) else rom_palette(L["pal"])
            if st:
                info = {"start_x": st["x"] - c0 * 256, "start_y": st["y"] - R * 256}
            return code[sl], attr[sl], coll[sl], out, pal, info
        w, h = j["width"], j["height"]
        code = np.frombuffer(base64.b64decode(j["code"]), dtype="<u2").reshape(h, w)
        attr = np.frombuffer(base64.b64decode(j["attr"]), dtype=np.uint8).reshape(h, w)
        coll = np.frombuffer(base64.b64decode(j["coll"]), dtype=np.uint8).reshape(h, w)
        return code, attr, coll, j["objs"], pal1, info
    chunks = list(world()[0:14])
    W = 16 * len(chunks)
    code = np.zeros((16, W), dtype=np.uint16)
    attr = np.zeros((16, W), dtype=np.uint8)
    for ci, cid in enumerate(chunks):
        g = chunk_tiles(cid)
        for r in range(16):
            for cc in range(16):
                c, a = g[r][cc]
                code[r, ci * 16 + cc] = c | ((a & 0xC0) << 2)
                attr[r, ci * 16 + cc] = a & 0x3F
    coll = np.vectorize(derive_coll, otypes=[np.uint8])(code)
    return code, attr, coll, rom_objects(), pal1, info


def main():
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--project", help="proyecto JSON del editor (si no, el nivel 1 de la ROM)")
    ap.add_argument("--level", type=int, help="nivel del proyecto (0-6; por defecto el que se exportó)")
    args = ap.parse_args()
    out = args.out
    os.makedirs(out, exist_ok=True)
    _, c, t, s = load_regions()
    chars, tiles, spr = decode_all(c, t, s)
    code, attr, coll, objs, pal, info = load_level(args.project, args.level)
    W = code.shape[1] * 16
    ncols16 = code.shape[1]
    img = np.zeros((256, W, 3), dtype=np.uint8)
    for r in range(16):
        for cc in range(ncols16):
            a = int(attr[r, cc])
            tl = tiles[int(code[r, cc])]
            if a & 0x10:
                tl = tl[:, ::-1]
            if a & 0x20:
                tl = tl[::-1, :]
            img[r * 16:r * 16 + 16, cc * 16:cc * 16 + 16] = pal[tl + (a & 7) * 8]
    # flags del Spectrum: b0-4 suelo, b5 escalera, b6 sólido (pared o lápida)
    flags = np.zeros((16, ncols16), dtype=np.uint8)
    for r in range(16):
        for cc in range(ncols16):
            v = int(coll[r, cc])
            f = v & 0x1F
            if v & 0x20:
                f |= 0x20
            if v & 0x80:
                f |= 0x40
            flags[r, cc] = f
    # lápidas (objetos tipo 01, subtipo 0-2 de la lista fija): se pegan al fondo en la rejilla de 16 px
    for o in objs:
        if o.get("list") != "A" or o.get("type") != 1 or o.get("sub", 9) > 2:
            continue
        base = (0x172, 0x174, 0x176)[o["sub"]]
        gx = int(round((o["x"] - 12) / 16.0)) * 16
        gy = int(round((272 - o["y"] - 32) / 16.0)) * 16
        if not (0 <= gx <= W - 32 and 0 <= gy <= 256 - 32):
            continue
        m = np.full((32, 32), 15, dtype=np.uint8)
        m[0:16, 0:16] = spr[base]
        m[0:16, 16:32] = spr[base + 1]
        m[16:32, 0:16] = spr[base + 8]
        m[16:32, 16:32] = spr[base + 9]
        rgb = pal[0x40 + TOMB_COL * 16 + m]  # color de sprite observado en el arcade
        reg = img[gy:gy + 32, gx:gx + 32]
        reg[m != 15] = rgb[m != 15]
        for dy in (0, 1):
            for dx in (0, 1):
                flags[gy // 16 + dy, gx // 16 + dx] |= 0x40
    # objetos propios del Spectrum
    zones = [(max(0, int(o["x"])), min(W - 1, int(o["x"] + o.get("w", 64)))) for o in objs if o.get("k") == "zomb"]
    chk = next((int(o["x"]) for o in objs if o.get("k") == "chk" and 0 < o["x"] < W), 1792 if W > 1900 else W // 2)
    goal = next((int(o["x"]) for o in objs if o.get("k") == "goal" and 0 < o["x"] < W), W - 144)
    sx = max(16, min(W - 16, int(info["start_x"])))
    sy = max(8, min(170, (272 - int(info["start_y"])) - 64 - 40))  # cae desde 40 px por encima
    with open(os.path.join(out, "level_objs.asm"), "w") as f:
        f.write("; generado por tools/build_zx_level.py (objetos del nivel para el Spectrum)\n")
        f.write("CHECK_X     EQU %d\nGOAL_X      EQU %d\n" % (chk, goal))
        f.write("START_X     EQU %d\nSTART_Y     EQU %d\n" % (sx, sy))
        f.write("ZONES:      DB %d             ; zonas donde salen zombis (x1, x2)\n" % len(zones))
        for x1, x2 in zones:
            f.write("            DW %d,%d\n" % (x1, x2))
    Image.fromarray(img[TOP:TOP + 176]).save(os.path.join(out, "preview_arcade.png"))

    # ---- conversión a Spectrum por celdas 8x8 de la franja visible
    band = img[TOP:TOP + 176]
    H8, W8 = 176 // 8, W // 8
    cells = {}
    zx_img = np.zeros_like(band)
    cell_bm = [[None] * W8 for _ in range(H8)]
    for r in range(H8):
        for c in range(W8):
            bm, at = convert_cell(band[r * 8:r * 8 + 8, c * 8:c * 8 + 8])
            cell_bm[r][c] = (bm, at)
            br = (at >> 6) & 1
            ink = ZX[br * 8 + (at & 7)]
            pap = ZX[br * 8 + ((at >> 3) & 7)] if (at >> 3) & 7 else np.array([0, 0, 0])
            for y in range(8):
                for x in range(8):
                    zx_img[r * 8 + y, c * 8 + x] = ink if bm[y] >> (7 - x) & 1 else pap
    Image.fromarray(zx_img).save(os.path.join(out, "preview_spectrum.png"))

    # ---- stiles 16x16 (+fila 12 vacía para completar el último bloque)
    stiles = []
    sidx = {}
    smap = np.zeros((ROWS16 + 1, ncols16), dtype=np.int32)
    empty = (bytes(32), bytes(4), 0)
    sidx[empty] = 0
    stiles.append(empty)
    for r in range(ROWS16):
        for c in range(ncols16):
            pix = b""
            at = b""
            for (dy, dx) in ((0, 0), (0, 1), (1, 0), (1, 1)):
                bm, a = cell_bm[r * 2 + dy][c * 2 + dx]
                pix += bm
                at += bytes([a])
            key = (pix, at, int(flags[r + TOP // 16, c]))
            if key not in sidx:
                sidx[key] = len(stiles)
                stiles.append(key)
            smap[r, c] = sidx[key]
    # ---- bloques 2x2 stiles
    blocks = []
    bidx = {}
    nbr = (ROWS16 + 1) // 2
    nbc = ncols16 // 2
    bmap = np.zeros((nbr, nbc), dtype=np.int32)
    for br in range(nbr):
        for bc in range(nbc):
            key = (smap[br * 2, bc * 2], smap[br * 2, bc * 2 + 1],
                   smap[br * 2 + 1, bc * 2], smap[br * 2 + 1, bc * 2 + 1])
            if key not in bidx:
                bidx[key] = len(blocks)
                blocks.append(key)
            bmap[br, bc] = bidx[key]
    print("stiles:", len(stiles), "bloques:", len(blocks), "mapa:", nbc, "x", nbr)
    assert len(stiles) <= 256 and len(blocks) <= 256
    # ---- binarios
    # stiles: 32 bytes de píxeles (TL,TR,BL,BR x 8) + 4 atributos = 36 bytes
    # stpix.bin: 32 bytes por stile (chars TL,TR,BL,BR x 8 filas); stattr.bin: 4 atributos
    with open(os.path.join(out, "stpix.bin"), "wb") as f:
        for pix, at, fl in stiles:
            f.write(pix)
    with open(os.path.join(out, "stattr.bin"), "wb") as f:
        for pix, at, fl in stiles:
            f.write(at)
    open(os.path.join(out, "sflags.bin"), "wb").write(bytes(s[2] for s in stiles))
    with open(os.path.join(out, "blocks.bin"), "wb") as f:
        for b in blocks:
            f.write(bytes(b))
    # mapa por columnas: para cada columna de bloques, 6 bytes (de arriba a abajo)
    with open(os.path.join(out, "levelmap.bin"), "wb") as f:
        for bc in range(nbc):
            f.write(bytes(int(bmap[br, bc]) for br in range(nbr)))
    with open(os.path.join(out, "level_info.asm"), "w") as f:
        f.write("; generado por tools/build_zx_level.py\n")
        f.write("N_STILES    EQU %d\nN_BLOCKS    EQU %d\nMAP_COLS    EQU %d\nMAP_ROWS    EQU %d\n"
                % (len(stiles), len(blocks), nbc, nbr))
        f.write("LEVEL_W     EQU %d\n" % W)
    json.dump({"stiles": len(stiles), "blocks": len(blocks), "cols": nbc, "rows": nbr},
              open(os.path.join(out, "level_info.json"), "w"))


if __name__ == "__main__":
    main()
