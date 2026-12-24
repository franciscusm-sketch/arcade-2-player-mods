#!/usr/bin/env python3
"""Monta Cabal 3 jugadores: clona las rutinas de P2 para P3, ensambla cabal3p.s,
aplica los ganchos comprobando los bytes originales y escribe las 4 ROM de programa.
  python3 build.py <cabal.zip> <carpeta o fichero.zip>  (necesita m68k-linux-gnu-as/ld/objcopy)
  python3 build.py <cabal.zip> <salida> --bin cabal3p_nuevo.bin   (sin ensamblador)
"""
import sys,os,struct,subprocess,zipfile,hashlib,zlib,re
AQ=os.path.dirname(os.path.abspath(__file__))
zp,out=sys.argv[1:3]; Z=zipfile.ZipFile(zp)
NOM=['13.7h','11.6h','12.7j','10.6j']; CRC=[0x00abbe0c,0x44736281,0xd763a47c,0x96d5e8af]
D=[Z.read(n) for n in NOM]
for n,d,c in zip(NOM,D,CRC): assert zlib.crc32(d)==c,'ROM distinta de la esperada: '+n
P=bytearray(0x40000)
P[0:0x20000:2],P[1:0x20000:2],P[0x20000::2],P[0x20001::2]=D
O=bytes(P); LIBRE=(0x2d770,0x3fff0); BASE=0x2d800; CLON=0x2f000
L=lambda a:struct.unpack('>I',P[a:a+4])[0]
defs={m[1]:int(m[2],16) for m in re.finditer(r'\.equ (\w+),\s*(0x[0-9a-f]+)',open(AQ+'/defs.inc').read())}
G=defs.__getitem__
# ---- clones -------------------------------------------------------------
ramP3={0x400ba:G('P3OBJ'),0x40122:G('P3CUR'),0x401f2:G('P3BUL'),0x4032a:G('P3GRE'),0x41657:G('P3DEAD'),
 0x41659:G('P3INV'),0x4005f:G('P3LIVES'),0x40053:G('P3NADES'),0x4164e:G('P3DX'),0x41652:G('P3DY'),0x421d4:G('P3STG'),
 0x40010:G('P3B1'),0x40018:G('P3E1'),0x40019:G('P3E2'),0x4001b:G('P3E3'),0x40020:G('P3JOY'),0x40021:G('P3JOY')+1}
RNG=[(0x5da8,0x6a3a),(0x6d52,0x704e)]
dst={};q=CLON
for a,b in RNG: dst[a]=q;q+=(b-a+15)&~15
FINCL=q
def nuevo(x):
    for a,b in RNG:
        if a<=x<b: return x-a+dst[a]
    return None
refs=[tuple(int(x,16) for x in l.split()) for l in open(AQ+'/refs_p2.txt') if l.strip()]
for a,b in RNG: P[dst[a]:dst[a]+b-a]=O[a:b]
nr=0
for pos,val in refs:                      # pos = direccion del operando largo
    assert L(pos)==val
    n=ramP3.get(val) or nuevo(val)
    if n: struct.pack_into('>I',P,nuevo(pos),n);nr+=1
def parche(a,orig,new):
    n=nuevo(a); orig=bytes.fromhex(orig);new=bytes.fromhex(new)
    assert O[a:a+len(orig)]==orig,(hex(a),O[a:a+len(orig)].hex()); assert len(orig)==len(new)
    P[n:n+len(new)]=new
parche(0x5e00,'317c0800001a','317c%04x001a'%G('P3COL'))
parche(0x65f2,'337c0800001a','337c%04x001a'%G('P3COL'))
parche(0x5e32,'023900f900040042','4239%08x4e71'%G('P3ACT'))
parche(0x5e20,'337c4000001a','337c6000001a')   # mira de P3: paleta 12 (amarilla)
parche(0x6f58,'41f9000408a6','6000%04x4e71'%(0x6fac-0x6f5a))   # escenario/balas: ya lo hacen P1 y P2
# ---- codigo nuevo -------------------------------------------------------
if '--bin' in sys.argv:
    blob=open(sys.argv[sys.argv.index('--bin')+1],'rb').read()
    S={l.split()[1]:int(l.split()[0],16) for l in open(AQ+'/cabal3p.sym')}
else:
    T='m68k-linux-gnu-';R=lambda *c:subprocess.run(c,check=True,cwd=AQ)
    R(T+'as','-m68000','-o','/tmp/c3.o','cabal3p.s','--defsym','CL_PLAYER=%d'%dst[0x5da8],'--defsym','CL_COLL=%d'%dst[0x6d52])
    R(T+'ld','-Ttext','0x%x'%BASE,'-e','BOOT','-o','/tmp/c3.elf','/tmp/c3.o')
    R(T+'objcopy','-O','binary','-j','.text','/tmp/c3.elf',AQ+'/cabal3p_nuevo.bin')
    s=subprocess.run([T+'nm','/tmp/c3.elf'],capture_output=True,text=True).stdout.split('\n')
    S={l.split()[2]:int(l.split()[0],16) for l in s if len(l.split())==3 and l.split()[1]=='T'}
    open(AQ+'/cabal3p.sym','w').write(''.join('%06x %s\n'%(v,k) for k,v in sorted(S.items(),key=lambda x:x[1])))
    blob=open(AQ+'/cabal3p_nuevo.bin','rb').read()
