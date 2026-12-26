#!/usr/bin/env python3
# Montador de R-Type a 2 jugadores.
#   python3 build.py <rtype.zip original o carpeta> <carpeta de salida>    (necesita nasm y capstone)
# 1) ensambla rt2p.asm  2) aplica los parches comprobando los bytes originales
# 3) copia el codigo del jugador (0040:1BCC-4FD1) al segmento 2935 para P2, cambiando sus
#    direcciones de RAM  4) recalcula la suma de arranque y escribe las 4 ROM del programa.
import subprocess,struct,sys,os,re,zlib,hashlib,zipfile
AQ=os.path.dirname(os.path.abspath(__file__)); OR,OUT=map(os.path.abspath,sys.argv[1:3])
F=[('rt_r-l0-b.3b',0,0xa1928df0),('rt_r-h0-b.1b',1,0x591c7754),('rt_r-l1-b.3c',0x20000,0x0df3573d),('rt_r-h1-b.1c',0x20001,0xa9d71eca)]
r=bytearray(0x40000)
for n,a,crc in F:
    d=zipfile.ZipFile(OR).read(n) if OR.lower().endswith('.zip') else open(os.path.join(OR,n),'rb').read()
    assert zlib.crc32(d)==crc,'ROM original distinta: '+n
    r[a:(a&~1)+0x20000:2]=d
org=bytes(r)
os.chdir(AQ)
if not os.path.exists('game.lst'):   # el listado sale de tu ROM; no se publica
    import tempfile
    t=os.path.join(tempfile.gettempdir(),'rtype_orig.bin'); open(t,'wb').write(org)
    subprocess.check_call([sys.executable,'rec2.py',t,'game.lst'])
subprocess.check_call(['nasm','-f','bin','-o','rt2p.bin','rt2p.asm'])
B=open('rt2p.bin','rb').read(); SY={}
for l in open('rt2p.map'):
    m=re.match(r'\s*([0-9A-F]+)\s+([0-9A-F]+)\s+(\S+)$',l)
    if m: SY[m[3]]=(int(m[1],16),int(m[2],16))
D,S2,E,LO,HI=0x3100,0x2935,0x1900,0x1bcc,0x4fd2
V=lambda s:SY[s][1] if s in SY else {'IM1':0x3710,'IM2':0x3711,'TG':0x3714}[s]   # vstart (columna virtual)
usado=[];np=0
def put(lin,new,old=None,libre=None):
    global np
    if old is not None:
        assert org[lin:lin+len(old)]==old,'originales distintos en %05x: %s'%(lin,org[lin:lin+len(old)].hex()); assert len(new)==len(old),'long %05x'%lin
    if libre is not None: assert set(org[lin:lin+len(new)])<={libre},'zona no libre %05x'%lin
    for x,y in usado: assert lin+len(new)<=x or lin>=y,'solape %05x'%lin
    usado.append((lin,lin+len(new))); r[lin:lin+len(new)]=new; np+=1
