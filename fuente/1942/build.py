#!/usr/bin/env python3
"""Monta 1942_2p.asm sobre la ROM original (set 1942, Revision B). Uso: build.py <1942.zip o carpeta con la ROM original> <carpeta de salida>"""
import sys,os,re,json,zlib,hashlib
H=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H,H+'/tools']
import asm;from z80dis import dis
FIXFREE=[(0x7190,0x7200),(0x7430,0x7800),(0x6955,0x698e)]   # ceros sin leer y codigo del cambio de turno
B0FREE=[(0xb500,0xc000)]                                     # relleno aleatorio al final de srb-05
CRC={'srb-03.m3':'d9dafcc3','srb-04.m4':'da0cf924','srb-05.m5':'d102911c','sb-8.k3':'f6fad943'}
def norm(t):return re.sub(r'0?([0-9a-f]+)h\b',lambda q:'%x'%int(q[1],16),t)
def nn(t):return re.sub(r'\b([0-9a-f]+)\b',lambda q:'%x'%int(q[1],16) if q[1] not in('a','b','c','d','e') else q[1],t)
def build(fix,b0,src,verbose=True):
    org=bytes(fix);orb=bytes(b0);fix=bytearray(fix);b0=bytearray(b0);L={};secs=[];cur=None;f0=lambda a:org[a] if a<len(org) else 0
    for ln,raw in enumerate(src.split('\n'),1):
        l=raw.split(';')[0].rstrip()
        if not l.strip():continue
        try:
            m=re.match(r'^(\w+)\s+equ\s+(.+)$',l)
            if m:L[m[1]]=asm.ev(m[2].strip(),L);continue
            m=re.match(r'^@(fix|b0)\s+(\w+)',l)
            if m:cur=dict(name=m[2],kind=m[1],at=None,items=[],size=0,labs={m[2]:0},loc=[],ln=ln);secs.append(cur);cur['scope']=m[2];continue
            if l.startswith('@patch'):
                m=re.match(r'@patch\s+([0-9a-f]+)\s*\|\s*(.+)$',l);a=int(m[1],16);p=a
                for w in m[2].split(' / '):
                    s,n,_,_,_=dis(f0,f0,p)
                    if nn(norm(s))!=nn(w.strip()):raise asm.AsmError('esperaba %r y hay %r en %04X'%(w,s,p))
                    p+=n
                cur=dict(name='p%04X'%a,kind='patch',at=a,room=p-a,items=[],size=0,labs={},ln=ln,scope='');secs.append(cur);continue
            m=re.match(r'^(\.?\w+):\s*(.*)$',l)
            if m:
                k=m[1]
                if k[0]=='.':k=cur['scope']+k
                else:cur['scope']=k
                if k in cur['labs'] and cur['labs'][k]!=cur['size']:raise asm.AsmError('etiqueta repetida '+k)
                cur['labs'][k]=cur['size'];l=m[2]
                if not l:continue
            l=l.strip()
            if l.startswith(('db ','dw ')):
                it=asm.split(l[3:]);w=l[1]=='w';n=len(it)*(2 if w else 1);cur['items'].append(('d',w,it,n,ln,cur['scope']));cur['size']+=n
            else:
                n,f,m1=asm.enc_line(l);cur['items'].append(('i',f,m1,n,ln,cur['scope']));cur['size']+=n
        except Exception as e:raise SystemExit('linea %d: %s\n   %s'%(ln,e,raw))
    for kind,free in(('fix',FIXFREE),('b0',B0FREE)):
        fr=[list(x) for x in free]
        for s in sorted([s for s in secs if s['kind']==kind],key=lambda s:-s['size']):
            fr.sort(key=lambda x:x[1]-x[0])
            for f in fr:
                if f[1]-f[0]>=s['size']:s['at']=f[0];f[0]+=s['size'];break
            else:raise SystemExit('no cabe %s (%d) en %s: %s'%(s['name'],s['size'],kind,fr))
        if kind=='fix':bal=max(fr,key=lambda x:x[1]-x[0]);bal=bal[1]-1;assert any(f[0]<=bal for f in fr)
        if verbose:print(kind,'usa',sum(s['size'] for s in secs if s['kind']==kind),'libre',sum(b-a for a,b in fr))
    for s in secs:
        for k,v in s['labs'].items():
            if k in L:raise SystemExit('etiqueta repetida '+k)
            L[k]=s['at']+v
    LV={k.replace('.','__'):v for k,v in L.items()};own={}
    for s in secs:
        pc=s['at'];rom,base=(b0,0x8000) if s['kind']=='b0' else (fix,0)
        if s['kind']=='patch' and s['size']>s['room']:raise SystemExit('parche %s: %d en %d'%(s['name'],s['size'],s['room']))
        for it in s['items']:
            LL=dict(LV);sc=it[5]
            for k,v in L.items():
                if k.startswith(sc+'.'):LL['_'+k.split('.')[1]]=v
            try:
                if it[0]=='i':b=it[1](pc,LL)
                else:
                    b=b''
                    for x in it[2]:v=asm.ev(x,LL);b+=bytes([v&255,v>>8&255]) if it[1] else bytes([v&255])
            except Exception as e:raise SystemExit('linea %d: %s'%(it[4],e))
            for i,v in enumerate(b):
                q=(s['kind']=='b0',pc+i)
                if q in own:raise SystemExit('solape %04X %s %s'%(pc+i,own[q],s['name']))
                own[q]=s['name'];rom[pc+i-base]=v
            pc+=len(b)
        if s['kind']=='patch':
            while pc<s['at']+s['room']:rom[pc]=0;own[(False,pc)]=s['name'];pc+=1
    # la comprobacion del arranque es el XOR de 0000-BFFF: se compensa con un byte libre
    x=0
    for a,b in zip(org+orb,fix+b0):x^=a^b
    fix[bal]^=x
    return bytes(fix),bytes(b0),L
