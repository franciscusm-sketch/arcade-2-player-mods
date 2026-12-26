"""Ensamblador 6809 sencillo, compatible con la salida de dis6809.py.

Sintaxis:
  etiqueta  MNEMO  operandos   ; comentario
  Directivas: ORG expr | EQU (NOMBRE EQU expr) | FCB a,b,.. | FDB a,b,.. | FCC "texto" | RMB n
              FILL valor,n | ALIGN n | ASSERT expr[,"mensaje"] | INCLUDE "fichero"
  Etiquetas locales: empiezan por '.' y se asocian a la ultima etiqueta global.
  Modo directo: <expr     Extendido: expr (siempre 16 bits salvo '<')
  Indexado: n,R  <n,R (8 bits)  >n,R (16 bits)  ,R  ,R+  ,R++  ,-R  ,--R  A,R  B,R  D,R  expr,PCR  [..]
  Numeros: $hex  %bin  decimal  'c'   Operadores: + - * / % & | ^ << >> ~ ( )   '*' = direccion actual

Salida: assemble(text) -> (dict addr->byte, simbolos, listado)
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from isa6809 import REV, REGS_TFR_REV, PSH_S, PSH_U  # noqa: E402


class AsmError(Exception):
    pass


# ---------------- expresiones ----------------
_tok = re.compile(r"\s*(\$[0-9A-Fa-f]+|%[01]+|\d+|'.'|[A-Za-z_.@][A-Za-z0-9_.@]*|<<|>>|<=|>=|==|!=|[-+*/%&|^~()<>])")


class Expr:
    def __init__(self, asm, text, pc):
        self.asm, self.pc = asm, pc
        self.toks = []
        s = text.strip()
        pos = 0
        while pos < len(s):
            m = _tok.match(s, pos)
            if not m:
                raise AsmError('expresion no valida: %r' % text)
            self.toks.append(m.group(1))
            pos = m.end()
        self.i = 0
        self.unknown = False

    def peek(self):
        return self.toks[self.i] if self.i < len(self.toks) else None

    def take(self):
        t = self.peek()
        self.i += 1
        return t

    def parse(self):
        v = self.cmp()
        if self.peek() is not None:
            raise AsmError('sobra en expresion: %r' % self.toks[self.i:])
        return v

    def cmp(self):
        v = self.bor()
        while self.peek() in ('<', '>', '<=', '>=', '==', '!='):
            op = self.take(); r = self.bor()
            v = int({'<': v < r, '>': v > r, '<=': v <= r, '>=': v >= r, '==': v == r, '!=': v != r}[op])
        return v

    def bor(self):
        v = self.bxor()
        while self.peek() == '|':
            self.take(); v |= self.bxor()
        return v

    def bxor(self):
        v = self.band()
        while self.peek() == '^':
            self.take(); v ^= self.band()
        return v

    def band(self):
        v = self.shift()
        while self.peek() == '&':
            self.take(); v &= self.shift()
        return v

    def shift(self):
        v = self.add()
        while self.peek() in ('<<', '>>'):
            op = self.take(); r = self.add()
            v = v << r if op == '<<' else v >> r
        return v

    def add(self):
        v = self.mul()
        while self.peek() in ('+', '-'):
            op = self.take(); r = self.mul()
            v = v + r if op == '+' else v - r
        return v

    def mul(self):
        v = self.unary()
        while self.peek() in ('*', '/', '%'):
            op = self.take(); r = self.unary()
            if op == '*':
                v *= r
            elif r == 0:
                v = 0
            else:
                v = v // r if op == '/' else v % r
        return v

    def unary(self):
        t = self.peek()
        if t == '-':
            self.take(); return -self.unary()
        if t == '+':
            self.take(); return self.unary()
        if t == '~':
            self.take(); return ~self.unary()
        return self.atom()

    def atom(self):
        t = self.take()
        if t is None:
            raise AsmError('expresion incompleta')
        if t == '(':
            v = self.bor()
            if self.take() != ')':
                raise AsmError('falta )')
            return v
        if t == '*':
            return self.pc
        if t[0] == '$':
            return int(t[1:], 16)
        if t[0] == '%':
            return int(t[1:], 2)
        if t[0].isdigit():
            return int(t)
        if t[0] == "'":
            return ord(t[1])
        return self.asm.sym(t, self)


# ---------------- ensamblador ----------------
class Asm:
    def __init__(self):
        self.syms = {}
        self.pass_no = 0
        self.glob = ''

    def name(self, n):
        return (self.glob + n) if n.startswith('.') else n

    def sym(self, n, ex):
        n = self.name(n)
        if n in self.syms:
            return self.syms[n]
        if self.pass_no == 1:
            ex.unknown = True
            return 0
        raise AsmError('simbolo no definido: %s' % n)

    def ev(self, text, pc):
        e = Expr(self, text, pc)
        v = e.parse()
        return v, e.unknown

    def define(self, n, v):
        n = self.name(n)
        if self.pass_no == 1 and n in self.syms and self.syms[n] != v:
            raise AsmError('simbolo repetido: %s' % n)
        self.syms[n] = v

    # --- codificacion de indexado ---
    def enc_idx(self, s, pc_after_op, fixed):
        """fixed: dict linea->tamano decidido en pasada 1 (para estabilidad)."""
        ind = False
        s = s.strip()
        if s.startswith('['):
            if not s.endswith(']'):
                raise AsmError('falta ]')
            ind = True
            s = s[1:-1].strip()
        I = 0x10 if ind else 0
        if ',' not in s:
            if not ind:
                raise AsmError('indexado no valido')
            v, _ = self.ev(s, pc_after_op)
            return [0x9F, (v >> 8) & 0xff, v & 0xff]
        off, reg = s.rsplit(',', 1)
        off, reg = off.strip(), reg.strip().upper()
        rr = {'X': 0, 'Y': 0x20, 'U': 0x40, 'S': 0x60}
        # autoincrementos
        m = re.fullmatch(r'(-{0,2})([XYUS])(\+{0,2})', reg)
        if reg == 'PCR' or reg == 'PC':
            size = None
            if off.startswith('<'):
                size = 8; off = off[1:]
            elif off.startswith('>'):
                size = 16; off = off[1:]
            v, unk = self.ev(off, pc_after_op)
            if size is None:
                size = fixed.get('pcr', None)
                if size is None:
                    d = v - (pc_after_op + 2)
                    size = 8 if (not unk and -128 <= d <= 127) else 16
                    fixed['pcr'] = size
            if size == 8:
                d = v - (pc_after_op + 2)
                if self.pass_no == 2 and not -128 <= d <= 127:
                    raise AsmError('PCR fuera de rango')
                return [0x8C | I, d & 0xff]
            d = v - (pc_after_op + 3)
            return [0x8D | I, (d >> 8) & 0xff, d & 0xff]
        if not m:
            raise AsmError('registro indexado no valido: %s' % reg)
        pre, r, post = m.groups()
        rb = rr[r]
        if pre or post:
            if off:
                raise AsmError('autoincremento con desplazamiento')
            code = {('', '+'): 0x80, ('', '++'): 0x81, ('-', ''): 0x82, ('--', ''): 0x83}.get((pre, post))
            if code is None or (ind and code in (0x80, 0x82)):
                raise AsmError('modo indexado no valido')
            return [code | rb | I]
        if off == '':
            return [0x84 | rb | I]
        if off.upper() in ('A', 'B', 'D'):
            return [{'A': 0x86, 'B': 0x85, 'D': 0x8B}[off.upper()] | rb | I]
        size = None
        if off.startswith('<'):
            size = 8; off = off[1:]
        elif off.startswith('>'):
            size = 16; off = off[1:]
        v, unk = self.ev(off, pc_after_op)
        if size is None:
            size = fixed.get('idx', None)
            if size is None:
                if unk:
                    size = 16
                elif -16 <= v <= 15 and not ind:
                    size = 5
                elif -128 <= v <= 127:
                    size = 8
                else:
                    size = 16
                fixed['idx'] = size
        if size == 5:
            if self.pass_no == 2 and not -16 <= v <= 15:
                raise AsmError('desplazamiento de 5 bits fuera de rango')
            return [rb | (v & 0x1f)]
        if size == 8:
            if self.pass_no == 2 and not -128 <= v <= 127:
                raise AsmError('desplazamiento de 8 bits fuera de rango')
            return [0x88 | rb | I, v & 0xff]
        return [0x89 | rb | I, (v >> 8) & 0xff, v & 0xff]

    ALIAS = {'BLO': 'BCS', 'BHS': 'BCC', 'LBLO': 'LBCS', 'LBHS': 'LBCC'}

    def enc(self, mn, ops, pc, fixed):
        mn = mn.upper()
        mn = self.ALIAS.get(mn, mn)
        ops = ops.strip()

        def opc(mode):
            k = (mn, mode)
            if k not in REV:
                return None
            pg, op = REV[k]
            return ([pg] if pg else []) + [op]

        # sin operandos
        if opc('inh') is not None and ops == '':
            return opc('inh')
        if opc('rel8') is not None:
            o = opc('rel8')
            v, unk = self.ev(ops, pc)
            d = v - (pc + len(o) + 1)
            if self.pass_no == 2 and not -128 <= d <= 127:
                raise AsmError('salto corto fuera de rango (%d)' % d)
            return o + [d & 0xff]
        if opc('rel16') is not None:
            o = opc('rel16')
            v, unk = self.ev(ops, pc)
            d = v - (pc + len(o) + 2)
            return o + [(d >> 8) & 0xff, d & 0xff]
        if opc('reg') is not None:
            a, b = [x.strip().upper() for x in ops.split(',')]
            return opc('reg') + [(REGS_TFR_REV[a] << 4) | REGS_TFR_REV[b]]
        for md, tbl in (('psh_s', PSH_S), ('psh_u', PSH_U)):
            if opc(md) is not None:
                if ops.startswith('#'):
                    v, _ = self.ev(ops[1:], pc)
                    return opc(md) + [v & 0xff]
                mask = 0
                names = {n: b for b, n in tbl}
                for r in ops.split(','):
                    r = r.strip().upper()
                    if r == 'D':
                        mask |= 0x06
                    elif r in names:
                        mask |= names[r]
                    else:
                        raise AsmError('registro no valido en %s: %s' % (mn, r))
                return opc(md) + [mask]
        if ops.startswith('#'):
            if opc('imm8') is not None:
                v, _ = self.ev(ops[1:], pc)
                if self.pass_no == 2 and not -128 <= v <= 255:
                    raise AsmError('inmediato de 8 bits fuera de rango')
                return opc('imm8') + [v & 0xff]
            if opc('imm16') is not None:
                v, _ = self.ev(ops[1:], pc)
                return opc('imm16') + [(v >> 8) & 0xff, v & 0xff]
            raise AsmError('%s no admite inmediato' % mn)
        if ',' in ops or ops.startswith('['):
            o = opc('idx')
            if o is None:
                raise AsmError('%s no admite indexado' % mn)
            return o + self.enc_idx(ops, pc + len(o), fixed)
        if ops.startswith('<'):
            o = opc('dir')
            if o is None:
                raise AsmError('%s no admite directo' % mn)
            v, _ = self.ev(ops[1:], pc)
            return o + [v & 0xff]
        if ops.startswith('>'):
            ops = ops[1:]
        o = opc('ext')
        if o is None:
            raise AsmError('%s: operando no valido %r' % (mn, ops))
        v, _ = self.ev(ops, pc)
        return o + [(v >> 8) & 0xff, v & 0xff]

    # --- lineas ---
    def lines(self, text, fname='<texto>', depth=0):
        for n, ln in enumerate(text.splitlines(), 1):
            m = re.match(r'\s*INCLUDE\s+"([^"]+)"', ln, re.I)
            if m:
                p = os.path.join(self.basedir, m.group(1))
                yield from self.lines(open(p).read(), p, depth + 1)
                continue
            yield fname, n, ln

    def split(self, ln):
        # quita comentario (respetando comillas)
        out, q = '', None
        for ch in ln:
            if q:
                out += ch
                if ch == q:
                    q = None
            elif ch in '"':
                q = ch; out += ch
            elif ch == "'" and len(out) and out[-1] != ' ' and False:
                out += ch
            elif ch == ';':
                break
            else:
                out += ch
        s = out.rstrip()
        if not s.strip() or s.lstrip().startswith('*'):
            return None, None, None
        label = None
        if s[0] not in ' \t':
            parts = s.split(None, 1)
            label = parts[0].rstrip(':')
            s = parts[1] if len(parts) > 1 else ''
        s = s.strip()
        if not s:
            return label, None, ''
        parts = s.split(None, 1)
        return label, parts[0], (parts[1] if len(parts) > 1 else '')

    def assemble(self, text, basedir='.'):
        self.basedir = basedir
        fixed_all = {}
        listing = []
        for self.pass_no in (1, 2):
            pc = 0
            self.glob = ''
            out = {}
            listing = []
            for fname, n, ln in self.lines(text):
                key = (fname, n)
                try:
                    label, mn, ops = self.split(ln)
                    if label is None and mn is None:
                        continue
                    U = mn.upper() if mn else None
                    if label and not label.startswith('.') and U != 'EQU':
                        self.glob = label
                    if U == 'EQU':
                        v, _ = self.ev(ops, pc)
                        self.define(label, v)
                        continue
                    if label:
                        self.define(label, pc)
                    if mn is None:
                        continue
                    start = pc
                    data = []
                    if U == 'ORG':
                        pc, _ = self.ev(ops, pc)
                        continue
                    elif U == 'FCB':
                        for x in self.args(ops):
                            v, _ = self.ev(x, pc); data.append(v & 0xff)
                    elif U == 'FDB':
                        for x in self.args(ops):
                            v, _ = self.ev(x, pc); data += [(v >> 8) & 0xff, v & 0xff]
                    elif U == 'FCC':
                        m = re.fullmatch(r'\s*"(.*)"\s*', ops)
                        if not m:
                            raise AsmError('FCC necesita "texto"')
                        data = [ord(c) for c in m.group(1)]
                    elif U == 'RMB':
                        v, _ = self.ev(ops, pc); pc += v; continue
                    elif U == 'FILL':
                        a, b = self.args(ops)
                        v, _ = self.ev(a, pc); c, _ = self.ev(b, pc)
                        data = [v & 0xff] * c
                    elif U == 'ALIGN':
                        v, _ = self.ev(ops, pc); pc = (pc + v - 1) // v * v; continue
                    elif U == 'ASSERT':
                        if self.pass_no == 2:
                            a = self.args(ops)
                            v, _ = self.ev(a[0], pc)
                            if not v:
                                raise AsmError('ASSERT fallido: %s' % (a[1] if len(a) > 1 else a[0]))
                        continue
                    else:
                        fx = fixed_all.setdefault(key, {})
                        data = self.enc(mn, ops, pc, fx)
                    for j, b in enumerate(data):
                        a = (start + j) & 0xffff
                        if self.pass_no == 2 and a in out:
                            raise AsmError('solapamiento en $%04X' % a)
                        out[a] = b
                    pc = start + len(data)
                    if self.pass_no == 2:
                        listing.append('%04X: %-14s %s' % (start, bytes(data[:6]).hex(' ').upper(), ln))
                except AsmError as e:
                    raise AsmError('%s:%d: %s\n    %s' % (fname, n, e, ln))
        return out, dict(self.syms), '\n'.join(listing)

    @staticmethod
    def args(s):
        res, cur, q = [], '', False
        for ch in s:
            if ch == '"':
                q = not q
            if ch == ',' and not q:
                res.append(cur.strip()); cur = ''
            else:
                cur += ch
        if cur.strip():
            res.append(cur.strip())
        return res


def assemble(text, basedir='.'):
    return Asm().assemble(text, basedir)


if __name__ == '__main__':
    src = sys.argv[1]
    out, syms, lst = assemble(open(src).read(), os.path.dirname(os.path.abspath(src)))
    print('%d bytes, %d simbolos' % (len(out), len(syms)))
