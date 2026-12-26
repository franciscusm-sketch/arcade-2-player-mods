#!/usr/bin/env python3
"""Monta Flying Shark 2 jugadores.  python3 build.py <carpeta con las ROM originales> <carpeta de salida>
Necesita binutils-m68k-linux-gnu. Comprueba los bytes originales de cada gancho y que el codigo cae en huecos libres."""
import sys,os,re,subprocess,tempfile,hashlib
AQ=os.path.dirname(os.path.abspath(__file__))
A,B='b02_18-1.p8','b02_17-1.m8'
src,out=sys.argv[1],sys.argv[2]
a=open(os.path.join(src,A),'rb').read(); b=open(os.path.join(src,B),'rb').read()
rom=bytearray(0x20000); rom[0::2]=a; rom[1::2]=b
assert hashlib.sha1(a).hexdigest()=='8a14284adb0f0f33adf9affdec081c90de85d594' and hashlib.sha1(b).hexdigest()=='ddbc05ce694ab4d929f5f621d95800b612bc5f66','ROM original distinta'
orig=bytes(rom)
def run(*c): 
    p=subprocess.run(c,capture_output=True,text=True)
    if p.returncode: sys.exit(p.stderr or p.stdout)
    return p.stdout
T=tempfile.mkdtemp(); o=T+'/a.o'
run('m68k-linux-gnu-as','-m68000','--register-prefix-optional','-o',o,AQ+'/fs2p.s')
sec={}
for l in run('m68k-linux-gnu-objdump','-h',o).splitlines():
    m=re.match(r'\s*\d+ \.text\.(\w+)\s+([0-9a-f]+)',l)
    if m: sec[m[1]]=(int(m[2],16)+1)&~1
# huecos: (desde,hasta,por que)
H=[(0xa02e,0xa35a,'prueba de RAM y ROM del arranque'),(0x40ce,0x435c,'pantallas de servicio: DIP y rejilla'),
   (0x3ae0,0x3e04,'textos de la pantalla de DIP y de la prueba de RAM/ROM'),(0x3e22,0x403a,'textos de avisos de otros paises, sin uso'),
   (0x3496,0x359e,'entradas de texto 46-66 (DIP)'),(0x35ce,0x3696,'entradas de texto 6d-85 (pruebas y avisos)'),(0x408c,0x40a8,'texto de la pantalla de DIP'),
   (0xbf2e,0xc000,'relleno FF'),(0x18e3a,0x18f00,'relleno FF'),(0x1ff8e,0x1fff0,'relleno FF'),(0x80,0x100,'vectores trap sin uso'),
   (0x3238,0x3266,'suma de control'),(0x1a64,0x1a94,'suma de control'),(0xbb6,0xbde,'suma de control'),(0x4a4e,0x4a7a,'codigo muerto')]
LOW={'T3','SCORE2','IRQ2P','FIRE','CAM','PLDRAW','NETXT','VEC'}       # se llaman con jsr/jmp abs.w
free=[[x,y] for x,y,_ in H]; place={'BOOT':0xa02e}; free[0][0]+=sec['BOOT']
def put(n,lim):
    c=[f for f in free if f[1]-f[0]>=sec[n] and f[0]+sec[n]<=lim]
    if not c: sys.exit('No cabe %s (%d). Libres: %s'%(n,sec[n],[(hex(x),y-x) for x,y in free]))
    f=min(c,key=lambda f:f[1]-f[0]-sec[n]); place[n]=f[0]; f[0]+=sec[n]
for n in sorted(set(sec)-set(place),key=lambda n:(-sec[n],n)): put(n,0x8000 if n in LOW else 0x20000)
open(T+'/l.ld','w').write('SECTIONS {\n'+'\n'.join('.x%s 0x%x : { *(.text.%s) }'%(n,p,n) for n,p in sorted(place.items(),key=lambda t:t[1]))+'\n/DISCARD/ : { *(.text) *(.data) *(.bss) }\n}\n')
run('m68k-linux-gnu-ld','-T',T+'/l.ld','-e','0','-o',T+'/a.elf',o)
for x,y,_ in H: rom[x:y]=b'\xff'*(y-x)
sym={}
for l in run('m68k-linux-gnu-nm',T+'/a.elf').splitlines():
    if len(l.split())!=3: sys.exit('simbolo sin definir: '+l)
    v,_,n=l.split(); sym[n]=int(v,16)
for n,p in place.items():
    run('m68k-linux-gnu-objcopy','-O','binary','-j','.x'+n,T+'/a.elf',T+'/b'); d=open(T+'/b','rb').read()
    rom[p:p+len(d)]=d
