from gx import *
import random
from perf import irq_load
def stats(r):
    r=sorted(r); return 'media %d p95 %d max %d  >25000: %d de %d' % (sum(r)//len(r), r[int(len(r)*.95)], r[-1], sum(1 for x in r if x>25000), len(r))
random.seed(2)
inp=[random.choice([R,R,R|F1,R|F2,F1,L,0]) for _ in range(3000)]
inp2=[random.choice([R,R,R|F1,R|F2,F1,L,0]) for _ in range(3000)]
g=orig(); g=start(g,1); print('original 1J:', stats(irq_load(g,1500,lambda i: inp[i//4])))
g=hack(); g=start(g,1); print('hack 1J:    ', stats(irq_load(g,1500,lambda i: inp[i//4])))
g=hack(); g=start(g,2); print('hack 2J:    ', stats(irq_load(g,1500,lambda i: inp[i//4], lambda i: inp2[i//4])))
