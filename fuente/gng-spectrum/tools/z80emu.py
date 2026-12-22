"""Emulador Z80 + ZX Spectrum 48K mínimo en Python puro.

Pensado para análisis (no para jugar a 50 fps): ejecuta frames, permite
pulsar teclas, capturar la pantalla, registrar escrituras al puerto #FE (sonido)
y poner "hooks" en direcciones concretas.
"""
from z80snap import load

FC, FN, FPV, F3, FH, F5, FZ, FS = 1, 2, 4, 8, 16, 32, 64, 128

SZ = [0] * 256
SZP = [0] * 256
for _i in range(256):
    SZ[_i] = (_i & 0xA8) | (FZ if _i == 0 else 0)
    par = bin(_i).count("1") % 2 == 0
    SZP[_i] = SZ[_i] | (FPV if par else 0)


class Z80:
    def __init__(self, mem=None):
        self.mem = mem if mem is not None else bytearray(65536)
        self.a = self.f = self.b = self.c = self.d = self.e = self.h = self.l = 0
        self.a_ = self.f_ = self.b_ = self.c_ = self.d_ = self.e_ = self.h_ = self.l_ = 0
        self.ix = self.iy = self.sp = self.pc = 0
        self.i = self.r = 0
        self.iff1 = self.iff2 = 0
        self.im = 1
        self.halted = False
        self.t = 0
        self.port_in = lambda port: 0xFF
        self.port_out = lambda port, val: None
        self.hooks = {}
        self.rom_writable = False
        self._build()

    # ---------------------------------------------------------------- memoria
    def rb(self, a):
        return self.mem[a & 0xFFFF]

    def wb(self, a, v):
        a &= 0xFFFF
        if a >= 0x4000 or self.rom_writable:
            self.mem[a] = v & 0xFF

    def rw(self, a):
        m = self.mem
        return m[a & 0xFFFF] | (m[(a + 1) & 0xFFFF] << 8)

    def ww(self, a, v):
        self.wb(a, v & 0xFF)
        self.wb(a + 1, v >> 8)

    def push(self, v):
        self.sp = (self.sp - 2) & 0xFFFF
        self.ww(self.sp, v)

    def pop(self):
        v = self.rw(self.sp)
        self.sp = (self.sp + 2) & 0xFFFF
        return v

    def fetch(self):
        v = self.mem[self.pc]
        self.pc = (self.pc + 1) & 0xFFFF
        return v

    def fetchw(self):
        m = self.mem
        pc = self.pc
        v = m[pc] | (m[(pc + 1) & 0xFFFF] << 8)
        self.pc = (pc + 2) & 0xFFFF
        return v

    # ------------------------------------------------------------- pares
    def _bc(self): return self.b << 8 | self.c
    def _de(self): return self.d << 8 | self.e
    def _hl(self): return self.h << 8 | self.l
    def _sbc_(self, v): self.b, self.c = v >> 8 & 255, v & 255
    def _sde(self, v): self.d, self.e = v >> 8 & 255, v & 255
    def _shl(self, v): self.h, self.l = v >> 8 & 255, v & 255

    # ------------------------------------------------------------- ALU
    def add8(self, v, carry=0):
        a = self.a
        r = a + v + carry
        f = SZ[r & 255] | (r >> 8 & 1) | ((a ^ v ^ r) & FH)
        if ((a ^ ~v) & (a ^ r)) & 0x80:
            f |= FPV
        self.a = r & 255
        self.f = f

    def sub8(self, v, carry=0, store=True):
        a = self.a
        r = a - v - carry
        f = SZ[r & 255] | FN | (1 if r < 0 else 0) | ((a ^ v ^ r) & FH)
        if ((a ^ v) & (a ^ r)) & 0x80:
            f |= FPV
        if store:
            self.a = r & 255
        else:
            f = (f & ~(F3 | F5)) | (v & (F3 | F5))
        self.f = f

    def and8(self, v):
        self.a &= v
        self.f = SZP[self.a] | FH

    def xor8(self, v):
        self.a ^= v
        self.f = SZP[self.a]

    def or8(self, v):
        self.a |= v
        self.f = SZP[self.a]

    def inc8(self, v):
        r = (v + 1) & 255
        f = (self.f & FC) | SZ[r]
        if v == 0x7F: f |= FPV
        if (v & 15) == 15: f |= FH
        self.f = f
        return r

    def dec8(self, v):
        r = (v - 1) & 255
        f = (self.f & FC) | SZ[r] | FN
        if v == 0x80: f |= FPV
        if (v & 15) == 0: f |= FH
        self.f = f
        return r

    def add16(self, a, b):
        r = a + b
        self.f = (self.f & (FS | FZ | FPV)) | (r >> 16 & 1) | ((a ^ b ^ r) >> 8 & FH) | (r >> 8 & (F3 | F5))
        return r & 0xFFFF

    def adc16(self, b):
        a = self._hl()
        r = a + b + (self.f & 1)
        f = (r >> 16 & 1) | ((a ^ b ^ r) >> 8 & FH) | (r >> 8 & (F3 | F5 | FS))
        if (r & 0xFFFF) == 0: f |= FZ
        if ((a ^ ~b) & (a ^ r)) & 0x8000: f |= FPV
        self.f = f
        self._shl(r & 0xFFFF)

    def sbc16(self, b):
        a = self._hl()
        r = a - b - (self.f & 1)
        f = FN | (1 if r < 0 else 0) | ((a ^ b ^ r) >> 8 & FH) | (r >> 8 & (F3 | F5 | FS))
        if (r & 0xFFFF) == 0: f |= FZ
        if ((a ^ b) & (a ^ r)) & 0x8000: f |= FPV
        self.f = f
        self._shl(r & 0xFFFF)

    def alu(self, op, v):
        if op == 0: self.add8(v)
        elif op == 1: self.add8(v, self.f & 1)
        elif op == 2: self.sub8(v)
        elif op == 3: self.sub8(v, self.f & 1)
        elif op == 4: self.and8(v)
        elif op == 5: self.xor8(v)
        elif op == 6: self.or8(v)
        else: self.sub8(v, 0, False)

    def rot(self, op, v):
        c = self.f & 1
        if op == 0: c = v >> 7; v = (v << 1 | c) & 255
        elif op == 1: c = v & 1; v = (v >> 1) | (c << 7)
        elif op == 2: nc = v >> 7; v = (v << 1 | c) & 255; c = nc
        elif op == 3: nc = v & 1; v = (v >> 1) | (c << 7); c = nc
        elif op == 4: c = v >> 7; v = (v << 1) & 255
        elif op == 5: c = v & 1; v = (v >> 1) | (v & 0x80)
        elif op == 6: c = v >> 7; v = (v << 1 | 1) & 255
        else: c = v & 1; v = v >> 1
        self.f = SZP[v] | c
        return v

    def cond(self, y):
        f = self.f
        if y == 0: return not f & FZ
        if y == 1: return f & FZ
        if y == 2: return not f & FC
        if y == 3: return f & FC
        if y == 4: return not f & FPV
        if y == 5: return f & FPV
        if y == 6: return not f & FS
        return f & FS

    # --------------------------------------------- acceso a registros por índice
    def getr(self, i, ix=None, d=0):
        if i == 0: return self.b
        if i == 1: return self.c
        if i == 2: return self.d
        if i == 3: return self.e
        if i == 4: return (ix >> 8) if ix is not None else self.h
        if i == 5: return (ix & 255) if ix is not None else self.l
        if i == 6: return self.mem[((ix if ix is not None else self._hl()) + d) & 0xFFFF]
        return self.a

    def setr(self, i, v, ix_name=None, d=0):
        v &= 255
        if i == 0: self.b = v
        elif i == 1: self.c = v
        elif i == 2: self.d = v
        elif i == 3: self.e = v
        elif i == 4:
            if ix_name: setattr(self, ix_name, (getattr(self, ix_name) & 0xFF) | v << 8)
            else: self.h = v
        elif i == 5:
            if ix_name: setattr(self, ix_name, (getattr(self, ix_name) & 0xFF00) | v)
            else: self.l = v
        elif i == 6:
            base = getattr(self, ix_name) if ix_name else self._hl()
            self.wb(base + d, v)
        else: self.a = v

    def getrp(self, p, ixn=None):
        if p == 0: return self._bc()
        if p == 1: return self._de()
        if p == 2: return getattr(self, ixn) if ixn else self._hl()
        return self.sp

    def setrp(self, p, v, ixn=None):
        v &= 0xFFFF
        if p == 0: self._sbc_(v)
        elif p == 1: self._sde(v)
        elif p == 2:
            if ixn: setattr(self, ixn, v)
            else: self._shl(v)
        else: self.sp = v

    # --------------------------------------------------------------- tabla
    def _build(self):
        # Tabla de 256 manejadores para opcodes sin prefijo (ix=None), y versiones DD/FD
        self.tab = [self._mk(op, None) for op in range(256)]
        self.tab_ix = [self._mk(op, "ix") for op in range(256)]
        self.tab_iy = [self._mk(op, "iy") for op in range(256)]

    def _mk(self, op, ixn):
        x, y, z = op >> 6, (op >> 3) & 7, op & 7
        p, q = y >> 1, y & 1
        s = self

        def disp():
            d = s.fetch()
            return d - 256 if d > 127 else d

        def ixv():
            return getattr(s, ixn) if ixn else None

        # ---- casos frecuentes optimizados (sin índice)
        if x == 1 and not (y == 6 and z == 6):
            if ixn and (y == 6 or z == 6):
                def f():
                    d = disp()
                    if y == 6:
                        s.wb(getattr(s, ixn) + d, s.getr(z))
                    else:
                        s.setr(y, s.mem[(getattr(s, ixn) + d) & 0xFFFF])
                    return 19
                return f
            if ixn and (y in (4, 5) or z in (4, 5)):
                def f():
                    s.setr(y, s.getr(z, ixv()), ixn)
                    return 8
                return f
            def f():
                s.setr(y, s.getr(z))
                return 7 if (y == 6 or z == 6) else 4
            return f
        if x == 1:
            def f():
                s.halted = True
                s.pc = (s.pc - 1) & 0xFFFF
                return 4
            return f
        if x == 2 or (x == 3 and z == 6):
            imm = x == 3
            def f():
                if imm:
                    v = s.fetch()
                elif z == 6 and ixn:
                    v = s.mem[(getattr(s, ixn) + disp()) & 0xFFFF]
                else:
                    v = s.getr(z, ixv())
                s.alu(y, v)
                return 7 if (imm or z == 6) else 4
            return f
        if x == 0:
            if z == 0:
                if y == 0: return lambda: 4
                if y == 1:
                    def f():
                        s.a, s.a_ = s.a_, s.a
                        s.f, s.f_ = s.f_, s.f
                        return 4
                    return f
                if y == 2:
                    def f():
                        d = disp()
                        s.b = (s.b - 1) & 255
                        if s.b:
                            s.pc = (s.pc + d) & 0xFFFF
                            return 13
                        return 8
                    return f
                if y == 3:
                    def f():
                        d = disp()
                        s.pc = (s.pc + d) & 0xFFFF
                        return 12
                    return f
                cy = y - 4
                def f():
                    d = disp()
                    if s.cond(cy):
                        s.pc = (s.pc + d) & 0xFFFF
                        return 12
                    return 7
                return f
            if z == 1:
                if q == 0:
                    def f():
                        s.setrp(p, s.fetchw(), ixn)
                        return 10
                    return f
                def f():
                    s.setrp(2, s.add16(s.getrp(2, ixn), s.getrp(p, ixn)), ixn)
                    return 11
                return f
            if z == 2:
                def f():
                    if p == 0:
                        if q: s.a = s.rb(s._bc())
                        else: s.wb(s._bc(), s.a)
                        return 7
                    if p == 1:
                        if q: s.a = s.rb(s._de())
                        else: s.wb(s._de(), s.a)
                        return 7
                    addr = s.fetchw()
                    if p == 2:
                        if q: s.setrp(2, s.rw(addr), ixn)
                        else: s.ww(addr, s.getrp(2, ixn))
                        return 16
                    if q: s.a = s.rb(addr)
                    else: s.wb(addr, s.a)
                    return 13
                return f
            if z == 3:
                dd = 1 if q == 0 else -1
                def f():
                    s.setrp(p, s.getrp(p, ixn) + dd, ixn)
                    return 6
                return f
            if z in (4, 5):
                fn = s.inc8 if z == 4 else s.dec8
                def f():
                    if y == 6 and ixn:
                        a = (getattr(s, ixn) + disp()) & 0xFFFF
                        s.wb(a, fn(s.mem[a]))
                        return 23
                    if y == 6:
                        a = s._hl()
                        s.wb(a, fn(s.mem[a]))
                        return 11
                    s.setr(y, fn(s.getr(y, ixv())), ixn)
                    return 4
                return f
            if z == 6:
                def f():
                    if y == 6 and ixn:
                        d = disp()
                        s.wb(getattr(s, ixn) + d, s.fetch())
                        return 19
                    s.setr(y, s.fetch(), ixn)
                    return 7
                return f
            # z == 7
            def f():
                a = s.a
                fl = s.f
                if y == 0:
                    c = a >> 7; a = (a << 1 | c) & 255
                    s.f = (fl & (FS | FZ | FPV)) | c | (a & (F3 | F5))
                elif y == 1:
                    c = a & 1; a = (a >> 1) | (c << 7)
                    s.f = (fl & (FS | FZ | FPV)) | c | (a & (F3 | F5))
                elif y == 2:
                    c = a >> 7; a = (a << 1 | (fl & 1)) & 255
                    s.f = (fl & (FS | FZ | FPV)) | c | (a & (F3 | F5))
                elif y == 3:
                    c = a & 1; a = (a >> 1) | ((fl & 1) << 7)
                    s.f = (fl & (FS | FZ | FPV)) | c | (a & (F3 | F5))
                elif y == 4:  # DAA
                    corr = 0
                    c = fl & FC
                    if (fl & FH) or (a & 15) > 9: corr |= 6
                    if c or a > 0x99: corr |= 0x60; c = 1
                    if fl & FN:
                        hf = FH if (fl & FH) and (a & 15) < 6 else 0
                        a = (a - corr) & 255
                    else:
                        hf = FH if (a & 15) > 9 else 0
                        a = (a + corr) & 255
                    s.f = SZP[a] | c | hf | (fl & FN)
                elif y == 5:
                    a ^= 255
                    s.f = (fl & (FS | FZ | FPV | FC)) | FH | FN | (a & (F3 | F5))
                elif y == 6:
                    s.f = (fl & (FS | FZ | FPV)) | FC | (a & (F3 | F5))
                else:
                    s.f = ((fl & (FS | FZ | FPV | FC)) | ((fl & FC) << 4) | (a & (F3 | F5))) ^ FC
                s.a = a
                return 4
            return f
        # x == 3
        if z == 0:
            def f():
                if s.cond(y):
                    s.pc = s.pop()
                    return 11
                return 5
            return f
        if z == 1:
            if q == 0:
                def f():
                    v = s.pop()
                    if p == 3:
                        s.a, s.f = v >> 8, v & 255
                    else:
                        s.setrp(p, v, ixn)
                    return 10
                return f
            if p == 0:
                def f():
                    s.pc = s.pop()
                    return 10
                return f
            if p == 1:
                def f():
                    s.b, s.b_ = s.b_, s.b; s.c, s.c_ = s.c_, s.c
                    s.d, s.d_ = s.d_, s.d; s.e, s.e_ = s.e_, s.e
                    s.h, s.h_ = s.h_, s.h; s.l, s.l_ = s.l_, s.l
                    return 4
                return f
            if p == 2:
                def f():
                    s.pc = s.getrp(2, ixn)
                    return 4
                return f
            def f():
                s.sp = s.getrp(2, ixn)
                return 6
            return f
        if z == 2:
            def f():
                a = s.fetchw()
                if s.cond(y):
                    s.pc = a
                return 10
            return f
        if z == 3:
            if y == 0:
                def f():
                    s.pc = s.fetchw()
                    return 10
                return f
            if y == 1:
                return None  # CB, manejado aparte
            if y == 2:
                def f():
                    n = s.fetch()
                    s.port_out(n | (s.a << 8), s.a)
                    return 11
                return f
            if y == 3:
                def f():
                    n = s.fetch()
                    s.a = s.port_in(n | (s.a << 8)) & 255
                    return 11
                return f
            if y == 4:
                def f():
                    v = s.rw(s.sp)
                    s.ww(s.sp, s.getrp(2, ixn))
                    s.setrp(2, v, ixn)
                    return 19
                return f
            if y == 5:
                def f():
                    s.d, s.h = s.h, s.d
                    s.e, s.l = s.l, s.e
                    return 4
                return f
            if y == 6:
                def f():
                    s.iff1 = s.iff2 = 0
                    return 4
                return f
            def f():
                s.iff1 = s.iff2 = 1
                s.ei_pending = True
                return 4
            return f
        if z == 4:
            def f():
                a = s.fetchw()
                if s.cond(y):
                    s.push(s.pc)
                    s.pc = a
                    return 17
                return 10
            return f
        if z == 5:
            if q == 0:
                def f():
                    if p == 3:
                        s.push(s.a << 8 | s.f)
                    else:
                        s.push(s.getrp(p, ixn))
                    return 11
                return f
            if p == 0:
                def f():
                    a = s.fetchw()
                    s.push(s.pc)
                    s.pc = a
                    return 17
                return f
            return None  # DD / ED / FD
        # z == 7: RST
        def f():
            s.push(s.pc)
            s.pc = y * 8
            return 11
        return f

    # ------------------------------------------------------------ CB / ED
    def exec_cb(self, ixn=None):
        if ixn:
            d = self.fetch()
            d = d - 256 if d > 127 else d
            op = self.fetch()
            addr = (getattr(self, ixn) + d) & 0xFFFF
        else:
            op = self.fetch()
            addr = self._hl()
        x, y, z = op >> 6, (op >> 3) & 7, op & 7
        if ixn or z == 6:
            v = self.mem[addr]
        else:
            v = self.getr(z)
        if x == 0:
            r = self.rot(y, v)
        elif x == 1:
            fl = (self.f & FC) | FH | (SZP[v & (1 << y)] & (FZ | FPV | FS))
            fl |= (v & (F3 | F5))
            self.f = fl
            return 12 if z == 6 else 8
        elif x == 2:
            r = v & ~(1 << y)
        else:
            r = v | (1 << y)
        if ixn or z == 6:
            self.wb(addr, r)
            if ixn and z != 6:
                self.setr(z, r)
            return 15
        self.setr(z, r)
        return 8

    def exec_ed(self):
        op = self.fetch()
        x, y, z = op >> 6, (op >> 3) & 7, op & 7
        p, q = y >> 1, y & 1
        s = self
        if x == 1:
            if z == 0:
                v = s.port_in(s._bc()) & 255
                if y != 6: s.setr(y, v)
                s.f = (s.f & FC) | SZP[v]
                return 12
            if z == 1:
                s.port_out(s._bc(), 0 if y == 6 else s.getr(y))
                return 12
            if z == 2:
                if q == 0: s.sbc16(s.getrp(p))
                else: s.adc16(s.getrp(p))
                return 15
            if z == 3:
                a = s.fetchw()
                if q == 0: s.ww(a, s.getrp(p))
                else: s.setrp(p, s.rw(a))
                return 20
            if z == 4:
                v = s.a
                s.a = 0
                s.sub8(v)
                return 8
            if z == 5:
                s.pc = s.pop()
                s.iff1 = s.iff2
                return 14
            if z == 6:
                s.im = [0, 0, 1, 2, 0, 0, 1, 2][y]
                return 8
            if y == 0: s.i = s.a
            elif y == 1: s.r = s.a
            elif y == 2:
                s.a = s.i; s.f = (s.f & FC) | SZ[s.a] | (FPV if s.iff2 else 0)
            elif y == 3:
                s.a = (s.r & 0x7F) | (s.r & 0x80); s.f = (s.f & FC) | SZ[s.a] | (FPV if s.iff2 else 0)
            elif y == 4:  # RRD
                hl = s._hl(); m = s.mem[hl]
                s.wb(hl, (s.a << 4 | m >> 4) & 255)
                s.a = (s.a & 0xF0) | (m & 15)
                s.f = (s.f & FC) | SZP[s.a]
                return 18
            elif y == 5:  # RLD
                hl = s._hl(); m = s.mem[hl]
                s.wb(hl, (m << 4 | (s.a & 15)) & 255)
                s.a = (s.a & 0xF0) | (m >> 4)
                s.f = (s.f & FC) | SZP[s.a]
                return 18
            return 9
        if x == 2 and z <= 3 and y >= 4:
            inc = 1 if y in (4, 6) else -1
            rep = y >= 6
            if z == 0:  # LDI/LDD/LDIR/LDDR
                hl, de, bc = s._hl(), s._de(), s._bc()
                v = s.mem[hl]
                s.wb(de, v)
                hl = (hl + inc) & 0xFFFF; de = (de + inc) & 0xFFFF; bc = (bc - 1) & 0xFFFF
                s._shl(hl); s._sde(de); s._sbc_(bc)
                n = (v + s.a) & 255
                s.f = (s.f & (FS | FZ | FC)) | (FPV if bc else 0) | (n & F3) | ((n << 4) & F5)
                if rep and bc:
                    s.pc = (s.pc - 2) & 0xFFFF
                    return 21
                return 16
            if z == 1:  # CPI...
                hl, bc = s._hl(), s._bc()
                v = s.mem[hl]
                r = (s.a - v) & 255
                hf = (s.a ^ v ^ r) & FH
                hl = (hl + inc) & 0xFFFF; bc = (bc - 1) & 0xFFFF
                s._shl(hl); s._sbc_(bc)
                s.f = (s.f & FC) | FN | SZ[r] & (FS | FZ) | hf | (FPV if bc else 0)
                if rep and bc and r != 0:
                    s.pc = (s.pc - 2) & 0xFFFF
                    return 21
                return 16
            if z == 2:  # INI...
                v = s.port_in(s._bc()) & 255
                s.wb(s._hl(), v)
                s._shl((s._hl() + inc) & 0xFFFF)
                s.b = (s.b - 1) & 255
                s.f = SZ[s.b] | FN
                if rep and s.b:
                    s.pc = (s.pc - 2) & 0xFFFF
                    return 21
                return 16
            v = s.mem[s._hl()]  # OUTI...
            s.b = (s.b - 1) & 255
            s.port_out(s._bc(), v)
            s._shl((s._hl() + inc) & 0xFFFF)
            s.f = SZ[s.b] | FN
            if rep and s.b:
                s.pc = (s.pc - 2) & 0xFFFF
                return 21
            return 16
        return 8

    # --------------------------------------------------------------- paso
    def step(self):
        pc = self.pc
        h = self.hooks.get(pc)
        if h is not None:
            h(self)
            if self.pc != pc:
                return 4
        self.r = (self.r & 0x80) | ((self.r + 1) & 0x7F)
        op = self.mem[pc]
        self.pc = (pc + 1) & 0xFFFF
        if op == 0xCB:
            return self.exec_cb()
        if op == 0xED:
            return self.exec_ed()
        if op == 0xDD or op == 0xFD:
            ixn = "ix" if op == 0xDD else "iy"
            op2 = self.mem[self.pc]
            if op2 in (0xDD, 0xFD, 0xED):
                return 4
            self.pc = (self.pc + 1) & 0xFFFF
            if op2 == 0xCB:
                return self.exec_cb(ixn) + 8
            return (self.tab_ix if ixn == "ix" else self.tab_iy)[op2]() + 4
        return self.tab[op]()

    def interrupt(self):
        if not self.iff1:
            return 0
        if self.halted:
            self.halted = False
            self.pc = (self.pc + 1) & 0xFFFF
        self.iff1 = self.iff2 = 0
        self.push(self.pc)
        if self.im == 2:
            self.pc = self.rw((self.i << 8) | 0xFF)
            return 19
        self.pc = 0x38
        return 13


