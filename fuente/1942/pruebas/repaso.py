# repaso con las lecciones de los otros juegos: carreras, pilas, sprites sin dueno, mando tras reaparecer
import sys,random,collections
from bench import *
seed=int(sys.argv[1]);N=int(sys.argv[2]);inv=float(sys.argv[3])
random.seed(seed);e=start();c=collections.Counter();mal=[];ident=None;p1=p2=''
C94,HIT,PTS,BOD=0x3894,S['HITL'],0x12d6,0x3399
for a in (C94,HIT,PTS,BOD):e.bp[a]=1
stk=[(0xef98-0x30*i-0x30,0xef98-0x30*i) for i in range(16)]
low=[99]*16
def rk(ag):return ' '.join(x for x in random.choice([('left',),('right',),(),('up',),('down',),('left','up'),('right','down')]))+(' b1' if ag else '')+(' b2' if random.random()<.01 else '')
quieto=collections.Counter();pos={}
for a in range(N):
    if a%6==0:p1=rk(a//6&1);p2=rk(a//6&1)
    sy='coin1' if a%300<6 else random.choice(['start1','start2']) if 20<=a%300<26 else ''
    e.keys(p1,p2,sy);m=e.m
    if inv and random.random()<inv and m[0xe000]&0x80 and m[0xe099]==0:m[0xe0a5]|=4;m[S['XS5']]|=4
    f=L.emu_frame()
    while L.emu_frame()==f:
        r=L.emu_run(1,0)
        if r<0:break
        if not m[S['TWOP']]:continue
        i=int(m[0xe100])&1
        if r in(C94,BOD):ident=i
        elif r==HIT:
            c['golpes']+=1
            if ident is not None and i!=ident:c['golpe al otro']+=1;mal.append((a,'golpe',ident,i))
        elif r==PTS:
            q=e.regs();iy=q['iy'];sp=q['sp']
            if not any(e.r16(sp+2*k) in(0x3595,) for k in range(3)) or iy>=0xe300:continue
            w=0 if iy>=0xe260 else 1;c['bajas']+=1;c['bajas P%d'%(w+1)]+=1
            if int(m[S['AUTH']])!=w:c['puntos al otro']+=1;mal.append((a,'puntos',w,hex(iy)))
    if m[S['TWOP']] and m[0xe000]&0x80 and not m[S['FOLLOW']]:
        x=S['XSP']
        if m[S['XSPST']]==0 and any(m[x+2+4*k] for k in range(4)):c['sprite sin dueno']+=1
        p2v=(m[S['PST']] if m[0xe100]&1 else m[S['XSPST']])
        if p2v!=1 and any(m[0xeb82+4*k] for k in range(6)):c['disparo escolta P2 sin dueno']+=1
stk[1]=(0xede8,0xee48)
for i,(lo,hi) in enumerate(stk):
    k=0
    while lo+k<hi and e.m[lo+k]==0:k+=1
    low[i]=k
print(seed,dict(c),mal[:6],'fase',e.r8(0xe103),'huecos libres de pila',low)
