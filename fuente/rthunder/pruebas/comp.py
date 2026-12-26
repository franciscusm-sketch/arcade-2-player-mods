import sys; sys.path.insert(0,'work')
from dis import *
def comp(d,lo,hi):
    a=lo; line='';out=[]
    def flush():
        nonlocal line
        if line: out.append(line)
        line=''
    while a<hi:
        if a in d.code:
            i=decode(d.mem,a,labeler=lambda x:'%04X'%x)
            t=i.mn+(' '+i.ops.replace('$','') if i.ops else '')
            if a in d.labels or not line or len(line)>125 or line.startswith('  ='):
                flush(); line='%04X%s '%(a,':' if a in d.labels else ' ')
            line+=t+'; '
            a+=i.size
            if ends_flow(i): flush()
        else:
            flush(); b=a
            while b<hi and b not in d.code and b-a<32 and (b==a or b not in d.labels): b+=1
            out.append('  =%04X '%a+bytes(d.mem(x) for x in range(a,b)).hex()); a=b
    flush(); return '\n'.join(out)
D={}
def get(n):
    import pickle,os
    f='work/d%s.pkl'%n
    if n not in D and os.path.exists(f): D[n]=pickle.load(open(f,'rb'))
    if n not in D:
        D[n]=auto(mk(*((C1,[0x8000,0x8565]) if n=='1' else (C2,[0x8000,0x8173]))))
        d=D[n]
        if n=='1':
            for t in (0xB664,0xB8B7):
                for k in range(4):
                    b=(d.mem(t+2*k)<<8)|d.mem(t+2*k+1)
                    e=(d.mem(t+2*k+2)<<8)|d.mem(t+2*k+3) if k<3 else b+0x6A
                    for q in range(b,e,2):
                        v=(d.mem(q)<<8)|d.mem(q+1)
                        if v>=0x8000: d.trace([v]); d.labels.setdefault(v,'L%04X'%v)
            auto(d)
        else:
            for b,e in ((0xB379,0xB429),(0x8693,0x8767),(0xC354-12,0xC354),):
                for q in range(b,e,2):
                    v=(d.mem(q)<<8)|d.mem(q+1)
                    if v>=0x8000: d.trace([v]); d.labels.setdefault(v,'L%04X'%v)
            # tablas U+9,X (LDU #t; LDA 9,X; ASLA; JMP [A,U])
        import itertools
        ch=True
        while ch:
            ch=False
            for a,i in sorted(d.code.items()):
                if i.mn=='JMP' and i.ops=='[A,U]' :
                    for k in range(1,14):
                        p=d.code.get(a-k)
                        if p and p.mn=='LDU' and p.mode=='imm16' and p.ref>=0x8000:
                            t=p.ref;m=0
                            while m<20 and (t+2*m) not in d.owner:
                                v=(d.mem(t+2*m)<<8)|d.mem(t+2*m+1)
                                if v<0x8000 or v>0xF000 or (v in d.owner and v not in d.code) : break
                                if v not in d.code:
                                    if abs(v-t)>0x600: break
                                    d.trace([v]); d.labels.setdefault(v,'L%04X'%v); ch=ch or v in d.code
                                    if v not in d.code: break
                                m+=1
                            break
        pickle.dump(d,open(f,'wb'))
    return D[n]
if __name__=='__main__': print(comp(get(sys.argv[1]),int(sys.argv[2],16),int(sys.argv[3],16)))
