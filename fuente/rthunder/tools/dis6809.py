"""Desensamblador 6809 con rastreo de flujo.

Uso como modulo: decode(mem, addr) -> Ins ; Disasm(prog, base).trace(seeds) ; .listing()
La sintaxis de salida la entiende asm6809.py y reensambla byte a byte:
  directo  <$xx      extendido  $xxxx      indexado con tamano explicito <n,R (8 bits) / >n,R (16 bits)
"""
import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from isa6809 import OPS, REGS_TFR, IDX_REG, PSH_S, PSH_U


class Ins:
    __slots__ = ('addr', 'size', 'mn', 'mode', 'ops', 'target', 'bytes', 'ref', 'ind')

    def __init__(self):
        self.target = None  # destino de salto/llamada
        self.ref = None     # direccion de datos referenciada (ext/dir/imm16)
        self.ind = False


def h8(v):
    return '$%02X' % (v & 0xff)


def h16(v):
    return '$%04X' % (v & 0xffff)


def sgn(v, bits):
    return v - (1 << bits) if v & (1 << (bits - 1)) else v


def _num(v):
    return ('-' + h8(-v) if v < 0 else h8(v)) if -256 < v < 256 else ('-' + h16(-v) if v < 0 else h16(v))


def decode_idx(mem, a, labeler=None):
    """Devuelve (texto, bytes_usados, ea_constante_o_None)."""
    pb = mem(a)
    r = IDX_REG[(pb >> 5) & 3]
    if not (pb & 0x80):
        off = sgn(pb & 0x1f, 5)
        return '%d,%s' % (off, r), 1, None
    ind = bool(pb & 0x10)
    t = pb & 0x0f
    n = 1
    ea = None
    if t == 0x0:
        s = ',%s+' % r
    elif t == 0x1:
        s = ',%s++' % r
    elif t == 0x2:
        s = ',-%s' % r
    elif t == 0x3:
        s = ',--%s' % r
    elif t == 0x4:
        s = ',%s' % r
    elif t == 0x5:
        s = 'B,%s' % r
    elif t == 0x6:
        s = 'A,%s' % r
    elif t == 0x8:
        s = '<%s,%s' % (_num(sgn(mem(a + 1), 8)), r); n = 2
    elif t == 0x9:
        s = '>%s,%s' % (_num(sgn((mem(a + 1) << 8) | mem(a + 2), 16)), r); n = 3
    elif t == 0xB:
        s = 'D,%s' % r
    elif t == 0xC:
        o = sgn(mem(a + 1), 8); ea = (a + 2 + o) & 0xffff
        s = '<%s,PCR' % (labeler(ea) if labeler else h16(ea)); n = 2
    elif t == 0xD:
        o = sgn((mem(a + 1) << 8) | mem(a + 2), 16); ea = (a + 3 + o) & 0xffff
        s = '>%s,PCR' % (labeler(ea) if labeler else h16(ea)); n = 3
    elif t == 0xF and ind:
        ea = (mem(a + 1) << 8) | mem(a + 2)
        s = h16(ea); n = 3
    else:
        return None, 1, None
    if ind:
        if t in (0x0, 0x2) or (not (pb & 0x80)):
            return None, 1, None
        s = '[' + s + ']'
    return s, n, ea


