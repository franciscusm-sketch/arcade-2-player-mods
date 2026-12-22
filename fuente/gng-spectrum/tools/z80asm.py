#!/usr/bin/env python3
"""Ensamblador Z80 de dos pasadas en Python puro.

Uso:  python z80asm.py fuente.asm salida.bin [--sym simbolos.txt] [--lst listado.lst]

Sintaxis:
  etiqueta:  instrucción  operandos   ; comentario
  .local     etiquetas locales (ámbito: última etiqueta global)
  Números:   123  $7F  #7F  0x7F  7Fh  %1010  0b1010  'A'
  Expresión: + - * / % & | ^ ~ << >> ( )  y $ = dirección actual
  Directivas: ORG, EQU (o =), DEFB/DB/BYTE, DEFW/DW/WORD, DEFS/DS (n[,relleno]),
              DEFM (cadena), INCBIN "f", INCLUDE "f", ALIGN n, ASSERT expr,
              DISPLAY "texto", expr  (muestra valores en la pasada final)
Instrucciones: todo el juego documentado (incluye IX/IY, CB, ED) y
              los registros ixh/ixl/iyh/iyl.
"""
import os
import re
import sys

R8 = {"b": 0, "c": 1, "d": 2, "e": 3, "h": 4, "l": 5, "a": 7}
R16 = {"bc": 0, "de": 1, "hl": 2, "sp": 3}
R16AF = {"bc": 0, "de": 1, "hl": 2, "af": 3}
CC = {"nz": 0, "z": 1, "nc": 2, "c": 3, "po": 4, "pe": 5, "p": 6, "m": 7}
ALU = {"add": 0, "adc": 1, "sub": 2, "sbc": 3, "and": 4, "xor": 5, "or": 6, "cp": 7}
ROT = {"rlc": 0, "rrc": 1, "rl": 2, "rr": 3, "sla": 4, "sra": 5, "sll": 6, "sl1": 6, "srl": 7}
SIMPLE = {
    "nop": [0x00], "rlca": [0x07], "rrca": [0x0F], "rla": [0x17], "rra": [0x1F],
    "daa": [0x27], "cpl": [0x2F], "scf": [0x37], "ccf": [0x3F], "halt": [0x76],
    "exx": [0xD9], "di": [0xF3], "ei": [0xFB],
    "neg": [0xED, 0x44], "retn": [0xED, 0x45], "reti": [0xED, 0x4D],
    "rrd": [0xED, 0x67], "rld": [0xED, 0x6F],
    "ldi": [0xED, 0xA0], "cpi": [0xED, 0xA1], "ini": [0xED, 0xA2], "outi": [0xED, 0xA3],
    "ldd": [0xED, 0xA8], "cpd": [0xED, 0xA9], "ind": [0xED, 0xAA], "outd": [0xED, 0xAB],
    "ldir": [0xED, 0xB0], "cpir": [0xED, 0xB1], "inir": [0xED, 0xB2], "otir": [0xED, 0xB3],
    "lddr": [0xED, 0xB8], "cpdr": [0xED, 0xB9], "indr": [0xED, 0xBA], "otdr": [0xED, 0xBB],
}


class AsmError(Exception):
    pass


# ---------------------------------------------------------------- expresiones
TOK = re.compile(r"""\s*(?:
    (?P<num>\$[0-9a-fA-F]+|\#[0-9a-fA-F]+|0x[0-9a-fA-F]+|%[01]+|0b[01]+|[0-9][0-9a-fA-F]*[hH]|[0-9]+)
   |(?P<chr>'(?:[^'\\]|\\.)')
   |(?P<id>[A-Za-z_.@][A-Za-z0-9_.@]*)
   |(?P<op><<|>>|<=|>=|==|!=|[-+*/%&|^~()$<>])
)""", re.X)


def parse_num(s):
    sl = s.lower()
    if sl.startswith("$") or sl.startswith("#"):
        return int(s[1:], 16)
    if sl.startswith("0x"):
        return int(s[2:], 16)
    if sl.startswith("%"):
        return int(s[1:], 2)
    if sl.startswith("0b") and len(s) > 2 and all(c in "01" for c in s[2:]):
        return int(s[2:], 2)
    if sl.endswith("h"):
        return int(s[:-1], 16)
    return int(s, 10)