# ======================================================================
class Spectrum:
    """Máquina 48K: memoria, teclado, beeper, frames de 69888 T."""
    FRAME_T = 69888
    KEYS = [
        ["CAPS", "z", "x", "c", "v"], ["a", "s", "d", "f", "g"],
        ["q", "w", "e", "r", "t"], ["1", "2", "3", "4", "5"],
        ["0", "9", "8", "7", "6"], ["p", "o", "i", "u", "y"],
        ["ENTER", "l", "k", "j", "h"], ["SPACE", "SYM", "m", "n", "b"],
    ]

    def __init__(self, snapfile=None, rom=None):
        self.cpu = Z80()
        self.keys = set()
        self.kempston = 0
        self.beeper_log = []   # (t_absoluto, nivel)
        self.border = 0
        self.frame = 0
        self.cpu.port_in = self._in
        self.cpu.port_out = self._out
        self.rom_access = 0
        if rom:
            self.cpu.mem[0:len(rom)] = rom
        else:
            # ROM ausente: emulamos la parte de la rutina IM1 de la ROM que usa
            # el juego: incrementar FRAMES (#5C78, 3 bytes) y volver con EI.
            self.cpu.mem[0x38] = 0xFB
            self.cpu.mem[0x39] = 0xC9
            def im1(c):
                m = c.mem
                v = (m[0x5C78] | m[0x5C79] << 8 | m[0x5C7A] << 16) + 1
                m[0x5C78], m[0x5C79], m[0x5C7A] = v & 255, v >> 8 & 255, v >> 16 & 255
            self.cpu.hooks[0x38] = im1
        if snapfile:
            mem, regs = load(snapfile)
            self.cpu.mem[0x4000:] = mem[0x4000:]
            c = self.cpu
            c.a, c.f = regs["A"], regs["F"]
            c._sbc_(regs["BC"]); c._sde(regs["DE"]); c._shl(regs["HL"])
            c.a_, c.f_ = regs["A_"], regs["F_"]
            c.b_, c.c_ = regs["BC_"] >> 8, regs["BC_"] & 255
            c.d_, c.e_ = regs["DE_"] >> 8, regs["DE_"] & 255
            c.h_, c.l_ = regs["HL_"] >> 8, regs["HL_"] & 255
            c.ix, c.iy, c.sp, c.pc = regs["IX"], regs["IY"], regs["SP"], regs["PC"]
            c.i, c.r, c.im = regs["I"], regs["R"], regs["IM"]
            c.iff1, c.iff2 = regs["IFF1"], regs["IFF2"]
            self.border = regs["border"]

    def _in(self, port):
        if port & 0xFF == 0x1F:
            return self.kempston
        if port & 1 == 0:
            hi = port >> 8
            v = 0x1F
            for row in range(8):
                if not hi & (1 << row):
                    for bit, k in enumerate(self.KEYS[row]):
                        if k in self.keys:
                            v &= ~(1 << bit)
            return v | 0xA0
        return 0xFF

    def _out(self, port, val):
        if port & 1 == 0:
            self.border = val & 7
            self.beeper_log.append((self.cpu.t, (val >> 4) & 1))

    def run_frame(self):
        c = self.cpu
        end = c.t + self.FRAME_T
        c.t += c.interrupt()
        step = c.step
        while c.t < end:
            c.t += step()
        self.frame += 1

    def run_until(self, pc, max_t=10 ** 9):
        c = self.cpu
        start = c.t
        while c.pc != pc and c.t - start < max_t:
            c.t += c.step()
        return c.pc == pc

    def screen_rgb(self):
        from PIL import Image
        m = self.cpu.mem
        pal = [(0, 0, 0), (0, 0, 0xD7), (0xD7, 0, 0), (0xD7, 0, 0xD7), (0, 0xD7, 0),
               (0, 0xD7, 0xD7), (0xD7, 0xD7, 0), (0xD7, 0xD7, 0xD7)]
        palb = [(0, 0, 0), (0, 0, 255), (255, 0, 0), (255, 0, 255), (0, 255, 0),
                (0, 255, 255), (255, 255, 0), (255, 255, 255)]
        buf = bytearray(256 * 192 * 3)
        for y in range(192):
            row = 0x4000 | ((y & 0xC0) << 5) | ((y & 7) << 8) | ((y & 0x38) << 2)
            arow = 0x5800 + (y >> 3) * 32
            for cx in range(32):
                at = m[arow + cx]
                p = palb if at & 0x40 else pal
                ink, pap = p[at & 7], p[(at >> 3) & 7]
                byte = m[row + cx]
                o = (y * 256 + cx * 8) * 3
                for b in range(8):
                    col = ink if byte & (0x80 >> b) else pap
                    buf[o:o + 3] = bytes(col)
                    o += 3
        return Image.frombytes("RGB", (256, 192), bytes(buf))
