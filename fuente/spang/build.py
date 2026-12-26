#!/usr/bin/env python3
"""Monta Super Pang 3J.  uso: build.py <carpeta con las ROM de spang> <carpeta de salida>
El fuente es spang3p.asm. Cada parche dice banco, direccion y el texto desensamblado original: si no coincide, no monta."""
import sys,os,re,struct,json,zlib
H=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,H+'/tools')
import kabuki as K, asm as A
from z80dis import dis
R,O=sys.argv[1],sys.argv[2]
def rd(*n):
    for x in n:
        if os.path.exists(R+'/'+x):return open(R+'/'+x,'rb').read()
    sys.exit('falta '+n[0])
raw=bytearray(0x50000)
raw[0:0x8000]=rd('spe_06.11h');raw[0x10000:0x30000]=rd('spe_07.13h');raw[0x30000:]=rd('spe_08.14h')
orig=bytes(raw);op,da=K.decode(orig)
ZONAS=[(0x447c,0x480c),(0x4a0c,0x7800)]          # ROM fija libre; 480C-4A0B la lee la presentacion
for a,b in ZONAS:assert set(orig[a:b])=={0xff}
ph=lambda b,a:a if a<0x8000 else 0x10000+b*0x4000+a-0x8000
def lineas(f):
    for i,l in enumerate(open(f,encoding='utf-8'),1):
        l=l.split(';')[0]
        yield i,l.rstrip()
S={};items=[];parches=[];cur=None
def nuevo(banco,dir_,larg,txt,ln):return dict(b=banco,a=dir_,n=larg,t=txt,c=[],ln=ln)
libre=nuevo(None,None,None,None,0);cur=libre;glob=''
for ln,l in lineas(H+'/spang3p.asm'):
    if not l.strip():continue
    m=re.match(r'^@(\w)[: ]\s*([0-9a-f]+)\s+(\d+)\s+"(.*)"\s*$',l.strip())
    if m:cur=nuevo(int(m[1],16) if m[1]!='f' else -1,int(m[2],16),int(m[3]),m[4],ln);parches.append(cur);continue
    if l.strip()=='@libre':cur=libre;continue
    m=re.match(r'^(\w+)\s+equ\s+(.*)$',l)
    if m:S[m[1]]=A.ev(m[2],S);continue
    m=re.match(r'^([.\w]+):\s*(.*)$',l)
    if m:
        n=m[1]
        if n[0]=='.':n=glob+'_'+n[1:]
        else:glob=n
        cur['c'].append(('lab',n,ln));l='  '+m[2]
        if not m[2].strip():continue
    l=re.sub(r"(?<![\w.'])\.(\w+)",lambda m:glob+'_'+m[1],l.strip())
    for x in (re.split(r"\s*\|\s*",l)):
        if x:cur['c'].append(('ins',x,ln))
def expd(x):
    r=[]
    for e in A.split(x):
        if e[0]=='"':r+=[str(ord(c)) for c in e[1:-1]]
        else:r.append(e)
    return r
def tam(x):
    mn=x.split()[0]
    if mn=='db':return len(expd(x[2:].strip()))
    if mn=='dw':return 2*len(A.split(x[2:].strip()))
    if mn=='ds':return int(x.split()[1])
    return A.enc_line(x)[0]
class E_(Exception):pass
# colocacion: el codigo libre va seguido y salta el hueco prohibido entre rutinas globales
z=0;pc=ZONAS[0][0];blo=[];b=[]
for t,x,ln in libre['c']:
    if t=='lab' and '_' not in x and b:blo.append(b);b=[]
    b.append((t,x,ln))
blo.append(b);plan=[]
for b in blo:
    try:n=sum(tam(x) for t,x,ln in b if t=='ins')
    except A.AsmError as e:sys.exit('linea cerca de %d: %s'%(b[0][2],e))
    if pc+n>ZONAS[z][1]:z+=1;pc=ZONAS[z][0]
    assert pc+n<=ZONAS[z][1],'no cabe'
    plan.append((pc,b))
    for t,x,ln in b:
        if t=='lab':
            assert x not in S,'repetida '+x
            S[x]=pc
        else:pc+=tam(x)
fin=pc;usado=set()
def pon(b,pc,x,ln):
    mn=x.split()[0]
    try:
        if mn=='db':bs=bytes(A.ev(e,S)&255 for e in expd(x[2:].strip()));m1=[]
        elif mn=='dw':bs=b''.join(struct.pack('<H',A.ev(e,S)&65535) for e in A.split(x[2:].strip()));m1=[]
        elif mn=='ds':bs=bytes(int(x.split()[1]));m1=[]
        else:n,f,m1=A.enc_line(x);bs=f(pc,S)
    except A.AsmError as e:sys.exit('linea %d: %s'%(ln,e))
    for i,v in enumerate(bs):
        p=ph(b,pc+i);assert p not in usado,(ln,hex(pc+i));usado.add(p)
        raw[p]=K.enc_op(v,pc+i) if i in m1 else K.enc_data(v,pc+i)
    return len(bs)
for pc,b in plan:
    for t,x,ln in b:
        if t=='ins':pc+=pon(0,pc,x,ln)
def texto(b,a,n):
    o=[];e=a+n
    while a<e:
        s,k,_,_,_=dis(lambda q:op[ph(b,q)],lambda q:da[ph(b,q)],a)
        s=re.sub(r'\((i[xy])([+-]\d+)\)',lambda m:'(%s%+x)'%(m[1],int(m[2])),s)
        o.append(re.sub(r'\b0([0-9a-f]{4}|[0-9a-f]{2})h\b',r'\1',s));a+=k
    assert a==e,'corta una instruccion en %x'%e
    return ' | '.join(o)
for p in parches:
    if p['t']=='*':
        assert set(orig[p['a']:p['a']+p['n']])=={0xff} and not set(range(p['a'],p['a']+p['n']))&usado;t=q='*'
    elif p['t'].startswith(('~','=~')):t='%08x'%zlib.crc32(orig[ph(p['b'],p['a']):][:p['n']]);q=p['t'][-8:]   # huella del original, sin copiarlo
    elif p['t'].startswith('='):t=da[ph(p['b'],p['a']):][:p['n']].hex();q=p['t'][1:]
    else:t=texto(p['b'],p['a'],p['n']);q=p['t']
    if t!=q:sys.exit('PARCHE %x:%04x linea %d\n  hay   : %s\n  espero: %s'%(p['b'],p['a'],p['ln'],t,q))
    pc=p['a']
    for t,x,ln in p['c']:
        assert t=='ins';pc+=pon(p['b'],pc,x,ln)
    assert pc<=p['a']+p['n'],'no cabe el parche %04x'%p['a']
    while pc<p['a']+p['n'] and p['t'][0]!='=':pc+=pon(p['b'],pc,'nop',ln)
os.makedirs(O,exist_ok=True)
for n,a,k in(('spe_06.11h',0,0x8000),('spe_07.13h',0x10000,0x20000),('spe_08.14h',0x30000,0x20000)):open(O+'/'+n,'wb').write(raw[a:a+k])
json.dump({k:v for k,v in S.items()},open(H+'/simbolos.json','w'),indent=0,sort_keys=True)
print('codigo nuevo hasta %04x (libres %d), %d parches'%(fin,ZONAS[-1][1]-fin,len(parches)))
