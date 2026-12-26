#!/usr/bin/env python3
"""Monta rygar2p.asm sobre la ROM original. Uso: build.py <carpeta rom original> <carpeta salida>
Directivas:  @patch dir | instr original / instr original ...   (rellena con NOP)
             @res nombre   seccion residente en RAM (RESORG); su imagen va en el banco 0Bh y la copia el arranque
             @ban nombre   seccion que se ejecuta en la ventana F000-F7FF con el banco 0Bh (llamar con FAR)
             @sec nombre   seccion en la ROM fija (se reparte por los huecos)"""
import sys,os,re,json,zlib
H=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H,H+'/../tools']
import asm;from z80dis import dis
# codigo y datos que el juego World nunca usa (comprobado por cobertura y referencias; ver NOTAS_JUEGO.md)
FREE=[(0x18BF,0x1F42),   # rutina de desarrollo que volcaba una paleta en 8000
      (0x8082,0x84A2),(0x84D2,0x871E)]   # editor de rondas (tarea 5): nadie la arranca
PAD=[(0x3547,0x3623),(0x33EA,0x342D)]   # restos del fuente del 68705 y rotulos de la version US: compensan la suma y el numero de FF que comprueba el 68705
# (primera, ultima+1, direccion del byte con la suma)
SUMS=[(0,0x1000,0x14D3),(0x1000,0x2000,0x23B4),(0x2000,0x3000,0x3546),(0x4000,0x5000,0x5574),(0x6000,0x7000,0x75D7),(0x8000,0x9000,0x9DDE),(0x9000,0xA000,0xA573)]
# trozos de codigo que el juego compara con una copia: no se pueden tocar por separado
CMP=[(0x034E,0x03EC,0x6D),(0x3118,0x3445,0x17),(0x320F,0x3445,0x17),(0x942A,0x9205,0x2E),(0x9205,0x92CB,0x1D),(0x94CA,0x960E,0x37),(0x942E,0x9B3C,0x19),(0x15BE,0x1695,0x28),(0x0683,0x076E,0x20)]
def norm(s):return re.sub(r'0?([0-9a-f]+)h\b',lambda q:'%x'%int(q[1],16),s.strip())
def build(rom,src,verbose=True):
    org=bytes(rom);rom=bytearray(rom);L={};secs=[];cur=None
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
    for a,c,n in CMP:
        assert org[a:a+n]==org[c:c+n],'comparacion mal apuntada %04X'%a
        assert rom[a:a+n]==rom[c:c+n],'parche dentro de codigo comparado %04X'%a
    for a,e,_ in SUMS:assert sum(org[a:e])&255==org[_],'suma %04X'%a
    for a,e,_ in SUMS:
        assert _ not in owner;rom[_]=sum(rom[a:e])&255
    pad=[x for a,e in PAD for x in range(a,e)]
    for x in pad:
        assert x not in owner;rom[x]=0
    T=lambda r:(sum(r[:0xBFFF])&255,r[:0xBFFF].count(255)&255)
    n=(T(org)[1]-T(rom)[1])&255
    for x in pad[:n]:rom[x]=255
    d=(T(org)[0]-T(rom)[0])&255
    if d==255:rom[pad[n]]=1;d=254;n+=1
    rom[pad[n]]=d
    assert T(org)==T(rom) and all(sum(rom[a:e])&255==rom[q] for a,e,q in SUMS)
    if verbose:print('codigo %d bytes en %d secciones; %d parches; libre %d %s'%(sum(s['size'] for s in secs if s['kind']=='s'),len([s for s in secs if s['kind']=='s']),len([s for s in secs if s['kind']=='p']),sum(b-a for a,b in fr),[(hex(a),b-a) for a,b in fr]))
    return bytes(rom),L
crc=lambda b:'%08x'%zlib.crc32(b)
F=('a75__01-1.ic17','a75__11.ic16')
def main(o,d):
    a,b=(open(os.path.join(o,n),'rb').read() for n in F)
    assert (crc(a),crc(b))==('5bcda3b0','eafd7191'),'la ROM original no es arkanoid (World, older)'
    n,L=build(a+b,open(H+'/ark2p.asm',encoding='utf-8').read())
    os.makedirs(d,exist_ok=True)
    for f,x in zip(F,(n[:0x8000],n[0x8000:])):
        open(os.path.join(d,f),'wb').write(x);print(f,crc(x))
    json.dump(L,open(H+'/simbolos.json','w'),indent=0)
if __name__=='__main__':main(*sys.argv[1:3])
