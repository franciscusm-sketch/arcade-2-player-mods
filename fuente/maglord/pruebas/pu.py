import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from run import *
from concurrent.futures import ThreadPoolExecutor
def one(a):
    q,f,nj,mx=a; d='/tmp/pu_%s_%s_%s'%(q,f,nj)
    r=run(W+'/puertas.lua',rom=R1 if nj=='2' else R0,snap=d,env=dict(Q=q,FASE=f,NJ=nj,MAX=mx)); n=montage(d,d+'.png',6,0.75); return '#### Q%s fase %s NJ%s capturas %d\n'%(q,f,nj,n)+r
J=[x.split(':') for x in sys.argv[1:]]
with ThreadPoolExecutor(2) as ex:
    for r in ex.map(one,J): print(r[:5500],flush=True)
