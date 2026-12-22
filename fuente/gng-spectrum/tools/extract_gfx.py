#!/usr/bin/env python3
"""Extrae los gráficos del arcade a PNG (paleta del nivel 1 capturada del emulador).

  assets/sprites_todos.png      1024 sprites 16x16 (rejilla 32x32, código = fila*32+col)
  assets/sprites_nivel1.png     sólo los sprites vistos en el nivel 1, con su color
  assets/tiles_todos.png        1024 tiles 16x16 de fondo (color 0..7 según uso en nivel 1)
  assets/chars.png              1024 caracteres 8x8 (texto/HUD)
  assets/paleta_nivel1.png      las 256 entradas de paleta
"""
import os, sys, pickle
import numpy as np
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from gngmachine import load_regions, decode_all
from gngmap import world, chunk_tiles

def main(out, palf, seenf):
    os.makedirs(out, exist_ok=True)
    _, c, t, s = load_regions()
    chars, tiles, spr = decode_all(c, t, s)
    pal = np.load(palf)
    seen = pickle.load(open(seenf, 'rb')) if seenf and os.path.exists(seenf) else {}
    sc = {}
    for (code, col), n in seen.items():
        if n > sc.get(code, (0, -1))[0] if False else True:
            sc.setdefault(code, col)
    # sprites
    S = 2
    img = Image.new('RGB', (32 * 18 * S, 32 * 18 * S), (40, 0, 40))
    for i in range(1024):
        g = spr[i]
        col = sc.get(i, 0)
        rgb = pal[0x40 + col * 16 + g]
        rgb[g == 15] = (40, 0, 40) if i not in sc else (0, 60, 60)
        im = Image.fromarray(rgb.astype(np.uint8)).resize((16 * S, 16 * S), Image.NEAREST)
        img.paste(im, ((i % 32) * 18 * S, (i // 32) * 18 * S))
    img.save(os.path.join(out, 'sprites_todos.png'))
    # sprites del nivel 1
    codes = sorted(sc)
    n = len(codes); cols = 16; rows = (n + cols - 1) // cols
    S = 3
    img = Image.new('RGB', (cols * 20 * S, rows * 26 * S), (0, 0, 0))
    d = ImageDraw.Draw(img)
    for k, i in enumerate(codes):
        g = spr[i]; rgb = pal[0x40 + sc[i] * 16 + g]; rgb[g == 15] = (30, 30, 60)
        im = Image.fromarray(rgb.astype(np.uint8)).resize((16 * S, 16 * S), Image.NEAREST)
        x, y = (k % cols) * 20 * S, (k // cols) * 26 * S
        img.paste(im, (x, y)); d.text((x, y + 16 * S + 2), '%03X' % i, fill=(255, 255, 0))
    img.save(os.path.join(out, 'sprites_nivel1.png'))
    # tiles: color por uso en nivel 1
    tcol = {}
    for cid in world()[0:14]:
        for row in chunk_tiles(cid):
            for code, attr in row:
                tcol.setdefault(code + ((attr & 0xC0) << 2), attr & 7)
    S = 2
    img = Image.new('RGB', (32 * 17 * S, 32 * 17 * S), (60, 0, 60))
    for i in range(1024):
        rgb = pal[tiles[i] + tcol.get(i, 0) * 8]
        im = Image.fromarray(rgb.astype(np.uint8)).resize((16 * S, 16 * S), Image.NEAREST)
        img.paste(im, ((i % 32) * 17 * S, (i // 32) * 17 * S))
    img.save(os.path.join(out, 'tiles_todos.png'))
    # chars
    img = Image.new('RGB', (32 * 9 * 2, 32 * 9 * 2), (60, 0, 60))
    for i in range(1024):
        rgb = pal[0x80 + chars[i]]
        im = Image.fromarray(rgb.astype(np.uint8)).resize((16, 16), Image.NEAREST)
        img.paste(im, ((i % 32) * 18, (i // 32) * 18))
    img.save(os.path.join(out, 'chars.png'))
    p = pal.reshape(16, 16, 3).astype(np.uint8)
    Image.fromarray(p).resize((256, 256), Image.NEAREST).save(os.path.join(out, 'paleta_nivel1.png'))

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else None)


def metasprite(spr, base):
    """Compone 32x32 a partir de base, base+1 (arriba) y base+8, base+9 (abajo)."""
    m = np.full((32, 32), 15, dtype=np.uint8)
    m[0:16, 0:16] = spr[base]
    m[0:16, 16:32] = spr[base + 1]
    m[16:32, 0:16] = spr[base + 8]
    m[16:32, 16:32] = spr[base + 9]
    return m


def meta_sheet(out, palf, seenf):
    _, c, t, s = load_regions()
    spr = decode_all(c, t, s)[2]
    pal = np.load(palf)
    seen = pickle.load(open(seenf, 'rb'))
    sc = {}
    for (code, col), n in seen.items():
        sc.setdefault(code, col)
    bases = [b for b in range(0, 1024 - 9) if b % 16 < 8 and b % 2 == 0]
    S = 2
    cols = 16
    img = Image.new('RGB', (cols * 36 * S, (len(bases) // cols + 1) * 44 * S), (0, 0, 0))
    d = ImageDraw.Draw(img)
    for k, b in enumerate(bases):
        m = metasprite(spr, b)
        col = sc.get(b, sc.get(b + 8, 0))
        rgb = pal[0x40 + col * 16 + m]
        rgb[m == 15] = (25, 25, 50)
        im = Image.fromarray(rgb.astype(np.uint8)).resize((32 * S, 32 * S), Image.NEAREST)
        x, y = (k % cols) * 36 * S, (k // cols) * 44 * S
        img.paste(im, (x, y))
        d.text((x, y + 32 * S + 1), '%03X' % b, fill=(255, 255, 0) if b in sc else (120, 120, 120))
    img.save(os.path.join(out, 'metasprites_32x32.png'))
