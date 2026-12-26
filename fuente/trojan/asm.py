"""Ensamblador Z80 minimo: la tabla sale del propio desensamblador, asi que ambos se validan mutuamente."""
import re
from z80dis import dis
T={}
def _build():
    N=0x5a
    def add(b,kinds_ok=True):
        # b: bytes de opcode; se rellenan operandos con marcas
        pats=[]
        for d,n1,n2 in ((0x11,0x5a,0xa7),):
            f=bytes(b);buf=f+bytes([0,0,0,0,0])
            # probar todas las formas: longitud real la da dis
        def g(mem):return lambda a:mem[a] if a<len(mem) else 0
        base=list(b)
        cb=len(b)==2 and b[0] in(0xdd,0xfd) and b[1]==0xcb
        if cb:return
        m1=base+[0x21,0x43,0x65];m2=base+[0x22,0x44,0x66]
        s,n,m,t,dst=dis(lambda a:g(m1)(a-0x1000),lambda a:g(m1)(a-0x1000),0x1000);
        if s.startswith('db'):return
        no=n-len(base);k=''
        if no==0:p=s
        elif no==1:
            v=m1[len(base)]
            if t in('jr','cjr'):p=s.replace('0%04xh'%dst,'@r');k='r'
            elif '%+d'%v+')' in s and base[0] in(0xdd,0xfd):p=s.replace('%+d'%v,'@d');k='d'
            else:p=s.replace('0%02xh'%v,'@b');k='b'
        elif no==2:
            w=m1[len(base)]|m1[len(base)+1]<<8
            if '0%04xh'%w in s:p=s.replace('0%04xh'%w,'@w');k='w'
            else:p=s.replace('%+d'%m1[len(base)],'@d').replace('0%02xh'%m1[len(base)+1],'@b');k='db'
        p=p.split(' ;')[0]
        T.setdefault(p,(base,k,[],m))
    for o in range(256):
        if o not in(0xcb,0xdd,0xed,0xfd):add([o])
    for o in range(256):add([0xcb,o]);add([0xed,o])
    for x in(0xdd,0xfd):
        for o in range(256):
            if o in(0xcb,0xdd,0xed,0xfd):continue
            s0=dis(lambda a:[o,0,0,0][min(a,3)],lambda a:0,0)[0];s1=dis(lambda a:[x,o,0,0,0][min(a,4)],lambda a:0,0)[0]
            if s0!=s1:add([x,o])
        for o in range(256):
            if o&7==6 or 0x40<=o<0x80 and o&7==6:
                s=dis(lambda a:[x,0xcb,0x21,o][min(a,3)],lambda a:[x,0xcb,0x21,o][min(a,3)],0)[0].replace('+33','@d')
                T.setdefault(s,([x,0xcb],'d',[o],[0,1]))
_build()
class AsmError(Exception):pass
def ev(x,L,pc=0):
    x=re.sub(r'\$([0-9a-fA-F]+)',r'0x\1',x);x=re.sub(r'\b0([0-9a-fA-F]+)h\b',r'0x\1',x);x=re.sub(r"'(.)'",lambda m:str(ord(m[1])),x)
    x=re.sub(r'(?<![\w.])\.(\w+)',lambda m:'_'+m[1],x).replace('*pc*',str(pc))
    try:return eval(x,{'__builtins__':{},'hi':lambda v:v>>8&255,'lo':lambda v:v&255},L)
    except Exception as e:raise AsmError('expresion %r: %s'%(x,e))
def split(ops):
    r=[];c='';p=0;q=False
    for ch in ops:
        if ch=="'":q=not q
        if ch=='(':p+=1
        if ch==')':p-=1
        if ch==',' and p==0 and not q:r.append(c.strip());c=''
        else:c+=ch
    if c.strip():r.append(c.strip())
    return r
def match(line):
    line=line.strip();mn,_,rest=line.partition(' ');ops=split(rest);cand=[]
    for o in ops:
        c=[(o,None,None)]
        m=re.match(r'^\((ix|iy)\s*([+-].*)?\)$',o)
        if m:c=[('(%s@d)'%m[1],'d',m[2] or '0')]
        elif o.startswith('(') and o.endswith(')'):c+=[('(@w)','w',o[1:-1]),('(@b)','b',o[1:-1])]
        else:
            c+=[('@w','w',o),('@b','b',o),('@r','r',o)]
            if re.match(r'^(\$|0x)?[0-9a-f]+$',o) and mn=='rst':c=[('0%02xh'%int(o.replace('$','').replace('0x',''),16),None,None)]
        cand.append(c)
    import itertools
    for combo in itertools.product(*cand):
        k=mn+(' '+','.join(c[0] for c in combo) if combo else '')
        if k in T:return T[k],[(c[1],c[2]) for c in combo if c[1]]
    raise AsmError('no entiendo: '+line)
def enc_line(line):
    """-> (longitud, funcion(pc,L)->bytes, m1)"""
    (base,k,tail,m1),opr=match(line)
    n=len(base)+sum(2 if c=='w' else 1 for c in k)+len(tail)
    def f(pc,L):
        o=bytearray(base)
        # orden de operandos: d antes que b
        for c in k:
            x=[e for kk,e in opr if kk==c][0];v=ev(x,L,pc)
            if c=='w':o+=bytes([v&255,v>>8&255])
            elif c=='b':
                if not -128<=v<=255:raise AsmError('byte fuera de rango '+line)
                o.append(v&255)
            elif c=='d':
                if not -128<=v<=127:raise AsmError('desplazamiento '+line)
                o.append(v&255)
            else:
                d=v-(pc+n)
                if not -128<=d<=127:raise AsmError('jr lejos: %s (%d)'%(line,d))
                o.append(d&255)
        return bytes(o+bytes(tail))
    return n,f,m1
enc=lambda b:(b&0x11)|((b&0x0e)<<4)|((b&0xe0)>>4)
