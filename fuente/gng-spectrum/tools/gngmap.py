"""Lectura del mapa de niveles de Ghosts'n Goblins desde las ROMs (set gngb).

Jerarquía (todas las direcciones en el espacio paginado $4000-$5FFF):
  MUNDO   banco 2 $4000-$40FF : rejilla de 'chunks' (1 byte = id de chunk)
  PTRBLK  banco 2 $4200+2*id  : puntero (big endian) a la tabla de bloques del chunk
  CHUNK   banco 0 $4000+id*64 : 8x8 bloques de 32x32 px, por columnas,
                                cada columna de abajo a arriba
  BLOQUE  banco 1 ptr+n*8     : 2x2 tiles de 16x16: 8 bytes
           [0]=code(fila inf,col izq) [1]=code(fila sup,col izq)
           [2]=code(inf,der)          [3]=code(sup,der)
           [4..7]=atributos en el mismo orden
  atributo: b0-2 color  b3 prioridad(delante de sprites)  b4 flipX  b5 flipY  b6-7 code bits 8-9
"""
import numpy as np
from gngmachine import load_regions

MAIN = load_regions()[0]


def bank(n):
    src = 0x4000 if n == 4 else 0x10000 + n * 0x2000
    return MAIN[src:src + 0x2000]


def world():
    return bytes(bank(2)[0:0x100])


def chunk_blocks(cid, main=MAIN):
    b0 = main[0x10000:0x12000]
    return b0[cid * 64:cid * 64 + 64]


def chunk_blockset(cid, main=MAIN):
    b2 = main[0x14000:0x16000]
    return b2[0x200 + cid * 2] << 8 | b2[0x201 + cid * 2]


def block_def(ptr, n, main=MAIN):
    b1 = main[0x12000:0x14000]
    o = ptr - 0x4000 + n * 8
    return b1[o:o + 8]


def chunk_tiles(cid, main=MAIN):
    """Devuelve matriz 16x16 de (code, attr) del chunk (fila 0 = arriba)."""
    out = [[None] * 16 for _ in range(16)]
    blocks = chunk_blocks(cid, main)
    ptr = chunk_blockset(cid, main)
    for i, bl in enumerate(blocks):
        bc, br = i // 8, i % 8          # columna de bloques, bloque desde abajo
        d = block_def(ptr, bl, main)
        col = bc * 2
        row = 14 - br * 2               # fila superior del bloque
        # [1],[0] -> col izq filas (row, row+1); [3],[2] -> col der
        out[row][col] = (d[1], d[5])
        out[row + 1][col] = (d[0], d[4])
        out[row][col + 1] = (d[3], d[7])
        out[row + 1][col + 1] = (d[2], d[6])
    return out


def render_tiles(grid, tiles, pal):
    h, w = len(grid), len(grid[0])
    img = np.zeros((h * 16, w * 16, 3), dtype=np.uint8)
    for r in range(h):
        for c in range(w):
            code, attr = grid[r][c]
            code += (attr & 0xC0) << 2
            t = tiles[code]
            if attr & 0x10:
                t = t[:, ::-1]
            if attr & 0x20:
                t = t[::-1, :]
            img[r * 16:r * 16 + 16, c * 16:c * 16 + 16] = pal[t + (attr & 7) * 8]
    return img


def render_chunk(cid, tiles, pal, main=MAIN):
    return render_tiles(chunk_tiles(cid, main), tiles, pal)


def fix_checksums(gg5):
    """Recalcula la tabla de sumas de los bancos 0-3 (gg5.bin $7FF0-$7FF9, big endian)
    que comprueba el test de arranque (banco 3 $55D1). gg5: bytearray de 32 KB."""
    for n in range(4):
        end = 0x1FF0 if n == 3 else 0x2000          # el banco 3 excluye la propia tabla
        s = sum(gg5[n * 0x2000:n * 0x2000 + end]) & 0xFFFF
        off = 0x7FF8 - 2 * n                        # banco0 $7FF8, 1 $7FF6, 2 $7FF4, 3 $7FF2
        gg5[off] = s >> 8
        gg5[off + 1] = s & 0xFF
    return gg5
