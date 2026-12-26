"""Desde el punto de control del nivel 1 hasta el jefe y el paso al nivel 2, a 2 jugadores."""
from gx import *
import random, sys
from PIL import Image
ok = lambda c, t: print(('OK   ' if c else 'FALLO') + ' ' + t)
g=hack()
g.frames(400); g.frames(5,sys_=0x40); g.frames(20); g.frames(5,sys_=0x40); g.frames(20)
for i in range(200):
    g.frames(4,sys_=0x02); g.frames(4)
    if g.r8(0x71): break
for i in range(600):              # salir desde el punto de control
    g.w8(0x81,1)
    g.frames(1)
    if g.r8(8)==1 and g.r8(0xB)==1 and g.r16(0x509)<200 and i>30: break
print('salida X', g.r16(0x506), g.r16(0x1D06))
random.seed(5); ims=[]; prev=None; p2score0=g.mem[0x448:0x44C].hex()
lvl0=g.r8(0x72)
for f in range(int(sys.argv[1]) if len(sys.argv)>1 else 4000):
    g.w8(0xAD,60); g.w8(0x1D32,60); g.w8(0x60,3); g.w8(0x440,3)    # invulnerables y vidas infinitas
    if g.r16(0x506) < 1700 and g.r8(8)==1:                        # saltarse el agua: empujar hasta la otra orilla
        for base in (0x506, 0x1D06):
            x=g.r16(base)
            if x < 1960: g.w16(base, x+3); g.w16(base+3, 140)
    p1=random.choice([R,R|F1,R|F1,F1,R|F2,R]); p2=random.choice([R,R|F1,F1,F1,R|F2,R,L|F1])
    g.frames(1,p1=p1,p2=p2)
    s=(g.r8(8),g.r8(0xB),g.r8(0x72))
    if s!=prev: g.safe(); print('f',f,'estado',s,'X',g.r16(0x506),g.r16(0x1D06),'P2 on/st',g.r8(0x1D41),g.r8(0x1D42),'puntos P2',g.mem[0x448:0x44C].hex()); prev=s
    if f%400==399: g.safe(); ims.append(Image.fromarray(g.render()))
    if g.r8(0x72)!=lvl0 and g.r8(8)==1 and g.r8(0xB)==1: 
        g.frames(60); g.safe(); ims.append(Image.fromarray(g.render())); break
ok(g.r8(0x72)!=lvl0, 'se pasa al nivel siguiente (nivel %d)'%g.r8(0x72))
ok(g.r8(0x1D41)==1 and g.r8(0x1D00)==1, 'P2 sigue en juego en el nivel nuevo (on %d act %d X %d/%d)'%(g.r8(0x1D41),g.r8(0x1D00),g.r16(0x506),g.r16(0x1D06)))
W=Image.new('RGB',(256*5,224*((len(ims)+4)//5)))
for k,im in enumerate(ims): W.paste(im,((k%5)*256,(k//5)*224))
W.save('/tmp/jefe.png')
g.save(RAIZ+'/st_nivel2.pkl')
