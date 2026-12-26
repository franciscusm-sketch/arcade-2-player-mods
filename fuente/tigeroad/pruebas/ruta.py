import sys
from concurrent.futures import ThreadPoolExecutor
from run import *
def one(a):
    e=dict(STG=a[0],N=a[2],SEED=a[3]); 
    if a[1]: e['DOS']=1
    if len(a)>4: e['SN']=1; e['SUB']=a[4]
    return a,run(W+'/ruta.lua',rom=R1 if a[1]else R0,env=e,snap='/tmp/ru%d_%d_%d_%d'%(a[0],a[1],a[3],a[4]) if len(a)>4 else None)
if __name__=='__main__':
    with ThreadPoolExecutor(2) as ex:
        for a,r in ex.map(one,eval(sys.argv[1])): print('=====',a); print(r,flush=True)
