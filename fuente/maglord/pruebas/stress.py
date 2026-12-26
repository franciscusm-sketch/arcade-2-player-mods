import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from run import *
from concurrent.futures import ThreadPoolExecutor
def one(a): m,s,env=a; return run(W+'/stress.lua',rom=R0 if env.get('ORIG') else R1,snap='/tmp/s_%s%d'%(m,s),env=dict(MODO=m,SEED=s,**env),t=1500)
if __name__=='__main__':
    env=dict(x.split('=') for x in sys.argv[3:])
    J=[(m,s,env) for m in sys.argv[1].split(',') for s in map(int,sys.argv[2].split(','))]
    with ThreadPoolExecutor(2) as ex:
        for r in ex.map(one,J): print(r,flush=True)
