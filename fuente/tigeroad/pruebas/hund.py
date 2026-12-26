# python3 hund.py semillas vueltas [o]   robots con enemigos por las escaleras de 0.1; busca a quien quede metido en el suelo
import sys
from run import *
from concurrent.futures import ThreadPoolExecutor
a=sys.argv; o=len(a)>3; rom=monedero() if o else R1
def g(s): return run(W+'/hund.lua',rom=rom,snap='/tmp/tr_h%d'%s,env=dict(SEED=s,N=a[2],HK=0 if o else 1))[-5000:]
with ThreadPoolExecutor(2) as e:
    for r in e.map(g,eval(a[1])): print(r,flush=True)
