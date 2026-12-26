import os,sys,numpy as np
from concurrent.futures import ThreadPoolExecutor
from run import run
H=4;R1=H+0x3100+0x400;R2=R1+0x510+0xc0
def one(a):
    cp,seed,inv,n=a;o=[]
    for k,rom in enumerate(('roms','h2')):
        f='/tmp/so_%x_%d_%d'%(cp,seed,k); r=run('solo2.lua',rom='/home/claude/rt/'+rom,env=dict(OUT=f,CP=str(cp),SEED=str(seed),N=str(n),TWO=str(k),LIV=os.getenv('LIV','5'),**({'INV':'1'} if inv else {})))
        if 'ERR' in r: return r[:500]
        R=(R1,R2)[k]; x=np.fromfile(f,dtype=np.uint8); x=x[:len(x)//R*R].reshape(-1,R); os.unlink(f); o.append(x)
    m=min(map(len,o)); A,B=o[0][:m],o[1][:m].copy()
    B[:,H+0x10:H+0x520]=B[:,R1:R1+0x510]; B[:,H+0x1d40:H+0x1e00]=B[:,R1+0x510:R1+0x5d0]
    B[:,H+0x2f34:H+0x2f38]=B[:,H+0x2f3c:H+0x2f40]
    B=B[:,:R1]; d=A!=B; M=np.zeros(R1,bool); M[H+0x20:H+0x1e00]=1; M[H+0x2eb6]=1; M[H+0x2ec0:H+0x2ed0]=1;  M[H+0x2f28:H+0x2f2b]=1; M[H+0x2f4a:H+0x2f4d]=1; M[H+0x2f2e]=1; M[H]=M[H+1]=1
    for ob in range(0x540,0x1d40,0x40): M[H+ob]=M[H+ob+1]=M[H+ob+6]=0
    for ob in range(0x540,0x1d40,0x40): d[(A[:,H+ob]==0)&(A[:,H+ob+1]==0),H+ob:H+ob+0x40]=False
    M[H+0x7a6]=0; M[[H+o+6 for o in range(0x20,0x520,0x20)]]=0; d&=M[None]; ap=A[:,H+0x2fc1]!=0; d[ap]=False
    pl=(A[:,H]==0xfa)&(A[:,H+1]==0x10); d[~pl]=False
    ld=A[:,H+0x20]!=0x27
    d[ld|np.r_[True,ld[:-1]]]=False
    df=d.any(axis=1); w=np.nonzero(df)[0]
    if not len(w): return 'OK cp %04x seed %d inv %d: %d vueltas, %d en juego'%(cp,seed,inv,m,int(pl.sum()))
    fr=int(w[0]); z=np.nonzero(d[fr])[0]
    return 'DIFIERE cp %04x seed %d inv %d vuelta %d de %d (%d dist., modo %x): %s'%(cp,seed,inv,fr,m,len(w),int(A[fr][H])+256*int(A[fr][H+1]),[(hex(x-H),hex(A[fr][x]),hex(B[fr][x])) for x in z[:12]])
if __name__=='__main__':
    n=int(sys.argv[1]); J=[(cp,sd,i,n) for cp in eval(sys.argv[2]) for sd,i in eval(sys.argv[3])]
    with ThreadPoolExecutor(2) as ex:
        for r in ex.map(one,J): print(r,flush=True)
