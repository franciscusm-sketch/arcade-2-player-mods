from gx import RAIZ
"""Regresión a 1 jugador: original y hack con las mismas entradas -> RAM idéntica (salvo $1C00-$1DFF)."""
import os, sys, random, importlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
N = int(sys.argv[1]) if len(sys.argv) > 1 else 4000
def machine(romdir):
    if romdir: os.environ['GNG_ROMDIR'] = romdir
    else: os.environ.pop('GNG_ROMDIR', None)
    import gngmachine, gx; importlib.reload(gngmachine); importlib.reload(gx)
    return gx
gxo = machine(None); A = gxo.G()
gxh = machine(RAIZ+'/build/gngb'); B = gxh.G()
assert bytes(A.region[0xEF1E:0xEF21]) != bytes(B.region[0xEF1E:0xEF21]), "la ROM del hack no se ha cargado"
random.seed(7)
R,L,DN,UP,F1,F2 = 1,2,4,8,16,32
seq = []
# moneda + START 1, luego juego al azar (incluye muertes y reinicios)
for i in range(N):
    if i == 400: sy = 0x40
    elif 440 <= i < 445 or 460 <= i < 465: sy = 0x01
    else: sy = 0
    p = random.choice([R,R,R,R|F1,R|F2,F1,L,0,UP,DN,R|UP,L|F2]) if i > 500 else 0
    seq.append((sy, p))
# fuera de la comparación: RAM del hack, pila, temporales y colas (dependen del momento exacto)
EXCL = lambda a: (0x1C00 <= a < 0x1E00) or (0x0100 <= a < 0x0300) or (0xE0 <= a <= 0xEF) or (0x10 <= a <= 0x17) or (0x1F00 <= a < 0x2000)   # pila del arranque (restos de llamadas)
bad = None
for i,(sy,p) in enumerate(seq):
    for M in (A,B):
        M.inputs[0] = 0xFF & ~sy; M.inputs[1] = 0xFF & ~p; M.inputs[2] = 0xFF
        if 1500 <= i < 2600 and M.mem[0x08] == 1:      # empujar hacia el agua (muerte y reinicio)
            x = M.mem[0x506] << 8 | M.mem[0x507]
            if x < 1830: M.mem[0x506] = (x + 2) >> 8; M.mem[0x507] = (x + 2) & 255
            M.mem[0xAD] = 60
        M.run_frame()
    if i % 50 == 0 or i == N-1:
        da = [a for a in range(0x2000) if A.mem[a] != B.mem[a] and not EXCL(a)]
        if da:
            bad = (i, da[:20]); break
print('muertes vistas: vidas', A.mem[0x60], '| fotogramas', i+1, 'nivel', A.mem[0x72], 'vidas', A.mem[0x60], 'X', A.mem[0x506]<<8|A.mem[0x507])
print('OK: RAM idéntica' if not bad else 'FALLO en fotograma %d: %s' % (bad[0], ' '.join('%04X' % a for a in bad[1])))
