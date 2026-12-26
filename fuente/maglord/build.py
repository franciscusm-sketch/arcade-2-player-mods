#!/usr/bin/env python3
"""Magician Lord a 2 jugadores simultaneos. Lee <juego>/maglord.zip y escribe <juego>/roms/maglord.zip.
Necesita binutils-m68k-linux-gnu. SRCZIP / DSTZIP cambian las rutas."""
import subprocess,struct,zipfile,sys,os,tempfile,hashlib,shutil,zlib
H=os.path.dirname(os.path.abspath(__file__)); R=os.path.dirname(H)
SRC=os.environ.get('SRCZIP',R+'/maglord.zip'); DST=os.environ.get('DSTZIP',R+'/roms/maglord.zip')
A0,A1=0x12fe6,0x140a6      # rutinas de depuracion (solo corren con $DB en $FF: codigo muerto)
B0,B1=0x474fc,0x48000      # relleno FF tras la tabla $3F4FC
T=tempfile.mkdtemp()
def sh(*a): subprocess.run(a,check=True)
sh('m68k-linux-gnu-as','-m68000','--register-prefix-optional','-o',T+'/h.o',H+'/ml2p.s')
sh('m68k-linux-gnu-ld','-Ttext',hex(A0),'--section-start=.b='+hex(B0),'-e','_start','-o',T+'/h.elf',T+'/h.o')
for sec,f in(('.text','a.bin'),('.b','b.bin')): sh('m68k-linux-gnu-objcopy','-O','binary','-j',sec,T+'/h.elf',T+'/'+f)
S={l.split()[2]:int(l.split()[0],16) for l in subprocess.check_output(['m68k-linux-gnu-nm',T+'/h.elf'],text=True).splitlines()}
zi=zipfile.ZipFile(SRC); raw=zi.read('005-pg1.p1')
if zlib.crc32(raw)!=0xbd0a492d: sys.exit('005-pg1.p1 no es la del set maglord')
o=bytearray(raw); o[0::2],o[1::2]=raw[1::2],raw[0::2]; o=bytes(o); p=bytearray(o)
a=open(T+'/a.bin','rb').read(); b=bytearray(open(T+'/b.bin','rb').read())
if len(a)>A1-A0 or len(b)>B1-B0: sys.exit('NO CABE: %d/%d  %d/%d'%(len(a),A1-A0,len(b),B1-B0))
assert all(x==0xff for x in o[B0:B1])
# --- paletas de P2, calculadas de las de cada personaje de la ROM original
FORMAS=(0x30,0x38,0x36,0x33,0x39,0x31,0x3a)
def rgb(w): return [((w>>8&15)<<1|w>>14&1),((w>>4&15)<<1|w>>13&1),((w&15)<<1|w>>12&1)]
def neo(c):
    r,g,bb=[max(0,min(31,int(round(x)))) for x in c]
    return (r&1)<<14|(g&1)<<13|(bb&1)<<12|(r>>1)<<8|(g>>1)<<4|bb>>1
def tono(form,c):
    r,g,bb=c; mx,mn=max(c),min(c)
    if mx-mn<5: return c                      # grises y blancos, igual
    if form in(0,5,6):                        # azules -> rojos
        if bb==mx and bb-r>=5: return [bb,g*0.45,r*0.5]
        return c
    if form==1:                               # dragon rojo -> verde
        if r==mx and g<r*0.62: return [g*0.6,r*0.85,bb*0.8]
        return c
    if form==2:                               # ocre -> azulado
        return [bb,g*0.85,r]
    if form==3:                               # ninja morado -> verde
        if bb==mx: return [r*0.4,bb*0.85,g*0.8]
        return c
    if form==4:                               # samurai verde -> morado
        if g>=r and g>bb: return [g*0.75,r*0.5,g]
        return c
off=S['paltab']-B0
for i,n in enumerate(FORMAS):
    for k in range(16):
        w=struct.unpack('>H',o[0x1000+n*32+k*2:0x1002+n*32+k*2])[0]
        struct.pack_into('>H',b,off+i*32+k*2,neo(tono(i,rgb(w))) if k and w else w)
p[A0:A1]=a+b'\xff'*(A1-A0-len(a)); p[B0:B0+len(b)]=b
used=[(A0,A1),(B0,B1)]
def patch(ad,old,new):
    old=bytes.fromhex(old.replace(' ','')); assert o[ad:ad+len(old)]==old,('original distinto',hex(ad),o[ad:ad+len(old)].hex())
    assert len(new)==len(old),(hex(ad),len(new),len(old)); assert all(ad+len(old)<=x or ad>=y for x,y in used),('pisa',hex(ad))
    used.append((ad,ad+len(old))); p[ad:ad+len(old)]=new
AD=lambda s:struct.pack('>I',S[s]); NOP=b'\x4e\x71'
def call(ad,old,s,j=0,cola=b''):
    l=len(bytes.fromhex(old.replace(' ',''))); n=(b'\x4e\xf9' if j else b'\x4e\xb9')+AD(s)+cola
    patch(ad,old,n+NOP*((l-len(n))//2))
def var(ad,old,new): patch(ad,old,bytes.fromhex(new.replace(' ','')))
exec(open(H+'/ganchos.py').read())
used.sort(); os.makedirs(os.path.dirname(DST),exist_ok=True)
q=bytearray(p); q[0::2],q[1::2]=p[1::2],p[0::2]
zo=zipfile.ZipFile(DST,'w',zipfile.ZIP_DEFLATED)
for i in sorted(zi.infolist(),key=lambda x:x.filename):
    if '/' in i.filename: continue
    zo.writestr(zipfile.ZipInfo(i.filename,(1990,1,1,0,0,0)),bytes(q) if i.filename=='005-pg1.p1' else zi.read(i.filename),zipfile.ZIP_DEFLATED)
zo.close()
bios=os.path.join(os.path.dirname(SRC),'neogeo.zip')
if os.path.exists(bios) and os.path.dirname(bios)!=os.path.dirname(DST): shutil.copy(bios,os.path.dirname(DST)+'/neogeo.zip')
open(os.environ.get('SIMB',H+'/simbolos.txt'),'w').write('\n'.join('%06x %s'%(v,k) for k,v in sorted(S.items(),key=lambda x:x[1])))
print('codigo %d + %d bytes, libres %d + %d, ganchos %d'%(len(a),len(b),A1-A0-len(a),B1-B0-len(b),len(used)-2))
print('005-pg1.p1 crc %08x sha1 %s'%(zlib.crc32(bytes(q)),hashlib.sha1(bytes(q)).hexdigest()))
