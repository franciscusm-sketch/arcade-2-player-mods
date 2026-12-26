# P2 solo (hack) contra P1 en la ROM original: misma partida, mismas entradas
import sys,random,pickle
from bench import *
h=int(sys.argv[1]);seed=int(sys.argv[2]);N=int(sys.argv[3])
L.emu_cpl(800);e=start(False,bool(h));e.keys();e.run(1000)
if h:
    m=e.m;m[S['TWOP']]=8;m[0xe100]|=1;m[0xe0a6]=2;m[S['XSPST']]=0;m[S['AUTH']]=1;m[0xe001]=0x81
    t=bytes(m[0xe260:0xe2f0]);m[0xe180:0xe210]=np.frombuffer(t,np.uint8);m[S['BULP']]=0x80;m[S['BULP']+1]=0xe1
    m[0xe260:0xe2f0]=0
    for i in range(6):m[0xe1b4+16*i]=m[0xe1b5+16*i]=0x80+4*i
    m[0xe050:0xe058]=m[0xe048:0xe050];m[S['XSP']:S['XSP']+16]=0
random.seed(seed);out=[];pp=''
B=0xe180 if h else 0xe260;Z=0xe050 if h else 0xe048
for a in range(N):
    if a%10==0:pp=' '.join(x for x in('left','right','up','down') if random.random()<.3)+(' b1' if a//10&1 else '')+(' b2' if random.random()<.03 else '')
    e.keys(p1='' if h else pp,p2=pp if h else '')
    if a%9000<8000:e.m[0xe0a5]|=4
    if False and e.m[0xe000]&0x80:e.m[0xe120]=0;e.m[0xe130]=0x40;e.m[0xe118]=3;e.m[0xe11f]|=3;e.m[0xe164]|=0x80
    e.run(1);m=e.m
    bl=[]
    for i in range(9):
        q=m[B+16*i:B+16*i+16].copy()
        if i>=3:q[4]=q[5]=q[11]=0
        bl.append(bytes(q))
    w=m[0xe120:0xe140].copy()
    for k in(13,29):w[k]&=0xf0
    out.append((bytes(m[0xe10c:0xe110]),bytes(m[0xe400:0xe700]),bytes(m[Z:Z+8]),b''.join(bl),bytes(w),bytes(m[0xe300:0xe3f1]),bytes(m[0xe101:0xe108]),bytes(m[0xe090:0xe0a5])))
pickle.dump(out,open('/tmp/s2_%d.pkl'%h,'wb'));print(h,e.r8(0xe103),e.r8(0xe101),bytes(m[Z:Z+8]).hex())