# trozos del binario
iC=0; lC=V('nEND')-0xfc56
j=B.find(bytes([0x9a])+struct.pack('<HH',V('H_PLAY'),S2),lC); lP=18 ; lP=V('PLAYE')-0x10fa; assert lP<=0x1125-0x10fa
iF=j+lP; lF=V('FUNDE')-0x5360; l2=V('FUN2E')-0x540e; l3=V('DECOE')-0x50ca
iL=len(B)-(V('LFIN')-HI); assert iF+lF+l2+l3==iL,(iF,lF,l2,iL)
put(0x400+0xfc56,B[:lC],libre=0xff); assert 0xfc56+lC<=0x10000
lP=V('PLAYE')-0x10fa; P1=B[j:j+lP]
put(0x400+0x10fa,P1,org[0x14fa:0x14fa+lP])
assert lF<=0x53cf-0x5360 and l2<=0x5481-0x540e
put(0x400+0x5360,B[iF:iF+lF],org[0x5760:0x5760+lF]); put(0x400+0x540e,B[iF+lF:iF+lF+l2],org[0x580e:0x580e+l2]); assert l3<=0x51ee-0x50ca; put(0x400+0x50ca,B[iF+lF+l2:iL],org[0x54ca:0x54ca+l3])
NC=S2*16+HI; code=B[iL:]; put(NC,code,libre=0xff); assert NC+len(code)<=0x30000,'no cabe'
# ---- parches del segmento 40
L=lambda a:0x400+a
def far(a,old,sym): o=bytes.fromhex(old); put(L(a),bytes([0x9a])+struct.pack('<HH',V(sym),S2)+b'\x90'*(len(o)-5),o)
def near(a,old,sym,op=0xe9): o=bytes.fromhex(old); put(L(a),bytes([op])+struct.pack('<H',(V(sym)-a-3)&0xffff)+b'\x90'*(len(o)-3),o)
def raw(a,old,new): put(L(a),bytes.fromhex(new),bytes.fromhex(old))
def rel(a,t): return struct.pack('<H',(t-a-3)&0xffff).hex()
far(0x23,'b90080a446e2fc','H_BOOT')
far(0x1bc,'f6061b2fff','H_IN'); raw(0x1c1,'7509','9090')
raw(0x629,'a0202f','b00090')                       # sin voltear nunca
far(0x251,'bd2000b92800','H_PRE'); near(0x263,'bd4005','nLOOP')
near(0x384,'a1da2e','n384'); near(0x3ec,'8b761a','n3ec')
far(0xe06,'c6061f2f00','H_ST1'); far(0xe51,'c6061f2f01','H_ST2')
far(0x1056,'c74600fa10','H_BEG'); far(0x1196,'c606c32f01','H_FC3')
far(0x11a5,'a1322ff606202fff7403a13a2f','H_LV2')
far(0x122b,'f606202fff','H_NEXT'); far(0x1299,'32c0a21f2f','H_TIT')
far(0x12a7,'c606c42fff','H_CONT'); far(0x1399,'a0062f2c01','H_CTN')
near(0x5914,'a12400','nGX',0xe8); near(0x591d,'a12800','nGY',0xe8)
far(0x5947,'b13ae8'+rel(0x5949,0x303),'H_ITEM'); far(0x595c,'fe063700a23c00','H_IT2'); far(0x58f4,'fe0481fe3600','H_IT3')
far(0xc185,'c7063e000000','H_NOF'); far(0xf130,'a120003d2720','H_CLR'); far(0xefdf,'c7070100fe04','H_END2')
far(0xec7b,'bb2000b93000','H_HUD'); far(0xe8bd,'8a1ecd2f32ff','H_SC')
far(0xf203,'bb0500b91000','H_TAL'); far(0x1609,'c746000f16','H_LBL'); near(0x4fd2,'1ebb00d0','nGAU'); near(0x51ee,'bb3221','n51ee')
for a in (0x8450,0x8d3f,0x9868,0x98f3,0x9e37,0x9eb1,0x9ee6,0x9f54,0xaf40,0xcfc1,0xd84d,0xd8ad,0xe645,0xe6e0): near(a,'e8'+rel(a,0xf485),'n485b',0xe8)
for a in (0x6e55,0x7463): near(a,'e8'+rel(a,0xf485),'n485b',0xe8)
for a,o,s in ((0xf485,'be5600','n485'),(0xf493,'be7600','n493'),(0xf49b,'be3601','n49b'),(0xf4aa,'bef600','n4aa'),(0xf4bf,'beb600','n4bf'),
              (0xf50c,'392eb400','n50c'),(0xf525,'beb600','n525'),(0xf548,'bed604','n548'),(0xf560,'be7601','n560')): near(a,o,s)
for a in (0x746f,0xc0f9,0xe651): near(a,'be7600e8'+rel(a+3,0xf578),'n76',0xe8)
for a in (0xf694,0xf6de,0xf763,0xf7e8,0xf7f5): near(a,'817e04b402','nQ',0xe8)
# enemigos: la posicion del jugador -> la del objetivo de ese objeto
sys.path.insert(0,AQ); import v30d; v30d.rom=org
ins=[]
for l in open(os.path.join(AQ,'game.lst')):
    m=re.match(r'0040:(\w{4})  (.*)',l)
    if m: ins.append((int(m[1],16),m[2]))
