# uno avanza y el otro quieto: el quieto no se mueve ni 1 px
from run import *
a=open(W+'/a1.lua').read(); f=OUT+'/cam.lua'; open(f,'w').write(a+open(W+'/cam.lua').read()); print(run(f,rom=R1))
