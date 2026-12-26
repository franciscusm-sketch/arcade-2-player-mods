from gx import *
from PIL import Image
ok = lambda c, t: print(('OK   ' if c else 'FALLO') + ' ' + t, flush=True)
shots={}
def shot(g,n): g.safe(); shots[n]=Image.fromarray(g.render())
def txtrow(g,row): return bytes(g.mem[0x2000+row*32:0x2000+row*32+32])
# muerte de los dos -> mapa con READY, se salta con botón
g=hack(); g=start(g,2); g.frames(20)
g.w8(0xAC,1); g.w8(0x1D31,1)
seen=None
for f in range(3000):
    g.frames(1,p1=R,p2=R)
    if g.r8(8)==0 and g.r8(0xB)==2 and g.r8(0x71):
        seen=f; break
r=b''
for k in range(80):
    g.frames(1)
    if b'READY' in txtrow(g,15): r=txtrow(g,15); break
shot(g,'mapa')
print(r)
ok(seen is not None and b'READY !' in r and b'PLAYER' not in r, 'mapa: "READY !" (%r)'%r.strip())
ok(b'READY' in r and r.index(b'READY')==12, 'centrado (columna %d)'%(r.find(b'READY')))
for f in range(5): g.frames(1,p1=F1)
for f in range(300):
    g.frames(1)
    if g.r8(8)==1: break
ok(f<30, 'un botón salta el mapa (%d fotogramas)'%f)
# GAME OVER
g=hack(); g=start(g,1); g.w8(0x60,1); g.w8(0xAC,1)
txt=None
for f in range(3000):
    g.frames(1,p1=R)
    if f%10==0:
        for row in range(10,20):
            t=txtrow(g,row)
            if b'GAME OVER' in t: txt=(row,t); break
    if txt: break
shot(g,'gameover')
ok(txt and b'PLAYER' not in txt[1] and txt[1].index(b'GAME')==12, 'GAME OVER sin jugador y centrado (%r)'%(txt,))
# atracción tras partida a dos: sin PLAYER2 a la derecha
for f in range(4000):
    g.frames(1)
    if g.r8(0x28)==0 and g.r8(8)==1 and f>1500: break
g.frames(300); shot(g,'atraccion')
print(txtrow(g,0))
W=Image.new('RGB',(256*len(shots),224))
for k,(n,im) in enumerate(shots.items()): W.paste(im,(k*256,0))
W.save('/tmp/beta2.png')
