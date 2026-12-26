"""Envoltorio Python del mini emulador de Kicker (libk6809.so)."""
import ctypes as C
import os
import struct

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ROMDIR = os.path.join(ROOT, 'rom')

PROG_FILES = [('477l03.d9', 0x6000, 0x2000), ('477l04.d10', 0x8000, 0x4000), ('477l05.d11', 0xC000, 0x4000)]

STOPS = {0: 'none', 1: 'bp', 2: 'frames', 3: 'watchdog', 4: 'badop', 5: 'romwrite', 6: 'cycles'}

# bits de entrada (activos a nivel bajo)
SYS = {'coin1': 0x01, 'coin2': 0x02, 'service': 0x04, 'start1': 0x08, 'start2': 0x10}
PAD = {'left': 0x01, 'right': 0x02, 'up': 0x04, 'down': 0x08, 'b1': 0x10, 'b2': 0x20}


def load_program(romdir=ROMDIR):
    """Devuelve el programa como bytes de $6000 a $FFFF (40 KB)."""
    out = bytearray()
    for name, base, size in PROG_FILES:
        d = open(os.path.join(romdir, name), 'rb').read()
        assert len(d) == size, name
        out += d
    return bytes(out)


def split_program(prog):
    """Programa ($6000-$FFFF) -> {nombre: bytes} de las tres ROM."""
    res, off = {}, 0
    for name, base, size in PROG_FILES:
        res[name] = prog[off:off + size]
        off += size
    return res


class WEnt(C.Structure):
    _fields_ = [('frame', C.c_uint32), ('pc', C.c_uint16), ('addr', C.c_uint16), ('val', C.c_uint8),
                ('rw', C.c_uint8), ('tag', C.c_uint8), ('ctx', C.c_uint8)]


class SEnt(C.Structure):
    _fields_ = [('frame', C.c_uint32), ('chip', C.c_uint8), ('val', C.c_uint8)]


