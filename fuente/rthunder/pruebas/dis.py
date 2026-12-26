import sys; sys.path.insert(0,'tools')
from dis6809 import *
def load(n): return open('orig/'+n,'rb').read()
C1=load('rt3_1b.9c'); C2=load('rt3_2b.12c'); S2=load('rt3_3.12d')
def mk(prog,seeds):
    d=Disasm(prog,0x8000); d.trace(seeds); return d
def auto(d,lo=0x8000):
    # tablas de punteros: busca JMP/JSR [A,X] con LDX #tabla previo
    changed=True
    while changed:
        changed=False
        for a,i in sorted(d.code.items()):
            if i.mn in('JMP','JSR') and i.ops.startswith('['):
                # busca la LDx/LEAx anterior
                reg=i.ops.strip('[]').split(',')[-1]
                b=a; 
                for k in range(1,14):
                    p=d.code.get(a-k)
                    if p and (p.mn in('LD'+reg,'LEA'+reg)) and isinstance(p.ref,int) and p.ref>=0x8000:
                        t=p.ref; n=0
                        while n<160 and (t+2*n) not in d.code:
                            v=(d.mem(t+2*n)<<8)|d.mem(t+2*n+1)
                            if v<0x8000 or v>=0xF400: break
                            if v in d.owner and v not in d.code: break
                            # no pasarse de otra tabla de punteros que apunte dentro
                            if v not in d.code:
                                if decode(d.mem,v) is None: break
                                d.trace([v]); d.labels.setdefault(v,'L%04X'%v); changed=True
                            n+=1
                        d.labels.setdefault(t,'T%04X'%t)
                        d.tabs=getattr(d,'tabs',{}); d.tabs[t]=(n,a)
                        break
    return d
if __name__=='__main__':
    for nm,p,seeds in(('c1',C1,[0x8000,0x8565]),('c2',C2,[0x8000,0x8173])):
        d=auto(mk(p,seeds))
        open('work/%s.lst'%nm,'w').write(d.listing())
        print(nm,len(d.owner),'bytes codigo; conflictos',len(d.conflicts),[hex(x) for x in d.conflicts[:10]])
        print({hex(k):(v[0],hex(v[1])) for k,v in getattr(d,'tabs',{}).items()})
        for a,i in sorted(d.code.items()):
            if i.mn in('JMP','JSR') and i.ind or(i.mn in('JMP','JSR') and i.mode=='idx'): print('%04X %s %s'%(a,i.mn,i.ops),end=' | ')
        print()
