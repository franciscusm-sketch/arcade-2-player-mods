"""Tabla de instrucciones del MC6809, compartida por el desensamblador y el ensamblador.

OPS[(pagina, opcode)] = (mnemonico, modo)
pagina: 0, 0x10 o 0x11.
modos: inh, imm8, imm16, dir, ext, idx, rel8, rel16, reg (TFR/EXG), psh_s, psh_u
"""

OPS = {}


def _add(page, op, mn, mode):
    OPS[(page, op)] = (mn, mode)


# --- pagina 0 ---
_rmw = {0x0: 'NEG', 0x3: 'COM', 0x4: 'LSR', 0x6: 'ROR', 0x7: 'ASR', 0x8: 'ASL', 0x9: 'ROL',
        0xA: 'DEC', 0xC: 'INC', 0xD: 'TST', 0xE: 'JMP', 0xF: 'CLR'}
for lo, mn in _rmw.items():
    _add(0, 0x00 | lo, mn, 'dir')
    _add(0, 0x60 | lo, mn, 'idx')
    _add(0, 0x70 | lo, mn, 'ext')
    if mn != 'JMP':
        _add(0, 0x40 | lo, mn + 'A', 'inh')
        _add(0, 0x50 | lo, mn + 'B', 'inh')

for op, mn, mode in [
    (0x12, 'NOP', 'inh'), (0x13, 'SYNC', 'inh'), (0x16, 'LBRA', 'rel16'), (0x17, 'LBSR', 'rel16'),
    (0x19, 'DAA', 'inh'), (0x1A, 'ORCC', 'imm8'), (0x1C, 'ANDCC', 'imm8'), (0x1D, 'SEX', 'inh'),
    (0x1E, 'EXG', 'reg'), (0x1F, 'TFR', 'reg'),
    (0x30, 'LEAX', 'idx'), (0x31, 'LEAY', 'idx'), (0x32, 'LEAS', 'idx'), (0x33, 'LEAU', 'idx'),
    (0x34, 'PSHS', 'psh_s'), (0x35, 'PULS', 'psh_s'), (0x36, 'PSHU', 'psh_u'), (0x37, 'PULU', 'psh_u'),
    (0x39, 'RTS', 'inh'), (0x3A, 'ABX', 'inh'), (0x3B, 'RTI', 'inh'), (0x3C, 'CWAI', 'imm8'),
    (0x3D, 'MUL', 'inh'), (0x3F, 'SWI', 'inh'), (0x8D, 'BSR', 'rel8'),
]:
    _add(0, op, mn, mode)

BR = ['BRA', 'BRN', 'BHI', 'BLS', 'BCC', 'BCS', 'BNE', 'BEQ', 'BVC', 'BVS', 'BPL', 'BMI', 'BGE', 'BLT', 'BGT', 'BLE']
for i, mn in enumerate(BR):
    _add(0, 0x20 + i, mn, 'rel8')
    if i:
        _add(0x10, 0x20 + i, 'L' + mn, 'rel16')

_acc = {0x0: 'SUB', 0x1: 'CMP', 0x2: 'SBC', 0x4: 'AND', 0x5: 'BIT', 0x6: 'LD', 0x7: 'ST',
        0x8: 'EOR', 0x9: 'ADC', 0xA: 'OR', 0xB: 'ADD'}
_modes = [(0x00, 'imm'), (0x10, 'dir'), (0x20, 'idx'), (0x30, 'ext')]
for reg, base in (('A', 0x80), ('B', 0xC0)):
    for lo, mn in _acc.items():
        for off, md in _modes:
            if mn == 'ST' and md == 'imm':
                continue
            _add(0, base + off + lo, mn + reg, 'imm8' if md == 'imm' else md)
_w16 = {(0x80, 0x3): 'SUBD', (0x80, 0xC): 'CMPX', (0x80, 0xE): 'LDX', (0x80, 0xF): 'STX', (0x80, 0xD): 'JSR',
        (0xC0, 0x3): 'ADDD', (0xC0, 0xC): 'LDD', (0xC0, 0xD): 'STD', (0xC0, 0xE): 'LDU', (0xC0, 0xF): 'STU'}
for (base, lo), mn in _w16.items():
    for off, md in _modes:
        if md == 'imm' and mn in ('STX', 'STD', 'STU', 'JSR'):
            continue
        _add(0, base + off + lo, mn, 'imm16' if md == 'imm' else md)

# --- paginas 2 y 3 ---
for page, lo, mn in [(0x10, 0x3, 'CMPD'), (0x10, 0xC, 'CMPY'), (0x10, 0xE, 'LDY'), (0x10, 0xF, 'STY'),
                     (0x11, 0x3, 'CMPU'), (0x11, 0xC, 'CMPS')]:
    for off, md in _modes:
        if md == 'imm' and mn == 'STY':
            continue
        _add(page, 0x80 + off + lo, mn, 'imm16' if md == 'imm' else md)
for lo, mn in ((0xE, 'LDS'), (0xF, 'STS')):
    for off, md in _modes:
        if md == 'imm' and mn == 'STS':
            continue
        _add(0x10, 0xC0 + off + lo, mn, 'imm16' if md == 'imm' else md)
_add(0x10, 0x3F, 'SWI2', 'inh')
_add(0x11, 0x3F, 'SWI3', 'inh')

# indice inverso para el ensamblador: (mnemonico, modo) -> (pagina, opcode)
REV = {}
for (pg, op), (mn, md) in OPS.items():
    REV[(mn, md)] = (pg, op)

REGS_TFR = {0: 'D', 1: 'X', 2: 'Y', 3: 'U', 4: 'S', 5: 'PC', 8: 'A', 9: 'B', 10: 'CC', 11: 'DP'}
REGS_TFR_REV = {v: k for k, v in REGS_TFR.items()}
IDX_REG = ['X', 'Y', 'U', 'S']
PSH_S = [(0x80, 'PC'), (0x40, 'U'), (0x20, 'Y'), (0x10, 'X'), (0x08, 'DP'), (0x04, 'B'), (0x02, 'A'), (0x01, 'CC')]
PSH_U = [(0x80, 'PC'), (0x40, 'S'), (0x20, 'Y'), (0x10, 'X'), (0x08, 'DP'), (0x04, 'B'), (0x02, 'A'), (0x01, 'CC')]

FLOW_END = {'RTS', 'RTI', 'JMP', 'BRA', 'LBRA', 'PULS_PC', 'SWI', 'SWI2', 'SWI3'}
CALLS = {'JSR', 'BSR', 'LBSR'}
