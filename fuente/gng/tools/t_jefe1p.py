import sys
from gx import *
mk = orig if sys.argv[1]=='o' else hack
g=mk(); g=start(g,1); lv=g.r8(0x72); last=None
for f in range(6000):
    g.w8(0xAD,60); g.w8(0x60,3)
    x=g.r16(0x506)
    if 1500<x<1960: g.w16(0x506,x+3); g.w16(0x509,140)
    p1 = ((L|F1) if f%8<2 else 0) if x>3400 else (R if f%50 else R|F2)
    g.frames(1,p1=p1)
    s=(g.r8(8),g.r8(0xB),g.r8(0xC))
    if s!=last: print(f,s,'X',g.r16(0x506),g.r16(0x509),'pts',g.mem[0x68:0x6C].hex(),'nivel',g.r8(0x72)); last=s
    if g.r8(0x72)!=lv and s[:2]==(1,1): break
g.safe(); g.save(RAIZ+'/st_boss_%s.pkl'%sys.argv[1])
