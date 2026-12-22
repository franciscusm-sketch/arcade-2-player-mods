import sys,numpy as np,os
from concurrent.futures import ThreadPoolExecutor
from run import run
R=0x100+0x60+0x2000+0x10
def one(a):
    st,seed,n=a;o=[]
    for k,rom in enumerate(('roms','h2')):
        f='/tmp/so_%x_%d_%d'%(st,seed,k); r=run('solo2.lua',rom='/home/claude/hh/'+rom,env=dict(OUT=f,ST=str(st),SEED=str(seed),N=str(n),TWO=str(k)))
        if 'ERR' in r: return r
        o.append(np.fromfile(f,dtype=np.uint8).reshape(-1,R)); os.unlink(f)
    m=min(map(len,o)); f4=lambda z:z[:,0xf4].astype(int)|(z[:,0xf5].astype(int)<<8)
    fa,fb=f4(o[0])[0],f4(o[1])[0]
    k=(fa-fb)&0xffff
    if 0<k<9: o[0]=o[0][k:]
    elif k>0xfff0: o[1]=o[1][65536-k:]
    c=[int(np.argmax(np.diff(f4(z))>0)) or len(z) for z in o]; m=min([m]+c+[len(z) for z in o]); a,b=o[0][:m],o[1][:m]
    d=a!=b
    M=np.zeros(R,bool)
    M[0x2c:0x54]=1                       # camara
    for q in list(range(0,4))+[0xc,0xd]+list(range(0x10,0x18)): M[0x100+q]=1
    M[0x100+3]=0
    for ob in range(128):
        for q in (0,1,0x10,0x11,0x12,0x13): M[0x160+ob*64+q]=1
    M[0x2160:0x2163]=1
    d&=M
    act=(a[:,0xf0]==4)&~((a[:,0x100]==0x40)&(a[:,0x101]==0x17)); d&=act[:,None]
    if not d.any(): return 'OK    tramo %03x seed %d: %d vueltas iguales'%(st,seed,m)
    fr=int(np.argmax(d.any(axis=1))); w=np.nonzero(d[fr])[0]
    nm=lambda x:'cam%x'%x if x<0x100 else 'jug+%x'%(x-0x100) if x<0x160 else 'obj%x+%x'%(0xcc0+((x-0x160)&~63),(x-0x160)&63) if x<0x2160 else 'pts'
    P=int(os.environ.get('VER','0'))
    if P:
        x=w[0]; ob=0x160+((x-0x160)&~63)
        for q in range(max(0,fr-2),fr+2): print(q,a[q][ob:ob+48].tobytes().hex(' '),'\n  ',b[q][ob:ob+48].tobytes().hex(' '),'\n jug',a[q][0x100:0x130].tobytes().hex(' '),'\n    ',b[q][0x100:0x130].tobytes().hex(' '))
    return 'DIFIERE tramo %03x seed %d: vuelta %d de %d: %s'%(st,seed,fr,m,[(nm(x),hex(a[fr][x]),hex(b[fr][x])) for x in w[:int(os.environ.get("NW","6"))]])
if __name__=='__main__':
    J=[(s|k<<8,sd,int(sys.argv[1])) for s,k in eval(sys.argv[2]) for sd in eval(sys.argv[3])]
    with ThreadPoolExecutor(2) as ex:
        for r in ex.map(one,J): print(r,flush=True)