class Expr:
    def __init__(self, asm):
        self.asm = asm

    def eval(self, text):
        toks = []
        pos = 0
        text = text.strip()
        while pos < len(text):
            m = TOK.match(text, pos)
            if not m or m.end() == pos:
                raise AsmError("expresión no válida: %r" % text)
            pos = m.end()
            if m.group("num"):
                toks.append(("n", parse_num(m.group("num"))))
            elif m.group("chr"):
                c = m.group("chr")[1:-1]
                c = bytes(c, "latin-1").decode("unicode_escape")
                toks.append(("n", ord(c)))
            elif m.group("id"):
                toks.append(("n", self.asm.lookup(m.group("id"))))
            else:
                o = m.group("op")
                if o == "$":
                    toks.append(("n", self.asm.pc))
                else:
                    toks.append(("o", o))
        self.t = toks
        self.i = 0
        v = self.e_cmp()
        if self.i != len(self.t):
            raise AsmError("sobra texto en expresión: %r" % text)
        return v

    def peek(self):
        return self.t[self.i] if self.i < len(self.t) else (None, None)

    def take(self, op):
        k, v = self.peek()
        if k == "o" and v == op:
            self.i += 1
            return True
        return False

    def e_cmp(self):
        v = self.e_or()
        for op, f in (("<=", lambda a, b: a <= b), (">=", lambda a, b: a >= b),
                      ("==", lambda a, b: a == b), ("!=", lambda a, b: a != b),
                      ("<", lambda a, b: a < b), (">", lambda a, b: a > b)):
            if self.take(op):
                return int(f(v, self.e_or()))
        return v

    def e_or(self):
        v = self.e_xor()
        while self.take("|"):
            v |= self.e_xor()
        return v

    def e_xor(self):
        v = self.e_and()
        while self.take("^"):
            v ^= self.e_and()
        return v

    def e_and(self):
        v = self.e_sh()
        while self.take("&"):
            v &= self.e_sh()
        return v

    def e_sh(self):
        v = self.e_add()
        while True:
            if self.take("<<"):
                v <<= self.e_add()
            elif self.take(">>"):
                v >>= self.e_add()
            else:
                return v

    def e_add(self):
        v = self.e_mul()
        while True:
            if self.take("+"):
                v += self.e_mul()
            elif self.take("-"):
                v -= self.e_mul()
            else:
                return v

    def e_mul(self):
        v = self.e_un()
        while True:
            if self.take("*"):
                v *= self.e_un()
            elif self.take("/"):
                d = self.e_un()
                v = v // d if d else 0
            elif self.take("%"):
                d = self.e_un()
                v = v % d if d else 0
            else:
                return v

    def e_un(self):
        if self.take("-"):
            return -self.e_un()
        if self.take("+"):
            return self.e_un()
        if self.take("~"):
            return ~self.e_un()
        if self.take("("):
            v = self.e_cmp()
            if not self.take(")"):
                raise AsmError("falta ')'")
            return v
        k, v = self.peek()
        if k == "n":
            self.i += 1
            return v
        raise AsmError("se esperaba un valor")


def split_ops(s):
    """Separa operandos por comas respetando comillas y paréntesis."""
    out, cur, depth, q = [], "", 0, None
    for ch in s:
        if q:
            cur += ch
            if ch == q:
                q = None
            continue
        if ch in "\"'":
            q = ch
            cur += ch
        elif ch == "(":
            depth += 1
            cur += ch
        elif ch == ")":
            depth -= 1
            cur += ch
        elif ch == "," and depth == 0:
            out.append(cur.strip())
            cur = ""
        else:
            cur += ch
    if cur.strip():
        out.append(cur.strip())
    return out


def strip_comment(line):
    q = None
    for i, ch in enumerate(line):
        if q:
            if ch == q:
                q = None
        elif ch in "\"'":
            # apóstrofo de af' no abre cadena
            if ch == "'" and line[max(0, i - 2):i].lower() == "af":
                continue
            q = ch
        elif ch == ";":
            return line[:i]
    return line