def decode(mem, addr, labeler=None):
    """mem: funcion addr->byte. Devuelve Ins o None si el opcode no es valido."""
    i = Ins()
    i.addr = addr
    a = addr
    op = mem(a); a += 1
    page = 0
    if op in (0x10, 0x11):
        page = op
        op = mem(a); a += 1
    k = (page, op)
    if k not in OPS:
        return None
    mn, mode = OPS[k]
    lab = labeler or h16
    i.mn, i.mode = mn, mode
    if mode == 'inh':
        i.ops = ''
    elif mode == 'imm8':
        i.ops = '#' + h8(mem(a)); a += 1
    elif mode == 'imm16':
        v = (mem(a) << 8) | mem(a + 1); a += 2
        i.ops = '#' + h16(v); i.ref = v
    elif mode == 'dir':
        i.ops = '<' + h8(mem(a)); i.ref = ('dp', mem(a)); a += 1
        if mn in ('JMP', 'JSR'):
            i.target = ('dp', i.ref[1])
    elif mode == 'ext':
        v = (mem(a) << 8) | mem(a + 1); a += 2
        i.ref = v
        if mn in ('JMP', 'JSR'):
            i.target = v
            i.ops = lab(v)
        else:
            i.ops = h16(v)
    elif mode == 'idx':
        s, n, ea = decode_idx(mem, a, labeler)
        if s is None:
            return None
        a += n
        i.ops = s
        i.ind = s.startswith('[')
        if ea is not None:
            i.ref = ea
            if mn in ('JMP', 'JSR') and not i.ind:
                i.target = ea
    elif mode == 'rel8':
        o = sgn(mem(a), 8); a += 1
        i.target = (a + o) & 0xffff
        i.ops = lab(i.target)
    elif mode == 'rel16':
        o = sgn((mem(a) << 8) | mem(a + 1), 16); a += 2
        i.target = (a + o) & 0xffff
        i.ops = lab(i.target)
    elif mode == 'reg':
        pb = mem(a); a += 1
        r1, r2 = REGS_TFR.get(pb >> 4), REGS_TFR.get(pb & 15)
        if r1 is None or r2 is None:
            return None
        i.ops = '%s,%s' % (r1, r2)
    elif mode in ('psh_s', 'psh_u'):
        pb = mem(a); a += 1
        tbl = PSH_S if mode == 'psh_s' else PSH_U
        i.ops = ','.join(n for b, n in tbl if pb & b) if pb else '#$00'
    i.size = a - addr
    i.bytes = bytes(mem(addr + j) for j in range(i.size))
    return i


def ends_flow(i):
    if i.mn in ('RTS', 'RTI', 'JMP', 'BRA', 'LBRA', 'SWI', 'SWI2', 'SWI3'):
        return True
    if i.mn in ('PULS', 'PULU') and 'PC' in i.ops.split(','):
        return i.mn == 'PULS'
    if i.mn == 'TFR' and i.ops.endswith(',PC'):
        return True
    return False


class Disasm:
    def __init__(self, prog, base=0x6000):
        self.prog = prog
        self.base = base
        self.end = base + len(prog)
        self.code = {}      # addr -> Ins
        self.owner = {}     # byte addr -> inicio de instruccion
        self.labels = {}    # addr -> nombre
        self.conflicts = []

    def mem(self, a):
        a &= 0xffff
        if self.base <= a < self.end:
            return self.prog[a - self.base]
        return 0

    def inrom(self, a):
        return self.base <= a < self.end

    def trace(self, seeds):
        work = list(seeds)
        while work:
            a = work.pop()
            while self.inrom(a) and a not in self.code:
                if a in self.owner:
                    self.conflicts.append(a)
                    break
                i = decode(self.mem, a)
                if i is None:
                    self.conflicts.append(a)
                    break
                self.code[a] = i
                for j in range(i.size):
                    self.owner[a + j] = a
                if isinstance(i.target, int) and self.inrom(i.target):
                    work.append(i.target)
                    self.labels.setdefault(i.target, 'L%04X' % i.target)
                if ends_flow(i):
                    break
                a += i.size

    def label(self, a):
        return self.labels.get(a, h16(a))

    def listing(self, comments=None, data_runs=None):
        comments = comments or {}
        out = []
        a = self.base
        while a < self.end:
            if a in self.code:
                i = decode(self.mem, a, labeler=self.label)
                lab = self.labels.get(a, '')
                c = comments.get(a, '')
                txt = '%-8s %-6s %s' % (lab, i.mn, i.ops)
                out.append('%04X: %-12s %-40s%s' % (a, i.bytes.hex(' ').upper(), txt, ('; ' + c) if c else ''))
                a += i.size
            else:
                # datos: hasta el siguiente codigo, en lineas de 16
                b = a
                while b < self.end and b not in self.code and b - a < 16:
                    b += 1
                d = bytes(self.mem(x) for x in range(a, b))
                lab = self.labels.get(a, '')
                out.append('%04X: %-12s %-8s FCB    %s' % (a, '', lab, ','.join(h8(x) for x in d)))
                a = b
        return '\n'.join(out)


    def source(self):
        """Fuente reensamblable (etiquetas + FCB para datos)."""
        out = ['        ORG    $%04X' % self.base]
        a = self.base
        while a < self.end:
            lab = self.labels.get(a, '')
            if a in self.code:
                i = decode(self.mem, a, labeler=self.label)
                out.append('%-8s %-6s %s' % (lab, i.mn, i.ops))
                a += i.size
            else:
                b = a
                while b < self.end and b not in self.code and b - a < 16 and (b == a or b not in self.labels):
                    b += 1
                out.append('%-8s FCB    %s' % (lab, ','.join(h8(self.mem(x)) for x in range(a, b))))
                a = b
        return '\n'.join(out) + '\n'
