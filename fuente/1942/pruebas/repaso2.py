import os
from bench import *
import random
exec(open(os.path.dirname(os.path.abspath(__file__))+'/func.py').read().split("e=start();ok(")[0].split("import copy")[1])
# 1. matar en muchos sitios y probar el mando
random.seed(4);e=start();idle(e,950);bad=n=0
for t in range(120):
    for i in range(6):idle(e,10,random.choice(['','left','right','up b2','down']),random.choice(['','left b2','right','up','down']))
    if e.r8(0xe099) or e.r8(0xe098) or not e.r8(0xe000)&0x80:idle(e,300);continue
    sv=e.save();who=t&1;hit(e,who);k=0
    while sides(e)[who][0]!=1 and k<200:idle(e,1);k+=1
    n+=1;r=[]
    for d in('left','right','up','down'):
        q=e.save();a=sides(e)[who];idle(e,8,d if who==0 else '',d if who else '');b=sides(e)[who];r.append(a[2:]!=b[2:]);e.load(q)
    if k>=200 or sum(r)<3:bad+=1;print('  atasco',t,who,k,r,sides(e))
    e.load(sv)
ok('reaparece y responde al mando en %d sitios'%n,bad==0 and n>60)
# 2. sin tocar el mando, tres veces
for w in((0,0),(1,0),(0,1)):
    e=start();t=0
    if w[0]:e.m[0xe101]=1
    while e.r8(S['TWOP']) and t<40000:
        e.keys('left' if w[0] and t//40&1 else '','left' if w[1] and t//40&1 else '');e.run(1);t+=1
    e.keys();e.run(1500);ok('partida sin tocar nada %s: acaba y vuelve al titulo'%(w,),t<40000 and e.r8(S['FOLLOW'])==0 and e.r8(0xe000)&0x80==0,t)
# 3. firmas: quien cae ultimo, quien tiene mas, empate, y solo uno entra
def dig(e,z):return int(''.join('%x'%v for v in e.m[z:z+8]))
def tabla(e):  # 5 primeros
    r=sorted((e.r8(0xe800+16*i),bytes(e.m[0xe801+16*i:0xe805+16*i]).hex()) for i in range(25));return [x[1] for x in r[:5]]
def ponp(e,z,v):
    for i,c in enumerate('%08d'%v):e.m[z+i]=int(c)
for last in(0,1):
    for p in((5000000,4000000),(4000000,5000000),(4500000,4500000),(5000000,0),(0,5000000)):
        e=start();idle(e,950);ponp(e,0xe048,p[0]);ponp(e,0xe050,p[1]);ponp(e,0xe040,max(p));idle(e,20)
        e.m[0xe101]=1;e.m[S['XSLIV']]=1;hit(e,1-last)
        for _ in range(100):idle(e,1,inv=False);e.m[0xe0a5]|=0
        e.m[0xe101]=1;
        if e.r8(S['XSPST'])==0:solohit(e)
        t=0;tur=[]
        while e.r8(S['TWOP']) and t<14000:
            i=e.r8(0xe0a6)
            if not tur or tur[-1]!=i:tur.append(i)
            e.keys('b1' if t//8&1 else '','b1' if t//8&1 else '');e.run(1);t+=1
        e.keys();e.run(100);tb=tabla(e);hi=dig(e,0xe040);want=['%08d'%x for x in sorted((x for x in p if x),reverse=True)]
        got=[x for x in tb if int(x)>=4000000]
        ok('ultimo P%d, puntos %s'%(last+1,p),t<14000 and [int(x)//10000 for x in got]==[int(x)//10000 for x in want] and hi//10000==max(p)//10000,(got,hi,tur,t))
# 4. final con cada uno de guia, hasta el titulo
for g in(0,1):
    e=start(False);idle(e,1000+g);e.tap('coin1');e.tap('start2');idle(e,300-g);e.m[0xe103]=0x1f;e.m[0xe102]=0x3e;t=0
    for a in range(9000):
        f='b1' if a//5&1 else ''
        if e.r8(0xe099)==0 and e.r8(0xe102)>=0x42 and e.r8(0xe100)&1!=g and 0:pass
        idle(e,1,f,f,inv=e.r8(0xe099)==0)
        if e.r8(0xe103)==0x20:break
    ld=e.r8(0xe100)&1;t=0
    while e.r8(S['TWOP']) and t<30000:e.keys('b1' if t//8&1 else '','b1' if t//8&1 else '');e.run(1);t+=1
    e.keys();e.run(2000);ok('final con guia P%d: acaba en el titulo'%(ld+1),t<30000 and e.r8(0xe000)&0x80==0,(t,tabla(e)[:2]))
    if g==0:L.emu_cpl(192)
