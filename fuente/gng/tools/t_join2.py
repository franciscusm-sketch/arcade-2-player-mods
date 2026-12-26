# P2 entra a mitad de partida: balsa, puntos de objetos, cámara
from gx import *
ok = lambda c, t: print(('OK   ' if c else 'FALLO') + ' ' + t)
g=hack(); g=start(g,1)
g.frames(60,p1=R)
g.frames(5, sys_=0x40); g.frames(20); g.frames(3, sys_=0x02); g.frames(120); g.safe()
print('P2 on/st',g.r8(0x1D41),g.r8(0x1D42),'X',g.r16(0x506),g.r16(0x1D06))
def push(g, target, n=1500):
    for f in range(n):
        g.w8(0xAD,60); g.w8(0x1D32,60)
        for base,lim in ((0x506,target-30),(0x1D06,target)):
            x=g.r16(base)
            if x < lim: g.w16(base, x+2)
        g.frames(1)
        if g.r16(0x1D06) >= target and g.r16(0x506)>=target-30: break
push(g,1640)
raft=0x1170
on=False; carried=None; go=False
for f in range(600):
    g.w8(0xAD,60); g.w8(0x1D32,60)
    rx=g.r16(raft-10)
    if rx<=1669: go=True
    g.frames(1, p2=R if go and not on else 0); g.safe()
    if g.r16(0x1D2E)==raft and g.r8(0x1D15) and not on:
        on=True; x0=g.r16(0x1D06); r0=g.r16(raft-10); f0=f
    if on and f==f0+60:
        carried=(g.r16(0x1D06)-x0, g.r16(raft-10)-r0); break
    if g.r8(0x1D42): break
ok(on, 'P2 (entrado a mitad) se sube a la balsa')
ok(carried and carried[1]!=0 and abs(carried[0]-carried[1])<=2, 'la balsa lleva a P2 (%s)'%(carried,))
