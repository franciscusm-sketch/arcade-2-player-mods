#!/usr/bin/env python3
# Uso: python3 build.py  -> lee ../tigeroad.zip y escribe ../roms/tigeroad.zip  (necesita binutils-m68k-linux-gnu)
import subprocess,struct,zipfile,sys,os,tempfile,hashlib
H=os.path.dirname(os.path.abspath(__file__)); R=os.path.dirname(H)
SRC=os.environ.get('SRCZIP',R+'/tigeroad.zip'); DST=os.environ.get('DSTZIP',R+'/roms/tigeroad.zip')
BASE=0x34f84; END=0x36000; T=tempfile.mkdtemp()
def sh(*a): subprocess.run(a,check=True)
sh('m68k-linux-gnu-as','-m68000','--register-prefix-optional','-o',T+'/h.o',H+'/tr2p.s')
sh('m68k-linux-gnu-ld','-Ttext',hex(BASE),'--section-start=.lo=0xc0','-e','_start','-o',T+'/h.elf',T+'/h.o')
for sec,f in(('.text','h.bin'),('.lo','l.bin')): sh('m68k-linux-gnu-objcopy','-O','binary','-j',sec,T+'/h.elf',T+'/'+f)
S={l.split()[2]:int(l.split()[0],16) for l in subprocess.check_output(['m68k-linux-gnu-nm',T+'/h.elf'],text=True).splitlines()}
zi=zipfile.ZipFile(SRC)
o=bytearray(0x40000); o[0::2]=zi.read('tre_02.6j'); o[1::2]=zi.read('tre_04.6k'); o=bytes(o)
assert hashlib.sha1(o[0::2]).hexdigest()=='f71cceca92ed7d2211f508df9ddfa97e0dd28d11','ROM distinta de la esperada'
p=bytearray(o); c=open(T+'/h.bin','rb').read()
if len(c)>END-BASE: sys.exit('NO CABE: %d de %d'%(len(c),END-BASE))
assert all(b==0xff for b in p[BASE:END])
p[BASE:BASE+len(c)]=c
lo=open(T+'/l.bin','rb').read(); assert 0xc0+len(lo)<=0x400 and all(x==0xff for x in p[0xc0:0x400]),len(lo)
p[0xc0:0xc0+len(lo)]=lo
used=[]
def patch(a,old,new):
    old=bytes.fromhex(old.replace(' ','')); assert o[a:a+len(old)]==old,(hex(a),o[a:a+len(old)].hex())
    assert len(new)==len(old),(hex(a),len(new),len(old)); assert all(a+len(old)<=x or a>=y for x,y in used),hex(a)
    used.append((a,a+len(old))); p[a:a+len(old)]=new
A=lambda s:struct.pack('>I',S[s]); NOP=b'\x4e\x71'
def call(a,old,s,j=0):
    l=len(bytes.fromhex(old.replace(' ',''))); patch(a,old,(b'\x4e\xf9' if j else b'\x4e\xb9')+A(s)+NOP*((l-6)//2))
def bsr(a,old,s):
    d=S[s]-(a+2); assert -32768<=d<32768,hex(a); patch(a,old,b'\x61\x00'+struct.pack('>h',d))
call(0x2a548,'3b7c00140002','h_start'); call(0x2b536,'4eb83a0e303c2006','h_init')
call(0x2c03e,'1b4000966626','h_life'); call(0x2c0e6,o[0x2c0e6:0x2c0ee].hex(),'h_c8')
call(0x2c2cc,'3b7c000c0006','h_cont'); call(0x2c26a,'3b7c00040000','h_end'); call(0x2bd2c,'4eb84cce4eb83cb8','h_tover')
call(0x2bd00,'4eb82d166100'+'%04x'%(0x2c33c-0x2bd06),'h_play'); call(0x2beec,'4eb82d166100'+'%04x'%(0x2c33c-0x2bef2),'h_play')
call(0x84ee,'302e000a906d2c5a','h_cly',1); call(0x850c,'7000302e0006906d2c56','h_clx',1)
call(0x9f72,'7000302e0006906d2c56','h_clb',1); call(0xaefe,'4a2e00346644','h_edge',1)
call(0x2d16,'1b6d002a002b','h_in'); call(0x2db6,'49ed011c322d0018','h_enq'); call(0x1d5e,'302800106104','h_score')
call(0x30ca8,'4eb8375251c80020','h_hit')
call(0x2cb6a,'3b7c005a0010','h_tr1'); call(0xa65a,'062d001000b3','h_tr2'); call(0xa66c,'1b7c000c00b7','h_tr3')
call(0x1c60,'4a2d011967000050','h_hud0'); call(0xb64,'207c00fec702','h_liv',1)
call(0x1e5c,'303c00174eb80dc4','h_1e5c',1); call(0x1ea2,'70003600343c0081','h_1ea2',1)
call(0x1e88,'303c00184eb80dc4','h_1e88',1); call(0x1f2a,'70003600343c0281','h_1f2a',1); call(0x1f72,'207c00fec14860e8','h_1f72',1)
call(0xc1a,'610000c4303c001c','h_bon0'); call(0xc4e,'61000090303c001c','h_bon0')
call(0xc46,'610011204ef82bbc','h_bon1',1); call(0xc7a,'610010ec4ef82bbc','h_bon1',1)
for a,x in((0x18766,'42'),(0x1878a,'1e'),(0x187b0,'f8'),(0x187e2,'c6')): call(a,'532e002466'+x,'h_gig')
call(0x34702,'4a2d008c6622','h_blink')
bsr(0x31fd2,'6100003a','h_pl'); bsr(0x31fba,'610000a8','h_wp'); bsr(0x31fe6,'610000be','h_sh'); bsr(0x31fea,'6100013a','h_fin')
# monedero abierto durante la partida (el original lo bloquea): $5138 -> $5146
patch(0x2b518,'4eb85138',bytes.fromhex('4eb85146')); patch(0x2c254,'4ef85138',bytes.fromhex('4ef85146')); patch(0x2c2d8,'4ef85138',bytes.fromhex('4ef85146'))
patch(0x68,'0000517c',A('h_vbl'))
# El set tigeroad salta el test de ROM ($58C: jmp $752): no hay sumas que recalcular.
assert o[0x58c:0x590].hex()=='4ef80752'
os.makedirs(os.path.dirname(DST),exist_ok=True)
zo=zipfile.ZipFile(DST,'w',zipfile.ZIP_DEFLATED); new={'tre_02.6j':p[0::2],'tre_04.6k':p[1::2]}
for i in zi.infolist():
    if '/' in i.filename: continue
    zo.writestr(zipfile.ZipInfo(i.filename,(1988,1,1,0,0,0)),bytes(new.get(i.filename,zi.read(i.filename))),zipfile.ZIP_DEFLATED)
zo.close()
open(H+'/simbolos.txt','w').write('\n'.join('%06x %s'%(v,k) for k,v in sorted(S.items(),key=lambda x:x[1])))
print('codigo %d + %d bytes, libres %d + %d, ganchos %d'%(len(c),len(lo),END-BASE-len(c),0x340-len(lo),len(used)))
for n in new: print(n,hashlib.sha1(bytes(new[n])).hexdigest())
