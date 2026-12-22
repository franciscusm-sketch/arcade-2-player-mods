import sys
from concurrent.futures import ThreadPoolExecutor
from run import run
R=sys.argv[1] if len(sys.argv)>1 else '/home/claude/hh/h2'
J=[(s,sd) for s in eval(sys.argv[2]) for sd in eval(sys.argv[3])]
def f(a): 
    r=run('stress.lua',rom=R,env=dict(STG=str(a[0]),SEED=str(a[1]),N=sys.argv[4],INVM=sys.argv[5]))
    return '\n'.join(l for l in r.split('\n') if 'fase' in l or 'ERR' in l or 'MALO' in l)
with ThreadPoolExecutor(2) as ex:
    for r in ex.map(f,J): print(r)
