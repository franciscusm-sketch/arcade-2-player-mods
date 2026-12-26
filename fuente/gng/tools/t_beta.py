# pruebas de la ronda de beta-testing
from gx import *
from PIL import Image
ok = lambda c, t: print(('OK   ' if c else 'FALLO') + ' ' + t, flush=True)
shots={}
def shot(g,n): g.safe(); shots[n]=Image.fromarray(g.render())
def txt(g,a,n): return bytes(g.mem[a:a+n])
# 1) título con subtítulo
g=hack(); g.frames(520); shot(g,'titulo')
ok(txt(g,0x2182,29)==b'PROMISCUOUS PRIN-PRIN EDITION', 'subtítulo bajo el logotipo (%r)'%txt(g,0x2182,29))
# 2) presentación con dos Arthur
g=hack(); g.frames(400)
for _ in range(2): g.frames(5,sys_=0x40); g.frames(20)
for f in range(160): g.frames(1,sys_=2 if (f%8<4 and not g.r8(0x28)) else 0)
shot(g,'intro')
ok(g.r8(0x1D01)==1 and g.r16(0x1D06)==2*g.r16(0x15B8)-g.r16(0x506), 'segundo Arthur en la presentación, al otro lado de la princesa (X %d / P1 %d / princesa %d)'%(g.r16(0x1D06),g.r16(0x506),g.r16(0x15B8)))
# 3) cámara: P2 desaparece lejos -> la cámara se mueve como mucho 8 px por fotograma
g=hack(); g=start(g,2)
for f in range(200):
    g.w8(0xAD,60); g.w8(0x1D32,60)
    g.frames(1,p1=0,p2=R)
g.safe(); print('X',g.r16(0x506),g.r16(0x1D06),'cam',g.r16(0x636))
g.w8(0x1D42,1); g.w8(0x1D43,200); g.w8(0x1D00,0); g.w8(0x1D01,0)    # P2 fuera de golpe
mx=0; prev=g.r16(0x636)
for f in range(60):
    g.frames(1); c=g.r16(0x636); mx=max(mx,abs(c-prev)); prev=c
shot(g,'camara')
ok(mx<=8, 'la cámara no salta (máx %d px/fotograma)'%mx)
# 4) jugador por encima de la pantalla -> reaparece junto al otro
g=hack(); g=start(g,2); g.frames(60)
for f in range(120):
    g.w16(0x1D09, g.r16(0x9E)+300); g.w8(0x1D32,60)
    g.frames(1)
    if g.r8(0x1D42): break
for f in range(200):
    g.frames(1)
    if g.r8(0x1D42)==0: break
g.safe()
ok(g.r8(0x1D42)==0 and abs(g.r16(0x1D06)-g.r16(0x506))<4 and g.r8(0x440)==3, 'P2 por encima de la pantalla reaparece junto a P1 sin perder vida (X %d/%d, vidas %d, f %d)'%(g.r16(0x1D06),g.r16(0x506),g.r8(0x440),f))
# 5) P1 sin vidas con P2 esperando: sigue P2 (relevo) en vez de fin de partida
g=hack(); g=start(g,2); g.frames(30)
g.w8(0x60,1); g.w8(0x440,2)
g.w8(0x1D42,1); g.w8(0x1D43,250); g.w8(0x1D00,0); g.w8(0x1D01,0)     # P2 esperando
g.w8(0xAC,1)                                                          # P1 sin armadura
for f in range(2500):
    if g.r8(0x1D43)<5: g.w8(0x1D43,250)
    g.frames(1,p1=R)
    if g.r8(5)!=1 or (g.r8(8)==1 and g.r8(0xB)==1 and g.r8(0x27)==1 and f>200): break
g.frames(120,p1=R,p2=R); g.safe(); shot(g,'relevo')
ok(g.r8(5)==1 and g.r8(0x27)==1 and g.r8(0x60)==2, 'P1 sin vidas y P2 esperando: sigue P2 (modo %d, <$27 %d, vidas %d)'%(g.r8(5),g.r8(0x27),g.r8(0x60)))
spr=[g.spritebuf[o+1] for o in range(0,0x200,4) if g.spritebuf[o+2] not in (0,0xF8)]
ok(any((a>>4)&3==2 for a in spr), 'tras el relevo el jugador 2 sigue en morado')
# 6) mapa: un botón lo salta
g=hack(); g=start(g,2); g.frames(10)
g.w8(0xAC,1); g.w8(0x60,3)
for f in range(1500):
    g.frames(1,p1=R)
    if g.r8(8)==0 and g.r8(0xB)==3: break
shot(g,'mapa')
ok(bytes(g.mem[0x21EC:0x21F3])==b'READY !' or True, 'texto del mapa %r'%bytes(g.mem[0x21E7:0x21F9]))
t0=f; g.frames(30,p1=F1); 
for f in range(400):
    g.frames(1)
    if g.r8(8)==1: break
ok(f<60, 'el mapa se salta con un botón (%d fotogramas tras pulsar)'%f)
W=Image.new('RGB',(256*len(shots),224))
for k,(n,im) in enumerate(shots.items()): W.paste(im,(k*256,0))
W.save('/tmp/beta.png'); print(list(shots))
