# muertes en 2P: sin música de muerte mientras el compañero siga vivo
from gx import *
ok = lambda c, t: print(('OK   ' if c else 'FALLO') + ' ' + t)
def run(who):
    g=hack(); g=start(g,2); calls=[]
    for a in (0x7A19,0x7A29): g.cpu.hooks[a]=(lambda a: lambda c: calls.append(a))(a)
    for f in range(400): g.frames(1,p1=0,p2=0)
    base = 0x1D06 if who==2 else 0x506
    other_inv = 0xAD if who==2 else 0x1D32
    lv = g.r8(0x440 if who==2 else 0x60)
    for f in range(2500):
        g.w8(other_inv,60)
        if who==2: g.w8(0x1D31,1)
        else: g.w8(0xAC,1)
        # el que muere: empujado contra el primer zombi/agua -> se le quita la armadura y se le mata con golpes
        g.frames(1,p1=(R if who==1 else 0)|(F2 if f%90==0 else 0),p2=(R if who==2 else 0)|(F2 if f%90==45 else 0))
        if g.r8(0x440 if who==2 else 0x60)!=lv: break
    return calls, lv, g.r8(0x440 if who==2 else 0x60), g
for who in (2,1):
    calls,a,b,g=run(who)
    ok(b<a and not calls, 'muere P%d (vidas %d->%d) sin música de muerte (llamadas %s)'%(who,a,b,[hex(c) for c in calls]))
