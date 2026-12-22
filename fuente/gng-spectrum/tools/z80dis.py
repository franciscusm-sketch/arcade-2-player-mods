"""Desensamblador Z80 completo (incluye opcodes no documentados) con trazado de flujo.

disasm(mem, addr) -> (texto, longitud, destinos_salto, continua)
"""

R = ["b", "c", "d", "e", "h", "l", "(hl)", "a"]
RP = ["bc", "de", "hl", "sp"]
RP2 = ["bc", "de", "hl", "af"]
CC = ["nz", "z", "nc", "c", "po", "pe", "p", "m"]
ALU = ["add a,", "adc a,", "sub ", "sbc a,", "and ", "xor ", "or ", "cp "]
ROT = ["rlc", "rrc", "rl", "rr", "sla", "sra", "sll", "srl"]
IM = ["0", "0", "1", "2", "0", "0", "1", "2"]
BLI = {(4, 0): "ldi", (4, 1): "cpi", (4, 2): "ini", (4, 3): "outi",
       (5, 0): "ldd", (5, 1): "cpd", (5, 2): "ind", (5, 3): "outd",
       (6, 0): "ldir", (6, 1): "cpir", (6, 2): "inir", (6, 3): "otir",
       (7, 0): "lddr", (7, 1): "cpdr", (7, 2): "indr", (7, 3): "otdr"}

labels = {}


def h8(v):
    return "#%02X" % v


def h16(v):
    return labels.get(v, "#%04X" % v)


