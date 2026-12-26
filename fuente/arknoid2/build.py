#!/usr/bin/env python3
"""Monta ark2_2p.asm sobre la ROM original. Uso: build.py <carpeta rom original> <carpeta salida>
Directivas:  @patch dir | instr original / instr original ...   (rellena con NOP)
             @sec nombre   seccion en la ROM fija (se reparte por los huecos)
             @bloque etiqueta desde hasta desplazamiento "texto"   copia de la ROM con un texto cambiado"""
import sys,os,re,json,zlib
H=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H,H+'/../tools']
import asm;from z80dis import dis
FREE=[(0xA000,0xC000)]   # 8 KB de FF al final del banco 2, que en este juego esta siempre puesto
COMP=0x7CBC              # byte muerto (7CBB-7CC9 no lo llama nadie) que compensa la suma del arranque
def norm(s):return re.sub(r'0?([0-9a-f]+)h\b',lambda q:'%x'%int(q[1],16),s.strip())
def bloques(rom,src):     # los textos del juego salen de tu ROM: aqui no se guarda ninguno
    def f(m):
        a,z,d=int(m[2],16),int(m[3],16),int(m[4]);c=bytearray(rom[a:z]);t=m[5].encode();c[d:d+len(t)]=t
        return m[1]+':\n'+'\n'.join(' db '+','.join('$%02x'%x for x in c[i:i+16]) for i in range(0,len(c),16))
    return re.sub(r'^@bloque (\w+) (\w+) (\w+) (\d+) "(.*)"$',f,src,flags=re.M)
def build(rom,src,verbose=True):
    src=bloques(rom,src);org=bytes(rom);rom=bytearray(rom);L={};secs=[];cur=None
    for ln,raw in enumerate(src.split('\n'),1):
        l=raw.split(';')[0].rstrip()
        if not l.strip():continue
        try:
            m=re.match(r'^(\w+)\s+equ\s+(.+)$',l)
            if m:L[m[1]]=asm.ev(m[2].strip(),L);continue
            if l.startswith('@patch'):
                m=re.match(r'@patch\s+([0-9a-f]+)\s*\|\s*(.+)$',l);a=int(m[1],16);p=a
                f=lambda x:org[x]
                for w in m[2].split(' / '):
                    s,n,_,_,_=dis(f,f,p)
                    if norm(s)!=norm(w):raise asm.AsmError('esperaba %r y hay %r en %04X'%(w,s,p))
                    p+=n
                cur=dict(name='p:%04X'%a,at=a,room=p-a,items=[],size=0,labs={},kind='p');secs.append(cur);continue
            if l[:4]=='@sec':
                cur=dict(name=l.split()[1],at=None,items=[],size=0,labs={},kind='s');secs.append(cur);cur['labs'][cur['name']]=0;cur['sc']=cur['name'];continue
            m=re.match(r'^(\.?\w+):\s*(.*)$',l)
            if m:
                k=m[1]
                if k[0]=='.':k=cur.get('sc','')+k
                else:cur['sc']=k
                if k in cur['labs']:raise asm.AsmError('etiqueta repetida '+k)
                cur['labs'][k]=cur['size'];l=m[2]
                if not l:continue
            l=l.strip()
            if l.startswith('db ') or l.startswith('dw '):
                it=asm.split(l[3:]);w=l[1]=='w';n=0
                for x in it:n+=2 if w else(len(x)-2 if x[0]=='"' else 1)
                cur['items'].append(('d',w,it,n,ln,cur.get('sc','')));cur['size']+=n
            else:
                n,f,m1=asm.enc_line(l);cur['items'].append(('i',f,m1,n,ln,cur.get('sc','')));cur['size']+=n
        except Exception as e:raise SystemExit('linea %d: %s\n   %s'%(ln,e,raw))
    fr=[list(x) for x in FREE];L['_']=0
    for s in sorted([s for s in secs if s['at'] is None],key=lambda s:-s['size']):
        fr.sort(key=lambda x:x[1]-x[0])
        for f in fr:
            if f[1]-f[0]>=s['size']:s['at']=f[0];f[0]+=s['size'];break
        else:raise SystemExit('no cabe %s (%d); huecos %s'%(s['name'],s['size'],[(hex(a),b-a) for a,b in fr]))
    for s in secs:
        for k,v in s['labs'].items():
            if '.' not in k:
                if k in L:raise SystemExit('etiqueta repetida '+k)
                L[k]=s['at']+v
    owner={}
    for s in secs:
        pc=s['at'];LLs={}
        for k,v in s['labs'].items():
            if '.' in k:g,q=k.split('.');LLs.setdefault(g,dict(L))['_'+q]=s['at']+v
        if s['kind']=='p' and s['size']>s['room']:raise SystemExit('parche %s: %d bytes en hueco de %d'%(s['name'],s['size'],s['room']))
        out=bytearray()
        for it in s['items']:
            LL=LLs.get(it[-1],L)
            try:
                if it[0]=='i':out+=it[1](pc+len(out),LL)
                else:
                    for x in it[2]:
                        if x[0]=='"':out+=x[1:-1].encode()
                        else:
                            v=asm.ev(x,LL);out+=bytes([v&255,v>>8&255]) if it[1] else bytes([v&255])
            except Exception as e:raise SystemExit('linea %d: %s'%(it[-2],e))
        if s['kind']=='p':out+=bytes(s['room']-len(out))
        for i,v in enumerate(out):
            q=s['at']+i
            if q in owner:raise SystemExit('solape en %05X: %s y %s'%(q,owner[q],s['name']))
            owner[q]=s['name'];rom[q]=v
    assert len(rom)==0x10000
    assert sum(org[:0x9FFF])&255==0 and COMP not in owner
    rom[COMP]=(rom[COMP]-sum(rom[:0x9FFF]))&255
    assert sum(rom[:0x9FFF])&255==0
    if verbose:print('codigo %d bytes en %d secciones; %d parches; libre %d %s'%(sum(s['size'] for s in secs if s['kind']=='s'),len([s for s in secs if s['kind']=='s']),len([s for s in secs if s['kind']=='p']),sum(b-a for a,b in fr),[(hex(a),b-a) for a,b in fr]))
    return bytes(rom),L
crc=lambda b:'%08x'%zlib.crc32(b)
F='b08__05.11c'
def main(o,d):
    a=open(os.path.join(o,F),'rb').read()
    assert crc(a)=='136edf9d','la ROM original no es arknoid2 (World)'
    n,L=build(a,open(H+'/ark2_2p.asm',encoding='utf-8').read())
    os.makedirs(d,exist_ok=True)
    open(os.path.join(d,F),'wb').write(n);print(F,crc(n))
    json.dump(L,open(H+'/simbolos.json','w'),indent=0)
if __name__=='__main__':main(*sys.argv[1:3])
