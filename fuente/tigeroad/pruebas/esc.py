import sys
from run import *
a=sys.argv; e=dict(STG=a[1],SUB=a[2]); e.update(x.split('=') for x in a[3:])
print(run(W+'/esc.lua',rom=R1,snap='/tmp/snap',env=e)[:1500]); print(montage('/tmp/snap',OUT+'/m.png'))
