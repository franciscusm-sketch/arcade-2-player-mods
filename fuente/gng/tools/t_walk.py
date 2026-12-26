"""Recorre un nivel con los dos jugadores invulnerables avanzando y disparando."""
from gx import *
import sys, random
from PIL import Image
lv=int(sys.argv[1]) if len(sys.argv)>1 else 0
N=int(sys.argv[2]) if len(sys.argv)>2 else 3000
g=hack()
g.frames(400); g.frames(5,sys_=0x40); g.frames(20); g.frames(5,sys_=0x40); g.frames(20)
for i in range(200):
    g.frames(4,sys_=0x02); g.frames(4)
    if g.r8(0x71): break
g.w8(0x72,lv)
random.seed(3)
ims=[]; prev=None
for f in range(N):
    g.w8(0xAD,60); g.w8(0x1D32,60)      # invulnerables
    p1=random.choice([R,R,R|F1,R|F1,R|F2,F1,UP,R|UP]); p2=random.choice([R,R,R|F1,R|F1,R|F2,F1,UP,R|UP])
    g.frames(1,p1=p1,p2=p2)
    if f%300==299:
        g.safe(); ims.append(Image.fromarray(g.render()))
        print('f',f,'est',g.r8(8),g.r8(0xB),'X',g.r16(0x506),g.r16(0x1D06),'Y',g.r16(0x509),g.r16(0x1D09),'puntos',g.mem[0x68:0x6C].hex(),g.mem[0x448:0x44C].hex(),'vidas',g.r8(0x60),g.r8(0x440),'on',g.r8(0x1D41),g.r8(0x1D42),g.r8(0x1D5B),'nivel',g.r8(0x72),flush=True)
W=Image.new('RGB',(256*5,224*((len(ims)+4)//5)))
for k,im in enumerate(ims): W.paste(im,((k%5)*256,(k//5)*224))
W.save('/tmp/walk%d.png'%lv)
g.save(RAIZ+'/st_walk%d.pkl'%lv)
