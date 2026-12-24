#!/usr/bin/env python3
"""Monta trojan2p.asm sobre la ROM original. Uso: build.py <carpeta rom original> <carpeta salida>
Directivas:  @patch [banco:]dir | instr original / instr original ...   (rellena con NOP)
             @res nombre   seccion residente (se ejecuta en RAM desde RESORG; la copia el arranque)
             @rs2 nombre   igual, en RS2ORG; se copia al empezar partida
             @sec nombre   seccion en el banco 0 (se reparte por los huecos de FREE)"""
import sys,os,re,json,hashlib,zlib
H=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H,H+'/../tools']
import asm;from z80dis import dis
RESORG,RESEND=0xD800,0xDD00
RS3ORG,RS3END=0xCEA0,0xCF58       # idem, entre los records y la pila
RS2ORG,RS2END=0xD140,0xD77C       # residente de partida: se copia al empezar (la demo pisa esa zona)
FREE=[(0x88AE,0x9000),(0x9386,0x9500),(0x9A45,0x9C00),(0xAEA8,0xB000),(0xBD41,0xC000)]   # banco 0, relleno FF
FREE3=[(0xBA66,0xBD00),(0xA9E0,0xAC00),(0xAE58,0xB000),(0xBF20,0xC000)]   # banco 3: imagen de RS2
def off(bank,a):return a if a<0x8000 else 0x8000+bank*0x4000+(a&0x3fff)
def norm(s):return re.sub(r'0?([0-9a-f]+)h\b',lambda q:'%x'%int(q[1],16),s.strip())
def build(rom,src,verbose=True):
    org=bytes(rom);rom=bytearray(rom);L={};secs=[];cur=None
    for a,b in FREE:assert set(org[off(0,a):off(0,b-1)+1])=={0xff},'zona no libre %04X'%a
    for ln,raw in enumerate(src.split('\n'),1):
        l=raw.split(';')[0].rstrip()
        if not l.strip():continue
        try:
            m=re.match(r'^(\w+)\s+equ\s+(.+)$',l)
            if m:L[m[1]]=asm.ev(m[2].strip(),L);continue
            if l.startswith('@patch'):
                m=re.match(r'@patch\s+(?:(\d):)?([0-9a-f]+)\s*\|\s*(.+)$',l);bk=int(m[1] or 0);a=int(m[2],16);p=a
                f=lambda x:org[off(bk,x)]
                for w in m[3].split(' / '):
                    s,n,_,_,_=dis(f,f,p)
                    if norm(s)!=norm(w):raise asm.AsmError('esperaba %r y hay %r en %04X'%(w,s,p))
                    p+=n
                cur=dict(name='p%d:%04X'%(bk,a),at=a,bank=bk,room=p-a,items=[],size=0,labs={},kind='p');secs.append(cur);continue
            if l[:4] in('@res','@rs2','@rs3','@sec'):
                cur=dict(name=l.split()[1],at=None,bank=0,items=[],size=0,labs={},kind=l[3] if l[:3]=='@rs' else l[1]);secs.append(cur);cur['labs'][cur['name']]=0;continue
            m=re.match(r'^(\.?\w+):\s*(.*)$',l)
            if m:
                k=m[1]
                if k[0]=='.':k=cur.get('sc','')+k      # las locales pertenecen a la ultima etiqueta global
                else:cur['sc']=k
                if k in cur['labs']:raise asm.AsmError('etiqueta repetida '+k)
                cur['labs'][k]=cur['size'];l=m[2]
                if not l:continue
            l=l.strip()
            if l.startswith('db ') or l.startswith('dw '):
                it=asm.split(l[3:]);w=l[1]=='w';n=0
                for x in it:n+=2 if w else(len(x)-2 if x[0]=='"' else 1)
                cur['items'].append(('d',w,it,n,ln,cur.get('sc','')));cur['size']+=n
            elif l.startswith('ds '):
                n=asm.ev(l[3:],L);cur['items'].append(('d',False,['0']*n,n,ln,cur.get('sc','')));cur['size']+=n
            else:
                n,f,m1=asm.enc_line(l);cur['items'].append(('i',f,m1,n,ln,cur.get('sc','')));cur['size']+=n
        except SystemExit:raise
        except Exception as e:raise SystemExit('linea %d: %s\n   %s'%(ln,e,raw))
    for a,b in FREE3:assert set(org[off(3,a):off(3,b-1)+1])=={0xff},'zona no libre 3:%04X'%a
    # residentes
    fr3=[list(x) for x in FREE3];fr=[list(x) for x in FREE];img={}
    for kd,o,e,nm in(('r',RESORG,RESEND,'RES'),('2',RS2ORG,RS2END,'RS2'),('3',RS3ORG,RS3END,'RS3')):
        pc=o
        for s in secs:
            if s['kind']==kd:s['at']=pc;pc+=s['size']
        n=pc-o
        if pc>e:print([(x['name'],x['size']) for x in secs if x['kind']==kd]) or sys.exit('el residente %s no cabe: %d bytes de %d'%(nm,n,e-o))
        L[nm+'LEN']=n;done=0;gaps=fr if kd=='r' else fr3;bk=0 if kd=='r' else 3
        for t in ('ABC' if kd=='2' else 'A'):
            f=max(gaps,key=lambda x:x[1]-x[0]);k=max(1,min(n-done,f[1]-f[0]))
            L[nm+t+'S']=f[0];L[nm+t+'D']=o+done;L[nm+t+'N']=k
            for i in range(k):
                if done+i<n:img[o+done+i]=off(bk,f[0]+i)
            f[0]+=k;done+=k
        if done<n:raise SystemExit('no cabe la imagen del residente')
    for s in sorted([s for s in secs if s['at'] is None],key=lambda s:-s['size']):
        fr.sort(key=lambda x:x[1]-x[0])
        for f in fr:
            if f[1]-f[0]>=s['size']:s['at']=f[0];f[0]+=s['size'];break
        else:raise SystemExit('no cabe la seccion %s (%d); huecos %s; secciones %s; res %d %d'%(s['name'],s['size'],[(hex(a),b-a) for a,b in fr],[(x['name'],x['size']) for x in secs if x['kind']=='s'],L['RESLEN'],L['RS2LEN']))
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
            q=img[s['at']+i] if s['kind'] in 'r23' else off(s['bank'],s['at']+i)
            if q in owner:raise SystemExit('solape en %05X: %s y %s'%(q,owner[q],s['name']))
            owner[q]=s['name'];rom[q]=v
    if verbose:
        print('residentes %d/%d, %d/%d y %d/%d; banco 0: %d bytes en %d secciones; %d parches; libre %d'%(L['RESLEN'],RESEND-RESORG,L['RS2LEN'],RS2END-RS2ORG,L['RS3LEN'],RS3END-RS3ORG,sum(s['size'] for s in secs if s['kind']=='s'),len([s for s in secs if s['kind']=='s']),len([s for s in secs if s['kind']=='p']),sum(b-a for a,b in fr)))
    return bytes(rom),L
crc=lambda b:'%08x'%zlib.crc32(b)
if __name__=='__main__':
    o,d=sys.argv[1:3];rd=lambda n:open(os.path.join(o,n),'rb').read()
    a,b,c=rd('tb_04.10n'),rd('tb_06.13n'),rd('tb_05.12n')
    assert (crc(a),crc(b),crc(c))==('c1bbeb4e','d49592ef','9273b264'),'la ROM original no es trojan (US set 1)'
    n,L=build(a+b+c,open(H+'/trojan2p.asm',encoding='utf-8').read())
    os.makedirs(d,exist_ok=True)
    for f,x in(('tb_04.10n',n[:0x8000]),('tb_06.13n',n[0x8000:0x10000]),('tb_05.12n',n[0x10000:])):
        open(os.path.join(d,f),'wb').write(x);print(f,crc(x),'' if crc(x)!=crc(rd(f)) else '(sin cambios)')
    json.dump(L,open(H+'/simbolos.json','w'),indent=0)