def disasm(mem, pc):
    """Devuelve (texto, longitud, lista_destinos, sigue_secuencial)."""
    start = pc
    rd = lambda a: mem[a & 0xFFFF]
    idx = None
    op = rd(pc)
    pc += 1
    if op in (0xDD, 0xFD):
        idx = "ix" if op == 0xDD else "iy"
        op = rd(pc)
        pc += 1
        if op in (0xDD, 0xFD, 0xED):
            return ("db " + h8(rd(start)), 1, [], True)
    targets = []
    cont = True

    def n():
        nonlocal pc
        v = rd(pc); pc += 1; return v

    def nn():
        nonlocal pc
        v = rd(pc) | rd(pc + 1) << 8; pc += 2; return v

    disp = None

    def reg(i, allow_idx=True):
        nonlocal disp
        if idx and allow_idx:
            if i == 6:
                if disp is None:
                    disp = n()
                d = disp - 256 if disp > 127 else disp
                return "(%s%+d)" % (idx, d)
            if i == 4:
                return idx + "h"
            if i == 5:
                return idx + "l"
        return R[i]

    def rp(i):
        return idx if (idx and i == 2) else RP[i]

    def rp2(i):
        return idx if (idx and i == 2) else RP2[i]

    if op == 0xCB:
        if idx:
            disp = n()
            op2 = n()
            d = disp - 256 if disp > 127 else disp
            m = "(%s%+d)" % (idx, d)
        else:
            op2 = n()
            m = None
        x, y, z = op2 >> 6, (op2 >> 3) & 7, op2 & 7
        tgt = m if m else R[z]
        if x == 0:
            t = "%s %s" % (ROT[y], tgt)
        elif x == 1:
            t = "bit %d,%s" % (y, tgt)
        elif x == 2:
            t = "res %d,%s" % (y, tgt)
        else:
            t = "set %d,%s" % (y, tgt)
        if m and z != 6 and x != 1:
            t += "," + R[z]
        return (t, pc - start, [], True)

    if op == 0xED:
        op2 = n()
        x, y, z = op2 >> 6, (op2 >> 3) & 7, op2 & 7
        p, q = y >> 1, y & 1
        t = None
        if x == 1:
            if z == 0:
                t = "in %s(c)" % ("" if y == 6 else R[y] + ",")
            elif z == 1:
                t = "out (c),%s" % ("0" if y == 6 else R[y])
            elif z == 2:
                t = ("sbc hl," if q == 0 else "adc hl,") + RP[p]
            elif z == 3:
                v = nn()
                t = ("ld (%s),%s" % (h16(v), RP[p])) if q == 0 else ("ld %s,(%s)" % (RP[p], h16(v)))
            elif z == 4:
                t = "neg"
            elif z == 5:
                t = "reti" if y == 1 else "retn"
                cont = False
            elif z == 6:
                t = "im " + IM[y]
            else:
                t = ["ld i,a", "ld r,a", "ld a,i", "ld a,r", "rrd", "rld", "nop*", "nop*"][y]
        elif x == 2 and z <= 3 and y >= 4:
            t = BLI[(y, z)]
        if t is None:
            t = "db #ED,%s" % h8(op2)
        return (t, pc - start, targets, cont)

    x, y, z = op >> 6, (op >> 3) & 7, op & 7
    p, q = y >> 1, y & 1
    t = None
    if x == 0:
        if z == 0:
            if y == 0:
                t = "nop"
            elif y == 1:
                t = "ex af,af'"
            else:
                d = n()
                d = d - 256 if d > 127 else d
                dst = (pc + d) & 0xFFFF
                targets.append(dst)
                if y == 2:
                    t = "djnz " + h16(dst)
                elif y == 3:
                    t = "jr " + h16(dst)
                    cont = False
                else:
                    t = "jr %s,%s" % (CC[y - 4], h16(dst))
        elif z == 1:
            if q == 0:
                v = nn()
                t = "ld %s,%s" % (rp(p), h16(v))
            else:
                t = "add %s,%s" % (rp(2), rp(p))
        elif z == 2:
            if q == 0:
                if p == 0: t = "ld (bc),a"
                elif p == 1: t = "ld (de),a"
                elif p == 2: t = "ld (%s),%s" % (h16(nn()), rp(2))
                else: t = "ld (%s),a" % h16(nn())
            else:
                if p == 0: t = "ld a,(bc)"
                elif p == 1: t = "ld a,(de)"
                elif p == 2: t = "ld %s,(%s)" % (rp(2), h16(nn()))
                else: t = "ld a,(%s)" % h16(nn())
        elif z == 3:
            t = ("inc " if q == 0 else "dec ") + rp(p)
        elif z == 4:
            t = "inc " + reg(y)
        elif z == 5:
            t = "dec " + reg(y)
        elif z == 6:
            r_ = reg(y)
            t = "ld %s,%s" % (r_, h8(n()))
        else:
            t = ["rlca", "rrca", "rla", "rra", "daa", "cpl", "scf", "ccf"][y]
    elif x == 1:
        if y == 6 and z == 6:
            t = "halt"
        else:
            # con índice, si uno es (ix+d) el otro es registro normal
            if idx and (y == 6 or z == 6):
                t = "ld %s,%s" % (reg(y) if y == 6 else R[y], reg(z) if z == 6 else R[z])
            else:
                t = "ld %s,%s" % (reg(y), reg(z))
    elif x == 2:
        t = ALU[y] + reg(z)
    else:
        if z == 0:
            t = "ret " + CC[y]
        elif z == 1:
            if q == 0:
                t = "pop " + rp2(p)
            else:
                if p == 0:
                    t = "ret"; cont = False
                elif p == 1:
                    t = "exx"
                elif p == 2:
                    t = "jp (%s)" % rp(2); cont = False
                else:
                    t = "ld sp,%s" % rp(2)
        elif z == 2:
            v = nn(); targets.append(v)
            t = "jp %s,%s" % (CC[y], h16(v))
        elif z == 3:
            if y == 0:
                v = nn(); targets.append(v); cont = False
                t = "jp " + h16(v)
            elif y == 2:
                t = "out (%s),a" % h8(n())
            elif y == 3:
                t = "in a,(%s)" % h8(n())
            elif y == 4:
                t = "ex (sp),%s" % rp(2)
            elif y == 5:
                t = "ex de,hl"
            elif y == 6:
                t = "di"
            else:
                t = "ei"
        elif z == 4:
            v = nn(); targets.append(v)
            t = "call %s,%s" % (CC[y], h16(v))
        elif z == 5:
            if q == 0:
                t = "push " + rp2(p)
            else:
                v = nn(); targets.append(v)
                t = "call " + h16(v)
        elif z == 6:
            t = ALU[y] + h8(n())
        else:
            targets.append(y * 8)
            t = "rst %s" % h8(y * 8)
    return (t, pc - start, targets, cont)


def trace(mem, entries, lo=0x4000, hi=0x10000):
    """Recorre el flujo de código desde los puntos de entrada. Devuelve dict addr->(texto,len)."""
    code = {}
    stack = list(entries)
    while stack:
        a = stack.pop()
        while lo <= a < hi and a not in code:
            t, l, tg, c = disasm(mem, a)
            code[a] = (t, l)
            for x in tg:
                if lo <= x < hi:
                    stack.append(x)
            if not c:
                break
            a += l
    return code
