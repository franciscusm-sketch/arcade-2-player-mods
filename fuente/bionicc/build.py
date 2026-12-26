#!/usr/bin/env python3
# Uso: python3 build.py  -> lee ../bionicc.zip (original) y escribe ../roms/bionicc.zip  (necesita binutils-m68k-linux-gnu)
import subprocess,struct,zipfile,sys,os,tempfile,hashlib
H=os.path.dirname(os.path.abspath(__file__)); R=os.path.dirname(H)
SRC=R+'/bionicc.zip'; DST=R+'/roms/bionicc.zip'
if len(sys.argv)>2: SRC,DST=sys.argv[1:3]
BASE=0x2bbe0; END=0x2ff00; T=tempfile.mkdtemp()
def sh(*a): subprocess.run(a,check=True)
sh('m68k-linux-gnu-as','-m68000','--register-prefix-optional','-o',T+'/h.o',H+'/bc2p.s')
sh('m68k-linux-gnu-ld','-Ttext',hex(BASE),'--section-start=.lo=0xc0','-e','_start','-o',T+'/h.elf',T+'/h.o')
for sec,f in(('.text','h.bin'),('.lo','l.bin')): sh('m68k-linux-gnu-objcopy','-O','binary','-j',sec,T+'/h.elf',T+'/'+f)
S={l.split()[2]:int(l.split()[0],16) for l in subprocess.check_output(['m68k-linux-gnu-nm',T+'/h.elf'],text=True).splitlines()}
zi=zipfile.ZipFile(SRC); rd=zi.read
o=bytearray(0x40000)
o[0:0x20000:2]=rd('tse_02.1a'); o[1:0x20000:2]=rd('tse_04.1b'); o[0x20000::2]=rd('tse_03.2a'); o[0x20001::2]=rd('tse_05.2b'); o=bytes(o)
assert hashlib.sha1(rd('tse_02.1a')).hexdigest()=='77b6a2d4337bf350239abb50013d030d7c5c8640','ROM distinta de la esperada'
p=bytearray(o); c=open(T+'/h.bin','rb').read()
if len(c)>END-BASE: sys.exit('NO CABE: %d de %d'%(len(c),END-BASE))
assert all(b==0xff for b in p[BASE:END]); p[BASE:BASE+len(c)]=c
lo=open(T+'/l.bin','rb').read(); assert 0xc0+len(lo)<=0x400 and all(x==0xff for x in p[0xc0:0x400])
p[0xc0:0xc0+len(lo)]=lo
used=[]; NOP=b'\x4e\x71'
def patch(a,old,new):
    old=bytes.fromhex(old.replace(' ','')); assert o[a:a+len(old)]==old,(hex(a),o[a:a+len(old)].hex())
    assert len(new)==len(old),(hex(a),len(new),len(old)); assert all(a+len(old)<=x or a>=y for x,y in used),hex(a)
    used.append((a,a+len(old))); p[a:a+len(old)]=new
