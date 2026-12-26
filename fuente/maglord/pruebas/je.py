import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from run import *
from concurrent.futures import ThreadPoolExecutor
def one(a):
    j,at,nj=a; d='/tmp/je_%s_%s_%s'%(j,at,nj)
    r=run(W+'/jefes.lua',rom=R1 if nj=='2' else R0,snap=d,env=dict(J=j,AT=at,NJ=nj)); n=montage(d,d+'.png',5,0.75); return '#### jefe %s ataca P%s NJ%s cap %d\n'%(j,at,nj,n)+r
J=[x.split(':') for x in sys.argv[1:]]
with ThreadPoolExecutor(2) as ex:
    for r in ex.map(one,J): print(r[:3000],flush=True)