assert BASE+len(blob)<=CLON,'el codigo nuevo no cabe'
P[BASE:BASE+len(blob)]=blob
parche(0x7046,'002900420000','4eb9%08x'%S['TAG3'])
# ---- ganchos ------------------------------------------------------------
J='4eb9';JMP='4ef9'
H=[ # direccion, bytes originales, tipo, destino, relleno nop
(0x00480,'4eb900000908',J,'BOOT'),(0x0057e,'20790004003a',J,'FRAME'),
(0x045c4,'4eb900004646',J,'MYSTART'),(0x01122,'4eb900001c28',J,'MYJOIN'),
(0x032e4,'0839000000040042',JMP,'HUD3'),(0x01144,'4eb900005da8',J,'P2P3'),
(0x01168,'4eb900006a3a',J,'MYCOL'),(0x0c29c,'47f900043808',J,'DRAW3'),
(0x04040,'43f90000405c','43f9','SCTAB'),(0x0db12,'43f90000db2a',J,'ITEMSEL'),
(0x08128,'45f90000814e',JMP,'TARGET'),(0x070f0,'303900040020',J,'PHANT'),
(0x01184,'4eb9000011a8',J,'BONUS3'),(0x02084,'23fc000011220004003a',J,'STAGE3'),
(0x036d0,'23fc000036dc0004003a',J,'RUN3'),(0x03710,'4eb9000093ac',J,'RUNF3'),
(0x037c0,'41f900040086',J,'RUNEND'),(0x013c4,'41f900040156',J,'CLRSH'),(0x0160c,'41f900040156',J,'CLRSH'),
(0x014ce,'803900041657',J,'ORDEAD'),(0x014e2,'8079000400ba',J,'ORBODY'),
(0x01698,'41f900040086',J,'FIN3'),(0x0de60,'37710002001c',J,'FINSPR'),(0x0df36,'33fc000000040086',J,'FINCLR'),
(0x05084,'08b9000700040042',J,'SAVE3'),(0x04a5a,'42b900040054',J,'PASS2A'),(0x04b50,'427900040038',J,'PASS2B'),
]
for a,o,t,s in H:
    o=bytes.fromhex(o); assert O[a:a+len(o)]==o,('gancho',hex(a),O[a:a+len(o)].hex())
    n=bytes.fromhex(t)+struct.pack('>I',S[s]); P[a:a+len(o)]=n+b'\x4e\x71'*((len(o)-6)//2)
# ---- datos: paleta 4 de sprites (amarillo) y texto del titulo -------------
PAL=O[0x2cf70+0x200:0x2cf70+0x220]; pal=list(struct.unpack('>16H',PAL))
def c(r,g,b): return r|g<<4|b<<8
for i,v in {9:c(15,14,5),10:c(14,12,1),11:c(11,9,0),12:c(8,6,0)}.items(): pal[i]=v
struct.pack_into('>16H',P,0x2cf70+0x200+4*32,*pal)
a=0xb6e+6; assert bytes(O[a+1:a+43:2])==b'PRESS 1P OR 2P BUTTON'
P[a+1:a+43:2]=b'PRESS 1P 2P 3P BUTTON'
# ---- comprobaciones y salida ----------------------------------------------
zonas=[(BASE,BASE+len(blob)),(CLON,FINCL)]
for a,b in zonas: assert LIBRE[0]<=a and b<=LIBRE[1] and all(x==0xff for x in O[a:b])
sal=[bytes(P[0:0x20000:2]),bytes(P[1:0x20000:2]),bytes(P[0x20000::2]),bytes(P[0x20001::2])]
if out.endswith('.zip'): zo=zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED); w=lambda n,d:zo.writestr(zipfile.ZipInfo('3p-'+n,(2026,12,23,0,0,0)),d)
else: os.makedirs(out,exist_ok=True); w=lambda n,d:open(os.path.join(out,n),'wb').write(d)
for n,d in zip(NOM,sal):
    w(n,d); print('%-6s CRC(%08x) SHA1(%s)'%(n,zlib.crc32(d),hashlib.sha1(d).hexdigest()))
print('programa SHA1',hashlib.sha1(P).hexdigest(),'| ganchos',len(H),'| refs reubicadas',nr,'| codigo',len(blob),'+ clon',FINCL-CLON,'bytes')
if out.endswith('.zip'): zo.close()
