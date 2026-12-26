#!/usr/bin/env python3
"""Monta solomon_2p.asm sobre la ROM original (set solomon, US). Uso: build.py <carpeta rom original> <carpeta salida>"""
import sys,os,re,json,zlib,hashlib
H=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H,H+'/tools']
import asm;from z80dis import dis
# relleno sin programar (00/FF alternos): nadie lo lee en las 52 salas, el titulo, la demo ni el final de partida
FIXFREE=[(0xb160,0xc000),(0xf9a0,0x10000)]
CRC={'7.3h':'1bf5c482','8.3jk':'0a6cdefc','6.3f':'645eb0f3'}
def norm(t):return re.sub(r'0?([0-9a-f]+)h\b',lambda q:'%x'%int(q[1],16),t)
def nn(t):return re.sub(r'\b([0-9a-f]+)\b',lambda q:'%x'%int(q[1],16) if q[1] not in('a','b','c','d','e') else q[1],t)
def build(fix,src,verbose=True):
    b0=b""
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
    for kind,free in(('fix',FIXFREE),):
        fr=[list(x) for x in free]
        for s in sorted([s for s in secs if s['kind']==kind],key=lambda s:-s['size']):
            fr.sort(key=lambda x:x[1]-x[0])
            for f in fr:
                if f[1]-f[0]>=s['size']:s['at']=f[0];f[0]+=s['size'];break
            else:raise SystemExit('no cabe %s (%d) en %s: %s'%(s['name'],s['size'],kind,fr))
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
    return bytes(fix),L
crc=lambda b:'%08x'%zlib.crc32(b)
def main(o,d,verbose=True,src=None):
    r={n:open(os.path.join(o,n),'rb').read() for n in CRC}
    for n,c in CRC.items():assert crc(r[n])==c,"%s no es la del set solomon (US)"%n
    h,k=r['7.3h'],r['8.3jk']
    f,L=build(r['6.3f']+h[0x4000:]+h[:0x4000]+b'\xff'*0x3000+k[:0x1000],src or open(H+'/solomon_2p.asm',encoding='utf-8').read(),verbose)
    out={'6.3f':f[:0x4000],'7.3h':f[0x8000:0xc000]+f[0x4000:0x8000],'8.3jk':f[0xf000:]+k[0x1000:]}
    os.makedirs(d,exist_ok=True)
    for n in sorted(os.listdir(o)):
        b=out.get(n) or open(os.path.join(o,n),'rb').read();open(os.path.join(d,n),'wb').write(b)
        if n in out and verbose:print(n,crc(b),hashlib.sha1(b).hexdigest())
    json.dump(L,open(H+'/simbolos.json','w'),indent=0)
if __name__=='__main__':main(*sys.argv[1:3])
