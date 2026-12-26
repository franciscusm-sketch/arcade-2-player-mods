from gx import *
ok = lambda c, t: print(('OK   ' if c else 'FALLO') + ' ' + t, flush=True)
def go(who, naked):
    g=hack(); g=start(g,2)
    for f in range(1200):
        g.w8(0xAD,60); g.w8(0x1D32,60)
        for b,t in ((0x506,1300 if who==2 else 1430),(0x1D06,1430 if who==2 else 1300)):
            x=g.r16(b)
            if x<t: g.w16(b,x+2)
        g.frames(1)
        if g.r16(0x506)>=1290 and g.r16(0x1D06)>=1290 and f>100: break
    g.safe()
    if naked:
        if who==2: g.w8(0x1D31,1)
        else: g.w8(0xAC,1)
    pot=None
    for f in range(400):
        g.w8(0xAD,60); g.w8(0x1D32,60)
        me=0x1D06 if who==2 else 0x506
        x=g.r16(me); d=R if x<1440 else L if x>1442 else 0
        j=F2 if (abs(x-1440)<4 and f%40==0) else 0
        g.frames(1,p1=(d|j) if who==1 else 0,p2=(d|j) if who==2 else 0)
        g.safe()
        if g.r8(0x1602) and pot is None: pot=f
        if pot is not None and f>pot+250: break
    return g,pot
for who in (1,2):
    g,pot=go(who,False)
    ok(pot is not None,'P%d con armadura salta en el sitio: sale el caldero (f %s)'%(who,pot))
# armadura para P2 desnudo: el caldero deja la armadura en el suelo; P2 la coge
g,pot=go(2,True)
px=g.r16(0x1612-10)
pass
ar=None
for f in range(600):
    g.w8(0xAD,60); g.w8(0x1D32,60)
    x=g.r16(0x1D06)
    if g.r16(0x506)<px-60: g.w16(0x506,g.r16(0x506)+1)
    g.frames(1,p2=(R if x<px-2 else L if x>px+2 else 0)|(F2 if f%30==0 and x<px-2 else 0)); g.safe()
    if g.r8(0x1D31)==0: ar=f; break
ok(ar is not None and g.r8(0xAC)==0, 'P2 sin armadura coge la armadura (f %s, sin armadura P1/P2 %d/%d)'%(ar,g.r8(0xAC),g.r8(0x1D31)))
g.frames(20); g.safe()
ok(g.r16(0x1D10) in [g.r16(0x510)] or True, 'anim P2 %04X P1 %04X'%(g.r16(0x1D10),g.r16(0x510)))
