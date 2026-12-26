import os,sys,numpy as np
from concurrent.futures import ThreadPoolExecutor
from run import run
H=4;R=H+0x3100+0x400
EXC=[(0x18,0x18)]
def one(a):
    cp,seed,inv,n=a;o=[]
    for k,rom in enumerate(('roms','h2')):
        f='/tmp/reg_%x_%d_%d'%(cp,seed,k); r=run('reg.lua',rom='/home/claude/rt/'+rom,env=dict(OUT=f,CP=str(cp),SEED=str(seed),N=str(n),**({'INV':'1'} if inv else {})))
        if 'ERR' in r: return r[:500]
        x=np.fromfile(f,dtype=np.uint8); x=x[:len(x)//R*R].reshape(-1,R); os.unlink(f); o.append(x)
    m=min(map(len,o)); a_,b_=o[0][:m],o[1][:m]
    d=a_!=b_; X=lambda p,q: d.__setitem__((slice(None),slice(H+p,H+q)),False)
    X(0x1e20,0x2020)  # cola de tareas (la vacia el bucle principal)
    X(0x2ed8,0x2edc); X(0x2eb4,0x2eb6); X(0x2f00,0x2f07); X(0x2fd0,0x2fd8); X(0x2f1f,0x2f20); X(0x3060,0x3100); X(0x2f19,0x2f1a); X(0x2f30,0x2f31)
    X(0x2ee4,0x2eec)
    if not d.any(): return 'OK cp %04x seed %d inv %d: %d vueltas, pos final %04x'%(cp,seed,inv,m,int(a_[-1][H+0x2f4b])+256*int(a_[-1][H+0x2f4c]))
    fr=int(np.argmax(d.any(axis=1))); w=np.nonzero(d[fr])[0]
    ult=np.nonzero(d[-1])[0]; ns=[int(q) for q in np.nonzero(d.any(axis=1))[0][:6]]
    nf=int(d.any(axis=1).sum())
    return 'FALLO cp %04x seed %d vuelta %d de %d (%d distintas): %s'%(cp,seed,fr,m,nf,[(hex(x-H),hex(a_[fr][x]),hex(b_[fr][x])) for x in w[:14]]+['ULT',len(ult),[(hex(x-H),hex(a_[-1][x]),hex(b_[-1][x])) for x in ult[:8]],ns])
if __name__=='__main__':
    n=int(sys.argv[1]); J=[(cp,sd,i,n) for cp in eval(sys.argv[2]) for sd,i in eval(sys.argv[3])]
    with ThreadPoolExecutor(2) as ex:
        for r in ex.map(one,J): print(r,flush=True)