nt=0
for k,(a,t) in enumerate(ins):
    if a<0x5cb2 or a>=0xf000: continue
    m=re.search(r'\[(0x24|0x28)\]',t)
    if m and 'es:' not in t:
        n,_=v30d.one(L(a),a,org); o=org[L(a):L(a)+n]; c='XY'[m[1]=='0x28']
        near(a,o.hex(),{0xa1:'sM',0x3b06:'sC',0x2b06:'sS',0x0306:'sA',0x8b0e:'sK'}[o[0] if n==3 else o[0]<<8|o[1]]+c,0xe8); nt+=1
    if t=='mov bx, 0x20' and any('0x1d89' in u[1] or '0x11d89' in u[1] for u in ins[k+1:k+3]):
        near(a,'bb2000','sBX',0xe8); nt+=1
near(0xf66f,'bb2000','sBX',0xe8); nt+=1
# ---- parches de la nave, que valen para los dos (van tambien en la copia)
n0=len(usado)
far(0x2022,'c746002720','H_SPAWN')
far(0x2291,'32c9e8'+rel(0x2293,0x303),'H_DIE1'); far(0x22aa,'33c0a3ec2e','H_SCR')
far(0x22e7,'a1322ff606202fff7403a13a2f','H_LV')
far(0x2305,'c606c02fff','H_FRZ'); far(0x2333,'c606c02fff','H_FRZ')
far(0x2350,'e8'+rel(0x2350,0xf3ff)+'8a5e06','H_END'); far(0x2359,'ba0000e8'+rel(0x235c,0x5579),'H_FADE')
far(0x2ac2,'b9090051834604','H_2AB')
com=usado[n0:]
# ---- copia para P2
cp=bytearray(r[L(LO):L(HI)]); tapa=lambda a:any(x<=L(a)<y for x,y in com)
ext={0x303:'t303',0x3a6:'t3a6',0x3ec:'t3ec',0x51ee:'t51ee',0x523e:'t523e',0xede9:'tede9',0x672:'t672',0x689:'t689',0xf485:'tf485',0x4fd2:'t4fd2'}
imm={0x216d:D,0x2d32:D,0x2ef3:D,0x4cd3:D,0x4cf8:D,0x4d61:D,0x4d8e:D,0x24ac:E,0x24b7:E,0x2d08:E,0x2d16:E,0x2ec9:E,0x2ed7:E,
     0x1fc6:-0x3c0,0x1fcf:-0x3c0,0x21cb:-0x3c0,0x2315:-0x3c0,0x2878:-0x3c0,0x297c:-0x3c0,0x2a10:-0x3c0,0x2cf0:-0x3c0,0x2e82:-0x3c0,0x2eb1:-0x3c0,0x3043:-0x3c0}
