#!/usr/bin/env python3
"""Monta rygar2p.asm sobre la ROM original. Uso: build.py <carpeta rom original> <carpeta salida>
Directivas:  @patch dir | instr original / instr original ...   (rellena con NOP)
             @res nombre   seccion residente en RAM (RESORG); su imagen va en el banco 0Bh y la copia el arranque
             @ban nombre   seccion que se ejecuta en la ventana F000-F7FF con el banco 0Bh (llamar con FAR)
             @sec nombre   seccion en la ROM fija (se reparte por los huecos)"""
import sys,os,re,json,zlib
H=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H,H+'/../tools']
import asm;from z80dis import dis
RESORG,RESEND=0xCB80,0xCF80         # guardaba el fondo del otro jugador en el modo alterno
BANOFF=0x10000+0x0B*0x800           # banco 0Bh entero libre
resoff=lambda i:0x16000+i if i<0x300 else 0x16464+i-0x300   # banco 0Ch: imagen del residente
FREE=[(0x2766,0x2800),(0x412E,0x4150),(0x5620,0x5700),(0x714F,0x7200),(0x9E88,0x9EC0),(0xAA2D,0xAB00),(0xBEC9,0xC000)]   # relleno FF
DEAD=[(0x00AE,0x00FF),(0x018D,0x01D0),(0x2D98,0x2DAB),(0x2DBA,0x2E97),(0x3493,0x34E9),(0x2EE8,0x2EFA)]   # codigo que ya nadie usa: ver NOTAS_JUEGO.md
def off(a):return a
def norm(s):return re.sub(r'0?([0-9a-f]+)h\b',lambda q:'%x'%int(q[1],16),s.strip())
def build(rom,src,verbose=True):
    org=bytes(rom);rom=bytearray(rom);L={};secs=[];cur=None
    for a,b in FREE:assert set(org[a:b])=={0xff},'zona no libre %04X'%a
    assert set(org[BANOFF:BANOFF+0x800])=={0xff} and all(org[resoff(i)]==0xff for i in range(0x400))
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
            if l[:4] in('@res','@sec','@ban'):
                cur=dict(name=l.split()[1],at=None,items=[],size=0,labs={},kind=dict(r='r',b='b').get(l[1],'s'));secs.append(cur);cur['labs'][cur['name']]=0;cur['sc']=cur['name'];continue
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
    fr=[list(x) for x in FREE+DEAD]
    pc=RESORG
    for s in secs:
        if s['kind']=='r':s['at']=pc;pc+=s['size']
    if pc>RESEND:raise SystemExit('residente: sobran %d'%(pc-RESEND))
    pb=0xF000
    for s in secs:
        if s['kind']=='b':s['at']=pb;pb+=s['size']
    if pb>0xF800:raise SystemExit('banco: sobran %d'%(pb-0xF800))
    L.update(RESORG=RESORG,RESLEN=pc-RESORG,_=0)
    for s in sorted([s for s in secs if s['at'] is None],key=lambda s:-s['size']):
        fr.sort(key=lambda x:x[1]-x[0])
        for f in fr:
            if f[1]-f[0]>=s['size']:s['at']=f[0];f[0]+=s['size'];break
        else:raise SystemExit('no cabe %s (%d); faltan %d; banco libre %d; huecos %s; residente libre %d; secciones %s'%(s['name'],s['size'],sum(x['size'] for x in secs if x['kind']=='s')-sum(b-a for a,b in FREE+DEAD),0xF800-pb,[(hex(a),b-a) for a,b in fr],RESEND-pc,sorted([(x['size'],x['name'],x['at'] is not None) for x in secs if x['kind']!='p'])))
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
            q=resoff(s['at']+i-RESORG) if s['kind']=='r' else BANOFF+s['at']+i-0xF000 if s['kind']=='b' else s['at']+i
            if q in owner:raise SystemExit('solape en %05X: %s y %s'%(q,owner[q],s['name']))
            owner[q]=s['name'];rom[q]=v
    # sumas de arranque: ver SUMAS
    if verbose:print('banco %d/2048;'%(pb-0xF000),'residente %d/%d; ROM fija %d bytes en %d secciones; %d parches; libre %d'%(L['RESLEN'],RESEND-RESORG,sum(s['size'] for s in secs if s['kind']=='s'),len([s for s in secs if s['kind']=='s']),len([s for s in secs if s['kind']=='p']),sum(b-a for a,b in fr)))
    return bytes(rom),L
crc=lambda b:'%08x'%zlib.crc32(b)
if __name__=='__main__':
    o,d=sys.argv[1:3];rd=lambda n:open(os.path.join(o,n),'rb').read()
    a,b,c=rd('5.5p'),rd('cpu_5m.bin'),rd('cpu_5j.bin')
    assert (crc(a),crc(b),crc(c))==('062cd55d','7ac5191b','ed76d606'),'la ROM original no es rygar (US set 1)'
    n,L=build(a+b+bytes(0x4000)+c,open(H+'/rygar2p.asm',encoding='utf-8').read())
    os.makedirs(d,exist_ok=True)
    for f,x in(('5.5p',n[:0x8000]),('cpu_5m.bin',n[0x8000:0xC000]),('cpu_5j.bin',n[0x10000:])):
        open(os.path.join(d,f),'wb').write(x);print(f,crc(x),'' if crc(x)!=crc(rd(f)) else '(sin cambios)')
    json.dump(L,open(H+'/simbolos.json','w'),indent=0)
