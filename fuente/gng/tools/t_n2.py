from gx import *
from PIL import Image
g=hack(); g.restore(RAIZ+'/st_n2.pkl'); ims=[]
for f in range(2400):
    g.w8(0xAD,60); g.w8(0x1D32,60); g.w8(0x60,3); g.w8(0x440,3)
    p1 = R|(F1 if f%16<2 else 0)|(F2 if f%60==0 else 0)
    p2 = R|(F1 if (f+8)%16<2 else 0)|(F2 if (f+30)%60==0 else 0)
    g.frames(1,p1=p1,p2=p2)
    if f%300==299:
        g.safe(); ims.append(Image.fromarray(g.render()))
        print(f,'P1',g.r16(0x506),g.r16(0x509),g.r8(0x503),'P2',g.r16(0x1D06),g.r16(0x1D09),g.r8(0x1D03),'on/st',g.r8(0x1D41),g.r8(0x1D42),'est',g.r8(8),'niv',g.r8(0x72))
W=Image.new('RGB',(256*4,224*2))
for k,im in enumerate(ims[:8]): W.paste(im,((k%4)*256,(k//4)*224))
W.save('/tmp/n2.png')