esp={0x25d0:'s27cc',0x241b:'s30b6',0x4ef7:'s4eaf'}
nr=0;done=set()
for a,t in ins:
    if not LO<=a<HI or a in done: continue
    done.add(a)
    n,t=v30d.one(L(a),a,org)
    if tapa(a): continue
    o=bytearray(org[L(a):L(a)+n]); w=None
    k=re.match(r'(call|jmp|j\w+|loop) (0x[0-9a-f]+)$',t)
    if k:
        x=int(k[2],16)&0xffff
        if not LO<=x<HI:
            assert k[1]=='call' and x in ext,(hex(a),t); o[1:3]=struct.pack('<H',(V(ext[x])-a-3)&0xffff); w=1
    elif a in imm:
        v=struct.unpack('<H',o[-2:])[0]; o[-2:]=struct.pack('<H',(v+imm[a])&0xffff); w=1
    elif a in esp:
        assert t.startswith('mov dx'); o[-2:]=struct.pack('<H',V(esp[a])); w=1
    else:
        m=re.search(r'\[([^\]]*)\]',t)
        if m and 'es:' not in t:
            q=re.search(r'(?:^|\+ )(0x[0-9a-f]+|\d+)$',m[1])
            if q:
                v=int(q[1],0); base=re.sub(r'(\+ )?(0x[0-9a-f]+|\d+)$','',m[1]).strip(); z=None
                if not base and 0x10<=v<0x520: z=v+D
                elif 0x1d40<=v<0x1e00: z=v+E
                elif 0x2f21<=v<=0x2f26 or v==0x2f2e: z=v+0x800
                elif v==0x2fc3: z=0x3712
                elif v==0x2fc6: z=V('IM2')
                elif base and 'bp' not in base and v>=0x40: raise SystemExit('revisar %04x %s'%(a,t))
                if z is not None:
                    q=struct.pack('<H',v); assert o.count(q)>=1,(hex(a),t)
                    i=bytes(o).index(q,1); o[i:i+2]=struct.pack('<H',z); w=1
    if w: cp[a-LO:a-LO+n]=o; nr+=1
for a in (0x26c0,0x26de,0x26f7,0x2d40,0x2f01):
    assert v30d.one(L(a),a,org)[1].endswith('0x51ee') and org[L(a)-1]==0x56; cp[a-LO+1:a-LO+3]=struct.pack('<H',(V('tFOR')-a-3)&0xffff)
def solo2(a,old,new): # retoques solo en la copia
    o=bytes.fromhex(old); assert org[L(a):L(a)+len(o)]==o,hex(a); cp[a-LO:a-LO+len(o)]=bytes.fromhex(new)
for a in (0x2007,0x3ea7,0x4eec,0x4eff): solo2(a,'b002','b06c')     # paleta de P2
solo2(0x208c,'bee000','bec000'); solo2(0x2096,'be0001','bee000'); solo2(0x1f2d,'c746081001','c74608f000')
cp[0x1eb5-LO:0x1eb5-LO+3]=b'\xe9'+struct.pack('<H',V('tDEC')-0x1eb5-3)
put(S2*16+LO,bytes(cp),libre=0xff)
# ---- solo P1
near(0x1eb5,'e8b4ff','nDEC'); near(0x253a,'e8'+rel(0x253a,0xf485),'nPRIV',0xe8)
for a in (0x21ce,0x2274): raw(a,'f606c62fff','f606'+struct.pack('<H',V('IM1')).hex()+'ff')
put(0x1ef60,b''.join(struct.pack('<H',(2<<i)-1&0xffff) for i in range(16))+b''.join(struct.pack('<H',0xffff<<i&0xffff) for i in range(16))+b''.join(struct.pack('<H',3<<i&0xffff) for i in range(16)),libre=0xff)
# paleta de P2 (id 6C)
pal=org[0x3b000+2*48:0x3b000+3*48]; pal=[list(pal[i*3:i*3+3]) for i in range(16)]
PAL=open('paleta.py').read().split('# FORCE'); exec(PAL[0])
put(0x3b000+0x6c*48,bytes(sum(pal,[])),libre=0)
pf=org[0x3b000+0x56*48:0x3b000+0x57*48]; pf=[list(pf[i*3:i*3+3]) for i in range(16)]
exec(PAL[1])
put(0x3b000+0x6d*48,bytes(sum(pf,[])),libre=0)
s=(-(sum(r[:0x3fffe])))&0xffff; struct.pack_into('<H',r,0x3fffe,s)
os.makedirs(OUT,exist_ok=True)
for nm,a,crc in F:
    d=bytes(r[a:(a&~1)+0x20000:2]); open(os.path.join(OUT,nm),'wb').write(d); print('%-14s crc %08x sha1 %s'%(nm,zlib.crc32(d),hashlib.sha1(d).hexdigest()))
print('%d parches (%d de objetivo), %d instrucciones recolocadas; cerca %d/938, lejos %d bytes, libres %d'%(np,nt,nr,lC,len(code),0x30000-NC-len(code)))
