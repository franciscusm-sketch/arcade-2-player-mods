#!/usr/bin/env python3
"""Monta gberet2p.asm sobre la ROM original. Uso: build.py <carpeta rom original> <carpeta salida>"""
import sys,os,re,pickle,hashlib,json,zipfile,zlib
H=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H,H+'/../tools']
import asm;from z80dis import dis
FREE=[tuple(x) for x in json.load(open(H+'/libre.json'))]
def build(rom,src,verbose=True):
    rom=bytearray(rom);org=bytes(rom);L={};secs=[];cur=None
    fo=lambda a:org[a];fa=lambda a:org[a]
    for ln,raw in enumerate(src.split('\n'),1):
        l=raw.split(';')[0].rstrip()
        if not l.strip():continue
        try:
            m=re.match(r'^(\w+)\s+equ\s+(.+)$',l)
            if m:L[m[1]]=asm.ev(m[2].strip(),L);continue
            if l.startswith('@patch'):
                m=re.match(r'@patch\s+([0-9a-f]+)\s*\|\s*(.+)$',l);a=int(m[1],16);p=a
                for w in m[2].split(' / '):
                    s,n,_,_,_=dis(fo,fa,p)
                    if w.startswith('dw '):
                        s='dw %04x'%(org[p]|org[p+1]<<8);n=2
                    if re.sub(r'0?([0-9a-f]+)h\b',lambda q:'%x'%int(q[1],16),s)!=re.sub(r'0?([0-9a-f]+)h\b',lambda q:'%x'%int(q[1],16),w.strip()):raise asm.AsmError('esperaba %r y hay %r en %04X'%(w,s,p))
                    p+=n
                cur=dict(name='p%04X'%a,at=a,room=p-a,items=[],size=0,labs={});secs.append(cur);continue
            if l.startswith('@org'):   # zona del original reescrita entera: @org desde hasta
                _,a,b=l.split();cur=dict(name='o'+a,at=int(a,16),room=int(b,16)-int(a,16),org=1,items=[],size=0,labs={});secs.append(cur);continue
            if l.startswith('@sec'):cur=dict(name=l.split()[1],at=None,items=[],size=0,labs={});secs.append(cur);cur['labs'][cur['name']]=0;continue
            m=re.match(r'^(\.?\w+):\s*(.*)$',l)
            if m:
                cur['labs'][m[1]]=cur['size'];l=m[2]
                if not l:continue
            l=l.strip()
            if l.startswith('db ') or l.startswith('dw '):
                it=[x for x in asm.split(l[3:])];w=l[1]=='w';n=0
                for x in it:n+=2 if w else(len(x)-2 if x[0]=='"' else 1)
                cur['items'].append(('d',w,it,n,ln));cur['size']+=n
            else:
                n,f,m1=asm.enc_line(l);cur['items'].append(('i',f,m1,n,ln));cur['size']+=n
        except Exception as e:raise SystemExit('linea %d: %s\n   %s'%(ln,e,raw))
    fr=sorted([list(x) for x in FREE],key=lambda x:x[1]-x[0])
    for s in sorted([s for s in secs if s['at'] is None],key=lambda s:-s['size']):
        for f in fr:
            if f[1]-f[0]>=s['size']:s['at']=f[0];f[0]+=s['size'];break
        else:raise SystemExit('no cabe %s (%d); total %d, hueco %d'%(s['name'],s['size'],sum(x['size'] for x in secs if x['at'] is None or 'room' not in x),sum(b-a for a,b in FREE)))
        fr.sort(key=lambda x:x[1]-x[0])
    for s in secs:
        for k,v in s['labs'].items():
            if not k.startswith('.'):
                if k in L:raise SystemExit('etiqueta repetida '+k)
                L[k]=s['at']+v
    owner={};lst=[]
    for s in secs:
        pc=s['at'];LL=dict(L);LL.update({'_'+k[1:]:s['at']+v for k,v in s['labs'].items() if k.startswith('.')})
        if 'room' in s and s['size']>s['room']:raise SystemExit('parche %s: %d bytes en hueco de %d'%(s['name'],s['size'],s['room']))
        for it in s['items']:
            try:
                if it[0]=='i':
                    b=bytearray(it[1](pc,LL))
                    pass
                else:
                    b=bytearray()
                    for x in it[2]:
                        if x[0]=='"':b+=x[1:-1].encode()
                        else:
                            v=asm.ev(x,LL);b+=bytes([v&255,v>>8&255]) if it[1] else bytes([v&255])
            except Exception as e:raise SystemExit('linea %d: %s'%(it[-1],e))
            for i,v in enumerate(b):
                if pc+i in owner:raise SystemExit('solape en %04X: %s y %s'%(pc+i,owner[pc+i],s['name']))
                owner[pc+i]=s['name'];rom[pc+i]=v
            pc+=len(b)
        if 'room' in s and 'org' not in s:  # rellena con NOP lo que sobra del hueco
            while pc<s['at']+s['room']:rom[pc]=0;owner[pc]=s['name'];pc+=1
    if verbose:
        n=sum(s['size'] for s in secs if 'room' not in s);print('codigo nuevo %d bytes en %d secciones, %d parches, ROM libre restante %d'%(n,len([s for s in secs if 'room' not in s]),len([s for s in secs if 'room' in s]),sum(b-a for a,b in fr)))
    return bytes(rom),L
def crc(b):return '%08x'%zlib.crc32(b)
if __name__=='__main__':
    o,d=sys.argv[1:3]
    N=('577l03.10c','577l02.8c','577l01.7c')
    p=[open(os.path.join(o,n),'rb').read() for n in N]
    assert [crc(x) for x in p]==['ae29e4ff','240836a5','41fa3e1f'],'la ROM original no es gberet (Konami, World)'
    n,L=build(b''.join(p),open(H+'/gberet2p.asm',encoding='utf-8').read())
    os.makedirs(d,exist_ok=True)
    for i,x in enumerate(N):
        b=n[i*0x4000:(i+1)*0x4000];open(d+'/'+x,'wb').write(b);print(x,crc(b))
    json.dump(L,open(H+'/simbolos.json','w'),indent=0);print('sha1 programa',hashlib.sha1(n).hexdigest())
