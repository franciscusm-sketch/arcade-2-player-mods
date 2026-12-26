"""Desensamblador Motorola 6809 (sintaxis estándar Motorola).

dis(read, addr) -> (texto, longitud, destinos, sigue)
  destinos: lista de direcciones de salto/llamada conocidas
  sigue:    False si la instrucción no continúa a la siguiente (BRA, JMP, RTS...)
También expone ref: dirección de datos referenciada (para etiquetas).
"""

labels = {}

BR = ["BRA", "BRN", "BHI", "BLS", "BCC", "BCS", "BNE", "BEQ",
      "BVC", "BVS", "BPL", "BMI", "BGE", "BLT", "BGT", "BLE"]
RMW = {0x0: "NEG", 0x3: "COM", 0x4: "LSR", 0x6: "ROR", 0x7: "ASR", 0x8: "ASL",
       0x9: "ROL", 0xA: "DEC", 0xC: "INC", 0xD: "TST", 0xE: "JMP", 0xF: "CLR"}
ALU_A = ["SUBA", "CMPA", "SBCA", "SUBD", "ANDA", "BITA", "LDA", "STA",
         "EORA", "ADCA", "ORA", "ADDA", "CMPX", "JSR", "LDX", "STX"]
ALU_B = ["SUBB", "CMPB", "SBCB", "ADDD", "ANDB", "BITB", "LDB", "STB",
         "EORB", "ADCB", "ORB", "ADDB", "LDD", "STD", "LDU", "STU"]
WIDE = {"SUBD", "ADDD", "CMPX", "LDX", "STX", "LDD", "STD", "LDU", "STU",
        "CMPD", "CMPY", "LDY", "STY", "LDS", "STS", "CMPU", "CMPS"}
REGS = ["D", "X", "Y", "U", "S", "PC", "?", "?", "A", "B", "CC", "DP", "?", "?", "?", "?"]
IXR = ["X", "Y", "U", "S"]


def h8(v):
    return "$%02X" % v


def h16(v):
    return labels.get(v, "$%04X" % v)


def s8(v):
    return v - 256 if v & 0x80 else v


def s16(v):
    return v - 65536 if v & 0x8000 else v


class _R:
    def __init__(self, read, pc):
        self.read, self.pc, self.start = read, pc, pc

    def b(self):
        v = self.read(self.pc & 0xFFFF)
        self.pc += 1
        return v

    def w(self):
        return (self.b() << 8) | self.b()


def indexed(r):
    """Devuelve (texto, ea_conocida_o_None)."""
    pb = r.b()
    reg = IXR[(pb >> 5) & 3]
    if not pb & 0x80:
        off = pb & 0x1F
        if off & 0x10:
            off -= 32
        return "%d,%s" % (off, reg), None
    t = pb & 0xF
    ind = pb & 0x10
    ea = None
    if t == 0:
        s = ",%s+" % reg
    elif t == 1:
        s = ",%s++" % reg
    elif t == 2:
        s = ",-%s" % reg
    elif t == 3:
        s = ",--%s" % reg
    elif t == 4:
        s = ",%s" % reg
    elif t == 5:
        s = "B,%s" % reg
    elif t == 6:
        s = "A,%s" % reg
    elif t == 8:
        s = "%d,%s" % (s8(r.b()), reg)
    elif t == 9:
        v = r.w()
        s = "%s,%s" % (h16(v) if v > 0x7FF else str(s16(v)), reg)
    elif t == 0xB:
        s = "D,%s" % reg
    elif t == 0xC:
        o = s8(r.b())
        ea = (r.pc + o) & 0xFFFF
        s = "%s,PCR" % h16(ea)
    elif t == 0xD:
        o = r.w()
        ea = (r.pc + o) & 0xFFFF
        s = "%s,PCR" % h16(ea)
    elif t == 0xF:
        ea = r.w()
        s = h16(ea)
        return "[%s]" % s, ea
    else:
        s = "??"
    if ind:
        return "[%s]" % s, ea
    return s, ea


def operand(r, mode, wide):
    """mode 0 imm, 1 dir, 2 idx, 3 ext -> (texto, ref)"""
    if mode == 0:
        if wide:
            v = r.w()
            return "#%s" % h16(v), v
        return "#%s" % h8(r.b()), None
    if mode == 1:
        v = r.b()
        return "<%s" % h8(v), None
    if mode == 2:
        return indexed(r)
    v = r.w()
    return h16(v), v


def regmask(m, other):
    names = ["CC", "A", "B", "DP", "X", "Y", other, "PC"]
    return ",".join(names[i] for i in range(8) if m >> i & 1) or "#0"


