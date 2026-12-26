from gx import *
ok = lambda c, t: print(('OK   ' if c else 'FALLO') + ' ' + t, flush=True)
for btn,want in ((1,0),(2,1)):
    g=hack(); g=start(g,2)
    # relevo: P1 sin vidas -> sigue P2 en el hueco principal (<$27=1)
    g.w8(0x60,1); g.w8(0x440,1); g.w8(0xAC,1); g.w8(0x1D31,1)
    for f in range(6000):
        g.frames(1,p1=R,p2=R)
        if g.r8(5)==4: break
    print('modo continuar', f, '<$27', g.r8(0x27))
    g.frames(5,sys_=0x40); g.frames(20)
    for f in range(40):
        g.frames(2,p1=F1 if btn==1 else 0,p2=F1 if btn==2 else 0,sys_=btn); g.frames(2)
        if g.r8(5)!=4: break
    for f in range(900):
        g.frames(1)
        if g.r8(5)==1 and g.r8(8)==1 and g.r8(0xB)==1: break
    g.safe()
    ok(g.r8(5)==1 and g.r8(0x27)==want and g.r8(0x1D41)==0, 'continuar con START %d: juega el jugador %d en el hueco principal (<$27 %d, modo %d)'%(btn,btn,g.r8(0x27),g.r8(5)))
    x=g.r16(0x506); g.frames(40,p1=R if btn==1 else 0,p2=R if btn==2 else 0); g.safe()
    ok(g.r16(0x506)>x+10, '  y se mueve con su propio mando (X %d -> %d)'%(x,g.r16(0x506)))