def prom(p):
    """filas 8 y 9 (el juego no las usa) = avion verde de P2"""
    p=bytearray(p);assert p[0x80:0xa0]==b'\x0f'*32
    g={0:0,1:1,2:3,3:4,4:4,5:5,6:1,7:2,8:3,9:4,10:5,11:11,12:12,13:13,14:14,15:15}
    for i in range(16):p[0x80+i]=g[i];p[0x90+i]=g[{1:2,2:1}.get(i,i)]
    return bytes(p)
crc=lambda b:'%08x'%zlib.crc32(b)
def main(o,d,verbose=True,src=None):
    if o.lower().endswith('.zip'):            # el zip tal cual (tambien si es 'merged': los clones van en subcarpetas)
        import zipfile
        z=zipfile.ZipFile(o);todo={n:z.read(n) for n in z.namelist() if '/' not in n}
    else:todo={n:open(os.path.join(o,n),'rb').read() for n in os.listdir(o)}
    r={n:todo[n] for n in CRC}
    for n,c in CRC.items():assert crc(r[n])==c,'%s no es la de 1942 (Revision B)'%n
    f,b,L=build(r['srb-03.m3']+r['srb-04.m4'],r['srb-05.m5'],src or open(H+'/1942_2p.asm',encoding='utf-8').read(),verbose)
    out={'srb-03.m3':f[:0x4000],'srb-04.m4':f[0x4000:],'srb-05.m5':b,'sb-8.k3':prom(r['sb-8.k3'])}
    os.makedirs(d,exist_ok=True)
    for n in todo:
        b=out.get(n) or todo[n];open(os.path.join(d,n),'wb').write(b)
        if n in out and verbose:print(n,crc(b),hashlib.sha1(b).hexdigest())
    json.dump(L,open(H+'/simbolos.json','w'),indent=0)
if __name__=='__main__':main(*sys.argv[1:3])
