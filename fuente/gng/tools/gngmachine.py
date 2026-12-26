"""Máquina Ghosts'n Goblins (set 'gngb') emulada en Python para análisis.

Basado en el driver MAME src/mame/capcom/gng.cpp:
  0000-1DFF RAM de trabajo        1E00-1FFF RAM de sprites (copiada por DMA)
  2000-27FF vídeo FG (chars 8x8)  2800-2FFF vídeo BG (tiles 16x16)
  3000-3004 entradas              3800/3900 paleta (ext / base)
  3A00 latch de sonido            3B08-3B0B scroll BG X/Y
  3C00 disparo DMA de sprites     3D00-3D07 latch (flip, reset audio, contadores)
  3E00 banco                       4000-5FFF ROM paginada  6000-FFFF ROM fija
La CPU de sonido (Z80) no se emula: sólo se registran los códigos enviados.
"""
import os
import numpy as np

from m6809 import M6809

HERE = os.path.dirname(os.path.abspath(__file__))
# Las ROMs se leen de GNG_ROMDIR (ficheros sueltos, p.ej. un gg5.bin modificado) y,
# si no están ahí, del romset GNG_ZIP (por defecto ../../../gng.zip: la carpeta del juego, encima de fuente)
ROMDIR = os.environ.get("GNG_ROMDIR", os.path.join(HERE, "..", "rom"))
ROMZIP = os.environ.get("GNG_ZIP", os.path.join(HERE, "..", "..", "..", "gng.zip"))
ANALISIS = os.path.join(HERE, "analisis")

CYCLES_PER_FRAME = 1500000 // 60   # 6809 a 1.5 MHz (12 MHz / 2 / 4)


def rom(name):
    p = os.path.join(ROMDIR, name)
    if os.path.exists(p):
        return open(p, "rb").read()
    import zipfile
    with zipfile.ZipFile(ROMZIP) as z:
        return z.read(name)


def load_regions():
    main = bytearray(0x18000)
    main[0x04000:0x08000] = rom("gg4.bin")
    main[0x08000:0x10000] = rom("gg3.bin")
    main[0x10000:0x18000] = rom("gg5.bin")
    chars = rom("gg1.bin")
    tiles = b"".join(rom(n) for n in ["gg11.bin", "gg10.bin", "gg9.bin", "gg8.bin", "gg7.bin", "gg6.bin"])
    spr = bytearray(b"\xff" * 0x20000)
    for off, n in [(0x00000, "gg17.bin"), (0x04000, "gg16.bin"), (0x08000, "gg15.bin"),
                   (0x10000, "gg14.bin"), (0x14000, "gg13.bin"), (0x18000, "gg12.bin")]:
        spr[off:off + 0x4000] = rom(n)
    return main, chars, tiles, bytes(spr)


def _bit(data, off):
    return (data[off >> 3] >> (7 - (off & 7))) & 1


def decode_gfx(data, w, h, planes, xoffs, yoffs, inc, n=None):
    """Decodificador genérico estilo gfx_layout de MAME -> array (n, h, w) de pens."""
    if n is None:
        n = len(data) * 8 // inc
    bits = np.unpackbits(np.frombuffer(bytes(data), dtype=np.uint8))
    out = np.zeros((n, h, w), dtype=np.uint8)
    base = np.arange(n) * inc
    np_ = len(planes)
    for y in range(h):
        for x in range(w):
            v = np.zeros(n, dtype=np.uint8)
            for p, po in enumerate(planes):
                v = (v << 1) | bits[base + po + xoffs[x] + yoffs[y]]
            out[:, y, x] = v
    return out


def decode_all(chars, tiles, spr):
    c = decode_gfx(chars, 8, 8, [4, 0], [0, 1, 2, 3, 8, 9, 10, 11],
                   [i * 16 for i in range(8)], 16 * 8)
    t3 = len(tiles) * 8 // 3
    t = decode_gfx(tiles, 16, 16, [2 * t3, t3, 0],
                   list(range(8)) + [128 + i for i in range(8)],
                   [i * 8 for i in range(16)], 32 * 8, n=1024)
    s2 = len(spr) * 8 // 2
    s = decode_gfx(spr, 16, 16, [s2 + 4, s2 + 0, 4, 0],
                   [0, 1, 2, 3, 8, 9, 10, 11, 256, 257, 258, 259, 264, 265, 266, 267],
                   [i * 16 for i in range(16)], 64 * 8, n=1024)
    return c, t, s


