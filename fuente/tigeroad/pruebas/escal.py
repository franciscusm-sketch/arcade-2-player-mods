# python3 escal.py fase tramo semilla vueltas [o]   robots en escaleras; o = original con un jugador
import sys
from run import *
a=sys.argv; o=len(a)>5
print(run(W+'/escal.lua',rom=monedero() if o else R1,snap='/tmp/tr_es%s'%a[3],env=dict(STG=a[1],SUB=a[2],SEED=a[3],N=a[4],HK=0 if o else 1,T='lista' if a[4]=='0' else 'rob'))[-3000:])
