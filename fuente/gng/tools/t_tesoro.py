from gx import *
import random
ok = lambda c, t: print(('OK   ' if c else 'FALLO') + ' ' + t, flush=True)
random.seed(2)
g=hack(); g=start(g,2)
for f in range(2090):
    g.w8(0xAD,60); g.w8(0x1D32,60); g.w8(0x60,3); g.w8(0x440,3)
    p=random.choice([R,R|F1,F1,L|F1,R|F2]) if f%12==0 else p if f else R
    q=random.choice([R,R|F1,F1,L,R|F2,0]) if f%15==0 else q if f else R
    g.frames(1,p1=p,p2=q)
g.safe(); st=g.state()
ix=g.r16(0x15E2-10); print('objeto tipo',g.r8(0x15E2-14),'X',ix,'activo',g.r8(0x15E2-16))
pts0=None
for who in (2,1):
    g.load(st)
    me,ot=(0x1D06,0x506) if who==2 else (0x506,0x1D06)
    g.w16(ot, ix-90); g.w16(me, ix-24)
    w0=(bytes(g.mem[0x68:0x6C]),bytes(g.mem[0x448:0x44C]))
    for f in range(400):
        g.w8(0xAD,60); g.w8(0x1D32,60)
        x=g.r16(me)
        g.frames(1,p1=(R if x<ix else L) if who==1 else 0,p2=(R if x<ix else L) if who==2 else 0)
        g.safe()
        if g.r8(0x15E2-13)==2: break
    g.frames(20); g.safe(); w1=(bytes(g.mem[0x68:0x6C]),bytes(g.mem[0x448:0x44C]))
    ok(w1[who-1]!=w0[who-1] and w1[2-who]==w0[2-who], 'P%d coge el tesoro y puntúa él (puntos P1/P2 %s -> %s, f %d)'%(who,w0,w1,f))