class GnG:
    def __init__(self):
        self.region, chars, tiles, spr = load_regions()
        self.mem = bytearray(0x10000)
        self.mem[0x6000:0x10000] = self.region[0x6000:0x10000]
        self.bank = 0
        self.set_bank(0)
        self.pal_base = bytearray(256)   # 3900
        self.pal_ext = bytearray(256)    # 3800
        self.scrollx = [0, 0]
        self.scrolly = [0, 0]
        self.spritebuf = bytearray(0x200)
        self.inputs = [0xFF, 0xFF, 0xFF, 0xDF, 0xFB]   # SYSTEM P1 P2 DSW1 DSW2 (demo sounds on)
        self.inputs[3] = 0xDF
        self.inputs[4] = 0xFB   # 3 vidas, upright, bonus 20K/70K, normal
        self.sound_log = []
        self.latch = [0] * 8
        self.frame = 0
        self.write_hooks = {}      # addr -> f(addr, val, pc)
        self.cpu = M6809(self.read, self.write)
        self.cpu.irq_ack = self._irq_ack
        self.cpu.reset()
        self._gfx = None

    # ------------------------------------------------------------ memoria
    def set_bank(self, n):
        self.bank = n
        if n == 4:
            src = 0x4000
        else:
            src = 0x10000 + (n & 3) * 0x2000
        self.mem[0x4000:0x6000] = self.region[src:src + 0x2000]

    def read(self, a):
        if 0x3000 <= a < 0x3800:
            if a <= 0x3004:
                return self.inputs[a - 0x3000]
            return 0xFF
        return self.mem[a]

    def write(self, a, v):
        if a < 0x3000:
            self.mem[a] = v
            if self.write_hooks:
                h = self.write_hooks.get(a)
                if h:
                    h(a, v, self.cpu.pc)
            return
        if a >= 0x4000:
            return
        if 0x3800 <= a < 0x3900:
            self.pal_ext[a & 0xFF] = v
        elif 0x3900 <= a < 0x3A00:
            self.pal_base[a & 0xFF] = v
        elif a == 0x3A00:
            self.sound_log.append((self.frame, v))
        elif 0x3B08 <= a <= 0x3B09:
            self.scrollx[a - 0x3B08] = v
        elif 0x3B0A <= a <= 0x3B0B:
            self.scrolly[a - 0x3B0A] = v
        elif a == 0x3C00:
            self.spritebuf[:] = self.mem[0x1E00:0x2000]
        elif 0x3D00 <= a <= 0x3D07:
            self.latch[a - 0x3D00] = v & 1
        elif a == 0x3E00:
            self.set_bank(4 if v == 4 else v & 3)

    def _irq_ack(self):
        self.cpu.irq_line = False

    def run_frame(self):
        self.cpu.irq_line = True        # vblank -> IRQ (irq0_line_hold)
        self.cpu.run(CYCLES_PER_FRAME)
        self.frame += 1

    # ------------------------------------------------------------- entradas
    def press(self, port, mask, down=True):
        if down:
            self.inputs[port] &= ~mask & 0xFF
        else:
            self.inputs[port] |= mask

    # --------------------------------------------------------------- vídeo
    def gfx(self):
        if self._gfx is None:
            _, chars, tiles, spr = load_regions()
            self._gfx = decode_all(chars, tiles, spr)
        return self._gfx

    def palette(self):
        p = np.zeros((256, 3), dtype=np.uint8)
        for i in range(256):
            e, b = self.pal_ext[i], self.pal_base[i]
            r, g, bl = e >> 4, e & 15, b >> 4
            p[i] = (r * 17, g * 17, bl * 17)
        return p

    def bg_pixels(self):
        """BG completo 512x512 (índices de pen globales) + máscara 'delante'."""
        chars, tiles, spr = self.gfx()
        out = np.zeros((512, 512), dtype=np.uint16)
        front = np.zeros((512, 512), dtype=bool)
        vr = self.mem
        for idx in range(1024):
            code = vr[0x2800 + idx]
            attr = vr[0x2C00 + idx]
            code += (attr & 0xC0) << 2
            col = attr & 7
            t = tiles[code]
            if attr & 0x10:
                t = t[:, ::-1]
            if attr & 0x20:
                t = t[::-1, :]
            cx, cy = idx >> 5, idx & 31          # TILEMAP_SCAN_COLS
            out[cy * 16:cy * 16 + 16, cx * 16:cx * 16 + 16] = t + col * 8
            if attr & 0x08:
                front[cy * 16:cy * 16 + 16, cx * 16:cx * 16 + 16] = (t != 0) & (t != 6)
        return out, front

    def render(self):
        """Pantalla visible 256x224 RGB."""
        chars, tiles, spr = self.gfx()
        pal = self.palette()
        bg, front = self.bg_pixels()
        sx = self.scrollx[0] + 256 * self.scrollx[1]
        sy = self.scrolly[0] + 256 * self.scrolly[1]
        ys = (np.arange(256) + sy) % 512
        xs = (np.arange(256) + sx) % 512
        scr = bg[np.ix_(ys, xs)].astype(np.uint16)
        fr = front[np.ix_(ys, xs)]
        bgfront = scr.copy()
        # sprites (de atrás hacia delante: el último offset se dibuja primero)
        sb = self.spritebuf
        for offs in range(0x200 - 4, -1, -4):
            attr = sb[offs + 1]
            x = sb[offs + 3] - 0x100 * (attr & 1)
            y = sb[offs + 2]
            code = sb[offs] + ((attr << 2) & 0x300)
            col = (attr >> 4) & 3
            g = spr[code]
            if attr & 4:
                g = g[:, ::-1]
            if attr & 8:
                g = g[::-1, :]
            for yy in range(16):
                py = y + yy
                if not 0 <= py < 256:
                    continue
                for xx in range(16):
                    px = x + xx
                    if 0 <= px < 256 and g[yy, xx] != 15:
                        scr[py, px] = 0x40 + col * 16 + g[yy, xx]
        scr = np.where(fr, bgfront, scr)
        # FG chars
        vr = self.mem
        for idx in range(1024):
            code = vr[0x2000 + idx]
            attr = vr[0x2400 + idx]
            code += (attr & 0xC0) << 2
            c = chars[code]
            if attr & 0x10:
                c = c[:, ::-1]
            if attr & 0x20:
                c = c[::-1, :]
            cy, cx = idx >> 5, idx & 31
            blk = scr[cy * 8:cy * 8 + 8, cx * 8:cx * 8 + 8]
            m = c != 3
            blk[m] = 0x80 + (attr & 15) * 4 + c[m]
        img = pal[scr]
        return img[16:240]

    def save_png(self, path):
        from PIL import Image
        Image.fromarray(self.render()).save(path)
