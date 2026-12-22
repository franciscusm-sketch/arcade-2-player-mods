#!/usr/bin/env python3
"""Renderiza el mundo completo del arcade (32 x 11 chunks) con la paleta de cada nivel.

    python tools/extract_world.py assets/mundo_completo.png

La fila 0 del mundo es la de abajo. Cada celda lleva su posición y el id de chunk.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from gngmachine import load_regions, decode_all   # noqa: E402
from gngmap import render_chunk, MAIN             # noqa: E402
from build_zx_level import rom_palette            # noqa: E402

# (col0, col1, fila0, fila1, paleta) de cada nivel (ver editor/gng_editor.html, LEVELS)
LEVELS = [(0, 13, 0, 1, 0), (14, 28, 0, 1, 0), (0, 13, 2, 3, 2), (6, 12, 4, 5, 3),
          (13, 25, 2, 2, 2), (26, 30, 2, 7, 3), (29, 31, 8, 10, 12), (31, 31, 10, 10, 13)]


def main(out):
    _, c, t, s = load_regions()
    tiles = decode_all(c, t, s)[1]
    b2 = MAIN[0x14000:0x16000]
    pals = {}
    img = np.zeros((11 * 256, 32 * 256, 3), np.uint8)
    for r in range(11):
        for col in range(32):
            cid = b2[r * 32 + col]
            if cid == 0x67 or cid >= 128:
                continue
            pi = 0
            for c0, c1, r0, r1, p in LEVELS:
                if c0 <= col <= c1 and r0 <= r <= r1:
                    pi = p
            if pi not in pals:
                pals[pi] = rom_palette(pi)
            img[(10 - r) * 256:(11 - r) * 256, col * 256:(col + 1) * 256] = render_chunk(cid, tiles, pals[pi])
    im = Image.fromarray(img)
    d = ImageDraw.Draw(im)
    for r in range(11):
        for col in range(32):
            d.text((col * 256 + 4, (10 - r) * 256 + 4), "%d,%d $%02X" % (col, r, b2[r * 32 + col]), fill=(255, 255, 0))
    im.save(out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "assets/mundo_completo.png")