def dis(read, pc):
    r = _R(read, pc)
    op = r.b()
    hi, lo = op >> 4, op & 0xF
    tgt = []
    cont = True
    ref = None
    if op == 0x10 or op == 0x11:
        page = op
        op2 = r.b()
        hi, lo = op2 >> 4, op2 & 0xF
        if page == 0x10 and hi == 2:
            o = r.w()
            t = (r.pc + o) & 0xFFFF
            txt = "L" + BR[lo] + " " + h16(t)
            tgt.append(t)
            if lo == 0:
                cont = False
        elif op2 == 0x3F:
            txt = "SWI2" if page == 0x10 else "SWI3"
        elif hi >= 8:
            mode = (hi - 8) & 3
            if page == 0x10:
                names = {3: "CMPD", 0xC: "CMPY", 0xE: "LDY", 0xF: "STY"} if hi < 0xC else {0xE: "LDS", 0xF: "STS"}
            else:
                names = {3: "CMPU", 0xC: "CMPS"} if hi < 0xC else {}
            nm = names.get(lo)
            if nm is None or (nm.startswith("ST") and mode == 0):
                txt = "FCB $%02X,$%02X" % (page, op2)
            else:
                o, ref = operand(r, mode, True)
                txt = "%-5s %s" % (nm, o)
        else:
            txt = "FCB $%02X,$%02X" % (page, op2)
        return txt, r.pc - pc, tgt, cont, ref
    if hi in (0, 4, 5, 6, 7):
        nm = RMW.get(lo)
        if nm is None:
            return "FCB %s" % h8(op), 1, tgt, True, None
        if hi == 4:
            return nm + "A", 1, tgt, True, None
        if hi == 5:
            return nm + "B", 1, tgt, True, None
        mode = 1 if hi == 0 else (2 if hi == 6 else 3)
        o, ref = operand(r, mode, False)
        if nm == "JMP":
            cont = False
            if mode == 3:
                tgt.append(ref)
            elif ref is not None and o.startswith("["):
                pass
        return "%-5s %s" % (nm, o), r.pc - pc, tgt, cont, ref
    if hi == 2:
        o = s8(r.b())
        t = (r.pc + o) & 0xFFFF
        tgt.append(t)
        if lo == 0:
            cont = False
        return "%-5s %s" % (BR[lo], h16(t)), 2, tgt, cont, None
    if hi == 1:
        if lo == 2:
            return "NOP", 1, tgt, True, None
        if lo == 3:
            return "SYNC", 1, tgt, True, None
        if lo in (6, 7):
            o = r.w()
            t = (r.pc + o) & 0xFFFF
            tgt.append(t)
            return ("LBRA " if lo == 6 else "LBSR ") + h16(t), 3, tgt, lo == 7, None
        if lo == 9:
            return "DAA", 1, tgt, True, None
        if lo == 0xA:
            return "ORCC  #%s" % h8(r.b()), 2, tgt, True, None
        if lo == 0xC:
            return "ANDCC #%s" % h8(r.b()), 2, tgt, True, None
        if lo == 0xD:
            return "SEX", 1, tgt, True, None
        if lo in (0xE, 0xF):
            pb = r.b()
            nm = "EXG" if lo == 0xE else "TFR"
            if lo == 0xF and (pb & 0xF) == 5:
                cont = False
            return "%-5s %s,%s" % (nm, REGS[pb >> 4], REGS[pb & 0xF]), 2, tgt, cont, None
        return "FCB %s" % h8(op), 1, tgt, True, None
    if hi == 3:
        if lo <= 3:
            o, ref = indexed(r)
            return "%-5s %s" % (["LEAX", "LEAY", "LEAS", "LEAU"][lo], o), r.pc - pc, tgt, True, ref
        if lo in (4, 5, 6, 7):
            m = r.b()
            nm = ["PSHS", "PULS", "PSHU", "PULU"][lo - 4]
            other = "U" if lo in (4, 5) else "S"
            if lo in (5, 7) and m & 0x80:
                cont = False
            return "%-5s %s" % (nm, regmask(m, other)), 2, tgt, cont, None
        simple = {9: "RTS", 0xA: "ABX", 0xB: "RTI", 0xD: "MUL", 0xF: "SWI"}
        if lo in simple:
            return simple[lo], 1, tgt, lo not in (9, 0xB), None
        if lo == 0xC:
            return "CWAI  #%s" % h8(r.b()), 2, tgt, True, None
        return "FCB %s" % h8(op), 1, tgt, True, None
    # 8x-Fx
    mode = (hi - 8) & 3
    nm = (ALU_B if hi >= 0xC else ALU_A)[lo]
    if op == 0x8D:
        o = s8(r.b())
        t = (r.pc + o) & 0xFFFF
        tgt.append(t)
        return "BSR   " + h16(t), 2, tgt, True, None
    if mode == 0 and nm in ("STA", "STB", "STD", "STX", "STU", "JSR"):
        return "FCB %s" % h8(op), 1, tgt, True, None
    o, ref = operand(r, mode, nm in WIDE)
    if nm == "JSR" and mode == 3:
        tgt.append(ref)
    return "%-5s %s" % (nm, o), r.pc - pc, tgt, cont, ref
