#!/usr/bin/env python3
# Montador: ensambla hh2p.asm (nasm), comprueba los bytes originales, aplica los
# parches, recalcula las sumas del arranque y escribe las 4 ROM del programa.
#   python3 build.py <hharry.zip original o carpeta> <carpeta de salida>     (necesita nasm)
import subprocess,struct,sys,os,zlib,hashlib,zipfile
AQ=os.path.dirname(os.path.abspath(__file__))
OR,OUT=sys.argv[1],sys.argv[2]
F=[('gen=m81=_a-l0-v.ic68',0,0x40000,0xf463074c),('gen=m81=_a-h0-v.ic59',1,0x40000,0xc52802a5),
   ('gen=m81=_a-l1-0.ic67',0x60000,0x20000,0xbc6ac5f9),('gen=m81=_a-h1-0.ic58',0x60001,0x20000,0x3ae21335)]
r=bytearray(0x80000)
for n,a,l,crc in F:
    d=zipfile.ZipFile(OR).read(n) if OR.lower().endswith('.zip') else open(os.path.join(OR,n),'rb').read()
    assert zlib.crc32(d)==crc,'ROM original distinta: '+n
    r[a:(a&~1)+l:2]=d
org=bytes(r)
b=os.path.join(AQ,'hh2p.bin')
subprocess.check_call(['nasm','-f','bin','-w-all','-o',b,'-l',os.path.join(AQ,'hh2p.lst'),os.path.join(AQ,'hh2p.asm')])
bin_=open(b,'rb').read()
i=bin_.index(b'FIN ')+4
code,p=bin_[:i],bin_[i:]
while struct.unpack_from('<I',p,0)[0]!=0x244: p=p[1:]
BASE,FIN=0x3d9a0,0x40000
assert not any(org[BASE:FIN]),'hueco ocupado'
assert BASE+len(code)<=FIN,'no cabe'
r[BASE:BASE+len(code)]=code
usado=[(BASE,BASE+len(code))];n=0
while True:
    a=struct.unpack_from('<I',p,0)[0];p=p[4:]
    if a==0xffffffff: break
    o=bytes.fromhex(p[1:1+p[0]].decode());p=p[1+p[0]:]
    nb=p[1:1+p[0]];p=p[1+p[0]:]
    if o:
        assert org[a:a+len(o)]==o,'bytes originales distintos en %05x: %s'%(a,org[a:a+len(o)].hex())
        assert len(nb)==len(o),'longitud en %05x: %d/%d'%(a,len(nb),len(o))
    else: assert not any(org[a:a+len(nb)]),'zona no vacia %05x'%a
    for x,y in usado: assert a+len(nb)<=x or a>=y,'solape %05x'%a
    usado.append((a,a+len(nb)));r[a:a+len(nb)]=nb;n+=1
T=0x13ba2   # 1000:3BA2: cada suma lleva detras su complemento
CH=[(k,c,z) for k,c in enumerate((0,0x20000,0x60000)) for z in (0,1)]
S=lambda c,z:sum(r[c+z:c+0x20000:2])&0xffff
for k,c,z in CH: s=S(c,z);struct.pack_into('<HH',r,T+k*8+z*4,s,s^0xffff)
for k,c,z in CH: assert S(c,z)==struct.unpack_from('<H',r,T+k*8+z*4)[0],'suma'
os.makedirs(OUT,exist_ok=True)
for nm,a,l,crc in F:
    d=bytes(r[a:(a&~1)+l:2]);open(os.path.join(OUT,nm),'wb').write(d)
    print('%-24s crc %08x sha1 %s'%(nm,zlib.crc32(d),hashlib.sha1(d).hexdigest()))
print('%d parches; codigo %d bytes, libres %d'%(n,len(code),FIN-BASE-len(code)))
