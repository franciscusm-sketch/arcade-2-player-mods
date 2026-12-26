from gx import *
from PIL import Image
ok = lambda c, t: print(('OK   ' if c else 'FALLO') + ' ' + t, flush=True)
shots={}
def shot(g,n): g.safe(); shots[n]=Image.fromarray(g.render())
# presentación
g=hack(); g.frames(400)
for _ in range(2): g.frames(5,sys_=0x40); g.frames(20)
for f in range(160): g.frames(1,sys_=2 if (f%8<4 and not g.r8(0x28)) else 0)
shot(g,'intro')
ok(g.r16(0x1C06)==2*g.r16(0x15B8)-g.r16(0x536) and g.r8(0x1C01), 'armadura del segundo Arthur en la presentación (X %d)'%g.r16(0x1C06))
# marcador a dos
g=hack(); g=start(g,2); g.frames(120); shot(g,'marcador')
row=lambda r: bytes(g.mem[0x2000+r*32:0x2000+r*32+32])
ok(row(26)[10:14]==bytes([0xA0,0xA1,0xA2,0xA3]) and row(26)[18:22]==bytes([0xA0,0xA1,0xA2,0xA3]) and row(26)[14:18]==b'    ', 'dos cuadros de arma (cols 10-13 y 18-21)')
ok(row(29)[0:4]==bytes([0x9A,0x9B,0x9A,0x9B]) and row(29)[28:32]==bytes([0x9A,0x9B,0x9A,0x9B]), 'vidas de P1 a la izquierda y de P2 a la derecha')
# puntos: sin locuras en 3000 fotogramas de juego al azar
import random; random.seed(1)
g=hack(); g=start(g,2); ext=0; big=0
def bcd(b):
    try: return int(b.hex())
    except: return -1
last=(bcd(g.mem[0x68:0x6C]),bcd(g.mem[0x448:0x44C]),g.r8(0x60),g.r8(0x440))
p=R;q=R
for f in range(3000):
    if f%10==0: p=random.choice([R,R|F1,R|F2,F1,L|F1]); q=random.choice([R,R|F1,F1,0])
    g.frames(1,p1=p,p2=q); g.safe()
    cur=(bcd(g.mem[0x68:0x6C]),bcd(g.mem[0x448:0x44C]),g.r8(0x60),g.r8(0x440))
    if cur[2]>last[2] or cur[3]>last[3]: ext+=1
    if abs(cur[0]-last[0])>3000 or abs(cur[1]-last[1])>3000: big+=1
    last=cur
ok(ext<=2 and big==0, 'puntos normales (vidas extra %d, saltos grandes %d; puntos %s)'%(ext,big,last[:2]))
W=Image.new('RGB',(256*len(shots),224))
for k,(n,im) in enumerate(shots.items()): W.paste(im,(k*256,0))
W.save('/tmp/beta3.png')
