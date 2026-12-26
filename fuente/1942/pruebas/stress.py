import sys,random,collections
from bench import *
seed=int(sys.argv[1]);N=int(sys.argv[2]);inv=float(sys.argv[3]);st0=int(sys.argv[4]) if len(sys.argv)>4 else 0
random.seed(seed);e=start()
PENDp=S['PEND'];last=0;ev=collections.Counter();stages=set();lastst=(0,0);stuck=0;ims=[];pst0=None;seq=[]
prevp=0;p1=p2='';lagf=0;play=0;wz=0
def rk(ag):
    return ' '.join(x for x in('left','right','up','down') if random.random()<.3)+(' b1' if ag else '')+(' b2' if random.random()<.02 else '')
bad=[]
for a in range(N):
    m=e.m
    if a%8==0:p1=rk(a//8&1);p2=rk(a//8&1)
    sy=''
    if a%300<6:sy='coin1'
    elif 20<=a%300<26:sy=random.choice(['start1','start2'])
    e.keys(p1,p2,sy)
    if inv and random.random()<inv and m[0xe000]&0x80 and m[0xe099]==0:
        m[0xe0a5]|=4;m[S['XS5']]|=4
    e.run(1)
    c=int(e.prof[PENDp]);
    if m[0xe000]&0x80 and m[S['TWOP']]:
        play+=1
        k=(int(m[S['PST']]),int(m[S['XSPST']]),int(m[0xe100])&1)
        ev[k]+=1
        if e.r8(0xe100)&1 != e.r8(0xe0a6)-1:bad.append((a,'id'))
        x,y=e.r8(0xe10e),e.r8(0xe10f)
        if m[0xe099]==0 and m[S['FOLLOW']]==0 and m[S['PST']]==1 and m[0xe093]==0 and not(0x0a<=x<=0xd6 and 0x15<=y<=0xb0) and m[0xe098]==0 and (x,y)!=(0,0): bad.append((a,'pos',x,y))
        if e.r8(0xe101)>60 or e.r8(S['XSLIV'])>60:bad.append((a,'vidas',e.r8(0xe101),e.r8(S['XSLIV'])))
    stages.add(e.r8(0xe103))
    # atasco: ni fondo ni tarea 0 avanzan
    key=(e.r8(0xe102),e.r8(0xe103),e.r8(0xe000),e.r8(0xe099))
    if key==lastst:stuck+=1
    else:stuck=0;lastst=key
    if stuck>4000:bad.append((a,'atasco',key,hex(e.regs()['pc'])));e.shot('/tmp/atasco%d.png'%seed);break
    if len(bad)>12:break
print(seed,'fases',len(stages),'en juego',play,dict(ev),'MAL',bad[:12],'dead',int(e.prof[0x6730]),'hit1',int(e.prof[S['HIT1']])//7,'join',int(e.prof[S['NEWP']+0x8000])//4)
