# funciones: una linea por comprobacion
from bench import *
import copy
def ok(n,c,x=''):print(('OK    ' if c else 'FALLO ')+n,x)
V=lambda e,k:e.r8(S[k])
def idle(e,n,p1='',p2='',inv=True):
    for i in range(n):
        if inv and e.m[0xe000]&0x80:e.m[0xe0a5]|=4;e.m[S['XS5']]|=4
        e.keys(p1,p2);e.run(1)
def sides(e):  # (estado, vidas, x, y) de P1 y P2
    a=(V(e,'PST'),e.r8(0xe101),e.r8(0xe10e),e.r8(0xe10f));b=(V(e,'XSPST'),V(e,'XSLIV'),V(e,'XSX'),V(e,'XSY'))
    return (a,b) if e.r8(0xe100)&1==0 else (b,a)
def hit(e,who):
    for _ in range(9):
        if e.r8(0xe100)&1!=who:break
        e.keys();e.run(1)
    e.m[S['XS5']]=0;e.m[S['OHIT']]=1;[(e.keys(),e.run(1)) for _ in range(4)]
def solohit(e):
    e.m[0xe0a5]=0;x,y=e.r8(0xe10e),e.r8(0xe10f)
    b=[0xe300+16*k for k in range(15) if e.r8(0xe300+16*k)==0][0]
    e.m[b:b+16]=[1,0,0,0,0,0,0,0,0,0,0,0x3c,0xd3,0x0e,x+8,y+8];e.m[0xe3f0]+=1;[(e.keys(),e.run(1)) for _ in range(4)]
cred=lambda e:e.r8(0xe010)*10+e.r8(0xe011)
credx=lambda e:(e.r8(0xe010),e.r8(0xe011))
e=start();ok('START2 con 2 creditos: a dos y 0 creditos',V(e,'TWOP')==8 and credx(e)==(0,0),credx(e))
idle(e,900);s=sides(e);ok('los dos vivos con 3 vidas',[q[:2] for q in s]==[(1,3),(1,3)],s)
a=sides(e);idle(e,20,'left','');b=sides(e);ok('mando 1 solo mueve a P1',b[0][2]<a[0][2] and b[1][2:]==a[1][2:],(a,b))
a=sides(e);idle(e,20,'','up');b=sides(e);ok('mando 2 solo mueve a P2',b[1][3]>a[1][3] and b[0][2:]==a[0][2:])
sv=e.save()
L.emu_clearsnd();hit(e,1);idle(e,12,inv=False);sn=[v for f,v,p in e.snd()];s=sides(e);ok('golpe a P2: explota, P1 sigue',s[1][0]==2 and s[0][0]==1,s);ok('la musica no se para',0 not in sn and 0x0f not in sn and 0x10 not in sn,sn)
n=0
while sides(e)[1][0]!=1 and n<200:idle(e,1,inv=False);e.m[0xe0a5]|=4;n+=1
s=sides(e);ok('P2 reaparece con una vida menos y P1 igual',s[1][:2]==(1,2) and s[0][1]==3,(n,s))
i=0
while True:
    w=e.r8(0xe100)&1;v=e.r8(S['INV']) if w else V(e,'XSINV')
    if not v or i>300:break
    e.keys();e.run(1);i+=1
ok('inmunidad de unos 3 s y se acaba',150<i<200,i)
e.load(sv);hit(e,1);idle(e,8,inv=False);solohit(e) if e.r8(0xe100)&1==0 else (e.run(1),solohit(e));e.m[0xe0a5]=0
idle(e,30,inv=False);ok('caen los dos: muerte original',e.r8(0xe000)&0x80 and int(e.prof[0x6730])>0)
idle(e,700,inv=False);s=sides(e);ok('cada uno pierde una vida',[q[1] for q in s]==[2,2],s)
# sin vidas
for who in(0,1):
    e.load(sv);
    if e.r8(0xe100)&1==who:e.m[0xe101]=1
    else:e.m[S['XSLIV']]=1
    hit(e,who);idle(e,150,inv=False) if 0 else [ (idle(e,1),) for _ in range(150)];s=sides(e);ok('P%d agota vidas: fuera, el otro sigue'%(who+1),s[who][0]==0 and s[1-who][0]==1,s)
    bot=[e.r8(0xd040+32*c) for c in range(28)];ok('  letrero GAME OVER',[0x10,0xa,0x16,0xe]==(bot[:4] if who==0 else bot[19:23]),)
    a=sides(e);idle(e,20,'right' if who else '','' if who else 'left');b=sides(e);ok('  el que queda se mueve con su mando',a[1-who][2]!=b[1-who][2])
    e.tap('start%d'%(who+1));ok('  sin credito no entra',sides(e)[who][0]==0)
    e.tap('coin1');idle(e,80);e.m[0xe048 if who==0 else 0xe050]=5;e.keys(sy='start%d'%(who+1));e.run(6);e.keys();e.run(4);s=sides(e)
    z=0xe050 if who else 0xe048
    ok('  con su START y un credito vuelve, puntos a 0',s[who][:2]==(1,3) and e.m[z:z+8].sum()==0 and credx(e)==(0,0),s)
