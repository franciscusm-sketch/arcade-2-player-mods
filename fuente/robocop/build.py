# Monta RoboCop a 2 jugadores con TU robocop.zip original (set robocop, World rev. 4).
# Uso: python3 build.py [robocop.zip original] [carpeta de salida]
#   por defecto lee ./robocop.zip (o ../robocop.zip) y escribe roms/robocop.zip junto al original.
# Necesita las binutils de 68000: en Linux o WSL, `sudo apt install binutils-m68k-linux-gnu`.
import subprocess,struct,zipfile,sys,os,tempfile
H=os.path.dirname(os.path.abspath(__file__)); R=os.path.dirname(H); BASE=0x3c400; T=tempfile.mkdtemp()
def sh(*a): subprocess.run(a,check=True)
sh('m68k-linux-gnu-as','-m68000','--register-prefix-optional','--warn','-o',T+'/h.o',H+'/robo2p.s')
sh('m68k-linux-gnu-ld','-Ttext',hex(BASE),'-e','_start','-o',T+'/h.elf',T+'/h.o')
sh('m68k-linux-gnu-objcopy','-O','binary',T+'/h.elf',T+'/h.bin')
S={l.split()[2]:int(l.split()[0],16) for l in subprocess.check_output(['m68k-linux-gnu-nm',T+'/h.elf'],text=True).splitlines()}
ORIG=sys.argv[1] if len(sys.argv)>1 else next((x for x in (os.path.join(os.getcwd(),'robocop.zip'),H+'/robocop.zip',R+'/robocop.zip') if os.path.exists(x)),None)
if not ORIG: sys.exit('No encuentro robocop.zip: pasalo como primer argumento')
SAL=sys.argv[2] if len(sys.argv)>2 else os.path.join(os.path.dirname(os.path.abspath(ORIG)),'roms')
zi=zipfile.ZipFile(ORIG)
def ent(a,b):
    x=bytearray(0x20000); x[0::2]=zi.read(a); x[1::2]=zi.read(b); return bytes(x)
o=ent('ep05-4.11c','ep01-4.11b')+ent('ep04-3','ep00-3'); p=bytearray(o); c=open(T+'/h.bin','rb').read()
assert all(b==0xff for b in p[BASE:BASE+len(c)]) and BASE+len(c)<=0x40000
p[BASE:BASE+len(c)]=c
n=0
def patch(a,old,new):
    global n; old=bytes.fromhex(old.replace(' ',''))
    assert o[a:a+len(old)]==old,(hex(a),o[a:a+len(old)].hex()); assert len(new)==len(old),(hex(a),len(new),len(old))
    p[a:a+len(old)]=new; n+=1
A=lambda s:struct.pack('>I',S[s]); NOP=b'\x4e\x71'
def call(a,old,s,j=0):
    l=len(bytes.fromhex(old.replace(' ',''))); patch(a,old,(b'\x4e\xf9' if j else b'\x4e\xb9')+A(s)+NOP*((l-6)//2))
def tab(i,old,s): patch(0x3f38+4*i,'%08x'%old,A(s))
tab(26,0x17b50,'h_player');tab(16,0x5a90,'h_box');tab(25,0x473c,'h_enem');tab(24,0x19e3e,'h_items')
tab(20,0x73a2,'h_bul');tab(27,0x19344,'h_plat');tab(9,0xc7e0,'h_auto');tab(2,0x93d6,'h_level');tab(19,0x10e58,'h_frame')
call(0x18b6,'08390007 0030c005','h_port',1)
def pcj(a,t): return '4eba%04x4e71'%((t-a-2)&0xffff)
call(0x1df2c,'4eb9000018a2','h_rdname')
call(0x191b6,'08f90000 00ffb234','h_dead')
call(0x18450,'4247 1039 00ff8fa9','h_clamp')
call(0x18772,'4279 00ff8f78','h_cam',1)
# llamada a la IA: jsr (a1) / tst.b (a0) / beq.w $4800
patch(0x47be,'4e91 4a10 6700 003c',b'\x4e\xb9'+A('h_ai')+b'\x67\x3a')
call(0x5b78,'2f08 1028 0012','h_5b78',1)
call(0x9a22,'08390001 00ffb3ca','h_ca2')
call(0x3964,pcj(0x3964,0x3a74),'h_stage'); call(0x398c,'41f9000372b8','h_pos')
call(0x3c0c,'13f9 00ffb242 00ffb219','h_end')
call(0x145a,'08f90002 00ff8000','h_start2'); call(0x146a,'08b90002 00ff8000','h_start1')
call(0x3758,pcj(0x3758,0x3ca2),'h_name'); call(0x37ee,pcj(0x37ee,0x3ca2),'h_name')
call(0x3e3c,'4a79 00ff8dc4','h_cont',1)
call(0x1f98,'1239 00ff8000','h_score',1)
call(0x2604,'1039 00ff8000','h_lab0'); call(0x2634,'1439 00ff8000','h_lab2')
call(0x12c3e,'08390000 00ff8000','h_pl',1)
call(0x1ff2,o[0x1ff2:0x1ffa].hex(),'h_pow',1); call(0x3634,'4eb90001a398','h_weap')
call(0x191d8,'3a1b 1039 00ffb3ca'.replace('3a1b','3a1d'),'h_col')
call(0x1816,'4a79 00ff8006','h_spr',1)
call(0x12e7e,'4279 00ffb4c2','h_binit'); call(0x12f42,pcj(0x12f42,0x1381c),'h_sight')
call(0x12f54,o[0x12f54:0x12f5c].hex(),'h_gun')
call(0x3bea,'4ebae154 4e75','h_rsc',1); call(0x3722,'4ebae61c 523900ffb21d','h_rsc2')
call(0x135ac,'d939 00ffb243','h_rew'); call(0x1360c,'4eb900001d40','h_rsc')
call(0x1114,pcj(0x1114,0x1310),'h_vbl')
patch(0x361a,o[0x361a:0x3624].hex(),b'\x4e\xb9'+A('h_rdmain')+b'\x4e\xba'+struct.pack('>H',0x3aea-0x3622))
call(0x35c8,'4ebae2d8 4ebaea88','h_rdbon'); call(0x3a06,'4ebae190 303c0047','h_rdy')
# ROM: mismos nombres y tamanos que el original
os.makedirs(SAL,exist_ok=True)
zo=zipfile.ZipFile(SAL+'/robocop.zip','w',zipfile.ZIP_DEFLATED)
new={'ep05-4.11c':p[0:0x20000:2],'ep01-4.11b':p[1:0x20000:2],'ep04-3':p[0x20000::2],'ep00-3':p[0x20001::2]}
for i in zi.infolist():
    if '/' in i.filename: continue
    zo.writestr(zipfile.ZipInfo(i.filename,(1988,1,1,0,0,0)),bytes(new.get(i.filename,zi.read(i.filename))),zipfile.ZIP_DEFLATED)
zo.close(); print('escrito',SAL+'/robocop.zip'); print('codigo %d bytes, libres %d, parches %d'%(len(c),0x40000-BASE-len(c),n))