A=lambda s:struct.pack('>I',S[s])
def call(a,old,s,j=0):                       # jsr/jmp abs.l
    l=len(bytes.fromhex(old.replace(' ',''))); patch(a,old,(b'\x4e\xf9' if j else b'\x4e\xb9')+A(s)+NOP*((l-6)//2))
def cw(a,old,s): patch(a,old,b'\x4e\xb8'+struct.pack('>H',S['t_'+s]))   # jsr abs.w al trampolin
def ptr(a,old,s): patch(a,'%08x'%old,A(s))
cw(0x4e86,'1b400567','h_start'); cw(0x8544,'%04x%04x'%(0x6100,0x89e8-0x8546),'h_init'); cw(0x864a,'4a38c56a','h_in')
ptr(0x8ffa-0,0x126c0,'h_play') if o[0x8ffa:0x8ffe]==bytes.fromhex('000126c0') else sys.exit('8ff8')
ptr(0x8612,0xa626,'h_col')
call(0x127ae,'117c00060002','h_off'); call(0x12db0,'1028001743ed057e','h_dead')
call(0x227a,'2b7c040000000642','h_tim1'); call(0x237e,'2b7c040000000642','h_tim1'); cw(0x2226,'4a2d0640','h_any'); cw(0x2350,'4a2d0640','h_any')
cw(0x842a,'536d0550','h_ct1'); cw(0x848a,'4eb82600','h_ct2')
call(0x8636,o[0x8636:0x863e].hex(),'h_exit'); assert o[0x863a:0x863e].hex()=='303c0040'
cw(0x27be,'%04x%04x'%(0x6100,0x27e2-0x27c0),'h_scdr')
cw(0x8ff2,'11c0c8e0','h_act'); call(0x912e,'41ed08e04a280000','h_cam'); cw(0x9352,'4a2d0567','h_cam2'); call(0x904c,'31e80008c548','h_cam3')
cw(0x12968,'43ed06e0','h_fire')
for a in(0xa728,0xa9f4,0xacb6,0xae80,0xb06c,0xb20a,0xb57c,0xb758,0xb884,0xba08,0xbbe6,0xbd00):
    call(a,'4cdf00204cdf0010','h_own')
call(0xbe66,'137c00010035','h_catch'); call(0x20ba,'49ed05c03e2d0540','h_q'); call(0x57b2,'6104600000ae','h_add',1)
patch(0x60b4,'303c060b4ef820ba',b'\x4e\xf9'+A('h_fin')+NOP)
cw(0x5d40,'%04x%04x'%(0x6100,(0x57ac-0x5d42)&0xffff),'h_bon')
call(0x5952,'488041f00000','h_liv'); ptr(0x4ff4+36,0x59d0,'h_ic9')
patch(0x85a4,'4a2d0568',bytes.fromhex('42004e71'))          # el rotulo de arriba siempre es PLAYER 1
call(0x2962e,'4a2d0568660a','h_rec')
patch(0x2978e,'43f8c562',bytes.fromhex('22680010')); patch(0x29804,'43f8c562',bytes.fromhex('22680010'))   # cada uno firma con su mando
ptr(0x19c92,0x19cee,'n_19cee'); ptr(0x19c92+4,0x1f990,'n_1f990'); ptr(0x19c92+80,0x2782a,'n_2782a'); ptr(0x19c92+24,0x1752a,'b_1752a')
ptr(0x19f4e+8,0x1b1ac,'n_1b1ac'); ptr(0x17852+16,0x26560,'n_26560'); ptr(0x17852+24,0x28236,'n_28236')
call(0x25d04,'4a2d064067000020','h_25d04'); call(0x20886,'43ed06404a290000','h_20886')
ptr(0x20e72,0x20eb0,'h_plat'); ptr(0x20e96,0x20eb0,'h_plat')
call(0x22b32,'4a2d06406718302d0648','h_22b32'); patch(0x230ec,'63000006',bytes.fromhex('62000006')); patch(0x23616,'63000006',bytes.fromhex('62000006'))  # erratas del original
call(0x22428,'1b7c00010999','h_999'); call(0x2244e,'1b6800060675','h_675')
call(0x1e0e6,'47ed06404a28002c','h_1e0e6'); call(0x1ef5e,'47ed06407000','h_1ef5e'); call(0x17952,'47ed0640314b0020','h_17952'); call(0x19fb8,'4228002c47ed0640','h_19fb8')
call(0x27c4a,'43ed06e0323c0003','h_27c4a'); call(0x1f25a,'43ed064045ed0960','h_1f25a')
call(0x16cae,'302d064890680008','h_16cae'); call(0x16cc0,'302d064c9068000c','h_16cc0')
patch(0x14e9a,o[0x14e9a:0x14e9e].hex(),NOP*2); patch(0x14ea4,o[0x14ea4:0x14ea8].hex(),NOP*2)       # el brazo no engancha ni mata al companero
if len(sys.argv)<=3:                         # sumas del arranque ($2FFF0-$2FFF6)
    for k in range(4):
        n=0xfff0 if k==2 else 0x10000; struct.pack_into('>H',p,0x2fff0+2*k,sum(p[k*0x10000:k*0x10000+n])&0xffff)
        assert struct.unpack_from('>H',o,0x2fff0+2*k)[0]==sum(o[k*0x10000:k*0x10000+n])&0xffff
new={'tse_02.1a':p[0:0x20000:2],'tse_04.1b':p[1:0x20000:2],'tse_03.2a':p[0x20000::2],'tse_05.2b':p[0x20001::2]}
os.makedirs(os.path.dirname(DST),exist_ok=True); zo=zipfile.ZipFile(DST,'w',zipfile.ZIP_DEFLATED)
for i in zi.infolist():
    if '/' in i.filename: continue
    zo.writestr(zipfile.ZipInfo(i.filename,(1988,1,1,0,0,0)),bytes(new.get(i.filename,rd(i.filename))),zipfile.ZIP_DEFLATED)
zo.close()
open(H+'/simbolos.txt','w').write('\n'.join('%06x %s'%(v,k) for k,v in sorted(S.items(),key=lambda x:x[1]))+'\n')
print('codigo %d + %d bytes, libres %d, ganchos %d'%(len(c),len(lo),END-BASE-len(c),len(used)))
for n in new: print(n,hashlib.sha1(bytes(new[n])).hexdigest())