# entrada a mitad en partida de uno
e=start(False);idle(e,1000);ok('START1: partida de uno',V(e,'TWOP')==0 and e.r8(0xe101)==3)
e.tap('coin1');idle(e,60);e.tap('start2');idle(e,10);s=sides(e);ok('P2 entra a mitad de partida',V(e,'TWOP')==8 and s[1][:2]==(1,3) and s[0][0]==1,s)
e.shot('/tmp/join.png')
# premio: vida extra de cada uno, puntos de cada uno
idle(e,30);
def setscore(e,who,v):
    z=0xe050 if who else 0xe048
    for i,c in enumerate('%08d'%v):e.m[z+i]=int(c)
l0=[q[1] for q in sides(e)];setscore(e,1,19990);idle(e,4);setscore(e,1,20010);idle(e,6);l1=[q[1] for q in sides(e)];ok('vida extra solo para quien llega a 20000',l1==[l0[0],l0[1]+1],(l0,l1))
# disparo de cada uno contra un enemigo real: puntos a su marcador
for who in(0,1):
    e=start();idle(e,950);z=0xe050 if who else 0xe048;o=0xe048 if who else 0xe050
    a=e.m[z:z+8].copy(),e.m[o:o+8].copy()
    for i in range(3000):
        ob=[0xe400+48*k for k in range(16) if e.r8(0xe400+48*k)&3==1 and e.r8(0xe403+48*k) and e.r8(0xe400+48*k)>>6==0 and 0x50<e.r8(0xe40f+48*k)<0xe0]
        x=e.r8(ob[0]+14) if ob else 0x70;s=sides(e)[who][2]
        k=('right' if x>s+12 else 'left' if x<s+4 else '')+(' b1' if i//3&1 else '')
        idle(e,1,'' if who else k,k if who else '')
        if (e.m[z:z+8]!=a[0]).any():break
    ok('derribo de P%d suma solo en su marcador'%(who+1),(e.m[z:z+8]!=a[0]).any() and (e.m[o:o+8]==a[1]).all(),(i,bytes(e.m[z:z+8]).hex()))
# continuar
e=start();idle(e,950);e.m[0xe103]=3;e.m[0xe101]=1;e.m[S['XSLIV']]=1;hit(e,1);[idle(e,1) for _ in range(120)];solohit(e);n=0
while not(e.r8(0xe000)&4 and e.r8(0xd1bb)==0x1d and e.r8(0xd1db)==0x12) and n<9000:e.keys('b1' if n//8&1 else '','b1' if n//8&1 else '');e.run(1);n+=1
ok('fin de partida: llega a la pantalla de continuar',n<9000,n);sv=e.save()
for st,tw in(('start1',0),('start2',8)):
    e.load(sv);e.tap('coin1');e.run(30);e.tap('coin1');e.run(30);e.keys('b1' if tw==0 else '','b1' if tw else '',st);e.run(8);e.keys();e.run(60)
    ok('continuar con %s manteniendo disparo: misma fase'%st,V(e,'TWOP')==tw and e.r8(0xe103)==3 and e.r8(0xe000)&0x80,(V(e,'TWOP'),e.r8(0xe103),hex(e.r8(0xe000))));idle(e,900);ok('  y se juega',sides(e)[0][0]==1 and (sides(e)[1][0]==1)==(tw==8),sides(e))
