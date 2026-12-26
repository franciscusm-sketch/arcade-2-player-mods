from gx import *
ok = lambda c, t: print(('OK   ' if c else 'FALLO') + ' ' + t)
g=hack(); g.restore(RAIZ+'/st_preboss2p.pkl'); lv=g.r8(0x72)
g.w8(0x1D5B,1); g.w8(0x1D5C,250); g.w8(0x500,0); g.w8(0x501,0)    # P1 esperando reaparecer
resp=None
for f in range(3000):
    g.w8(0x1D32,60); g.w8(0x440,3)
    x1=g.r16(0x506)
    if g.r8(8)==2 and g.r8(0xB)>=2:
        if resp is None: resp=(f,g.r8(0x1D5B),g.r8(0x500))
        kx=g.r16(0x521); p1=(R if x1<kx-2 else L if x1>kx+2 else 0); p2=0
    else:
        p1=0; p2=(L|F1) if f%8<2 else 0
    if g.r8(0x1D5C)<5: g.w8(0x1D5C,250)    # que no reaparezca antes por su cuenta
    g.frames(1,p1=p1,p2=p2)
    if g.r8(0x72)!=lv and g.r8(8)==1 and g.r8(0xB)==1: break
print('fin de jefe en f', resp)
ok(resp and resp[1]==0 and resp[2]==1, 'P1 reaparece al morir el jefe')
ok(g.r8(0x72)!=lv, 'se pasa al nivel 2 (f %d)'%f)
