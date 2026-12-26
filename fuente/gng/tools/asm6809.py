"""Ensamblador Motorola 6809 de dos pasadas (sintaxis Motorola).

Uso como módulo:  Asm().assemble(texto) -> {dir: bytes}, símbolos, listado
Uso en línea:     python asm6809.py fuente.asm salida.bin

Sintaxis:
  etiqueta:  o  etiqueta  (en columna 0)      comentarios con ';' o '*' en columna 0
  ORG expr   EQU   FCB a,b   FDB a,b   FCC "texto"   RMB n
  <expr  = directo   >expr = extendido (por defecto extendido si no es '<')
  Indexado: ,X  n,X  A,X  B,X  D,X  ,X+  ,X++  ,-X  ,--X  n,PCR  [ ... ]  [dir]
  Expresiones: + - * / & | << >> ~ ( )  $hex %bin 'c'  decimal  *=PC actual
"""
import re, sys

INH = {"ABX": [0x3A], "ASLA": [0x48], "ASLB": [0x58], "ASRA": [0x47], "ASRB": [0x57], "CLRA": [0x4F], "CLRB": [0x5F],
       "COMA": [0x43], "COMB": [0x53], "DAA": [0x19], "DECA": [0x4A], "DECB": [0x5A], "INCA": [0x4C], "INCB": [0x5C],
       "LSLA": [0x48], "LSLB": [0x58], "LSRA": [0x44], "LSRB": [0x54], "MUL": [0x3D], "NEGA": [0x40], "NEGB": [0x50],
       "NOP": [0x12], "ROLA": [0x49], "ROLB": [0x59], "RORA": [0x46], "RORB": [0x56], "RTI": [0x3B], "RTS": [0x39],
       "SEX": [0x1D], "SWI": [0x3F], "SWI2": [0x10, 0x3F], "SWI3": [0x11, 0x3F], "SYNC": [0x13], "TSTA": [0x4D],
       "TSTB": [0x5D]}
# (inm, dir, idx, ext), ancho del inmediato
ALU = {}
def _alu(name, base, wide=False, pre=None, imm=True):
    ALU[name] = (base, wide, pre, imm)
for i, n in enumerate(["SUBA", "CMPA", "SBCA", None, "ANDA", "BITA", "LDA", None, "EORA", "ADCA", "ORA", "ADDA"]):
    if n: _alu(n, 0x80 + i)
_alu("STA", 0x87, imm=False)
for i, n in enumerate(["SUBB", "CMPB", "SBCB", None, "ANDB", "BITB", "LDB", None, "EORB", "ADCB", "ORB", "ADDB"]):
    if n: _alu(n, 0xC0 + i)
_alu("STB", 0xC7, imm=False)
_alu("SUBD", 0x83, True); _alu("ADDD", 0xC3, True); _alu("CMPX", 0x8C, True); _alu("LDX", 0x8E, True)
_alu("STX", 0x8F, True, imm=False); _alu("LDD", 0xCC, True); _alu("STD", 0xCD, True, imm=False)
_alu("LDU", 0xCE, True); _alu("STU", 0xCF, True, imm=False)
_alu("CMPD", 0x83, True, 0x10); _alu("CMPY", 0x8C, True, 0x10); _alu("LDY", 0x8E, True, 0x10)
_alu("STY", 0x8F, True, 0x10, imm=False); _alu("LDS", 0xCE, True, 0x10); _alu("STS", 0xCF, True, 0x10, imm=False)
_alu("CMPU", 0x83, True, 0x11); _alu("CMPS", 0x8C, True, 0x11)
_alu("JSR", 0x8D, imm=False)
RMW = {"NEG": 0, "COM": 3, "LSR": 4, "ROR": 6, "ASR": 7, "ASL": 8, "LSL": 8, "ROL": 9, "DEC": 0xA, "INC": 0xC,
       "TST": 0xD, "JMP": 0xE, "CLR": 0xF}
BR = ["BRA", "BRN", "BHI", "BLS", "BCC", "BCS", "BNE", "BEQ", "BVC", "BVS", "BPL", "BMI", "BGE", "BLT", "BGT", "BLE"]
BRALIAS = {"BHS": "BCC", "BLO": "BCS"}
LEA = {"LEAX": 0x30, "LEAY": 0x31, "LEAS": 0x32, "LEAU": 0x33}
REGN = {"D": 0, "X": 1, "Y": 2, "U": 3, "S": 4, "PC": 5, "A": 8, "B": 9, "CC": 10, "DP": 11}
IXREG = {"X": 0, "Y": 0x20, "U": 0x40, "S": 0x60}


