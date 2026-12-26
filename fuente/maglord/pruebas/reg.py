import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from run import *
from concurrent.futures import ThreadPoolExecutor
def reg(seed,N=20000,inv=1,FD=0):
    o=['/tmp/r%d_%d'%(seed,i) for i in(0,1)]
    env=lambda i: dict(OUT=o[i],SEED=seed,N=N,FD=FD,**({'INV':1} if inv else {}))
    with ThreadPoolExecutor(2) as ex: r=list(ex.map(lambda i:run(W+'/reg.lua',rom=(R0,R1)[i],env=env(i)),(0,1)))
    a,b=[open(x).read().split('\n') for x in o]
    d=[i for i,(x,y) in enumerate(zip(a,b)) if x!=y]
    fs=sorted(set(int(l.split()[1]) for l in a if l)); m=sum(1 for x,y in zip(a,a[1:]) if x and y and x.split()[2]=='1' and y.split()[2]!='1')
    print('semilla',seed,r[0][-60:],'|',r[1][-60:],'fases',fs,'cambios de estado',m,'IGUAL' if not d and len(a)==len(b) else 'DIFIERE en %d (%d lineas)\n %s\n %s'%(d[0]+1 if d else -1,len(d),a[d[0]] if d else len(a),b[d[0]] if d else len(b)),flush=True)
    return d
if __name__=='__main__':
    for s in map(int,sys.argv[2].split(',')): reg(s,int(sys.argv[1]),int(sys.argv[3]) if len(sys.argv)>3 else 1)
