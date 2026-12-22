#!/usr/bin/env python3
"""
asm68k.py - mini ensamblador 68000 (sintaxis Motorola, compatible con vasm -Fbin/-Fsrec
para el subconjunto que usa el hack). Dos pasadas, etiquetas, constantes (equ), org.

    python asm68k.py fuente.s salida.srec [listado.lst]

Reglas (para que el resultado sea idéntico al de vasm con -no-opt):
  * Direcciones absolutas: abs.l salvo que se escriba sufijo .w  ($F026.w)
  * Saltos: .w salvo que se escriba .s (bra.s / beq.s); dbra siempre .w
  * Tamaño por defecto .w
Directivas: org, equ (NOMBRE equ valor / NOMBRE = valor), dc.b/dc.w/dc.l, ds.b/ds.w/ds.l, even, align
Etiquetas locales: las que empiezan por '.' se asocian a la última etiqueta global.
"""
import re, sys

COND = {'t': 0, 'ra': 0, 'f': 1, 'sr': 1, 'hi': 2, 'ls': 3, 'cc': 4, 'hs': 4, 'cs': 5, 'lo': 5, 'ne': 6, 'eq': 7,
        'vc': 8, 'vs': 9, 'pl': 10, 'mi': 11, 'ge': 12, 'lt': 13, 'gt': 14, 'le': 15}
SZ = {'b': 0, 'w': 1, 'l': 2}


class AsmError(Exception):
    pass


def split_args(s):
    """Separa operandos por comas que no estén dentro de paréntesis ni comillas."""
    out, depth, cur, q = [], 0, '', None
    for ch in s:
        if q:
            cur += ch
            if ch == q:
                q = None
            continue
        if ch in '"\'':
            q = ch
        elif ch == '(':
            depth += 1
        elif ch == ')':
            depth -= 1
        if ch == ',' and depth == 0:
            out.append(cur.strip())
            cur = ''
        else:
            cur += ch
    if cur.strip():
        out.append(cur.strip())
    return out