class AsmError(Exception):
    pass


class Asm:
    def __init__(self, symbols=None):
        self.sym = dict(symbols or {})

    # ------------------------------------------------------------ expresiones
    def val(self, e, pc, must=True):
        e = e.strip()
        if not e:
            raise AsmError("expresión vacía")
        toks = re.findall(r"\$[0-9A-Fa-f]+|%[01]+|'.'|\d+|[A-Za-z_\.@][\w\.@]*|<<|>>|[-+*/&|~()^]", e)
        out = []
        prev_val = False
        for t in toks:
            if t[0] == "$":
                out.append(str(int(t[1:], 16))); prev_val = True
            elif t[0] == "%" and len(t) > 1:
                out.append(str(int(t[1:], 2))); prev_val = True
            elif t[0] == "'":
                out.append(str(ord(t[1]))); prev_val = True
            elif t.isdigit():
                out.append(t); prev_val = True
            elif t[0].isalpha() or t[0] in "_.@":
                u = t.upper()
                if u in self.sym:
                    out.append(str(self.sym[u]))
                elif must:
                    raise AsmError("símbolo no definido: " + t)
                else:
                    out.append("0")
                prev_val = True
            elif t == "*" and not prev_val:
                out.append(str(pc)); prev_val = True
            elif t == "/":
                out.append("//"); prev_val = False
            else:
                out.append(t); prev_val = t == ")"
        return int(eval(" ".join(out), {}, {}))

    # ---------------------------------------------------------------- indexado
    def indexed(self, s, pc_next_base, pass2):
        """Devuelve lista de bytes del postbyte y extensiones; pc_next_base = dirección del postbyte."""
        ind = 0
        s = s.strip()
        if s.startswith("["):
            if not s.endswith("]"):
                raise AsmError("falta ]")
            s = s[1:-1].strip()
            ind = 0x10
            if "," not in s:          # [dir extendida]
                v = self.val(s, pc_next_base, pass2) & 0xFFFF
                return [0x9F, v >> 8, v & 0xFF]
        off, reg = s.rsplit(",", 1)
        off = off.strip(); reg = reg.strip().upper()
        if reg in ("PCR", "PC"):
            forced8 = off.startswith("<"); forced16 = off.startswith(">")
            v = self.val(off.lstrip("<>"), pc_next_base, pass2) if off else 0
            o8 = v - (pc_next_base + 2)
            if not forced16 and (forced8 or -128 <= o8 <= 127):
                return [0x8C | ind, o8 & 0xFF]
            o16 = v - (pc_next_base + 3)
            return [0x8D | ind, (o16 >> 8) & 0xFF, o16 & 0xFF]
        m = re.match(r"^(-{0,2})([XYUS])(\+{0,2})$", reg)
        if not m:
            raise AsmError("registro índice: " + reg)
        pre, r, post = m.groups()
        rb = IXREG[r]
        if pre or post:
            if off:
                raise AsmError("auto inc/dec con desplazamiento")
            code = {"+": 0, "++": 1}.get(post) if post else {"-": 2, "--": 3}[pre]
            if ind and code in (0, 2):
                raise AsmError("indirecto no admite ,R+ / ,-R")
            return [0x80 | rb | code | ind]
        if off == "":
            return [0x84 | rb | ind]
        if off.upper() in ("A", "B", "D"):
            return [0x80 | rb | {"B": 5, "A": 6, "D": 0xB}[off.upper()] | ind]
        forced8 = off.startswith("<"); forced16 = off.startswith(">")
        v = self.val(off.lstrip("<>"), pc_next_base, pass2)
        if forced16:
            return [0x89 | rb | ind, (v >> 8) & 0xFF, v & 0xFF]
        if not forced8 and v == 0 and not ind and off.lstrip("<>").strip() not in ("0",):
            pass
        if not forced8 and -16 <= v <= 15 and not ind:
            return [rb | (v & 0x1F)]
        if -128 <= v <= 127:
            return [0x88 | rb | ind, v & 0xFF]
        return [0x89 | rb | ind, (v >> 8) & 0xFF, v & 0xFF]

    def regmask(self, ops, other):
        m = 0
        names = {"CC": 1, "A": 2, "B": 4, "DP": 8, "X": 0x10, "Y": 0x20, other: 0x40, "PC": 0x80, "D": 6}
        for r in ops.split(","):
            r = r.strip().upper()
            if not r:
                continue
            if r not in names:
                raise AsmError("registro en PSH/PUL: " + r)
            m |= names[r]
        return m

    # ----------------------------------------------------------- instrucción
    def instr(self, mn, ops, pc, pass2):
        mn = mn.upper()
        mn = BRALIAS.get(mn, mn)
        if mn.startswith("L") and BRALIAS.get(mn[1:]):
            mn = "L" + BRALIAS[mn[1:]]
        if mn in INH:
            return list(INH[mn])
        if mn in BR:
            t = self.val(ops, pc, pass2)
            o = t - (pc + 2)
            if pass2 and not -128 <= o <= 127:
                raise AsmError("salto corto fuera de rango (%d)" % o)
            return [0x20 + BR.index(mn), o & 0xFF]
        if mn == "BSR":
            t = self.val(ops, pc, pass2) if pass2 else pc + 2
            o = t - (pc + 2)
            if pass2 and not -128 <= o <= 127:
                raise AsmError("BSR fuera de rango")
            return [0x8D, o & 0xFF]
        if mn in ("LBRA", "LBSR"):
            t = self.val(ops, pc, pass2) if pass2 else pc
            o = t - (pc + 3)
            return [0x16 if mn == "LBRA" else 0x17, (o >> 8) & 0xFF, o & 0xFF]
        if mn.startswith("L") and mn[1:] in BR:
            t = self.val(ops, pc, pass2) if pass2 else pc
            o = t - (pc + 4)
            return [0x10, 0x20 + BR.index(mn[1:]), (o >> 8) & 0xFF, o & 0xFF]
        if mn in ("PSHS", "PULS", "PSHU", "PULU"):
            other = "U" if mn.endswith("S") else "S"
            return [{"PSHS": 0x34, "PULS": 0x35, "PSHU": 0x36, "PULU": 0x37}[mn], self.regmask(ops, other)]
        if mn in ("TFR", "EXG"):
            a, b = [x.strip().upper() for x in ops.split(",")]
            return [0x1F if mn == "TFR" else 0x1E, REGN[a] << 4 | REGN[b]]
        if mn in ("ANDCC", "ORCC", "CWAI"):
            return [{"ANDCC": 0x1C, "ORCC": 0x1A, "CWAI": 0x3C}[mn], self.val(ops.lstrip("#"), pc, pass2) & 0xFF]
        if mn in LEA:
            return [LEA[mn]] + self.indexed(ops, pc + 1, pass2)
        if mn in RMW:
            b = RMW[mn]
            ops = ops.strip()
            if self._is_indexed(ops):
                return [0x60 | b] + self.indexed(ops, pc + 1, pass2)
            if ops.startswith("<"):
                return [b, self.val(ops[1:], pc, pass2) & 0xFF]
            v = self.val(ops.lstrip(">"), pc, pass2) & 0xFFFF
            return [0x70 | b, v >> 8, v & 0xFF]
        if mn in ALU:
            base, wide, pre, imm = ALU[mn]
            pfx = [pre] if pre else []
            ops = ops.strip()
            if ops.startswith("#"):
                if not imm:
                    raise AsmError("modo inmediato no válido")
                v = self.val(ops[1:], pc, pass2)
                return pfx + ([base, (v >> 8) & 0xFF, v & 0xFF] if wide else [base, v & 0xFF])
            n = len(pfx)
            if self._is_indexed(ops):
                return pfx + [base + 0x20] + self.indexed(ops, pc + n + 1, pass2)
            if ops.startswith("<"):
                return pfx + [base + 0x10, self.val(ops[1:], pc, pass2) & 0xFF]
            v = self.val(ops.lstrip(">"), pc, pass2) & 0xFFFF
            return pfx + [base + 0x30, v >> 8, v & 0xFF]
        raise AsmError("instrucción desconocida: " + mn)

    @staticmethod
    def _is_indexed(ops):
        return ops.startswith("[") or ("," in ops and not ops.startswith("#"))

    # ------------------------------------------------------------------ fuente
    def parse(self, text):
        lines = []
        for n, raw in enumerate(text.splitlines(), 1):
            line = raw.split(";")[0].rstrip()
            if not line.strip() or line.lstrip().startswith("*") and raw[0] == "*":
                lines.append((n, raw, None, None, None)); continue
            lab = None
            if line[0] not in " \t":
                parts = line.split(None, 1)
                lab = parts[0].rstrip(":")
                line = parts[1] if len(parts) > 1 else ""
            parts = line.strip().split(None, 1)
            mn = parts[0] if parts else None
            ops = parts[1].strip() if len(parts) > 1 else ""
            # FCC puede contener espacios: recuperar del texto original
            if mn and mn.upper() == "FCC":
                ops = raw.split(None, 2 if raw[0] not in " \t" else 1)[-1]
                ops = ops.strip()
                if ops.upper().startswith("FCC"):
                    ops = ops[3:].strip()
            lines.append((n, raw, lab, mn, ops))
        return lines

    def assemble(self, text):
        lines = self.parse(text)
        vistos = {}
        for n, raw, lab, mn, ops in lines:
            if lab:
                k = lab.upper()
                if k in vistos:
                    raise AsmError("línea %d: etiqueta %s repetida (ya en la línea %d)" % (n, k, vistos[k]))
                vistos[k] = n
        prev = None
        for it in range(8):
            out, listing = self._pass(lines, False)
            snap = dict(self.sym)
            if snap == prev:
                break
            prev = snap
        out, listing = self._pass(lines, True)
        return out, self.sym, listing

    def _pass(self, lines, final):
        pas = 2 if final else 1
        self.bank = None
        if True:
            pc = 0
            out = {}
            listing = []
            for n, raw, lab, mn, ops in lines:
                try:
                    if mn and mn.upper() == "EQU":
                        self.sym[lab.upper()] = self.val(ops, pc, pas == 2)
                        listing.append("%-22s %s" % ("= %04X" % self.sym[lab.upper()], raw)); continue
                    if lab:
                        self.sym[lab.upper()] = pc
                    if not mn:
                        listing.append("%-22s %s" % ("", raw)); continue
                    u = mn.upper()
                    if u == "ORG":
                        pc = self.val(ops, pc, True); listing.append("%-22s %s" % ("", raw)); continue
                    if u == "BANK":
                        self.bank = None if ops.strip().upper() in ("FIJA", "NONE", "-1") else self.val(ops, pc, True)
                        listing.append("%-22s %s" % ("", raw)); continue
                    if u == "RMB":
                        pc += self.val(ops, pc, True); listing.append("%-22s %s" % ("", raw)); continue
                    if u == "FCB":
                        b = [self.val(x, pc, pas == 2) & 0xFF for x in self.split(ops)]
                    elif u == "FDB":
                        b = []
                        for x in self.split(ops):
                            v = self.val(x, pc, pas == 2) & 0xFFFF; b += [v >> 8, v & 0xFF]
                    elif u == "FCC":
                        d = ops[0]; s = ops[1:ops.index(d, 1)]
                        b = [ord(c) for c in s]
                    else:
                        b = self.instr(mn, ops, pc, pas == 2)
                except AsmError as e:
                    raise AsmError("línea %d: %s\n  %s" % (n, e, raw))
                except Exception as e:
                    raise AsmError("línea %d: %r\n  %s" % (n, e, raw))
                if pas == 2:
                    for i, v in enumerate(b):
                        k = (self.bank, pc + i)
                        if k in out:
                            raise AsmError("línea %d: solapa la dirección %04X" % (n, pc + i))
                        out[k] = v
                listing.append("%s%04X %-17s %s" % ("" if self.bank is None else "%d:" % self.bank, pc, " ".join("%02X" % v for v in b[:6]), raw))
                pc += len(b)
        return out, "\n".join(listing)

    @staticmethod
    def split(ops):
        res, cur, q = [], "", None
        for c in ops:
            if q:
                cur += c
                if c == q: q = None
            elif c in "'\"":
                q = c; cur += c
            elif c == ",":
                res.append(cur); cur = ""
            else:
                cur += c
        if cur.strip():
            res.append(cur)
        return res


if __name__ == "__main__":
    src = open(sys.argv[1]).read()
    out, sym, lst = Asm().assemble(src)
    out = {a: v for (b, a), v in out.items()}
    lo, hi = min(out), max(out)
    data = bytes(out.get(a, 0xFF) for a in range(lo, hi + 1))
    open(sys.argv[2], "wb").write(data)
    print("%04X-%04X %d bytes" % (lo, hi, len(data)))
