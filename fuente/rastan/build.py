# python3 build.py [salida.zip] : necesita binutils-m68k-linux-gnu. Lee ../rastan.zip y escribe ../roms/rastan.zip
import subprocess,struct,zipfile,sys,os,tempfile
H=os.path.dirname(os.path.abspath(__file__)); R=os.path.dirname(H); BASE=0x5e2e0; LIM=0x5ff9e; T=tempfile.mkdtemp()
SRC=os.environ.get('ORIG',R+'/rastan.zip'); OUT=sys.argv[1] if len(sys.argv)>1 else R+'/roms/rastan.zip'
# lo que es de cada jugador (desplazamiento sobre A5, bytes)
CTX=[(0x100,4),(0x10c,2),(0x11c,4),(0x132,2),(0x13a,2),(0x170,32),(0x242,12),(0x10be,4),(0x10ce,2),(0x10e8,4),(0x1108,0x2a),
 (0x11ac,14),(0x1244,8),(0x1254,4),(0x1262,0x18),(0x1296,0x52),(0x12f0,0x3c),(0x1332,0x20),(0x1364,0x14),(0x137a,2),(0x1384,2),
 (0x1388,10),(0x13b2,6),(0x13bc,0x10),(0x13ce,2),(0x13d2,4),(0x140c,8),(0x1418,4)]
LONG=[r for r in CTX if r[1]>=4]; WORD=[(a+n-2,2) for a,n in CTX if n%4]
REG='%d0-%d7/%a2-%a4/%a6'
def regs(n):
    r=['%%d%d'%i for i in range(8)]+['%a2','%a3','%a4','%a6']; return '/'.join(r[:n])