class Asm:
    def __init__(self):
        self.sym = {}
        self.out = {}          # dirección -> byte
        self.listing = []

    # ------------------------------------------------------------ expresiones
    def val(self, e):
        e = e.strip()
        if self.pass_ == 1:
            try:
                return self._eval(e)
            except KeyError:
                return 0
        return self._eval(e)

    def _eval(self, e):
        tokens = re.findall(r"\$[0-9A-Fa-f]+|%[01]+|\d+|'.'|[A-Za-z_.][\w.]*|<<|>>|[-+*/()&|~^]", e)
        expr = ''
        for t in tokens:
            if t.startswith('$'):
                expr += str(int(t[1:], 16))
            elif t.startswith('%'):
                expr += str(int(t[1:], 2))
            elif t[0].isdigit():
                expr += t
            elif t.startswith("'"):
                expr += str(ord(t[1]))
            elif re.match(r'[A-Za-z_.]', t):
                name = self.local(t)
                if name not in self.sym:
                    raise KeyError(name)
                expr += str(self.sym[name])
            elif t == '/':
                expr += '//'
            else:
                expr += t
        return int(eval(expr, {}, {}))

    def local(self, name):
        return self.glob + name if name.startswith('.') else name

    # ------------------------------------------------------------ operandos
    def ea(self, op, size):
        """Devuelve (mode, reg, extwords(lista de (valor, bytes)))"""
        o = op.strip()
        ol = o.lower()
        m = re.fullmatch(r'd([0-7])', ol)
        if m: return 0, int(m.group(1)), []
        m = re.fullmatch(r'a([0-7])|sp', ol)
        if m: return 1, int(m.group(1)) if m.group(1) else 7, []
        m = re.fullmatch(r'\((a[0-7]|sp)\)', ol)
        if m: return 2, self.areg(m.group(1)), []
        m = re.fullmatch(r'\((a[0-7]|sp)\)\+', ol)
        if m: return 3, self.areg(m.group(1)), []
        m = re.fullmatch(r'-\((a[0-7]|sp)\)', ol)
        if m: return 4, self.areg(m.group(1)), []
        if o.startswith('#'):
            v = self.val(o[1:])
            if size == 2: return 7, 4, [(v & 0xffffffff, 4)]
            if size == 0: return 7, 4, [(v & 0xff, 2)]
            return 7, 4, [(v & 0xffff, 2)]
        # d(An) / (d,An) / d(An,Xn) / (d,An,Xn) / d(PC) / (d,PC,Xn)
        m = re.fullmatch(r'(.*?)\((.+)\)', o)
        if m and m.group(2):
            disp, inner = m.group(1).strip(), [x.strip() for x in split_args(m.group(2))]
            if not disp and len(inner) >= 2 and not re.fullmatch(r'(a[0-7]|sp|pc)', inner[0].lower()):
                disp, inner = inner[0], inner[1:]
            base = inner[0].lower()
            if base == 'pc':
                if len(inner) == 1:
                    tgt = self.val(disp) if disp else 0
                    d = tgt - (self.pc + self.extpos)
                    return 7, 2, [(d & 0xffff, 2)]
                tgt = self.val(disp) if disp else 0
                d = tgt - (self.pc + self.extpos)
                return 7, 3, [(self.brief(inner[1], d), 2)]
            if re.fullmatch(r'a[0-7]|sp', base):
                r = self.areg(base)
                if len(inner) == 1:
                    return 5, r, [(self.val(disp) & 0xffff if disp else 0, 2)]
                return 6, r, [(self.brief(inner[1], self.val(disp) if disp else 0), 2)]
        # absoluto
        m = re.fullmatch(r'(.+?)\.([wl])', o, re.I)
        if m and not re.fullmatch(r'[ad][0-7]', m.group(1).lower()):
            v = self.val(m.group(1))
            if m.group(2).lower() == 'w':
                return 7, 0, [(v & 0xffff, 2)]
            return 7, 1, [(v & 0xffffffff, 4)]
        v = self.val(o)
        return 7, 1, [(v & 0xffffffff, 4)]

    def areg(self, s):
        s = s.lower()
        return 7 if s == 'sp' else int(s[1])

    def brief(self, xn, d):
        xl = xn.lower()
        m = re.fullmatch(r'([ad])([0-7])(\.([wl]))?', xl)
        if not m:
            raise AsmError('registro índice no válido: ' + xn)
        da = 0x8000 if m.group(1) == 'a' else 0
        wl = 0x800 if m.group(4) == 'l' else 0
        if self.pass_ == 2 and not -128 <= d <= 127:
            raise AsmError('desplazamiento d8 fuera de rango: %d' % d)
        return da | (int(m.group(2)) << 12) | wl | (d & 0xff)

    def ea_words(self, op, size, extpos):
        self.extpos = extpos
        mode, reg, ext = self.ea(op, size)
        return mode, reg, ext

    def reglist(self, s):
        mask = 0
        for part in s.lower().split('/'):
            if '-' in part:
                a, b = part.split('-')
                ia, ib = self.regidx(a), self.regidx(b)
                for i in range(ia, ib + 1):
                    mask |= 1 << i
            else:
                mask |= 1 << self.regidx(part)
        return mask

    def regidx(self, r):
        r = r.strip()
        if r == 'sp': return 15
        return (0 if r[0] == 'd' else 8) + int(r[1])

    # ------------------------------------------------------------ emisión
    def emit_words(self, words):
        """words: lista de (valor, nbytes)"""
        for v, n in words:
            for i in range(n):
                if self.pass_ == 2:
                    a = self.pc + i
                    if a in self.out:
                        raise AsmError('solape en $%X' % a)
                    self.out[a] = (v >> (8 * (n - 1 - i))) & 0xff
            self.pc += n

    def instr(self, mn, args):
        mnl = mn.lower()
        size = None
        m = re.fullmatch(r'(\w+)\.([bwls])', mnl)
        if m:
            mnl, size = m.group(1), m.group(2)
        a = split_args(args) if args else []
        sz = SZ.get(size, 1) if size != 's' else 1
        W = []          # palabras a emitir: (valor, bytes)

        def eaenc(op, s, pos):
            mode, reg, ext = self.ea_words(op, s, pos)
            return mode, reg, ext

        def ext_len(ext):
            return sum(n for _, n in ext)

        if mnl in ('rts', 'rte', 'nop', 'rtr', 'illegal'):
            W = [({'rts': 0x4E75, 'rte': 0x4E73, 'nop': 0x4E71, 'rtr': 0x4E77, 'illegal': 0x4AFC}[mnl], 2)]
        elif mnl == 'moveq':
            v = self.val(a[0].lstrip('#'))
            d = int(a[1].lower()[1])
            if self.pass_ == 2 and not -128 <= v <= 255:
                raise AsmError('moveq fuera de rango')
            W = [(0x7000 | d << 9 | (v & 0xff), 2)]
        elif mnl in ('move', 'movea'):
            if a[0].lower() == 'sr' or a[1].lower() in ('sr', 'ccr'):
                if a[1].lower() == 'sr':
                    mo, re_, ex = eaenc(a[0], 1, 2)
                    W = [(0x46C0 | mo << 3 | re_, 2)] + ex
                elif a[1].lower() == 'ccr':
                    mo, re_, ex = eaenc(a[0], 1, 2)
                    W = [(0x44C0 | mo << 3 | re_, 2)] + ex
                else:
                    mo, re_, ex = eaenc(a[1], 1, 2)
                    W = [(0x40C0 | mo << 3 | re_, 2)] + ex
            else:
                sm, sr, sx = eaenc(a[0], sz, 2)
                dm, dr, dx = eaenc(a[1], sz, 2 + ext_len(sx))
                code = {0: 0x1000, 1: 0x3000, 2: 0x2000}[sz]
                W = [(code | dr << 9 | dm << 6 | sm << 3 | sr, 2)] + sx + dx
        elif mnl == 'movem':
            s = 0x40 if sz == 2 else 0
            if re.fullmatch(r'[ad][0-7]([-/][ad][0-7])*|sp', a[0].lower().replace(' ', '')) and not a[0].startswith('('):
                mask = self.reglist(a[0])
                mo, re_, ex = eaenc(a[1], sz, 4)
                if mo == 4:
                    mask = int('{:016b}'.format(mask)[::-1], 2)
                W = [(0x4880 | s | mo << 3 | re_, 2), (mask, 2)] + ex
            else:
                mask = self.reglist(a[1])
                mo, re_, ex = eaenc(a[0], sz, 4)
                W = [(0x4C80 | s | mo << 3 | re_, 2), (mask, 2)] + ex
        elif mnl in ('lea', 'pea', 'jsr', 'jmp'):
            mo, re_, ex = eaenc(a[0], 2, 2)
            if mnl == 'lea':
                W = [(0x41C0 | self.areg(a[1]) << 9 | mo << 3 | re_, 2)] + ex
            else:
                W = [({'pea': 0x4840, 'jsr': 0x4E80, 'jmp': 0x4EC0}[mnl] | mo << 3 | re_, 2)] + ex
        elif mnl in ('clr', 'neg', 'not', 'tst', 'negx'):
            mo, re_, ex = eaenc(a[0], sz, 2)
            W = [({'clr': 0x4200, 'neg': 0x4400, 'not': 0x4600, 'tst': 0x4A00, 'negx': 0x4000}[mnl] | sz << 6 | mo << 3 | re_, 2)] + ex
        elif mnl == 'ext':
            W = [((0x48C0 if sz == 2 else 0x4880) | int(a[0][1]), 2)]
        elif mnl == 'swap':
            W = [(0x4840 | int(a[0][1]), 2)]
        elif mnl in ('addq', 'subq'):
            v = self.val(a[0].lstrip('#'))
            mo, re_, ex = eaenc(a[1], sz, 2)
            W = [((0x5000 if mnl == 'addq' else 0x5100) | (v & 7) << 9 | sz << 6 | mo << 3 | re_, 2)] + ex
        elif mnl in ('addi', 'subi', 'andi', 'ori', 'eori', 'cmpi') or \
                (mnl in ('add', 'sub', 'and', 'or', 'eor', 'cmp') and a[0].startswith('#') and not re.fullmatch(r'[ad][0-7]|sp', a[1].lower())) or \
                (mnl == 'eor' and a[0].startswith('#')) or (mnl in ('and', 'or') and a[1].lower() in ('sr', 'ccr')):
            base = {'or': 0x0000, 'and': 0x0200, 'sub': 0x0400, 'add': 0x0600, 'eor': 0x0A00, 'cmp': 0x0C00}[mnl.rstrip('i')]
            if a[1].lower() in ('sr', 'ccr'):
                W = [(base | (0x7C if a[1].lower() == 'sr' else 0x3C), 2), (self.val(a[0][1:]) & 0xffff, 2)]
            else:
                imm = self.val(a[0][1:])
                iw = [(imm & 0xffffffff, 4)] if sz == 2 else [(imm & (0xff if sz == 0 else 0xffff), 2)]
                mo, re_, ex = eaenc(a[1], sz, 2 + ext_len(iw))
                W = [(base | sz << 6 | mo << 3 | re_, 2)] + iw + ex
        elif mnl in ('adda', 'suba', 'cmpa') or (mnl in ('add', 'sub', 'cmp') and re.fullmatch(r'a[0-7]|sp', a[1].lower())):
            base = {'add': 0xD000, 'sub': 0x9000, 'cmp': 0xB000}[mnl.rstrip('a') if mnl != 'cmpa' else 'cmp']
            s2 = 2 if sz == 2 else 1
            mo, re_, ex = eaenc(a[0], s2, 2)
            W = [(base | self.areg(a[1]) << 9 | (0x1C0 if sz == 2 else 0xC0) | mo << 3 | re_, 2)] + ex
        elif mnl in ('add', 'sub', 'and', 'or', 'cmp', 'eor'):
            base = {'add': 0xD000, 'sub': 0x9000, 'and': 0xC000, 'or': 0x8000, 'cmp': 0xB000, 'eor': 0xB000}[mnl]
            if re.fullmatch(r'd[0-7]', a[1].lower()) and mnl != 'eor':
                mo, re_, ex = eaenc(a[0], sz, 2)
                W = [(base | int(a[1][1]) << 9 | sz << 6 | mo << 3 | re_, 2)] + ex
            else:
                mo, re_, ex = eaenc(a[1], sz, 2)
                W = [(base | int(a[0][1]) << 9 | (4 + sz) << 6 | mo << 3 | re_, 2)] + ex
        elif mnl in ('abcd', 'sbcd', 'addx', 'subx'):
            base = {'abcd': 0xC100, 'sbcd': 0x8100, 'addx': 0xD100, 'subx': 0x9100}[mnl]
            if mnl in ('addx', 'subx'): base |= sz << 6
            x, y = a[1].lower(), a[0].lower()
            if x.startswith('-('): W = [(base | 8 | self.areg(x[2:-1]) << 9 | self.areg(y[2:-1]), 2)]
            else: W = [(base | int(x[1]) << 9 | int(y[1]), 2)]
        elif mnl == 'cmpm':
            W = [(0xB108 | sz << 6 | self.areg(a[1][1:3]) << 9 | self.areg(a[0][1:3]), 2)]
        elif mnl in ('mulu', 'muls', 'divu', 'divs'):
            base = {'mulu': 0xC0C0, 'muls': 0xC1C0, 'divu': 0x80C0, 'divs': 0x81C0}[mnl]
            mo, re_, ex = eaenc(a[0], 1, 2)
            W = [(base | int(a[1][1]) << 9 | mo << 3 | re_, 2)] + ex
        elif mnl == 'exg':
            x, y = a[0].lower(), a[1].lower()
            if x[0] == 'd' and y[0] == 'd': W = [(0xC140 | int(x[1]) << 9 | int(y[1]), 2)]
            elif x[0] == 'a' and y[0] == 'a': W = [(0xC148 | int(x[1]) << 9 | int(y[1]), 2)]
            else:
                if x[0] == 'a': x, y = y, x
                W = [(0xC188 | int(x[1]) << 9 | int(y[1]), 2)]
        elif mnl in ('btst', 'bchg', 'bclr', 'bset'):
            t = {'btst': 0, 'bchg': 1, 'bclr': 2, 'bset': 3}[mnl]
            if a[0].startswith('#'):
                mo, re_, ex = eaenc(a[1], 0, 4)
                W = [(0x0800 | t << 6 | mo << 3 | re_, 2), (self.val(a[0][1:]) & 0xff, 2)] + ex
            else:
                mo, re_, ex = eaenc(a[1], 0, 2)
                W = [(0x0100 | int(a[0][1]) << 9 | t << 6 | mo << 3 | re_, 2)] + ex
        elif mnl in ('asl', 'asr', 'lsl', 'lsr', 'rol', 'ror', 'roxl', 'roxr'):
            typ = {'as': 0, 'ls': 1, 'rox': 2, 'ro': 3}[mnl[:-1]]
            dr = 1 if mnl[-1] == 'l' else 0
            if len(a) == 1:      # memoria, desplaza 1
                mo, re_, ex = eaenc(a[0], 1, 2)
                W = [(0xE0C0 | typ << 9 | dr << 8 | mo << 3 | re_, 2)] + ex
            elif a[0].startswith('#'):
                c = self.val(a[0][1:]) & 7
                W = [(0xE000 | c << 9 | dr << 8 | sz << 6 | typ << 3 | int(a[1][1]), 2)]
            else:
                W = [(0xE020 | int(a[0][1]) << 9 | dr << 8 | sz << 6 | typ << 3 | int(a[1][1]), 2)]
        elif re.fullmatch(r'db(\w+)', mnl) and mnl[2:] in COND:
            c = 1 if mnl[2:] == 'ra' else COND[mnl[2:]]
            tgt = self.val(a[1])
            d = tgt - (self.pc + 2)
            if self.pass_ == 2 and not -32768 <= d <= 32767:
                raise AsmError('dbcc fuera de rango')
            W = [(0x50C8 | c << 8 | int(a[0][1]), 2), (d & 0xffff, 2)]
        elif re.fullmatch(r's(\w+)', mnl) and mnl[1:] in COND and mnl not in ('sub', 'swap'):
            mo, re_, ex = eaenc(a[0], 0, 2)
            W = [(0x50C0 | COND[mnl[1:]] << 8 | mo << 3 | re_, 2)] + ex
        elif mnl == 'bsr' or (mnl.startswith('b') and mnl[1:] in COND):
            c = 1 if mnl == 'bsr' else COND[mnl[1:]]
            tgt = self.val(a[0])
            d = tgt - (self.pc + 2)
            if size == 's':
                if self.pass_ == 2 and (not -128 <= d <= 127 or d == 0):
                    raise AsmError('salto corto fuera de rango (%d)' % d)
                W = [(0x6000 | c << 8 | (d & 0xff), 2)]
            else:
                if self.pass_ == 2 and not -32768 <= d <= 32767:
                    raise AsmError('salto fuera de rango')
                W = [(0x6000 | c << 8, 2), (d & 0xffff, 2)]
        else:
            raise AsmError('instrucción no soportada: %s %s' % (mn, args))
        start = self.pc
        self.emit_words(W)
        return start

    # ------------------------------------------------------------ líneas
    def assemble(self, text):
        lines = text.split('\n')
        for self.pass_ in (1, 2):
            self.pc = 0
            self.glob = ''
            self.listing = []
            for n, raw in enumerate(lines, 1):
                try:
                    self.line(raw)
                except AsmError as e:
                    raise AsmError('línea %d: %s\n  %s' % (n, e, raw))
                except KeyError as e:
                    raise AsmError('línea %d: símbolo no definido %s\n  %s' % (n, e, raw))
        return self.out

    def line(self, raw):
        s = raw
        # quitar comentarios (; o * al principio)
        q = None
        for i, ch in enumerate(s):
            if q:
                if ch == q: q = None
                continue
            if ch in '"\'' and not (i > 0 and s[i - 1] == '#' and False):
                if ch == "'" and i + 2 < len(s) and s[i + 2] == "'":
                    q = ch
                    continue
                if ch == '"':
                    q = ch
                    continue
            if ch == ';':
                s = s[:i]
                break
        if s.strip().startswith('*'):
            return
        pc0 = self.pc
        m = re.match(r'^([A-Za-z_.][\w.]*):?(\s+|$)', s) if s and not s[0].isspace() else None
        label = None
        if m:
            label = m.group(1)
            s = s[m.end():]
        parts = s.strip().split(None, 1)
        mn = parts[0] if parts else ''
        args = parts[1].strip() if len(parts) > 1 else ''
        mnl = mn.lower()
        if label and (mnl == 'equ' or mn == '='):
            self.sym[self.local(label)] = self.val(args)
            return
        if label:
            if not label.startswith('.'):
                self.glob = label
            name = self.local(label)
            if self.pass_ == 1 and name in self.sym and self.sym[name] != self.pc:
                raise AsmError('etiqueta repetida: ' + name)
            self.sym[name] = self.pc
        if not mn:
            if label: self.listing.append((self.pc, '', raw))
            return
        if mnl == 'org':
            self.pc = self.val(args)
        elif mnl in ('even',):
            self.pc += self.pc & 1
        elif mnl == 'align':
            al = 1 << self.val(args)
            self.pc = (self.pc + al - 1) & ~(al - 1)
        elif mnl in ('dc.b', 'dc.w', 'dc.l', 'dc'):
            n = {'dc.b': 1, 'dc.w': 2, 'dc.l': 4, 'dc': 2}[mnl]
            words = []
            for x in split_args(args):
                if x.startswith('"') or (x.startswith("'") and len(x) > 3):
                    for ch in x[1:-1]:
                        words.append((ord(ch), 1))
                else:
                    words.append((self.val(x) & ((1 << (8 * n)) - 1), n))
            self.emit_words(words)
        elif mnl in ('ds.b', 'ds.w', 'ds.l'):
            self.pc += self.val(args) * {'ds.b': 1, 'ds.w': 2, 'ds.l': 4}[mnl]
        elif mnl in ('section', 'cnop', 'opt', 'machine', 'mc68000'):
            pass
        else:
            if self.pc & 1:
                raise AsmError('instrucción en dirección impar')
            self.instr(mn, args)
        if self.pass_ == 2:
            data = bytes(self.out.get(a, 0) for a in range(pc0, self.pc)) if mnl not in ('org', 'ds.b', 'ds.w', 'ds.l') else b''
            self.listing.append((pc0, data.hex().upper(), raw))


