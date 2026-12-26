import os,sys,numpy as np
from concurrent.futures import ThreadPoolExecutor
from run import run,monedero,W,R1
R0M=monedero()
Z=0x3a00+0x500+0x800
def one(a):
    seed,stg,sub,n=a;o=[]
    for k,rom in enumerate((R0M,R1)):
        f='/tmp/reg_%d_%d_%d_%d'%(seed,stg,sub,k); r=run(W+'/reg.lua',rom=rom,env=dict(OUT=f,SEED=seed,STG=stg,SUB=sub,N=n))
        if r.strip() not in('0',''): print('  ',k,r[:300])
        o.append(np.fromfile(f,dtype=np.uint8)); os.unlink(f)
    m=min(map(len,o))//Z; o=[x[:m*Z].reshape(m,Z) for x in o]; d=o[0]!=o[1]
    d[:,0x16]=False; d[:,0x90]=False; d[:,0x31bc:0x333c]=False; d[:,0x3390:0x39d0]=False   # tareas: PC guardados y cuenta de VBLANK
    act=np.unique(o[0][:,0x9a]*256+o[0][:,0x9b].astype(int)) if 0 else sorted(set(zip(o[0][:,0x9a].tolist(),o[0][:,0x9b].tolist())))
    lives=o[0][:,0x96]; dd=int((np.diff(lives.astype(int))<0).sum())
    if not d.any(): return 'OK seed%d fase%d.%d %d vueltas, muertes %d, fases %s'%(seed,stg,sub,m,dd,act)
    fr=int(np.argmax(d.any(axis=1))); w=np.nonzero(d[fr])[0]
    return 'FALLO seed%d fase%d.%d vuelta %d de %d (malas %d) %s'%(seed,stg,sub,fr,m,int(d.any(axis=1).sum()),[(hex(x),int(o[0][fr][x]),int(o[1][fr][x])) for x in w[:12]])
if __name__=='__main__':
    with ThreadPoolExecutor(2) as ex:
        for r in ex.map(one,eval(sys.argv[1])): print(r,flush=True)