def gen(load):
    o=[];b=0;off={}
    for a,n in CTX:
        off[a]=b; q=n//4*4; p=0
        while p<q:
            k=min(12,(q-p)//4); g=regs(k)
            s,d=('%d(%%a1)'%(b+p),'0x%x(%%a5)'%(a+p)) if load else ('0x%x(%%a5)'%(a+p),'%d(%%a1)'%(b+p))
            o+= [' move.l %s,%s'%(s,d)] if k<3 and k==1 else [' movem.l %s,%s'%(s,g),' movem.l %s,%s'%(g,d)]
            p+=k*4
        if n%4:
            s,d=('%d(%%a1)'%(b+q),'0x%x(%%a5)'%(a+q)) if load else ('0x%x(%%a5)'%(a+q),'%d(%%a1)'%(b+q)); o.append(' move.w %s,%s'%(s,d))
        b+=n
    return o,b,off
s,n,off=gen(0); l,_,_=gen(1); assert n<=0x1f0,n
open(T+'/ctx.inc','w').write('\n'.join([' .equ CO_PX,%d'%off[0x10be],' .equ CO_PY,%d'%(off[0x10be]+2),'ctxsave:']+s+[' rts','ctxload:']+l+[' rts',''])) 
def sh(*a): subprocess.run(a,check=True)
sh('m68k-linux-gnu-as','-m68000','--register-prefix-optional','-I',T,'-o',T+'/h.o',H+'/rastan2p.s')
sh('m68k-linux-gnu-ld','-Ttext',hex(BASE),'-e','_start','-o',T+'/h.elf',T+'/h.o')
sh('m68k-linux-gnu-objcopy','-O','binary','-j','.text',T+'/h.elf',T+'/h.bin')
S={x.split()[2]:int(x.split()[0],16) for x in subprocess.check_output(['m68k-linux-gnu-nm',T+'/h.elf'],text=True).splitlines()}
zi=zipfile.ZipFile(SRC); N=['b04-38.19','b04-37.7','b04-40.20','b04-39.8','b04-42.21','b04-43-1.9']
import zlib
assert ['%08x'%zlib.crc32(zi.read(x)) for x in N]==['1c91dbb1','ecf20bdd','0930d4b3','d95ade5e','1857a7cb','ca4702ff'],'rastan.zip no es el original'
def il(a,b):
    x=bytearray(0x20000);x[0::2]=zi.read(a);x[1::2]=zi.read(b);return bytes(x)
o=il(*N[0:2])+il(*N[2:4])+il(*N[4:6]); p=bytearray(o); c=open(T+'/h.bin','rb').read()
assert BASE+len(c)<=LIM,len(c); assert all(b==0xff for b in p[BASE:BASE+len(c)])
p[BASE:BASE+len(c)]=c; used=set(); cnt=0
def patch(a,old,new):
    global cnt; old=bytes.fromhex(old.replace(' ',''))
    assert o[a:a+len(old)]==old,(hex(a),o[a:a+len(old)].hex()); assert len(new)==len(old),(hex(a),len(new),len(old))
    assert not used&set(range(a,a+len(old))); used.update(range(a,a+len(old))); p[a:a+len(old)]=new; cnt+=1
def call(a,old,s):
    l=len(bytes.fromhex(old.replace(' ',''))); patch(a,old,b'\x4e\xb9'+struct.pack('>I',S[s])+b'\x4e\x71'*((l-6)//2))
call(0x41f0e,'4eb9 0005 100a','h_frame'); call(0x51096,'4eb9 0005 5650','h_tail')
call(0x53896,'322d 10c0 0c41 0040','h_up'); call(0x53904,'322d 10c0 0c41 0070','h_dn')
call(0x53970,'322d 10be 0c41 00a0','h_rt'); call(0x539dc,'322d 10be 0c41 0050','h_lf')
call(0x45316,'4eb9 0005 01e2','h_init'); call(0x51992,'3b7c 0004 0002 426d 0004','h_dead')
for a in(0x5195a,0x5196e,0x51982): call(a,'4eb9 0003 a116','h_dsnd')
call(0x3a200,'536d 0100 6638','h_life')
call(0x3b17a,'3b7c 0003 0004','h_hsend'); call(0x3b240,'3b7c 0003 0004','h_hsend')
for a in (0x574b0,0x574c6,0x574dc,0x5752a,0x5756a,0x575aa): call(a,'4eb9 0005 a4de','h_fig')
call(0x3a338,'7017 6100 180c','h_ctxt'); call(0x3b412,'7021 6100 0732','h_name'); call(0x3a778,'1039 0039 0001','h_in'); call(0x3a522,'3b6d 0036 0100','h_cont')
call(0x3a92e,'426d 0028 7001','h_s1'); call(0x3a94c,'3b7c 0001 0028','h_s2'); call(0x3a464,'426d 0028 426d 002a','h_end')
patch(0x3a9b8,'4a6d 0028',b'\x4a\x6d\x01\x90'); patch(0x3b7a8,'4a6d 002a',b'\x4a\x6d\x01\x92')
call(0x3a7d2,'0c6d 0007 10e8','h_ex7'); call(0x3a83a,'0c6d 0010 10e8','h_ex10')
call(0x40b96,'4a2c 0000 67e2','h_obj'); call(0x42118,'4a2c 0000 67e2','h_obj')
call(0x44804,'197c 0010 003d','h_hit'); call(0x40c62,'0c6d 0001 1410','h_chain'); call(0x46aac,'4eb9 0003 b726','h_bpts')
call(0x5a0a6,'343c 0010 363c 00e8 207c 00d0 0048','h_bar1'); call(0x5a1ec,'207c 00d0 0048 d1fc 0000 0014','h_bar2')
call(0x54810,'227c 00d0 0000','h_star'); call(0x540ac,'227c 00d0 0000','h_star')
call(0x41f3a,'4eb9 0005 988c','h_flash2'); call(0x5988c,'0c6d 0000 136a','h_flash')
call(0x3ad4c,'323c 0008 41f9 00d0 0000','h_clr'); call(0x41f5e,'41ed 11b2 7012','h_draw')
# bucles de esconder sprites y de buscar el objeto n: lo mismo, mas rapido
for a in (0x41ebc,0x41ed0,0x41eee): patch(a,'3340 0002 5089 5342 66f6',b'\x4e\xb9'+struct.pack('>I',S['hidex'])+b'\x4e\x71'*2)
for a in (0x40b84,0x42106): patch(a+4,'4a40 670a d9fc 0000 0040 5340 66f6',bytes.fromhex('ed48d8c06008')+b'\x4e\x71'*4)
for a,nm in ((0x44a5c,'nx1'),(0x44b18,'nx2'),(0x44b92,'nx3')): patch(a,'d9fc 0000 0040',b'\x4e\xf9'+struct.pack('>I',S[nm]))
for a,old,nm in ((0x3c960,'6100 009e 4a45','sprA'),(0x3c9a6,'6100 0058 4a45','sprB')): patch(a,old,b'\x4e\xf9'+struct.pack('>I',S[nm]))
patch(0x3a07a,'027c f0ff',b'\x4e\x71'*2)  # el RTE ya abre las interrupciones: asi no se anidan si un fotograma se pasa
new={N[0]:p[0:0x20000:2],N[1]:p[1:0x20000:2],N[2]:p[0x20000:0x40000:2],N[3]:p[0x20001:0x40000:2],N[4]:p[0x40000::2],N[5]:p[0x40001::2]}
os.makedirs(os.path.dirname(os.path.abspath(OUT)),exist_ok=True); zo=zipfile.ZipFile(OUT,'w',zipfile.ZIP_DEFLATED)
for i in zi.infolist():
    if '/' in i.filename: continue
    zo.writestr(zipfile.ZipInfo(i.filename,(1987,1,1,0,0,0)),bytes(new.get(i.filename,zi.read(i.filename))),zipfile.ZIP_DEFLATED)
zo.close()
if os.environ.get('SYM'): open(os.environ['SYM'],'w').write('\n'.join('%x %s'%(v,k) for k,v in sorted(S.items(),key=lambda x:x[1])))
print('codigo %d bytes, libres %d, contexto %d, parches %d'%(len(c),LIM-BASE-len(c),n,cnt))
