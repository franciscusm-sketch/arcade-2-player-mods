#!/usr/bin/env python3
"""Monta Ghouls'n Ghosts 2J. uso: build.py <dir romset ghouls> <dir salida>"""
import sys,os,subprocess,struct,re
H=os.path.dirname(os.path.abspath(__file__)); T=os.environ.get('TMPDIR','/tmp')
R,O=sys.argv[1],sys.argv[2]
rd=lambda n:open(os.path.join(R,n),'rb').read()
N=[('dme_29.10h',0,0),('dme_30.10j',0,1),('dme_27.9h',0x40000,0),('dme_28.9j',0x40000,1)]
p=bytearray(0x80000)
for n,b,o in N: p[b+o:b+0x40000:2]=rd(n)
orig=bytes(p)
BASE=0x719e2+0x1e; END=0x7dff0          # hueco de $FF
assert set(orig[BASE:END])=={0xff}
as_=['m68k-linux-gnu-as','-m68000','--register-prefix-optional','-o',T+'/g.o',H+'/gng2p.s']
subprocess.check_call(as_)
subprocess.check_call(['m68k-linux-gnu-ld','-Ttext',hex(BASE),'-o',T+'/g.elf',T+'/g.o'],stderr=subprocess.DEVNULL)
subprocess.check_call(['m68k-linux-gnu-objcopy','-O','binary',T+'/g.elf',T+'/g.bin'])
sym={}
for l in subprocess.check_output(['m68k-linux-gnu-nm',T+'/g.elf'],text=True).split('\n'):
    f=l.split()
    if len(f)==3: sym[f[2]]=int(f[0],16)
c=open(T+'/g.bin','rb').read(); assert BASE+len(c)<=END
p[BASE:BASE+len(c)]=c
used=[]
def put(a,old,new):
    old=bytes.fromhex(old); assert orig[a:a+len(old)]==old,(hex(a),orig[a:a+len(old)].hex())
    assert len(new)<=len(old) and (len(old)-len(new))%2==0
    for u,v in used: assert a+len(old)<=u or a>=v,hex(a)
    used.append((a,a+len(old))); p[a:a+len(old)]=new+b'\x4e\x71'*((len(old)-len(new))//2)
jmp=lambda s:b'\x4e\xf9'+struct.pack('>I',sym[s] if isinstance(s,str) else s)
jsr=lambda s:b'\x4e\xb9'+struct.pack('>I',sym[s] if isinstance(s,str) else s)
exec(open(H+'/ganchos.py').read())
# el autotest suma los bytes de cada chip: se compensa con relleno libre para que no cambie
for b,lo,hi in ((0,0x3fe,TR+4),(0x40000,END-2,BASE+len(c)+16)):
    for o in (0,1):
        d=(sum(orig[b+o:b+0x40000:2])-sum(p[b+o:b+0x40000:2]))&0xffff
        d=(-d)&0xffff                       # hay que restar d
        a=lo+o
        while d:
            assert a>hi and p[a]==0xff
            q=min(d,255); p[a]=0xff-q; d-=q; a-=2
        assert (sum(orig[b+o:b+0x40000:2])-sum(p[b+o:b+0x40000:2]))&0xffff==0
os.makedirs(O,exist_ok=True)
for n in os.listdir(R):
    if os.path.isfile(os.path.join(R,n)): open(os.path.join(O,n),'wb').write(rd(n))
for n,b,o in N: open(os.path.join(O,n),'wb').write(bytes(p[b+o:b+0x40000:2]))
open(T+'/prog2.bin','wb').write(p)
open(T+'/sym.txt','w').write('\n'.join('%x %s'%(v,k) for k,v in sorted(sym.items(),key=lambda x:x[1])))
print('codigo %d bytes ($%x-$%x), libres %d, ganchos %d'%(len(c),BASE,BASE+len(c),END-BASE-len(c),len(used)))
