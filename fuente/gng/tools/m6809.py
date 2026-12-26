"""Emulador Motorola 6809 en Python puro (para análisis, no para jugar).

Implementa el juego de instrucciones documentado completo, todos los modos de
direccionamiento indexado, interrupciones IRQ/FIRQ/NMI y un recuento de ciclos
aproximado (suficiente para repartir un frame del arcade).

    cpu = M6809(read, write)   # read(addr)->byte, write(addr, byte)
    cpu.reset(); cpu.run(ciclos)
"""

# bits de CC
CF, VF, ZF, NF, IF, HF, FF, EF = 1, 2, 4, 8, 16, 32, 64, 128


def s8(v):
    return v - 256 if v & 0x80 else v


def s16(v):
    return v - 65536 if v & 0x8000 else v


class M6809:
    def __init__(self, read, write):
        self.read = read
        self.write = write
        self.a = self.b = self.dp = 0
        self.x = self.y = self.u = self.s = self.pc = 0
        self.cc = IF | FF
        self.cycles = 0
        self.irq_line = False
        self.firq_line = False
        self.nmi_pending = False
        self.nmi_armed = False
        self.cwai = False
        self.sync = False
        self.hooks = {}          # pc -> función(cpu) llamada antes de ejecutar
        self.trace = None        # función(cpu) por instrucción (cobertura)
        self.irq_ack = None      # función() al aceptar IRQ (irq0_line_hold)

    # --------------------------------------------------------- utilidades
    def r16(self, a):
        return (self.read(a & 0xFFFF) << 8) | self.read((a + 1) & 0xFFFF)

    def w16(self, a, v):
        self.write(a & 0xFFFF, (v >> 8) & 0xFF)
        self.write((a + 1) & 0xFFFF, v & 0xFF)

    def fetch(self):
        v = self.read(self.pc)
        self.pc = (self.pc + 1) & 0xFFFF
        return v

    def fetch16(self):
        v = self.r16(self.pc)
        self.pc = (self.pc + 2) & 0xFFFF
        return v

    @property
    def d(self):
        return (self.a << 8) | self.b

    @d.setter
    def d(self, v):
        self.a = (v >> 8) & 0xFF
        self.b = v & 0xFF

    def reset(self):
        self.dp = 0
        self.cc = IF | FF
        self.pc = self.r16(0xFFFE)
        self.nmi_armed = False
        self.cwai = self.sync = False

    # pila
    def pushs8(self, v):
        self.s = (self.s - 1) & 0xFFFF
        self.write(self.s, v & 0xFF)

    def pushs16(self, v):
        self.pushs8(v & 0xFF)
        self.pushs8(v >> 8)

    def pulls8(self):
        v = self.read(self.s)
        self.s = (self.s + 1) & 0xFFFF
        return v

    def pulls16(self):
        h = self.pulls8()
        return (h << 8) | self.pulls8()

    def pushu8(self, v):
        self.u = (self.u - 1) & 0xFFFF
        self.write(self.u, v & 0xFF)

    def pullu8(self):
        v = self.read(self.u)
        self.u = (self.u + 1) & 0xFFFF
        return v

    # flags
    def nz8(self, v):
        self.cc = (self.cc & ~(NF | ZF | VF)) | (NF if v & 0x80 else 0) | (ZF if v == 0 else 0)

    def nz16(self, v):
        self.cc = (self.cc & ~(NF | ZF | VF)) | (NF if v & 0x8000 else 0) | (ZF if v == 0 else 0)

    # ------------------------------------------------------- direccionamiento
    def ea_direct(self):
        return (self.dp << 8) | self.fetch()

    def ea_ext(self):
        return self.fetch16()

    def getreg(self, n):
        return (self.x, self.y, self.u, self.s)[n]

    def setreg(self, n, v):
        v &= 0xFFFF
        if n == 0:
            self.x = v
        elif n == 1:
            self.y = v
        elif n == 2:
            self.u = v
        else:
            self.s = v

    def ea_indexed(self):
        pb = self.fetch()
        r = (pb >> 5) & 3
        if not pb & 0x80:
            off = pb & 0x1F
            if off & 0x10:
                off -= 32
            self.cycles += 1
            return (self.getreg(r) + off) & 0xFFFF
        t = pb & 0x0F
        ind = pb & 0x10
        rv = self.getreg(r)
        if t == 0:
            ea = rv
            self.setreg(r, rv + 1)
            self.cycles += 2
        elif t == 1:
            ea = rv
            self.setreg(r, rv + 2)
            self.cycles += 3
        elif t == 2:
            rv = (rv - 1) & 0xFFFF
            self.setreg(r, rv)
            ea = rv
            self.cycles += 2
        elif t == 3:
            rv = (rv - 2) & 0xFFFF
            self.setreg(r, rv)
            ea = rv
            self.cycles += 3
        elif t == 4:
            ea = rv
        elif t == 5:
            ea = (rv + s8(self.b)) & 0xFFFF
            self.cycles += 1
        elif t == 6:
            ea = (rv + s8(self.a)) & 0xFFFF
            self.cycles += 1
        elif t == 8:
            ea = (rv + s8(self.fetch())) & 0xFFFF
            self.cycles += 1
        elif t == 9:
            ea = (rv + self.fetch16()) & 0xFFFF
            self.cycles += 4
        elif t == 0xB:
            ea = (rv + self.d) & 0xFFFF
            self.cycles += 4
        elif t == 0xC:
            o = s8(self.fetch())
            ea = (self.pc + o) & 0xFFFF
            self.cycles += 1
        elif t == 0xD:
            o = self.fetch16()
            ea = (self.pc + o) & 0xFFFF
            self.cycles += 5
        elif t == 0xF:
            ea = self.fetch16()
            self.cycles += 2
        else:
            ea = rv  # ilegal
        if ind:
            ea = self.r16(ea)
            self.cycles += 3
        return ea

    def ea(self, mode):
        if mode == 1:
            return self.ea_direct()
        if mode == 2:
            return self.ea_indexed()
        return self.ea_ext()

    # operando de 8 bits según modo (0 imm, 1 dir, 2 idx, 3 ext)
    def op8(self, mode):
        if mode == 0:
            return self.fetch()
        return self.read(self.ea(mode))

    def op16(self, mode):
        if mode == 0:
            return self.fetch16()
        return self.r16(self.ea(mode))

    # --------------------------------------------------------- ALU
    def sub8(self, a, b, c=0):
        r = a - b - c
        f = self.cc & ~(NF | ZF | VF | CF)
        if r & 0x100:
            f |= CF
        r &= 0xFF
        if r & 0x80:
            f |= NF
        if r == 0:
            f |= ZF
        if (a ^ b) & (a ^ r) & 0x80:
            f |= VF
        self.cc = f
        return r

    def add8(self, a, b, c=0):
        r = a + b + c
        f = self.cc & ~(NF | ZF | VF | CF | HF)
        if r & 0x100:
            f |= CF
        if (a ^ b ^ r) & 0x10:
            f |= HF
        r &= 0xFF
        if r & 0x80:
            f |= NF
        if r == 0:
            f |= ZF
        if ~(a ^ b) & (a ^ r) & 0x80:
            f |= VF
        self.cc = f
        return r

    def sub16(self, a, b):
        r = a - b
        f = self.cc & ~(NF | ZF | VF | CF)
        if r & 0x10000:
            f |= CF
        r &= 0xFFFF
        if r & 0x8000:
            f |= NF
        if r == 0:
            f |= ZF
        if (a ^ b) & (a ^ r) & 0x8000:
            f |= VF
        self.cc = f
        return r

    def add16(self, a, b):
        r = a + b
        f = self.cc & ~(NF | ZF | VF | CF)
        if r & 0x10000:
            f |= CF
        r &= 0xFFFF
        if r & 0x8000:
            f |= NF
        if r == 0:
            f |= ZF
        if ~(a ^ b) & (a ^ r) & 0x8000:
            f |= VF
        self.cc = f
        return r

    # operaciones de lectura-modificación-escritura (00-0F, 40-7F)
    def rmw(self, op, v):
        """op = nibble bajo del opcode. Devuelve (resultado, escribir?)"""
        cc = self.cc
        if op == 0x0:  # NEG
            r = self.sub8(0, v)
            return r, True
        if op == 0x3:  # COM
            r = (~v) & 0xFF
            self.nz8(r)
            self.cc |= CF
            return r, True
        if op == 0x4:  # LSR
            r = v >> 1
            self.cc = (cc & ~(NF | ZF | CF)) | (v & 1) | (ZF if r == 0 else 0)
            return r, True
        if op == 0x6:  # ROR
            r = (v >> 1) | (0x80 if cc & CF else 0)
            self.cc = (cc & ~(NF | ZF | CF)) | (v & 1) | (ZF if r == 0 else 0) | (NF if r & 0x80 else 0)
            return r, True
        if op == 0x7:  # ASR
            r = (v >> 1) | (v & 0x80)
            self.cc = (cc & ~(NF | ZF | CF)) | (v & 1) | (ZF if r == 0 else 0) | (NF if r & 0x80 else 0)
            return r, True
        if op == 0x8:  # ASL/LSL
            r = (v << 1) & 0xFF
            f = cc & ~(NF | ZF | CF | VF)
            if v & 0x80:
                f |= CF
            if (v ^ (v << 1)) & 0x80:
                f |= VF
            if r & 0x80:
                f |= NF
            if r == 0:
                f |= ZF
            self.cc = f
            return r, True
        if op == 0x9:  # ROL
            r = ((v << 1) & 0xFF) | (1 if cc & CF else 0)
            f = cc & ~(NF | ZF | CF | VF)
            if v & 0x80:
                f |= CF
            if (v ^ (v << 1)) & 0x80:
                f |= VF
            if r & 0x80:
                f |= NF
            if r == 0:
                f |= ZF
            self.cc = f
            return r, True
        if op == 0xA:  # DEC
            r = (v - 1) & 0xFF
            self.nz8(r)
            if v == 0x80:
                self.cc |= VF
            return r, True
        if op == 0xC:  # INC
            r = (v + 1) & 0xFF
            self.nz8(r)
            if v == 0x7F:
                self.cc |= VF
            return r, True
        if op == 0xD:  # TST
            self.nz8(v)
            return v, False
        if op == 0xF:  # CLR
            self.cc = (cc & ~(NF | VF | CF)) | ZF
            return 0, True
        return v, False  # ilegales

    # ------------------------------------------------------ registros TFR/EXG
    def rget(self, n):
        return [self.d, self.x, self.y, self.u, self.s, self.pc, 0xFFFF, 0xFFFF,
                self.a | 0xFF00, self.b | 0xFF00, self.cc | 0xFF00, self.dp | 0xFF00,
                0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF][n]

    def rset(self, n, v):
        if n == 0:
            self.d = v & 0xFFFF
        elif n == 1:
            self.x = v & 0xFFFF
        elif n == 2:
            self.y = v & 0xFFFF
        elif n == 3:
            self.u = v & 0xFFFF
        elif n == 4:
            self.s = v & 0xFFFF
            self.nmi_armed = True
        elif n == 5:
            self.pc = v & 0xFFFF
        elif n == 8:
            self.a = v & 0xFF
        elif n == 9:
            self.b = v & 0xFF
        elif n == 10:
            self.cc = v & 0xFF
        elif n == 11:
            self.dp = v & 0xFF

    # ---------------------------------------------------------- condiciones
    def cond(self, c):
        cc = self.cc
        n = bool(cc & NF)
        z = bool(cc & ZF)
        v = bool(cc & VF)
        cy = bool(cc & CF)
        if c == 0:
            return True
        if c == 1:
            return False
        if c == 2:
            return not (cy or z)
        if c == 3:
            return cy or z
        if c == 4:
            return not cy
        if c == 5:
            return cy
        if c == 6:
            return not z
        if c == 7:
            return z
        if c == 8:
            return not v
        if c == 9:
            return v
        if c == 10:
            return not n
        if c == 11:
            return n
        if c == 12:
            return n == v
        if c == 13:
            return n != v
        if c == 14:
            return (n == v) and not z
        return z or (n != v)

    # -------------------------------------------------------- interrupciones
    def push_all(self):
        self.pushs16(self.pc)
        self.pushs16(self.u)
        self.pushs16(self.y)
        self.pushs16(self.x)
        self.pushs8(self.dp)
        self.pushs8(self.b)
        self.pushs8(self.a)
        self.pushs8(self.cc)

    def check_irq(self):
        if self.nmi_pending and self.nmi_armed:
            self.nmi_pending = False
            if not self.cwai:
                self.cc |= EF
                self.push_all()
            self.cwai = self.sync = False
            self.cc |= IF | FF
            self.pc = self.r16(0xFFFC)
            self.cycles += 19
            return True
        if self.firq_line and not self.cc & FF:
            self.sync = False
            if not self.cwai:
                self.cc &= ~EF
                self.pushs16(self.pc)
                self.pushs8(self.cc)
            self.cwai = False
            self.cc |= IF | FF
            self.pc = self.r16(0xFFF6)
            self.cycles += 10
            return True
        if self.irq_line and not self.cc & IF:
            self.sync = False
            if not self.cwai:
                self.cc |= EF
                self.push_all()
            self.cwai = False
            self.cc |= IF
            self.pc = self.r16(0xFFF8)
            self.cycles += 19
            if self.irq_ack:
                self.irq_ack()
            return True
        if self.irq_line or self.firq_line:
            self.sync = False
        return False

    # ----------------------------------------------------------- ejecución
    def run(self, cyc):
        target = self.cycles + cyc
        while self.cycles < target:
            self.check_irq()
            if self.cwai or self.sync:
                self.cycles = target
                break
            self.step()

    def step(self):
        pc = self.pc
        if self.hooks:
            h = self.hooks.get(pc)
            if h:
                h(self)
                if self.pc != pc:
                    return
        if self.trace:
            self.trace(self)
        op = self.fetch()
        hi = op >> 4
        lo = op & 0xF
        c0 = self.cycles
        if hi >= 8:
            self.exec_alu(op, hi, lo)
        elif hi == 0 or hi >= 4:
            # RMW: 0x direct, 4x A, 5x B, 6x idx, 7x ext
            if hi == 4:
                r, w = self.rmw(lo, self.a)
                if w:
                    self.a = r
                self.cycles += 2
            elif hi == 5:
                r, w = self.rmw(lo, self.b)
                if w:
                    self.b = r
                self.cycles += 2
            else:
                mode = 1 if hi == 0 else (2 if hi == 6 else 3)
                if lo == 0xE:  # JMP
                    self.pc = self.ea(mode)
                    self.cycles += 3
                    return
                ea = self.ea(mode)
                r, w = self.rmw(lo, self.read(ea))
                if w:
                    self.write(ea, r)
                self.cycles += 6
        elif hi == 1:
            self.exec_1x(lo)
        elif hi == 2:
            o = s8(self.fetch())
            if self.cond(lo):
                self.pc = (self.pc + o) & 0xFFFF
            self.cycles += 3
        else:
            self.exec_3x(lo)

    def exec_1x(self, lo):
        if lo == 0:
            self.page2()
        elif lo == 1:
            self.page3()
        elif lo == 2:  # NOP
            self.cycles += 2
        elif lo == 3:  # SYNC
            self.sync = True
            self.cycles += 4
        elif lo == 6:  # LBRA
            o = self.fetch16()
            self.pc = (self.pc + o) & 0xFFFF
            self.cycles += 5
        elif lo == 7:  # LBSR
            o = self.fetch16()
            self.pushs16(self.pc)
            self.pc = (self.pc + o) & 0xFFFF
            self.cycles += 9
        elif lo == 9:  # DAA
            a = self.a
            cf = 0
            hi_ = a >> 4
            lo_ = a & 0xF
            if lo_ > 9 or self.cc & HF:
                cf |= 0x06
            if hi_ > 9 or (self.cc & CF) or (hi_ > 8 and lo_ > 9):
                cf |= 0x60
            r = a + cf
            f = self.cc & ~(NF | ZF | VF)
            if r & 0x100:
                f |= CF
            r &= 0xFF
            if r & 0x80:
                f |= NF
            if r == 0:
                f |= ZF
            self.cc = f
            self.a = r
            self.cycles += 2
        elif lo == 0xA:  # ORCC
            self.cc |= self.fetch()
            self.cycles += 3
        elif lo == 0xC:  # ANDCC
            self.cc &= self.fetch()
            self.cycles += 3
        elif lo == 0xD:  # SEX
            self.a = 0xFF if self.b & 0x80 else 0
            self.nz16(self.d)
            self.cycles += 2
        elif lo == 0xE:  # EXG
            pb = self.fetch()
            r1, r2 = pb >> 4, pb & 0xF
            v1, v2 = self.rget(r1), self.rget(r2)
            self.rset(r1, v2)
            self.rset(r2, v1)
            self.cycles += 8
        elif lo == 0xF:  # TFR
            pb = self.fetch()
            self.rset(pb & 0xF, self.rget(pb >> 4))
            self.cycles += 6
        else:
            self.cycles += 2

    def exec_3x(self, lo):
        if lo <= 3:  # LEA
            ea = self.ea_indexed()
            if lo == 0:
                self.x = ea
                self.cc = (self.cc & ~ZF) | (ZF if ea == 0 else 0)
            elif lo == 1:
                self.y = ea
                self.cc = (self.cc & ~ZF) | (ZF if ea == 0 else 0)
            elif lo == 2:
                self.s = ea
                self.nmi_armed = True
            else:
                self.u = ea
            self.cycles += 4
        elif lo == 4:  # PSHS
            m = self.fetch()
            self.cycles += 5
            if m & 0x80:
                self.pushs16(self.pc); self.cycles += 2
            if m & 0x40:
                self.pushs16(self.u); self.cycles += 2
            if m & 0x20:
                self.pushs16(self.y); self.cycles += 2
            if m & 0x10:
                self.pushs16(self.x); self.cycles += 2
            if m & 0x08:
                self.pushs8(self.dp); self.cycles += 1
            if m & 0x04:
                self.pushs8(self.b); self.cycles += 1
            if m & 0x02:
                self.pushs8(self.a); self.cycles += 1
            if m & 0x01:
                self.pushs8(self.cc); self.cycles += 1
        elif lo == 5:  # PULS
            m = self.fetch()
            self.cycles += 5
            if m & 0x01:
                self.cc = self.pulls8(); self.cycles += 1
            if m & 0x02:
                self.a = self.pulls8(); self.cycles += 1
            if m & 0x04:
                self.b = self.pulls8(); self.cycles += 1
            if m & 0x08:
                self.dp = self.pulls8(); self.cycles += 1
            if m & 0x10:
                self.x = self.pulls16(); self.cycles += 2
            if m & 0x20:
                self.y = self.pulls16(); self.cycles += 2
            if m & 0x40:
                self.u = self.pulls16(); self.cycles += 2
            if m & 0x80:
                self.pc = self.pulls16(); self.cycles += 2
        elif lo == 6:  # PSHU
            m = self.fetch()
            self.cycles += 5
            def pu16(v):
                self.pushu8(v & 0xFF)
                self.pushu8(v >> 8)
            if m & 0x80:
                pu16(self.pc)
            if m & 0x40:
                pu16(self.s)
            if m & 0x20:
                pu16(self.y)
            if m & 0x10:
                pu16(self.x)
            if m & 0x08:
                self.pushu8(self.dp)
            if m & 0x04:
                self.pushu8(self.b)
            if m & 0x02:
                self.pushu8(self.a)
            if m & 0x01:
                self.pushu8(self.cc)
        elif lo == 7:  # PULU
            m = self.fetch()
            self.cycles += 5
            def pl16():
                h = self.pullu8()
                return (h << 8) | self.pullu8()
            if m & 0x01:
                self.cc = self.pullu8()
            if m & 0x02:
                self.a = self.pullu8()
            if m & 0x04:
                self.b = self.pullu8()
            if m & 0x08:
                self.dp = self.pullu8()
            if m & 0x10:
                self.x = pl16()
            if m & 0x20:
                self.y = pl16()
            if m & 0x40:
                self.s = pl16()
            if m & 0x80:
                self.pc = pl16()
        elif lo == 9:  # RTS
            self.pc = self.pulls16()
            self.cycles += 5
        elif lo == 0xA:  # ABX
            self.x = (self.x + self.b) & 0xFFFF
            self.cycles += 3
        elif lo == 0xB:  # RTI
            self.cc = self.pulls8()
            if self.cc & EF:
                self.a = self.pulls8()
                self.b = self.pulls8()
                self.dp = self.pulls8()
                self.x = self.pulls16()
                self.y = self.pulls16()
                self.u = self.pulls16()
                self.cycles += 9
            self.pc = self.pulls16()
            self.cycles += 6
        elif lo == 0xC:  # CWAI
            self.cc &= self.fetch()
            self.cc |= EF
            self.push_all()
            self.cwai = True
            self.cycles += 20
        elif lo == 0xD:  # MUL
            r = self.a * self.b
            self.d = r
            self.cc = (self.cc & ~(ZF | CF)) | (ZF if r == 0 else 0) | (CF if r & 0x80 else 0)
            self.cycles += 11
        elif lo == 0xF:  # SWI
            self.cc |= EF
            self.push_all()
            self.cc |= IF | FF
            self.pc = self.r16(0xFFFA)
            self.cycles += 19
        else:
            self.cycles += 2

    def exec_alu(self, op, hi, lo):
        mode = (hi - 8) & 3
        isb = hi >= 0xC
        self.cycles += (2, 4, 4, 5)[mode]
        if lo == 0x3:  # SUBD / ADDD
            v = self.op16(mode)
            if isb:
                self.d = self.add16(self.d, v)
            else:
                self.d = self.sub16(self.d, v)
            self.cycles += 2
            return
        if lo == 0xC:
            if isb:  # LDD
                v = self.op16(mode)
                self.d = v
                self.nz16(v)
            else:  # CMPX
                v = self.op16(mode)
                self.sub16(self.x, v)
            self.cycles += 1
            return
        if lo == 0xD:
            if isb:  # STD
                ea = self.ea(mode)
                v = self.d
                self.w16(ea, v)
                self.nz16(v)
            else:
                if mode == 0:  # BSR
                    o = s8(self.fetch())
                    self.pushs16(self.pc)
                    self.pc = (self.pc + o) & 0xFFFF
                else:  # JSR
                    ea = self.ea(mode)
                    self.pushs16(self.pc)
                    self.pc = ea
                self.cycles += 3
            return
        if lo == 0xE:  # LDX / LDU
            v = self.op16(mode)
            if isb:
                self.u = v
            else:
                self.x = v
            self.nz16(v)
            self.cycles += 1
            return
        if lo == 0xF:  # STX / STU
            ea = self.ea(mode)
            v = self.u if isb else self.x
            self.w16(ea, v)
            self.nz16(v)
            self.cycles += 1
            return
        if lo == 0x7:  # STA / STB
            ea = self.ea(mode)
            v = self.b if isb else self.a
            self.write(ea, v)
            self.nz8(v)
            return
        acc = self.b if isb else self.a
        v = self.op8(mode)
        if lo == 0x0:
            r = self.sub8(acc, v)
        elif lo == 0x1:
            self.sub8(acc, v)
            return
        elif lo == 0x2:
            r = self.sub8(acc, v, self.cc & CF)
        elif lo == 0x4:
            r = acc & v
            self.nz8(r)
        elif lo == 0x5:
            self.nz8(acc & v)
            return
        elif lo == 0x6:
            r = v
            self.nz8(r)
        elif lo == 0x8:
            r = acc ^ v
            self.nz8(r)
        elif lo == 0x9:
            r = self.add8(acc, v, self.cc & CF)
        elif lo == 0xA:
            r = acc | v
            self.nz8(r)
        else:  # 0xB ADD
            r = self.add8(acc, v)
        if isb:
            self.b = r
        else:
            self.a = r

    def page2(self):
        op = self.fetch()
        hi, lo = op >> 4, op & 0xF
        if hi == 2:  # long branches
            o = self.fetch16()
            if self.cond(lo):
                self.pc = (self.pc + o) & 0xFFFF
                self.cycles += 6
            else:
                self.cycles += 5
            return
        if op == 0x3F:  # SWI2
            self.cc |= EF
            self.push_all()
            self.pc = self.r16(0xFFF4)
            self.cycles += 20
            return
        if hi >= 8:
            mode = (hi - 8) & 3
            self.cycles += (5, 7, 7, 8)[mode]
            if lo == 3 and hi < 0xC:  # CMPD
                self.sub16(self.d, self.op16(mode))
                return
            if lo == 0xC and hi < 0xC:  # CMPY
                self.sub16(self.y, self.op16(mode))
                return
            if lo == 0xE:  # LDY / LDS
                v = self.op16(mode)
                if hi >= 0xC:
                    self.s = v
                    self.nmi_armed = True
                else:
                    self.y = v
                self.nz16(v)
                return
            if lo == 0xF:  # STY / STS
                ea = self.ea(mode)
                v = self.s if hi >= 0xC else self.y
                self.w16(ea, v)
                self.nz16(v)
                return
        self.cycles += 2

    def page3(self):
        op = self.fetch()
        hi, lo = op >> 4, op & 0xF
        if op == 0x3F:  # SWI3
            self.cc |= EF
            self.push_all()
            self.pc = self.r16(0xFFF2)
            self.cycles += 20
            return
        if 8 <= hi < 0xC:
            mode = (hi - 8) & 3
            self.cycles += (5, 7, 7, 8)[mode]
            if lo == 3:  # CMPU
                self.sub16(self.u, self.op16(mode))
                return
            if lo == 0xC:  # CMPS
                self.sub16(self.s, self.op16(mode))
                return
        self.cycles += 2
