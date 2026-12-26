# python3 fun.py [basico solo2 uno]   reglas: vidas, relevo, continue, record, entrada a mitad, tiempo
import sys
from run import *
for t in sys.argv[1:] or ['basico','solo2','uno']:
    print('==',t); print(run(W+'/fun.lua',rom=R1,snap='/tmp/tr_fun_'+t,env=dict(T=t))); montage('/tmp/tr_fun_'+t,OUT+'/'+t+'.png')