def to_srec(out):
    """S-records S2 (direcciones de 24 bits) en bloques de 16 bytes."""
    lines = ['S0030000FC']
    addrs = sorted(out)
    i = 0
    while i < len(addrs):
        start = addrs[i]
        chunk = [out[start]]
        j = i + 1
        while j < len(addrs) and addrs[j] == start + len(chunk) and len(chunk) < 16:
            chunk.append(out[addrs[j]])
            j += 1
        body = bytes([len(chunk) + 4, (start >> 16) & 0xff, (start >> 8) & 0xff, start & 0xff]) + bytes(chunk)
        lines.append('S2' + body.hex().upper() + '%02X' % (~sum(body) & 0xff))
        i = j
    lines.append('S804000000FB')
    return '\n'.join(lines) + '\n'


def from_srec(text):
    out = {}
    for ln in text.split():
        if ln[:2] in ('S1', 'S2', 'S3'):
            al = {'S1': 2, 'S2': 3, 'S3': 4}[ln[:2]]
            b = bytes.fromhex(ln[2:])
            addr = int.from_bytes(b[1:1 + al], 'big')
            for k, v in enumerate(b[1 + al:-1]):
                out[addr + k] = v
    return out


if __name__ == '__main__':
    src, dst = sys.argv[1], sys.argv[2]
    a = Asm()
    try:
        out = a.assemble(open(src, encoding='utf-8').read())
    except AsmError as e:
        sys.exit('ERROR %s' % e)
    open(dst, 'w').write(to_srec(out))
    if len(sys.argv) > 3:
        with open(sys.argv[3], 'w', encoding='utf-8') as f:
            for pc, data, raw in a.listing:
                f.write('%06X %-24s %s\n' % (pc, data[:24], raw.rstrip()))
            f.write('\nSymbols by value:\n')
            for k, v in sorted(a.sym.items(), key=lambda kv: kv[1]):
                f.write('%08X %s\n' % (v & 0xffffffff, k))
    print('%d bytes ensamblados' % len(out))
