import sys,random,bisect
from bench import *
two=int(sys.argv[1]);seed=int(sys.argv[2]);N=int(sys.argv[3])
random.seed(seed);e=start(bool(two),bool(two));en=[];pl=[];p1=p2=''
for a in range(N):
    if a%6==0:
        f=' b1' if a//6&1 else ''
        p1=' '.join(x for x in('left','right','up','down') if random.random()<.3)+f;p2=' '.join(x for x in('left','right','up','down') if random.random()<.3)+f
    e.keys(p1,p2);m=e.m
    if m[0xe000]&0x80:m[0xe0a5]|=4
    if two and a>1100:m[S['XS5']]|=4
    if a==1100:e.prof[:]=0
    ok=a>1100 and m[0xe099]==0 and m[0xe098]==0 and m[0xe0c5]==0
    x,y=int(e.prof[0x2df5]),int(e.prof[0x1bf7]);e.run(1)
    if ok:en.append((int(e.prof[0x2df5])-x)//14);pl.append((int(e.prof[0x1bf7])-y)//4/(2 if two else 1))
en=np.array(en,float);pl=np.array(pl);k=np.ones(60)/60
print('dos' if two else 'uno',seed,'fase',e.r8(0xe103),'enemigos: media %.4f peor segundo %.2f | aviones: media %.4f peor segundo %.2f'%(en.mean(),np.convolve(en,k,'valid').min(),pl.mean(),np.convolve(pl,k,'valid').min()))
if two:
    lab=sorted((v+(0x8000 if v>=0x8000 else 0),n) for n,v in S.items() if '.' not in n and (0x6955<=v<0x7800 or 0xb500<=v<0xc000))
    ad=[l[0] for l in lab];import collections;c=collections.Counter()
    for p in np.nonzero(e.prof)[0]:
        if p>=0x13500 or 0x6955<=p<0x698e or 0x7190<=p<0x7800:
            c[lab[bisect.bisect_right(ad,int(p))-1][1]]+=int(e.prof[p])
    F=N-1100;print('nuevo %.0f ciclos/fotograma'%(sum(c.values())/F),[(n,round(v/F)) for n,v in c.most_common(16)])
