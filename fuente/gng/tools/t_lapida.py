from gx import *
ok = lambda c, t: print(('OK   ' if c else 'FALLO') + ' ' + t)
g=hack(); g=start(g,2)
xs=[]
for f in range(160):
    g.w8(0xAD,60); g.w8(0x1D32,60)
    g.frames(1,p1=R,p2=R)
    if f%20==19: g.safe(); xs.append((g.r16(0x506),g.r16(0x1D06)))
print('X P1/P2 cada 20 fotogramas:', xs)
x1,x2=xs[-1]
ok(220<x1<256 and 220<x2<256, 'la lápida de X=256 frena a los dos (P1 %d, P2 %d)'%(x1,x2))
