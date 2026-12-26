#!/usr/bin/env python3
"""Monta bt2p.asm sobre la ROM original de Black Tiger (US). Uso: build.py <carpeta rom original> <carpeta salida>"""
import sys,os,re,json,zlib,hashlib
H=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H,H+'/../tools']
import asm;from z80dis import dis
FILES=['bdu-01a.5e','bdu-02a.6e','bdu-03a.8e','bd-04.9e','bd-05.10e']
CRCS=['a8f98f22','7bef96e8','4089e157','ed6af6ec','ae59b72e']
FREE={'f':[(0x6,0x38),(0x204,0x300),(0x7cff,0x8000)],'7':[(0xa85e,0xb000),(0xb300,0xc000)]}   # relleno FF, sin lecturas
PROT=[(0x0ab4,0x0ad5),(0x0b4e,0x0b6f),(0x5cf7,0x5d18)]   # sumas de proteccion del juego
def off(bk,a):
    if a<0x8000:return a
    return 0x8000+int(bk)*0x4000+a-0x8000
def build(org,src,verbose=True):
    rom=bytearray(org);L={};secs=[];cur=None;bank='f'
    norm=lambda t:re.sub(r'0?([0-9a-f]+)h\b',lambda q:'%x'%int(q[1],16),t)
    for ln,raw in enumerate(src.split('\n'),1):
        l=raw.split(';')[0].rstrip()
        if not l.strip():continue
        try:
            m=re.match(r'^(\w+)\s+equ\s+(.+)$',l)
            if m:L[m[1]]=asm.ev(m[2].strip(),L);continue
            if l.startswith('@bank'):bank=l.split()[1];continue
            if l.startswith('@patch'):
                m=re.match(r'@patch\s+([0-9a-f]+)\s*\|\s*(.+)$',l);a=int(m[1],16);p=a;g=lambda q:org[off(bank if bank!='f' else 0,q)]
                for w in m[2].split(' / '):
                    s,n,_,_,_=dis(g,g,p)
                    if norm(s)!=norm(w.strip()):raise asm.AsmError('esperaba %r y hay %r en %04X'%(w,s,p))
                    p+=n
                for x,y in PROT:
                    if a<0x8000 and a<y and p>x:raise asm.AsmError('zona con suma de proteccion')
                cur=dict(name='p%s%04X'%(bank,a),bank=bank,at=a,room=p-a,items=[],size=0,labs={});secs.append(cur);continue
            if l.startswith('@sec'):cur=dict(name=l.split()[1],bank=bank,at=None,items=[],size=0,labs={});secs.append(cur);cur['labs'][cur['name']]=0;continue
            m=re.match(r'^(\.?\w+):\s*(.*)$',l)
            if m:
                if m[1] in cur['labs']:raise asm.AsmError('etiqueta repetida '+m[1])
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
    left={}
    for bk,fz in FREE.items():
        fr=[list(x) for x in fz]
        for s in sorted([s for s in secs if s['at'] is None and s['bank']==bk],key=lambda s:-s['size']):
            for f in sorted(fr,key=lambda x:x[1]-x[0]):
                if f[1]-f[0]>=s['size']:s['at']=f[0];f[0]+=s['size'];break
            else:raise SystemExit('no caben en %s: %s; huecos %s'%(bk,[(q['name'],q['size']) for q in secs if q['at'] is None and q['bank']==bk],fr))
        left[bk]=sum(b-a for a,b in fr)
        for a,b in fz:
            assert all(org[off(7 if bk=='7' else 0,x)]==0xff for x in range(a,b)),'zona no libre'
    for s in secs:
        for k,v in s['labs'].items():
            if not k.startswith('.'):
                if k in L:raise SystemExit('etiqueta repetida '+k)
                L[k]=s['at']+v
    owner={}
    for s in secs:
        pc=s['at'];LL=dict(L);LL.update({'_'+k[1:]:s['at']+v for k,v in s['labs'].items() if k.startswith('.')});bk=0 if s['bank']=='f' else s['bank']
        if 'room' in s and s['size']>s['room']:raise SystemExit('parche %s: %d bytes en hueco de %d'%(s['name'],s['size'],s['room']))
        for it in s['items']:
            try:
                if it[0]=='i':b=it[1](pc,LL)
                else:
                    b=bytearray()
                    for x in it[2]:
                        if x[0]=='"':b+=x[1:-1].encode()
                        else:v=asm.ev(x,LL);b+=bytes([v&255,v>>8&255]) if it[1] else bytes([v&255])
            except Exception as e:raise SystemExit('linea %d: %s'%(it[-1],e))
            for i,v in enumerate(b):
                o=off(bk,pc+i)
                if o in owner:raise SystemExit('solape en %04X: %s y %s'%(pc+i,owner[o],s['name']))
                owner[o]=s['name'];rom[o]=v
            pc+=len(b)
        if 'room' in s:
            while pc<s['at']+s['room']:rom[off(bk,pc)]=0;owner[off(bk,pc)]=s['name'];pc+=1
    if verbose:
        n=[s for s in secs if 'room' not in s];print('nuevo: %d bytes en %d secciones, %d parches; libre: %s'%(sum(s['size'] for s in n),len(n),len(secs)-len(n),left))
    return bytes(rom),L
def split(rom):return [rom[:0x8000]]+[rom[0x8000+i*0x10000:0x18000+i*0x10000] for i in range(4)]
if __name__=='__main__':
    o,d=sys.argv[1:3];os.makedirs(d,exist_ok=True)
    fs=[open(os.path.join(o,n),'rb').read() for n in FILES]
    for n,x,c in zip(FILES,fs,CRCS):assert '%08x'%zlib.crc32(x)==c,'la ROM original no es blktiger (US): '+n
    org=b''.join(fs);rom,L=build(org,open(H+'/bt2p.asm',encoding='utf-8').read())
    for n,x,y in zip(FILES,split(rom),fs):
        if x!=y or '-t' in sys.argv:open(os.path.join(d,n),'wb').write(x)
        if x!=y:print(n,'%08x'%zlib.crc32(x),hashlib.sha1(x).hexdigest())
    json.dump(L,open(H+'/simbolos.json','w'),indent=0)
