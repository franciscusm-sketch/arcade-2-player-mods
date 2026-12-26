# Desensamblador de R-Type: genera game.lst a partir del programa original montado (256 KB).
#   python3 rec2.py orig.bin game.lst      (build.py lo llama solo si falta game.lst)
import struct,re,sys,os
sys.path[:0]=[os.path.dirname(os.path.abspath(__file__)),os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')]
import v30d
from v30d import one
rom=v30d.rom=open(sys.argv[1],'rb').read()
W=lambda a:struct.unpack_from('<H',rom,a)[0]
code={};xref={};bad=[]
CS={0x40:(0x400,0x10056),0x3900:(0x39000,0x3a000),0x3f00:(0x3f800,0x3fc3a)}
def walk(work):
    while work:
        s,o,frm=work.pop()
        l=s*16+o
        if frm is not None: xref.setdefault(l,set()).add(frm)
        while True:
            l=s*16+(o&0xffff)
            if l in code or l>=0x40000: break
            n,t=one(l,o&0xffff)
            if ';??' in t: bad.append((l,frm));break
            code[l]=(s,o,n,t); m=t.split()[0]
            f=re.match(r'l(jmp|call) (\w+)[,:] ?(\w+)',t)
            if f: work.append((int(f[2],0),int(f[3],0),l))
            elif (m[0]=='j' or m in('call','loop','loope','loopne')) and '[' not in t and re.search(r' (0x)?[0-9a-f]+$',t): work.append((s,int(t.split()[-1],0)&0xffff,l))
            if m in('jmp','ljmp','ret','retf','iret'): break
            o+=n
seeds=[(0x3f00,0x800,None),(0x40,0xfa,None),(0x40,0xfc,None),(0x40,0xfe,None),(0x40,0x2ee,None)]
seeds+=[(0x40,W(0x1081a+2*i),None) for i in range(0x28)]   # rutinas de los 40 objetos fijos
walk(seeds)
tabs={}
def sane(s,o,n=14):
    for _ in range(n):
        l=s*16+o
        if l in code: return True
        if rom[l:l+2] in(b'\0\0',b'\xff\xff'): return False
        z,t=one(l,o)
        if ';??' in t or re.search(r'fs:|gs:|\be[a-d]x|\bles |\blds |arpl|bound|lock|\bda[as]|\baa|\bin(s|to)|outs|salc|\bf[a-z]+ |hlt|wait|into|\bsbb|\badc byte|xchg|lahf|sahf|cmc|leave|enter',t): return False
        if t.split()[0] in('ret','retf','iret','jmp'): return True
        o+=z
    return True
def imm():
    r=0
    for a,(s,o,n,t) in list(code.items()):
        m=re.match(r'mov word (?:[a-z]s:)?\[([^\]]+)\], 0x([0-9a-f]+)$',t)
        if m and a not in done:
            v=int(m[2],16)
            # puntero de rutina: [bx]/[0x..0] con destino que parece codigo
            if 0xfa<=v<0xfc00 and s==0x40 and v*1+0x400 not in code and (m[1] in('di','si','bx','bp','0') or m[1].startswith('0x')) and v>0x300 and sane(0x40,v,25):
                done.add(a);walk([(0x40,v,a)]);r+=1
            elif v+0x400 in code and m[1] in('di','si','bx','bp','0'): xref.setdefault(v+0x400,set()).add(a)
    return r
done=set()
def cr():
    r=0
    for a,(s,o,n,t) in list(code.items()):
        m=re.match(r'mov (dx|ax|bx|cx|di|si), 0x([0-9a-f]+)$',t)
        if m and s==0x40 and a not in done:
            v=int(m[2],16);b=a+n;ok=False
            for _ in range(10):
                if b not in code: break
                u=code[b][3]
                if m[1]=='dx' and u=='call 0x3a6': ok=True
                if m[1]!='dx' and re.match(r'mov word \[(bp|si|di|bx)\], '+m[1]+'$',u): ok=True
                b+=code[b][2]
            if ok and 0x300<v<0xfc00: done.add(a);walk([(0x40,v,a)]);r+=1
    return r
def tables():
    r=0
    for a,(s,o,n,t) in list(code.items()):
        m=re.search(r'cs:\[\w+ \+ (0x[0-9a-f]+)\]',t)
        if m and re.match(r'(jmp|call) ',t) and a not in tabs:
            b=s*16+int(m[1],16);tabs[a]=b;i=0;L=[]
            while b+i not in code and i<512 and not any(s*16+q==b+i for q in L):
                v=W(b+i)
                if v<0x100 or s*16+v>=0x10056 and s==0x40: break
                L.append(v);i+=2
            walk([(s,v,a) for v in L]);r+=1
    return r
heur=set()
def gaps():
    r=0;L=sorted(code)
    for i,a in enumerate(L[:-1]):
        s=code[a][0]
        if s!=0x40: continue
        e=a+code[a][2]
        if e<L[i+1]:
            for d in(0,1,2,4,6):
                b=e+d
                if b not in heur and b not in code and b<L[i+1] and sane(s,b-s*16):
                    heur.add(b);walk([(s,b-s*16,None)]);r+=1;break
    return r
while imm()+tables()+cr(): pass
while gaps()+imm()+tables()+cr(): pass
out=open(sys.argv[2],'w');last=None;tot=0
for a in sorted(code):
    s,o,n,t=code[a]
    if last is not None and a>last: out.write('\n; ---- %05x..%05x datos (%d): %s\n'%(last,a,a-last,rom[last:min(a,last+48)].hex(' ',2)))
    if a in xref: out.write('; <- '+' '.join('%05x'%(x-0x400 if x<0x10400 else x) for x in sorted(xref[a])[:14])+'\n')
    out.write('%04x:%04x  %s\n'%(s,o,t));last=a+n
out.close(); print(len(code),'instrucciones')
