#!/usr/bin/env python3
"""Monta slap2p.asm sobre la ROM original. Uso: build.py <carpeta original> <carpeta salida>
@patch dir | instr original / ...   (rellena con NOP)
@res nombre   residente en RAM (RESORG); su imagen va al hueco de la ROM de sonido y la copia el Z80 de sonido al arrancar
@ban nombre   seccion en el banco 0
@sec nombre   seccion en la ROM fija (se reparte por los huecos)"""
import sys,os,re,json,zlib
H=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H,H+'/../tools']
import asm;from z80dis import dis
RESORG,RESEND=0xCCA4,0xCF7A
SIMG=0x1C53+14                      # hueco FF de la ROM de sonido (941 bytes)
# modo de servicio + sumas continuas del programa (ya no se llaman)
FREE=[(0x15AE,0x15DC),(0x1A92,0x1CFA),(0x205E,0x2086),(0x0E9B,0x0EC5),(0x69FB,0x6A01)]   # la ultima: relevo del modo alterno
BAN=(0xB797,0xB8D3)                 # textos del modo de servicio, banco 0 (el que esta puesto siempre en juego)
# bytes que el juego relee para detectar cambios: ningun parche puede tocarlos
VIG=[0x0D91,0x0D98,0x0D99,0x0DA0,0x0F14,0x0F2D,0x0F35,0x0F45,0x0F54,0x0F81,0x0F8D,0x0F9F,0x0FAE,0x1270,0x12A5,0x1329,0x133E,0x136D,0x1381,0x142B,0x1443,0x1453,0x146A,0x1477,0x1480,0x148F,0x1493,0x14C1,0x55C8,0x55F5,0x5647,0x5651,0x5686,0x568D,0x56C3,0x5732,0x5733,0x663E,0x6646,0x664E,0x6655,0x665D]
def norm(s):return re.sub(r'0?([0-9a-f]+)h\b',lambda q:'%x'%int(q[1],16),s.strip())
def build(org,snd,src,verbose=True):
    rom=bytearray(org);assert len(org)==0x10000;snd=bytearray(snd);L={};secs=[];cur=None
    assert set(snd[0x1C53:])=={0xff}
    for ln,raw in enumerate(src.split('\n'),1):
        l=raw.split(';')[0].rstrip()
        if not l.strip():continue
        try:
            m=re.match(r'^(\w+)\s+equ\s+(.+)$',l)
            if m:L[m[1]]=asm.ev(m[2].strip(),L);continue
            if l.startswith('@patch'):
                m=re.match(r'@patch\s+([0-9A-Fa-f]+)\s*\|\s*(.+)$',l);a=int(m[1],16);p=a;f=lambda x:org[x]
                for w in m[2].split(' / '):
                    s,n,_,_,_=dis(f,f,p)
                    if norm(s)!=norm(w):raise asm.AsmError('esperaba %r y hay %r en %04X'%(w,s,p))
                    p+=n
                for v in VIG:
                    if a<=v<p:raise asm.AsmError('el juego vigila %04X'%v)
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
                it=asm.split(l[3:]);w=l[1]=='w';n=len(it)*(2 if w else 1);cur['items'].append(('d',w,it,n,ln,cur.get('sc','')));cur['size']+=n
            else:
                n,f,m1=asm.enc_line(l);cur['items'].append(('i',f,m1,n,ln,cur.get('sc','')));cur['size']+=n
        except Exception as e:raise SystemExit('linea %d: %s\n   %s'%(ln,e,raw))
    fr=[list(x) for x in FREE];pc=RESORG
    for s in secs:
        if s['kind']=='r':s['at']=pc;pc+=s['size']
    if pc>RESEND:raise SystemExit('residente: sobran %d'%(pc-RESEND))
    pb=BAN[0]
    for s in secs:
        if s['kind']=='b':s['at']=pb;pb+=s['size']
    if pb>BAN[1]-1:raise SystemExit('banco: sobran %d'%(pb-BAN[1]+1))
    if pc-RESORG+SIMG>0x1fff:raise SystemExit('imagen: no cabe')
    for s in sorted([s for s in secs if s['at'] is None],key=lambda s:-s['size']):
        fr.sort(key=lambda x:x[1]-x[0])
        for f in fr:
            if f[1]-f[0]>=s['size']:s['at']=f[0];f[0]+=s['size'];break
        else:raise SystemExit('no cabe %s (%d); total %d de %d; residente libre %d'%(s['name'],s['size'],sum(x['size'] for x in secs if x['kind']=='s'),sum(b-a for a,b in FREE),RESEND-pc))
    for s in secs:
        for k,v in s['labs'].items():
            if '.' not in k:
                if k in L:raise SystemExit('etiqueta repetida '+k)
                L[k]=s['at']+v
    owner={}
    for s in secs:
        pc_=s['at'];LLs={}
        for k,v in s['labs'].items():
            if '.' in k:g,q=k.split('.');LLs.setdefault(g,dict(L))['_'+q]=s['at']+v
        if s['kind']=='p' and s['size']>s['room']:raise SystemExit('parche %s: %d bytes en hueco de %d'%(s['name'],s['size'],s['room']))
        out=bytearray()
        for it in s['items']:
            LL=LLs.get(it[-1],L)
            try:
                if it[0]=='i':out+=it[1](pc_+len(out),LL)
                else:
                    for x in it[2]:v=asm.ev(x,LL);out+=bytes([v&255,v>>8&255]) if it[1] else bytes([v&255])
            except Exception as e:raise SystemExit('linea %d: %s'%(it[-2],e))
        if s['kind']=='p':out+=bytes(s['room']-len(out))
        for i,v in enumerate(out):
            q=s['at']+i
            if q in owner:raise SystemExit('solape en %05X: %s y %s'%(q,owner[q],s['name']))
            owner[q]=s['name']
            if s['kind']=='r':snd[SIMG+q-RESORG]=v
            else:rom[q]=v
    # copia al arrancar: el Z80 de sonido, tras su propia suma (1C4A: jp z,025F)
    n=pc-RESORG;assert snd[0x1C4A:0x1C4D]==bytes([0xca,0x5f,0x02]);snd[0x1C4B:0x1C4D]=bytes([0x53,0x1c])
    snd[0x1C53:SIMG]=bytes([0x21,SIMG&255,SIMG>>8,0x11,RESORG&255,RESORG>>8,0x01,n&255,n>>8,0xed,0xb0,0xc3,0x5f,0x02])
    snd[0x1FFF]=(snd[0x1FFF]-sum(snd))&255;assert sum(snd)&255==0
    # sumas de arranque: cada mitad de la ROM fija debe sumar lo mismo que la original; un byte libre lo compensa
    for a,b in((0,0x4000),(0x4000,0x8000)):
        d=(sum(org[a:b])-sum(rom[a:b]))&255
        if d:
            f=[x for x in fr if a<=x[0]<x[1]<=b][-1];f[1]-=1;rom[f[1]]=(rom[f[1]]+d)&255
        assert sum(org[a:b])&255==sum(rom[a:b])&255
    d=(sum(org[0x8000:0x10000])-sum(rom[0x8000:0x10000]))&255;q=BAN[1]-1;rom[q]=(rom[q]+d)&255
    for v in VIG:assert org[v]==rom[v]
    L.update(RESORG=RESORG,RESEND=pc)
    if verbose:print('banco %d/%d;'%(pb-BAN[0],BAN[1]-BAN[0]-1),'residente %d/%d; ROM fija %d bytes, libre %d; %d parches'%(n,RESEND-RESORG,sum(s['size'] for s in secs if s['kind']=='s'),sum(b-a for a,b in fr),len([s for s in secs if s['kind']=='p'])))
    return bytes(rom),bytes(snd),L
crc=lambda b:'%08x'%zlib.crc32(b)
if __name__=='__main__':
    o,d=sys.argv[1:3];rd=lambda n:open(next(q for q in(os.path.join(o,'slapfigh',n),os.path.join(o,n)) if os.path.exists(q)),'rb').read()   # vale alcon.zip descomprimido
    a,b,c=rd('a77_00.8p'),rd('a77_02.12d'),rd('a77_01.8n')
    assert (crc(a),crc(b),crc(c))==('674c0e0f','87f4705a','3c42e4a7'),'la ROM original no es slapfigh (A77)'
    n,s,L=build(a+c,b,open(H+'/slap2p.asm',encoding='utf-8').read())
    os.makedirs(d,exist_ok=True)
    for f,x in(('a77_00.8p',n[:0x8000]),('a77_01.8n',n[0x8000:]),('a77_02.12d',s)):open(os.path.join(d,f),'wb').write(x);print(f,crc(x))
    json.dump(L,open(H+'/simbolos.json','w'),indent=0)
