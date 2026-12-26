from gx import *
from PIL import Image
ok = lambda c, t: print(('OK   ' if c else 'FALLO') + ' ' + t)
g=hack(); g.restore(RAIZ+'/st_nivel2.pkl')
# jefe = objeto de $15D2 (2 huecos de $30)
def boss(): return [(hex(0x15E2+i*0x30), g.r8(0x15D2+i*0x30), g.r16(0x15D8+i*0x30)) for i in range(2)]
print('jefe', boss(), 'P1 X', g.r16(0x506), 'P2 X', g.r16(0x1D06))
s0=g.mem[0x448:0x44C].hex(); s1=g.mem[0x68:0x6C].hex(); lv=g.r8(0x72)
ims=[]
for f in range(1500):
    g.w8(0xAD,60); g.w8(0x1D32,60); g.w8(0x60,3); g.w8(0x440,3)
    p2 = (L|F1) if f%8<2 else L if f%40<4 else 0
    g.frames(1, p1=0, p2=p2)
    if f%300==299: g.safe(); ims.append(Image.fromarray(g.render())); print(f,'jefe',boss(),'puntos P2',g.mem[0x448:0x44C].hex(),'P1',g.mem[0x68:0x6C].hex(),'estado',g.r8(8),g.r8(0xB),'nivel',g.r8(0x72))
    if g.r8(0x72)!=lv: break
ok(g.mem[0x448:0x44C].hex()!=s0, 'las lanzas de P2 puntúan para P2 (%s -> %s); P1 %s -> %s' % (s0, g.mem[0x448:0x44C].hex(), s1, g.mem[0x68:0x6C].hex()))
W=Image.new('RGB',(256*len(ims),224))
for k,im in enumerate(ims): W.paste(im,(k*256,0))
W.save('/tmp/jefe2.png')
g.save(RAIZ+'/st_jefe_fin.pkl')