def P(at,old,new):
    old=bytes.fromhex(old); 
    assert orig[at:at+len(old)]==old,'bytes en %x: %s'%(at,orig[at:at+len(old)].hex())
    assert not any(x<at+len(old) and at<y for x,y,_ in H),hex(at)
    new=new+b'\x4e\x71'*((len(old)-len(new))//2); assert len(new)==len(old),hex(at)
    rom[at:at+len(old)]=new
L=lambda v:v.to_bytes(4,'big')
def J(at,old,s): P(at,old,b'\x4e\xb9'+L(sym[s]))
def JW(at,old,s,op=0x4eb8): assert sym[s]<0x8000; P(at,old,op.to_bytes(2,'big')+sym[s].to_bytes(2,'big'))
# vectores usados fuera de 80-ff: intactos
P(0x9fc8,'43f90000a2de',b'\x43\xf9'+L(sym['LATCH']))
JW(0x4fc,'600041b4','T3',0x4ef8)
JW(0x584,'61002cb2','SCORE2')
J(0x100,'33fc00040007800c','IRQH'); J(0x1a0,'083900070007800966f6','IRQE'); J(0x2332,'33fc00050007800c','WAITH')
JW(0x190,'61002884','IRQ2P')
P(0xc80,'66003608',b''); P(0xc8c,'66003440',b'')   # DIP de las pantallas de servicio: sin efecto
P(0x194,'610018ce',b'')                      # sumas de control de la ROM en marcha: fuera
P(0xcba,'6100359a',b'')
P(0x46c4,'6100c4f0',b'')
JW(0x466,'6100459c','FIRE')
J(0x46a,'4eb9000099bc','FRAME')
JW(0x473e,'61000104','CAM')
JW(0x4cde,'6100d0c4','VEC'); JW(0x9c36,'61008 16c'.replace(' ',''),'VEC')
JW(0x4806,'6100d040','PLDRAW')
JW(0x6a4,'6100204c','NETXT')
P(0x9b0,'42b90003003408f9',b'\x4e\xf9'+L(sym['NEH'])+b'\x4e\x71')
P(0xab0,'0839000700030413',b'\x4a\x79'+L(sym['M2']))
J(0xd44,'4a7900030428','LIVQ')
J(0x1240,'41f900030412','T0H')
J(0x1404,'33c100030412','STARTH')
J(0x23b0,'083900070003040f','HUDQ')
J(0x2434,'43f900078004','JOYH')
J(0x27e6,'41f900030446','SCWHO')
J(0x4d0a,'41f900070004','BOMBQ')
J(0x462e,'3d7c0003003c','TALLY')
P(0x482a,'02420c0000420003',b'')             # la helice, con la paleta del avion
J(0x4e58,'08f9000600030481','DEATH1')
J(0x4e6c,'6100db8a700c6100db26','DEATH2')
P(0x4eb8,'08f900060003',b'\x4e\xf9'+L(sym['DIE']))
J(0x9ef6,'660e08390005000780096700'[:20],'CONTQ')
J(0x9f52,'33f90003042a00030428','CONTL')
J(0x9aac,'41f9000304d2','ITMH')
J(0x9ac6,'527900030428','ITLIFE')
J(0x5aea,'204e7c20700b6100c1ec','BIGH')
J(0x5ad4,'08ee00060008','OWNP1')
J(0x53d6,'08ed00060008','CHAIN')
J(0x4a8e,'4a7900030efe','B8TST')
J(0x4b8e,'303900030f0e','B18')
for x in (0x2a64,0x2aaa,0x2adc,0x2b24,0x2b72): J(x,'08ee00060008','OWNSET')
J(0x1d52,'08e900060008','OWNST1')
# direcciones fijas que pasan a variable: lea X,An -> move.l (var),An
def V(at,reg,x,var): P(at,(bytes([0x41+reg*2,0xf9])+L(x)).hex(),bytes([0x20+reg*2,0x79])+L(var))
for x in (0x2a28,0x2af4,0x2b42): V(x,5,0x304d6,sym['IBUL'])
V(0x2a78,5,0x30496,sym['IOBJ']); V(0x1cbe,0,0x30496,sym['IOBJ'])
for x in (0x1c1e,0x1c52,0x1c6e): V(x,0,0x30ef6,sym['IBMB'])
V(0x4a36,0,0x304d6,sym['ME']+8); V(0x4a40,6,0x304d6,sym['ME']+8)
V(0x4ac6,0,0x30ef6,sym['ME']+12); V(0x4b06,6,0x30ef6,sym['ME']+12); V(0x4b60,6,0x30ef6,sym['ME']+12)
V(0x4a7a,6,0x30496,sym['OBJP'])
# lea avion,a5 en los enemigos -> el jugador mas cercano
n=0
for x in range(0x5000,0xa000,2):
    if orig[x:x+6]==bytes.fromhex('4bf900030496'): J(x,'4bf900030496','TARGET'); n+=1
assert n==26,n
for x,op,s in ((0x7796,'3639','TXD3'),(0x83f8,'3639','TXD3'),(0x77b8,'3239','TXD1'),(0x7b98,'3239','TXD1'),(0x7c9c,'3039','TXD0'),(0x83e4,'3a39','TXD5')): J(x,op+'0003049a',s)
J(0x7b56,'30390003049c','TYD0')
for x in (0x4f96,0x5dfe,0x6e00,0x74d2,0x7d50,0x8a86,0x9d58): P(x,'000304d4',L(sym['PWRSH']))
# el juego comprueba estas palabras de su codigo
for x in (0x1866,0x19c6,0x18e0,0x197e,0x192c,0x1bfc,0x1e6c,0x1d78,0x1d6c,0x1d9c,0x1e78,0x1ade,0x1b18,0x1b46,0x1b62,0x1b8e,0x1b92,0x1bbc,0x1bda,0x1bea): assert rom[x:x+2]==orig[x:x+2],hex(x)
os.makedirs(out,exist_ok=True)
open(os.path.join(out,A),'wb').write(rom[0::2]); open(os.path.join(out,B),'wb').write(rom[1::2])
# en otras versiones de MAME los mismos ficheros se llaman al reves (.m8/.p8): se dejan los dos nombres
open(os.path.join(out,'b02_18-1.m8'),'wb').write(rom[0::2]); open(os.path.join(out,'b02_17-1.p8'),'wb').write(rom[1::2])
print('codigo nuevo %d bytes; libres %d'%(sum(sec.values()),sum(y-x for x,y in free)),'mayor hueco',max(y-x for x,y in free))
open(os.path.join(AQ,'mapa.txt'),'w').write(''.join('%05x %s\n'%(v,k) for k,v in sorted(sym.items(),key=lambda t:t[1])))
for f in (A,B): print(f,hashlib.sha1(open(os.path.join(out,f),'rb').read()).hexdigest())
