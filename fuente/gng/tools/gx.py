"""Banco de pruebas del hack 2P: máquina GnG + vigilancia, trazas y estados."""
import os, sys, pickle
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
RAIZ = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))   # carpeta fuente/gng
os.environ.setdefault("GNG_ZIP", os.path.join(RAIZ, "..", "..", "gng.zip"))   # o pon GNG_ZIP con la ruta de tu gng.zip
HACK = os.path.join(RAIZ, "build", "gngb")
from gngmachine import GnG as _G
import m6809dis as D

R, L, DN, UP, F1, F2 = 1, 2, 4, 8, 16, 32

class G(_G):
    def __init__(self):
        self.rwatch = None      # (lo, hi, lista)
        self.wwatch = None
        self.tag = None         # función -> etiqueta para el registro
        super().__init__()
        self.in_irq = False
        self.cpu.hooks[0x65C4] = self._irq_in
        self.cpu.hooks[0x65FA] = self._irq_out
    def read(self, a):
        if self.rwatch and self.rwatch[0] <= a <= self.rwatch[1]:
            self.rwatch[2].append((self.cpu.pc, a, self.tag() if self.tag else None))
        return super().read(a)
    def write(self, a, v):
        if self.wwatch and self.wwatch[0] <= a <= self.wwatch[1]:
            self.wwatch[2].append((self.cpu.pc, a, v, self.tag() if self.tag else None))
        super().write(a, v)
    # ---- utilidades
    def r8(self, a): return self.mem[a]
    def r16(self, a): return self.mem[a] << 8 | self.mem[a + 1]
    def w8(self, a, v): self.mem[a] = v & 255
    def w16(self, a, v): self.mem[a] = (v >> 8) & 255; self.mem[a + 1] = v & 255
    def _irq_in(self, c): self.in_irq = True
    def _irq_out(self, c): self.in_irq = False
    def safe(self, maxsteps=400000):
        """Si el fotograma terminó a mitad de la IRQ, termina la IRQ (punto seguro para leer)."""
        n = 0
        while self.in_irq and n < maxsteps:
            self.cpu.step(); n += 1
    def frames(self, n, p1=0, p2=0, sys_=0):
        self.inputs[1] = 0xFF & ~p1; self.inputs[2] = 0xFF & ~p2; self.inputs[0] = 0xFF & ~sys_
        for _ in range(n): self.run_frame()
    def state(self):
        c = self.cpu
        return dict(mem=bytes(self.mem), bank=self.bank, pal=(bytes(self.pal_base), bytes(self.pal_ext)),
                    scroll=(list(self.scrollx), list(self.scrolly)), sb=bytes(self.spritebuf),
                    cpu={k: getattr(c, k) for k in "a b dp x y u s pc cc cycles irq_line firq_line cwai sync nmi_armed".split()},
                    frame=self.frame, latch=list(self.latch), inputs=list(self.inputs))
    def load(self, st):
        self.mem[:0x4000] = st["mem"][:0x4000]; self.set_bank(st["bank"])   # sólo RAM/E-S: la ROM es la de la máquina actual
        self.pal_base[:], self.pal_ext[:] = st["pal"][0], st["pal"][1]
        self.scrollx, self.scrolly = list(st["scroll"][0]), list(st["scroll"][1]); self.spritebuf[:] = st["sb"]
        for k, v in st["cpu"].items(): setattr(self.cpu, k, v)
        self.frame = st["frame"]; self.latch = list(st["latch"]); self.inputs = list(st["inputs"])
    def save(self, path): pickle.dump(self.state(), open(path, "wb"))
    def restore(self, path): self.load(pickle.load(open(path, "rb")))
    def dis(self, a, n=20):
        out = []
        for _ in range(n):
            t, l, *_ = D.dis(lambda x: self.mem[x], a)
            out.append("%04X  %-12s %s" % (a, " ".join("%02X" % self.mem[a + j] for j in range(l)), t)); a += l
        return "\n".join(out)

def hack():
    """Máquina con la ROM del hack."""
    import importlib, gngmachine
    os.environ["GNG_ROMDIR"] = HACK
    importlib.reload(gngmachine)
    global _G
    from gngmachine import GnG as _G2
    class GH(G, ): pass
    GH.__bases__ = (G,)
    G.__bases__ = (_G2,)
    return G()

def orig():
    import importlib, gngmachine
    os.environ.pop("GNG_ROMDIR", None)
    importlib.reload(gngmachine)
    from gngmachine import GnG as _G2
    G.__bases__ = (_G2,)
    return G()

def start(g=None, players=1, wait=True):
    """Moneda(s) + START; espera a que la partida esté en marcha (<$71 != 0) y Arthur controlable."""
    g = g or G()
    g.frames(400)
    for _ in range(players): g.frames(5, sys_=0x40); g.frames(20)
    for i in range(200):
        g.frames(4, sys_=0x01 if players == 1 else 0x02); g.frames(4)
        if g.r8(0x71): break
    if wait:
        for i in range(400):
            g.frames(1)
            if g.r8(0x08) == 1 and g.r8(0x0B) == 1 and g.r16(0x509) == 62: break
    return g
