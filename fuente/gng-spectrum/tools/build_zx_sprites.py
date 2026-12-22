#!/usr/bin/env python3
"""Convierte sprites del arcade a sprites enmascarados de Spectrum (1 bit + máscara).

Cada frame: caja de 32x32 recortada:
   byte yoff   (filas vacías arriba que se omiten)
   byte h      (filas guardadas)
   byte lb     (bytes vacíos a la izquierda, 0-3)
   byte nb     (bytes de ancho guardados, 1-4)
   h x nb x 2 bytes (máscara, dato) por byte de ancho
máscara: 1 = píxel del sprite (se borra el fondo: pantalla AND NOT máscara)
dato:    1 = tinta (OR)
Se generan también los frames espejados (índice + N_FRAMES) para no tener que
invertir bits en tiempo de ejecución.
Los frames se definen como metasprite 2x2 (base, base+1, base+8, base+9) o
1x2 horizontal (base, base+1) para objetos de 16 px de alto.

Salida: sprites.bin, sprites.asm (tabla de punteros con EQU por nombre),
        preview_sprites.png
"""
import os
import pickle
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from gngmachine import load_regions, decode_all   # noqa: E402

# nombre, código base, forma ('2x2' o '2x1'), grupo de color (None = el observado)
FRAMES = [
    ("A_STAND", 0x010, "2x2"), ("A_WALK0", 0x000, "2x2"), ("A_WALK1", 0x002, "2x2"),
    ("A_WALK2", 0x004, "2x2"), ("A_WALK3", 0x006, "2x2"), ("A_JUMP", 0x014, "2x2"),
    ("A_JUMPF", 0x012, "2x2"), ("A_CROUCH", 0x016, "2x2"), ("A_THROW0", 0x020, "2x2"),
    ("A_THROW1", 0x022, "2x2"), ("A_CTHROW0", 0x024, "2x2"), ("A_CTHROW1", 0x026, "2x2"),
    ("A_CLIMB", 0x036, "2x2"),
    ("N_STAND", 0x110, "2x2"), ("N_WALK0", 0x100, "2x2"), ("N_WALK1", 0x102, "2x2"),
    ("N_WALK2", 0x104, "2x2"), ("N_WALK3", 0x106, "2x2"), ("N_JUMP", 0x114, "2x2"),
    ("N_JUMPF", 0x112, "2x2"), ("N_CROUCH", 0x116, "2x2"), ("N_THROW0", 0x120, "2x2"),
    ("N_THROW1", 0x122, "2x2"), ("N_CTHROW0", 0x124, "2x2"), ("N_CTHROW1", 0x126, "2x2"),
    ("N_CLIMB", 0x136, "2x2"),
    ("SKEL0", 0x140, "2x2"), ("SKEL1", 0x144, "2x2"),
    ("LANCE", 0x054, "2x1"),
    ("ZOMB0", 0x0B0, "2x2"), ("ZOMB1", 0x0B2, "2x2"), ("ZOMB2", 0x0B4, "2x2"),
    ("ZRISE", 0x0B6, "2x2"),
    ("PUFF0", 0x1C0, "2x2"), ("PUFF1", 0x1C2, "2x2"), ("PUFF2", 0x1C4, "2x2"),
]


def compose(spr, base, shape):
    if shape == "2x2":
        m = np.full((32, 32), 15, dtype=np.uint8)
        m[0:16, 0:16] = spr[base]
        m[0:16, 16:32] = spr[base + 1]
        m[16:32, 0:16] = spr[base + 8]
        m[16:32, 16:32] = spr[base + 9]
    else:
        m = np.full((16, 32), 15, dtype=np.uint8)
        m[:, 0:16] = spr[base]
        m[:, 16:32] = spr[base + 1]
    return m


def to_zx(m, rgb):
    opaque = m != 15
    lum = rgb.max(-1) / 255.0
    thr = max(0.45, float(np.percentile(lum[opaque], 35))) if opaque.any() else 0.5
    data = opaque & (lum > thr)
    # máscara con borde de 1 px (contorno negro) para que se lea sobre el fondo
    o = opaque.copy()
    o[1:, :] |= opaque[:-1, :]
    o[:-1, :] |= opaque[1:, :]
    o[:, 1:] |= opaque[:, :-1]
    o[:, :-1] |= opaque[:, 1:]
    return o, data


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    _, c, t, s = load_regions()
    spr = decode_all(c, t, s)[2]
    pal = np.load(os.path.join(HERE, "analisis", "pal_stage1.npy"))
    seen = pickle.load(open(os.path.join(HERE, "analisis", "sprites_seen.pkl"), "rb"))
    colof = {}
    for (code, col), n in sorted(seen.items(), key=lambda kv: -kv[1]):
        colof.setdefault(code, col)
    blob = bytearray()
    offs = []
    prev = []
    for flip in (False, True):
     for name, base, shape in FRAMES:
        m = compose(spr, base, shape)
        col = colof.get(base, colof.get(base + 8, 0))
        rgb = pal[0x40 + col * 16 + m]
        mask, data = to_zx(m, rgb)
        if flip:
            mask, data, m = mask[:, ::-1], data[:, ::-1], m[:, ::-1]
        rows = [r for r in range(m.shape[0]) if mask[r].any()]
        y0 = rows[0] if rows else 0
        y1 = rows[-1] + 1 if rows else 1
        cols = [x for x in range(32) if mask[:, x].any()]
        lb = (cols[0] // 8) if cols else 0
        rb = (cols[-1] // 8) if cols else 0
        nb = rb - lb + 1
        offs.append((name + ("_F" if flip else ""), len(blob)))
        blob += bytes([y0, y1 - y0, lb, nb])
        for r in range(y0, y1):
            for bx in range(lb, rb + 1):
                mb = 0
                db = 0
                for k in range(8):
                    x = bx * 8 + k
                    if mask[r, x]:
                        mb |= 0x80 >> k
                    if data[r, x]:
                        db |= 0x80 >> k
                blob += bytes([mb, db])
        pv = np.zeros((32, 32, 3), dtype=np.uint8) + 40
        h = m.shape[0]
        pv[:h][mask] = 0
        pv[:h][data] = 255
        if not flip:
            prev.append(pv)
    open(os.path.join(out, "sprites.bin"), "wb").write(blob)
    with open(os.path.join(out, "sprites.asm"), "w") as f:
        f.write("; generado por tools/build_zx_sprites.py\n")
        f.write("; formato: yoff, h, lb, nb, h*nb*(m,d)\n")
        for i, (name, _, _) in enumerate(FRAMES):
            f.write("F_%-10s EQU %d\n" % (name, i))
        f.write("N_FRAMES     EQU %d\n" % len(FRAMES))
        f.write("SPRITE_TABLE:\n")
        for name, o in offs:
            f.write("        DW SPRITES+%d   ; %s\n" % (o, name))
        f.write("SPRITES:\n        INCBIN \"sprites.bin\"\n")
    cols = 10
    rows = (len(prev) + cols - 1) // cols
    sheet = np.zeros((rows * 36, cols * 36, 3), dtype=np.uint8)
    for i, p in enumerate(prev):
        sheet[(i // cols) * 36:(i // cols) * 36 + 32, (i % cols) * 36:(i % cols) * 36 + 32] = p
    Image.fromarray(sheet).resize((cols * 36 * 3, rows * 36 * 3), Image.NEAREST).save(
        os.path.join(out, "preview_sprites.png"))
    print("frames:", len(FRAMES), "bytes:", len(blob))


if __name__ == "__main__":
    main()
