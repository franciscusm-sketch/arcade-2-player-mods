import sys
from concurrent.futures import ThreadPoolExecutor
from run import *
def one(a):
    st,su,seed,inv,modo,n=a; e=dict(STG=st,SUB=su,SEED=seed,MODO=modo,N=n)
    if inv: e['INV']=1
    try: return run(W+'/stress.lua',rom=R1,env=e).replace('\n0','')
    except Exception as x: return 'TIMEOUT %s'%(a,)
if __name__=='__main__':
    J=eval(sys.argv[1])
    with ThreadPoolExecutor(2) as ex:
        for r in ex.map(one,J): print(r[:420],flush=True)