class Asm:
    def __init__(self):
        self.symbols = {}
        self.out = {}
        self.pc = 0
        self.passno = 1
        self.glabel = ""
        self.expr = Expr(self)
        self.lst = []
        self.display = []

    # ----------------------------------------------------------- símbolos
    def fullname(self, name):
        if name.startswith("."):
            return self.glabel + name
        return name

    def lookup(self, name):
        n = self.fullname(name)
        if n in self.symbols:
            return self.symbols[n]
        if n.lower() in self.symbols_ci:
            return self.symbols[self.symbols_ci[n.lower()]]
        if self.passno == 1:
            return 0
        raise AsmError("símbolo no definido: %s" % n)

    def define(self, name, val):
        n = self.fullname(name)
        if not name.startswith("."):
            self.glabel = name
        if self.passno == 1 and n in self.symbols and self.symbols[n] != val:
            raise AsmError("símbolo duplicado: %s" % n)
        self.symbols[n] = val
        self.symbols_ci[n.lower()] = n

    def ev(self, s):
        return self.expr.eval(s)

    # ----------------------------------------------------------- emisión
    def emit(self, bs):
        for b in bs:
            if self.passno == 2:
                self.out[self.pc & 0xFFFF] = b & 0xFF
            self.pc += 1

    # ----------------------------------------------------------- operandos
    def classify(self, op):
        """Devuelve (tipo, valor). Tipos: r8 r16 af af_ ix iy ixh.. (rr) (ixd) (nn) nn cc i r (c)"""
        o = op.strip()
        ol = o.lower()
        if ol in R8:
            return ("r8", R8[ol])
        if ol in ("ixh", "ixl", "iyh", "iyl"):
            return ("xr8", ol)
        if ol in R16:
            return ("r16", ol)
        if ol in ("ix", "iy"):
            return ("ixy", ol)
        if ol == "af":
            return ("af", 0)
        if ol == "af'":
            return ("af_", 0)
        if ol in ("i", "r"):
            return ("ir", ol)
        if ol.startswith("(") and ol.endswith(")") and self._balanced(ol[1:-1]):
            inner = ol[1:-1].strip()
            if inner in ("hl", "bc", "de", "sp", "c"):
                return ("ind", inner)
            m = re.match(r"^(ix|iy)\s*([+-].*)?$", inner)
            if m:
                d = self.ev(m.group(2)) if m.group(2) else 0
                return ("ixd", (m.group(1), d))
            return ("mem", self.ev(o[1:-1]))
        return ("imm", o)

    @staticmethod
    def _balanced(s):
        d = 0
        for ch in s:
            if ch == "(":
                d += 1
            elif ch == ")":
                d -= 1
                if d < 0:
                    return False
        return d == 0

    def imm(self, s):
        return self.ev(s)

    # ------------------------------------------------------------ instrucción
    def instr(self, mn, ops):
        mn = mn.lower()
        if mn in SIMPLE and not ops:
            return SIMPLE[mn]
        cl = [self.classify(o) for o in ops]
        n = len(ops)

        def pfx(name):
            return [0xDD] if name in ("ix", "ixh", "ixl") else [0xFD]

        def d8(v):
            if self.passno == 2 and not -128 <= v <= 127:
                raise AsmError("desplazamiento fuera de rango: %d" % v)
            return v & 0xFF

        def w(v):
            return [v & 0xFF, (v >> 8) & 0xFF]

        def r8code(c):
            """r8, (hl), xr8 -> (prefijo, código, extra)"""
            t, v = c
            if t == "r8":
                return [], v, []
            if t == "ind" and v == "hl":
                return [], 6, []
            if t == "xr8":
                return pfx(v), 4 if v.endswith("h") else 5, []
            if t == "ixd":
                return pfx(v[0]), 6, [d8(v[1])]
            return None

        if mn == "ld":
            a, b = cl
            ra, rb = r8code(a), r8code(b)
            if ra and rb:
                if ra[2] and rb[2]:
                    raise AsmError("ld no válido")
                p = ra[0] or rb[0]
                return p + [0x40 | ra[1] << 3 | rb[1]] + ra[2] + rb[2]
            if ra and b[0] == "imm":
                return ra[0] + [0x06 | ra[1] << 3] + ra[2] + [self.imm(ops[1]) & 0xFF]
            if a == ("r8", 7):
                if b == ("ind", "bc"):
                    return [0x0A]
                if b == ("ind", "de"):
                    return [0x1A]
                if b[0] == "mem":
                    return [0x3A] + w(b[1])
                if b == ("ir", "i"):
                    return [0xED, 0x57]
                if b == ("ir", "r"):
                    return [0xED, 0x5F]
            if b == ("r8", 7):
                if a == ("ind", "bc"):
                    return [0x02]
                if a == ("ind", "de"):
                    return [0x12]
                if a[0] == "mem":
                    return [0x32] + w(a[1])
                if a == ("ir", "i"):
                    return [0xED, 0x47]
                if a == ("ir", "r"):
                    return [0xED, 0x4F]
            if a[0] == "r16" and b[0] == "imm":
                return [0x01 | R16[a[1]] << 4] + w(self.imm(ops[1]))
            if a[0] == "ixy" and b[0] == "imm":
                return pfx(a[1]) + [0x21] + w(self.imm(ops[1]))
            if a[0] == "r16" and b[0] == "mem":
                if a[1] == "hl":
                    return [0x2A] + w(b[1])
                return [0xED, 0x4B | R16[a[1]] << 4] + w(b[1])
            if a[0] == "ixy" and b[0] == "mem":
                return pfx(a[1]) + [0x2A] + w(b[1])
            if a[0] == "mem" and b[0] == "r16":
                if b[1] == "hl":
                    return [0x22] + w(a[1])
                return [0xED, 0x43 | R16[b[1]] << 4] + w(a[1])
            if a[0] == "mem" and b[0] == "ixy":
                return pfx(b[1]) + [0x22] + w(a[1])
            if a == ("r16", "sp"):
                if b == ("r16", "hl"):
                    return [0xF9]
                if b[0] == "ixy":
                    return pfx(b[1]) + [0xF9]
            raise AsmError("ld no soportado: %s" % ",".join(ops))

        if mn in ("push", "pop"):
            base = 0xC5 if mn == "push" else 0xC1
            a = cl[0]
            if a[0] in ("r16", "af") and (a[0] == "af" or a[1] != "sp"):
                code = 3 if a[0] == "af" else R16AF[a[1]]
                return [base | code << 4]
            if a[0] == "ixy":
                return pfx(a[1]) + [base | 2 << 4]
            raise AsmError("push/pop no válido")

        if mn == "ex":
            a, b = [o.lower().replace(" ", "") for o in ops]
            if a == "de" and b == "hl":
                return [0xEB]
            if a == "af" and b == "af'":
                return [0x08]
            if a == "(sp)" and b == "hl":
                return [0xE3]
            if a == "(sp)" and b in ("ix", "iy"):
                return pfx(b) + [0xE3]
            raise AsmError("ex no válido")

        if mn in ALU:
            if n == 2 and mn in ("add", "adc", "sbc") and cl[0][0] in ("r16", "ixy"):
                a, b = cl
                if a == ("r16", "hl") and b[0] == "r16":
                    if mn == "add":
                        return [0x09 | R16[b[1]] << 4]
                    return [0xED, (0x4A if mn == "adc" else 0x42) | R16[b[1]] << 4]
                if a[0] == "ixy" and mn == "add":
                    if b[0] == "r16" and b[1] != "hl":
                        return pfx(a[1]) + [0x09 | R16[b[1]] << 4]
                    if b == a:
                        return pfx(a[1]) + [0x29]
                raise AsmError("aritmética 16 bits no válida")
            src = cl[-1]
            if n == 2 and cl[0] != ("r8", 7):
                raise AsmError("%s: el primer operando debe ser a" % mn)
            r = r8code(src)
            if r:
                return r[0] + [0x80 | ALU[mn] << 3 | r[1]] + r[2]
            return [0xC6 | ALU[mn] << 3, self.imm(ops[-1]) & 0xFF]

        if mn in ("inc", "dec"):
            a = cl[0]
            if a[0] == "r16":
                return [(0x03 if mn == "inc" else 0x0B) | R16[a[1]] << 4]
            if a[0] == "ixy":
                return pfx(a[1]) + [0x23 if mn == "inc" else 0x2B]
            r = r8code(a)
            if r:
                return r[0] + [(0x04 if mn == "inc" else 0x05) | r[1] << 3] + r[2]
            raise AsmError("inc/dec no válido")

        if mn in ROT or mn in ("bit", "set", "res"):
            if mn in ROT:
                base = ROT[mn] << 3
                tgt = cl[0]
                extra = cl[1] if n > 1 else None
            else:
                bitn = self.ev(ops[0])
                base = {"bit": 0x40, "res": 0x80, "set": 0xC0}[mn] | (bitn & 7) << 3
                tgt = cl[1]
                extra = cl[2] if n > 2 else None
            if tgt[0] == "ixd":
                op = base | 6
                if extra and extra[0] == "r8":
                    op = base | extra[1]
                return pfx(tgt[1][0]) + [0xCB, d8(tgt[1][1]), op]
            r = r8code(tgt)
            if r and not r[0]:
                return [0xCB, base | r[1]]
            raise AsmError("%s no válido" % mn)

        if mn == "jp":
            if n == 1:
                a = cl[0]
                if a == ("ind", "hl"):
                    return [0xE9]
                if a[0] == "ind" and False:
                    pass
                ol = ops[0].lower().replace(" ", "")
                if ol in ("(ix)", "(iy)"):
                    return pfx(ol[1:3]) + [0xE9]
                return [0xC3] + w(self.imm(ops[0]))
            return [0xC2 | CC[ops[0].lower()] << 3] + w(self.imm(ops[1]))

        if mn in ("jr", "djnz"):
            tgt = self.imm(ops[-1])
            off = tgt - (self.pc + 2)
            if self.passno == 2 and not -128 <= off <= 127:
                raise AsmError("salto relativo fuera de rango (%d)" % off)
            if mn == "djnz":
                return [0x10, off & 0xFF]
            if n == 1:
                return [0x18, off & 0xFF]
            c = CC[ops[0].lower()]
            if c > 3:
                raise AsmError("jr: condición no válida")
            return [0x20 | c << 3, off & 0xFF]

        if mn == "call":
            if n == 1:
                return [0xCD] + w(self.imm(ops[0]))
            return [0xC4 | CC[ops[0].lower()] << 3] + w(self.imm(ops[1]))

        if mn == "ret":
            if n == 0:
                return [0xC9]
            return [0xC0 | CC[ops[0].lower()] << 3]

        if mn == "rst":
            v = self.ev(ops[0])
            return [0xC7 | (v & 0x38)]

        if mn == "im":
            return [0xED, {0: 0x46, 1: 0x56, 2: 0x5E}[self.ev(ops[0])]]

        if mn == "in":
            if n == 1 and cl[0] == ("ind", "c"):
                return [0xED, 0x70]
            a, b = cl
            if a == ("r8", 7) and b[0] == "mem":
                return [0xDB, b[1] & 0xFF]
            if b == ("ind", "c") and a[0] == "r8":
                return [0xED, 0x40 | a[1] << 3]
            if b == ("ind", "c") and ops[0].lower() == "f":
                return [0xED, 0x70]
            raise AsmError("in no válido")

        if mn == "out":
            a, b = cl
            if a[0] == "mem" and b == ("r8", 7):
                return [0xD3, a[1] & 0xFF]
            if a == ("ind", "c") and b[0] == "r8":
                return [0xED, 0x41 | b[1] << 3]
            if a == ("ind", "c") and ops[1].strip() == "0":
                return [0xED, 0x71]
            raise AsmError("out no válido")

        raise AsmError("instrucción desconocida: %s %s" % (mn, ",".join(ops)))

    # -------------------------------------------------------------- líneas
    def assemble_file(self, path):
        lines = open(path, encoding="utf-8").read().split("\n")
        base = os.path.dirname(os.path.abspath(path))
        for no, raw in enumerate(lines, 1):
            try:
                self.line(raw, base)
            except AsmError as e:
                raise AsmError("%s:%d: %s\n    %s" % (os.path.basename(path), no, e, raw.strip()))
            except (ValueError, KeyError, IndexError) as e:
                raise AsmError("%s:%d: error (%s)\n    %s" % (os.path.basename(path), no, e, raw.strip()))

    def line(self, raw, base):
        s = strip_comment(raw).rstrip()
        if not s.strip():
            return
        start = self.pc
        label = None
        m = re.match(r"^([A-Za-z_.@][A-Za-z0-9_.@]*):?(?=\s|$|:)", s)
        rest = s
        if m and (s[0] not in " \t"):
            label = m.group(1)
            rest = s[m.end():]
            if rest.startswith(":"):
                rest = rest[1:]
        rest = rest.strip()
        parts = rest.split(None, 1)
        mn = parts[0].lower() if parts else ""
        args = parts[1] if len(parts) > 1 else ""
        if mn in ("equ", "=") or (rest.startswith("=")):
            if rest.startswith("=") and mn != "=":
                args = rest[1:]
            self.define(label, self.ev(args))
            return
        if label:
            self.define(label, self.pc)
        if not mn:
            return
        if mn == "org":
            self.pc = self.ev(args)
            return
        if mn in ("defb", "db", "byte", "defm", "dm"):
            bs = []
            for o in split_ops(args):
                if o[0] in "\"" or (o[0] == "'" and len(o) > 3):
                    bs += list(bytes(o[1:-1], "latin-1").decode("unicode_escape").encode("latin-1"))
                else:
                    bs.append(self.ev(o) & 0xFF)
            self.emit(bs)
        elif mn in ("defw", "dw", "word"):
            for o in split_ops(args):
                v = self.ev(o)
                self.emit([v & 0xFF, (v >> 8) & 0xFF])
        elif mn in ("defs", "ds", "block"):
            o = split_ops(args)
            cnt = self.ev(o[0])
            fill = self.ev(o[1]) if len(o) > 1 else 0
            self.emit([fill] * cnt)
        elif mn == "align":
            a = self.ev(args)
            while self.pc % a:
                self.emit([0])
        elif mn == "incbin":
            fn = args.strip().strip("\"")
            data = open(os.path.join(base, fn), "rb").read()
            self.emit(data)
        elif mn == "include":
            fn = args.strip().strip("\"")
            self.assemble_file(os.path.join(base, fn))
        elif mn == "assert":
            if self.passno == 2 and not self.ev(args):
                raise AsmError("ASSERT falló: %s" % args)
        elif mn == "display":
            if self.passno == 2:
                txt = []
                for o in split_ops(args):
                    if o.startswith("\""):
                        txt.append(o[1:-1])
                    else:
                        v = self.ev(o)
                        txt.append("%d ($%04X)" % (v, v & 0xFFFF))
                self.display.append(" ".join(txt))
        else:
            ops = split_ops(args) if args else []
            bs = self.instr(mn, ops)
            self.emit(bs)
        if self.passno == 2:
            self.lst.append("%04X  %-12s %s" % (start & 0xFFFF, "", raw.rstrip()))

    def run(self, path):
        for p in (1, 2):
            self.passno = p
            self.pc = 0
            self.glabel = ""
            if p == 1:
                self.symbols = {}
                self.symbols_ci = {}
            self.out = {}
            self.lst = []
            self.display = []
            self.assemble_file(path)
        return self.out


def image(out):
    if not out:
        return 0, b""
    lo, hi = min(out), max(out)
    b = bytearray(hi - lo + 1)
    for a, v in out.items():
        b[a - lo] = v
    return lo, bytes(b)


def main():
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("out")
    ap.add_argument("--sym")
    ap.add_argument("--lst")
    a = ap.parse_args()
    asm = Asm()
    try:
        out = asm.run(a.src)
    except AsmError as e:
        print("ERROR:", e)
        sys.exit(1)
    lo, data = image(out)
    open(a.out, "wb").write(data)
    for d in asm.display:
        print(d)
    print("Ensamblado: $%04X-$%04X (%d bytes)" % (lo, lo + len(data) - 1, len(data)))
    if a.sym:
        with open(a.sym, "w") as f:
            for k, v in sorted(asm.symbols.items(), key=lambda kv: kv[1]):
                f.write("%-32s $%04X\n" % (k, v & 0xFFFF))
    if a.lst:
        open(a.lst, "w").write("\n".join(asm.lst) + "\n")


if __name__ == "__main__":
    main()