class K:
    def __init__(self, prog=None, lib=None):
        libpath = lib or os.path.join(HERE, 'emu', 'libk6809.so')
        # cada instancia carga su propia copia (estado global en C)
        self.L = C.CDLL(libpath)
        L = self.L
        L.k_mem.restype = C.POINTER(C.c_uint8)
        L.k_state.restype = C.c_void_p
        L.k_run.restype = C.c_int
        L.k_run.argtypes = [C.c_uint32, C.c_ulonglong, C.c_uint32]
        L.k_cycles.restype = C.c_ulonglong
        L.k_instrs.restype = C.c_ulonglong
        L.k_frame.restype = C.c_uint32
        L.k_watch_log.restype = C.POINTER(WEnt)
        L.k_sound_log.restype = C.POINTER(SEnt)
        L.k_prof_data.restype = C.POINTER(C.c_uint32)
        L.k_written.restype = C.POINTER(C.c_uint8)
        L.k_romtouch.restype = C.POINTER(C.c_uint8)
        L.k_wd_max.restype = C.c_uint32
        L.k_watch_count.restype = C.c_uint32
        L.k_sound_count.restype = C.c_uint32
        L.k_bad_writes.restype = C.c_uint32
        for f in ('k_rd',):
            getattr(L, f).restype = C.c_uint8
        if prog is None:
            prog = load_program()
        self.prog = bytes(prog)
        buf = (C.c_uint8 * len(self.prog)).from_buffer_copy(self.prog)
        L.k_init(buf, len(self.prog), 0x6000)
        self.mem = L.k_mem()
        self.ssize = L.k_state_size()
        self.sys = 0x1f
        self.p = [0x3f, 0x3f]

    # --- ejecucion ---
    def run(self, frames=0, cycles=0, until_pc=None, wd=0):
        """Ejecuta n fotogramas (o ciclos). until_pc: lista de puntos de parada (se borran al volver)."""
        if until_pc:
            for a in until_pc:
                self.L.k_set_bp(a, 1)
        r = self.L.k_run(frames, cycles, wd)
        if until_pc:
            for a in until_pc:
                self.L.k_set_bp(a, 0)
        return STOPS[r]

    def sync(self, pc=0x61BF, maxframes=2):
        """Avanza hasta un punto seguro (bucle principal, fuera de la IRQ): nunca a mitad de un intercambio."""
        for _ in range(4):
            r = self.run(maxframes, until_pc=[pc])
            if r == 'bp' and self.L.k_isp() == 0:
                return True
            if r == 'bp':
                self.step()
        return False

    def runs(self, frames):
        """run(frames) y despues sincroniza con un punto seguro."""
        self.run(frames)
        self.sync()

    def step(self):
        return self.L.k_step()

    def frame(self):
        return self.L.k_frame()

    def cycles(self):
        return self.L.k_cycles()

    def regs(self):
        a = (C.c_uint16 * 11)()
        self.L.k_get_regs(a)
        k = ['a', 'b', 'x', 'y', 'u', 's', 'pc', 'dp', 'cc', 'stop', 'stop_pc']
        return dict(zip(k, list(a)))

    # --- memoria ---
    def r8(self, a):
        return self.mem[a & 0xffff]

    def r16(self, a):
        return (self.mem[a & 0xffff] << 8) | self.mem[(a + 1) & 0xffff]

    def w8(self, a, v):
        self.mem[a & 0xffff] = v & 0xff

    def w16(self, a, v):
        self.w8(a, v >> 8)
        self.w8(a + 1, v)

    def rb(self, a, n):
        return bytes(self.mem[a:a + n])

    # --- entradas ---
    def set_input(self, sys=(), p1=(), p2=()):
        s = 0x1f
        for k in sys:
            s &= ~SYS[k]
        q = [0x3f, 0x3f]
        for i, keys in enumerate((p1, p2)):
            for k in keys:
                q[i] &= ~PAD[k]
        self.sys, self.p = s, q
        self.L.k_set_inputs(s, q[0], q[1])

    def press(self, sys=(), p1=(), p2=(), frames=6, release=6):
        self.set_input(sys, p1, p2)
        self.run(frames)
        self.set_input()
        if release:
            self.run(release)

    def set_dsw(self, d1=0xff, d2=0x5a, d3=0x0f):
        self.L.k_set_dsw(d1, d2, d3)

    # --- estados ---
    def save_state(self):
        return C.string_at(self.L.k_state(), self.ssize)

    def load_state(self, s):
        C.memmove(self.L.k_state(), s, self.ssize)
        self.set_prog(self.prog)  # el estado incluye la memoria entera: reponer la ROM de este emulador

    def save_file(self, path):
        open(path, 'wb').write(self.save_state())

    def load_file(self, path):
        self.load_state(open(path, 'rb').read())

    def set_prog(self, prog):
        """Cambia la ROM sin tocar RAM ni registros (para cargar un estado del original en el hack)."""
        buf = (C.c_uint8 * len(prog)).from_buffer_copy(prog)
        self.L.k_load_prog(buf, len(prog), 0x6000)
        self.prog = bytes(prog)

    # --- depuracion ---
    def trace(self, n=64):
        a = (C.c_uint16 * n)()
        self.L.k_trace(a, n)
        return list(a)

    def watch(self, lo, hi, mode='w', tag=None):
        md = {'r': 1, 'w': 2, 'rw': 3, '': 0}[mode]
        self.L.k_watch(lo, hi, md)
        if tag is None:
            self.L.k_watch_tag(0, 0)
        else:
            self.L.k_watch_tag(tag, 1)

    def watch_log(self):
        n = self.L.k_watch_count()
        p = self.L.k_watch_log()
        return [(p[i].frame, p[i].pc, p[i].addr, p[i].val, chr(p[i].rw), p[i].tag, p[i].ctx) for i in range(n)]

    def prof(self, on=True):
        self.L.k_prof(1 if on else 0)

    def prof_data(self):
        p = self.L.k_prof_data()
        return [p[i] for i in range(0x10000)]

    def written(self):
        p = self.L.k_written()
        return bytes(p[i] for i in range(0x10000))

    def romtouch(self):
        p = self.L.k_romtouch()
        return bytes(p[i] for i in range(0x10000))

    def written_clear(self):
        self.L.k_written_clear()

    def sound_log(self, clear=True):
        n = self.L.k_sound_count()
        p = self.L.k_sound_log()
        out = [(p[i].frame, p[i].chip, p[i].val) for i in range(n)]
        if clear:
            self.L.k_sound_clear()
        return out

    def wd_max(self, reset=False):
        v = self.L.k_wd_max()
        if reset:
            self.L.k_wd_max_reset()
        return v

    def bad_writes(self):
        pc, ad = C.c_uint16(), C.c_uint16()
        n = self.L.k_bad_writes(C.byref(pc), C.byref(ad))
        return n, pc.value, ad.value

    def io(self):
        return {'ctrl0': self.L.k_ctrl0(), 'palbank': self.L.k_palbank(), 'scroll': self.L.k_scroll()}
