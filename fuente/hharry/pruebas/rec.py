# desensamblado recursivo -> game.lst ; semillas extra en seeds.txt (seg:off)
import struct,re,os,sys
from v30d import one,rom
W=lambda a:struct.unpack_from('<H',rom,a)[0]
code={} # lin->(seg,off,size,text)
xref={}
tabs={}
work=[(0x1000,0),(0x1000,0x1c2),(0x1000,0x1a0)]
for v in range(8,16):
    o,s=W(v*4),W(v*4+2)
    if v<0x10: work.append((s,o));print('vec',hex(v),hex(s),hex(o))
if os.path.exists('seeds.txt'):
    for l in open('seeds.txt'):
        if l.strip(): a,b=l.split()[0].split(':');work.append((int(a,16),int(b,16)))
def walk(work):
    while work:
        s,o=work.pop()
        while True:
            l=(s*16+(o&0xffff))
            if l in code or l>=0x80000: break
            n,t=one(l,o&0xffff); 
            if ';??' in t or '(bad)' in t: print('BAD %04x:%04x %s'%(s,o,t));break
            code[l]=(s,o,n,t)
            m=t.split()[0];nx=o+n
            mm=re.match(r'(\w+) 0x([0-9a-f]+)$',t); d=re.match(r'(l?jmp|l?call) (\d\w*)$',t)
            f=re.match(r'l(jmp|call) (\w+)[,:] ?(\w+)',t)
            tgt=None
            if f: 
                S=int(f[2],0);O=int(f[3],0);work.append((S,O));xref.setdefault(S*16+O,[]).append(l)
            elif (m[0]=='j' or m in('call','loop','loope','loopne')) and re.search(r' (0x)?[0-9a-f]+$',t) and '[' not in t:
                x=int(t.split()[-1],0)&0xffff; work.append((s,x));xref.setdefault(s*16+x,[]).append(l)
            tb=re.match(r'(jmp|call) word cs:\[(\w+)(?: \+ (\w+))? \+ (0x[0-9a-f]+)\]',t)
            if tb and not tb[3]:
                base=int(tb[4],16)
                tabs[s*16+base]=(s,base,l)
            if m in('jmp','ljmp','ret','retf','iret') : break
            o=nx
walk(work)
# tablas: leer palabras hasta que choque con codigo conocido o un destino absurdo
done={}
seen=set()
def imm():
    r=False
    for a,(sg,o,n,t) in list(code.items()):
        m=re.match(r'mov word (?:ss:)?\[(bp|si|di|bx)( \+ 0x26| \+ 4)?\], 0x([0-9a-f]+)$',t)
        if m and a not in seen:
            seen.add(a);v=int(m[3],16)
            if sg==0x1000 and m[2]!=' + 4': continue
            if sg==0 and m[2]==' + 4': continue
            if v<0x40: continue
            xref.setdefault(sg*16+v,[]).append(a)
            walk([(sg,v)]);r=True
    return r
ch=True
while ch:
    ch=imm()
    for a,(s,b,l) in list(tabs.items()):
        if a in done: continue
        ch=True;L=[];i=0
        lo=min([x for x in [W(a)] ]) 
        while a+i not in code and i<512:
            v=W(a+i)
            if v==0: L.append(0);i+=2;continue
            if v<0x40 or s*16+v>=0x80000: break
            if i and (a+i) in xref: break
            if (s*16+v)>=a+i+2 and L and False: break
            # el primer destino que sigue a la tabla la termina
            if any(s*16+q==a+i for q in L if q): break
            L.append(v);i+=2
        done[a]=L
        for q in L:
            if q: xref.setdefault(s*16+q,[]).append(l)
        walk([(s,q) for q in L if q])
gaps=[];
TBL={0x106:4,0x136ff:5}
# barrido de huecos: sembrar inicio de hueco si parece codigo
def sane(s,o,n=12):
    for _ in range(n):
        l=s*16+o
        if l in code: return True
        z,t=one(l,o)
        if ';??' in t or rom[l:l+2]==b'\0\0' or re.search(r'fs:|gs:|\be[a-d]x|\bles |\blds |arpl|bound|lock|\bdaa|\bin(s|to)|outs|\baa|\bdas|salc|\bf[a-z]+ |hlt|wait',t): return False
        if t.split()[0] in('ret','retf','iret','jmp'): return True
        o+=z
    return True
heur=set()
while True:
    n=0;last=None
    L=sorted(code)
    for i,a in enumerate(L):
        e=a+code[a][2]
        if i+1<len(L) and L[i+1]!=e:
            sg=code[a][0]
            if a>=0x15200 and a<0x2e000: continue
            for d in ([0] if sg else [0,2,1,4]):
                b=e+d
                if b not in code and b not in heur and b<L[i+1]:
                    if sane(sg,b-sg*16):
                        heur.add(b);walk([(sg,b-sg*16)]);n+=1;break
    n+=imm()
    if not n: break
print('heur',len(heur))
out=open('game.lst','w');last=None
for a in sorted(code):
    s,o,n,t=code[a]
    if last is not None and a!=last: gaps.append((last,a));out.write('\n; ---- %05x..%05x datos (%d)\n'%(last,a,a-last))
    if a in xref: out.write('\n; <- '+' '.join('%05x'%x for x in sorted(set(xref[a]))[:14])+'\n' )
    out.write('%04x:%04x  %-14s %s\n'%(s,o,rom[a:a+n].hex(),t));last=a+n
print(len(code),'instr',sum(c[2] for c in code.values()),'bytes; tablas',len(done))
for a,L in sorted(done.items()): print(hex(a),len(L),'desde',hex(tabs[a][2]))

G=[(a,b-a) for a,b in gaps if b-a>60]
print('gaps',[(hex(a),n) for a,n in G if a<0x15200 or 0x2dff0<a<0x2f000])
c=0
print('restantes indirectos:')
for a in sorted(code):
    t=code[a][3]
    if re.match(r'l?(jmp|call) .*\[',t) and a not in [x[2] for x in tabs.values()]: print('%05x %s'%(a,t))
