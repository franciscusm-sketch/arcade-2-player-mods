import sys
from gx import *
from PIL import Image
ok = lambda c, t: print(('OK   ' if c else 'FALLO') + ' ' + t)
g=hack(); g=start(g,2)
ims=[]; lv=g.r8(0x72); saved=0
for f in range(9000):
    g.w8(0xAD,60); g.w8(0x1D32,60); g.w8(0x60,3); g.w8(0x440,3)
    for b in (0x506,0x1D06):
        x=g.r16(b)
        if 1500<x<1960: g.w16(b,x+3); g.w16(b+3,140)
    x1=g.r16(0x506)
    boss = x1>3400
    if boss and not saved: g.safe(); g.save(RAIZ+'/st_preboss2p.pkl'); saved=1
    if g.r8(8)==2 and g.r8(0xB)>=2:
        kx=g.r16(0x521); p1=(R if x1<kx-2 else L if x1>kx+2 else 0); p2=0
    elif boss:
        p1 = (L|F1) if f%8<2 else 0
        p2 = (L|F1) if (f+4)%8<2 else 0
    else:
        p1 = R if f%50 else R|F2
        p2 = R if (f+25)%50 else R|F2
    g.frames(1,p1=p1,p2=p2)
    if f%600==599:
        g.safe(); ims.append(Image.fromarray(g.render()))
        print(f,'P1',g.r16(0x506),g.r16(0x509),'P2',g.r16(0x1D06),g.r16(0x1D09),'pts',g.mem[0x68:0x6C].hex(),g.mem[0x448:0x44C].hex(),'est',g.r8(8),g.r8(0xB),'nivel',g.r8(0x72),'P2ON',g.r8(0x1D41),g.r8(0x1D42))
    if g.r8(0x72)!=lv and g.r8(8)==1 and g.r8(0xB)==1: break
g.safe()
ok(g.r8(0x72)!=lv,'se pasa al nivel 2 (nivel %d, f %d)'%(g.r8(0x72),f))
ok(g.r8(0x1D41)==1 and g.r8(0x1D10-16)==1,'P2 en juego en nivel 2 (X %d / P1 %d)'%(g.r16(0x1D06),g.r16(0x506)))
g.save(RAIZ+'/st_n2.pkl')
ims.append(Image.fromarray(g.render()))
W=Image.new('RGB',(256*min(len(ims),8),224*((len(ims)+7)//8)))
for k,im in enumerate(ims): W.paste(im,((k%8)*256,(k//8)*224))
W.save('/tmp/jefe3.png')
