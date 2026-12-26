from gx import *
import random, sys
def irq_load(g, n, inp, p2inp=None):
    """ciclos dentro de la IRQ por fotograma (de la entrada en $65C4 al RTI)"""
    res=[]; st={'t0':None}
    def on_irq(c): st['t0']=c.cycles
    def on_rti(c):
        if st['t0'] is not None: res.append(c.cycles-st['t0']); st['t0']=None
    g.cpu.hooks[0x65C4]=on_irq; g.cpu.hooks[0x65FA]=on_rti
    for i in range(n): g.frames(1,p1=inp(i), p2=p2inp(i) if p2inp else 0)
    del g.cpu.hooks[0x65C4]; del g.cpu.hooks[0x65FA]
    return res
if __name__=='__main__':
    g=G(); g.restore(sys.argv[1] if len(sys.argv)>1 else RAIZ+'/st_l1.pkl')
    random.seed(2)
    r=irq_load(g,1500,lambda i: random.choice([R,R,R|F1,R|F2,F1,L,0]))
    r.sort(); print('IRQ ciclos: media',sum(r)//len(r),'p50',r[len(r)//2],'p95',r[int(len(r)*.95)],'max',r[-1],'de 25000; >25000:',sum(1 for x in r if x>25000))
