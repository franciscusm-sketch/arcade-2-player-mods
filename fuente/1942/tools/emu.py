import ctypes as C,os,sys
import numpy as np
H=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,H)
O=os.environ.get('ORIG42',H+'/../roms/1942')
L=C.CDLL(H+'/core.so')
class Log(C.Structure): _fields_=[('pc',C.c_uint16),('addr',C.c_uint16),('val',C.c_uint8),('rw',C.c_uint8),('bank',C.c_uint8),('pad',C.c_uint8),('tag',C.c_uint16),('frame',C.c_uint32)]
for f in 'mem in wf bp rom romrd scr'.split(): getattr(L,'emu_'+f).restype=C.POINTER(C.c_uint8)
L.emu_prof.restype=C.POINTER(C.c_uint64);L.emu_log.restype=L.emu_snd.restype=C.POINTER(Log);L.emu_run.restype=C.c_long;L.emu_run.argtypes=[C.c_int,C.c_long]
rd=lambda n:open(O+'/'+n,'rb').read()
def romload(d):
    r=lambda n:open(d+'/'+n,'rb').read()
    return b''.join([r('srb-03.m3'),r('srb-04.m4'),b'\xff'*0x8000,r('srb-05.m5'),r('srb-06.m6'),b'\xff'*0x2000,r('srb-07.m7'),b'\xff'*0x4000])
_p=[rd('sb-5.e8'),rd('sb-6.e9'),rd('sb-7.e10')]
_c=np.array([[(x[i]&15)*17 for x in _p] for i in range(256)],np.uint8)
_ch,_ti,_sp=rd('sb-0.f1'),rd('sb-4.d6'),rd('sb-8.k3')
PAL=_c[np.array([0x80|v for v in _ch]+[b|v for b in(0,16,32,48) for v in _ti]+[0x40|v for v in _sp])]
L.emu_gfx(rd('sr-02.f2'),b''.join(rd('sr-%02d.a%d'%(i,i-7)) for i in range(8,14)),b''.join(rd(n) for n in('sr-14.l1','sr-15.l2','sr-16.n1','sr-17.n2')))
BIT=dict(right=1,left=2,down=4,up=8,b1=16,b2=32)
SYS=dict(start1=1,start2=2,coin2=0x40,coin1=0x80)
class Emu:
    """Una sola maquina por proceso."""
    def __init__(s,rom=None):
        s.rom=rom or romload(O);L.emu_init(s.rom,rd('sb-1.k6'))
        s.m=np.ctypeslib.as_array(L.emu_mem(),(65536,));s.inp=np.ctypeslib.as_array(L.emu_in(),(8,))
        s.wf=np.ctypeslib.as_array(L.emu_wf(),(65536,));s.bp=np.ctypeslib.as_array(L.emu_bp(),(65536,));s.wf[:]=0;s.bp[:]=0
        s.prof=np.ctypeslib.as_array(L.emu_prof(),(0x20000,));s.scr=np.ctypeslib.as_array(L.emu_scr(),(2,))
    def run(s,n=1,until=(),maxcyc=0):
        for a in until:s.bp[a]=1
        r=L.emu_run(n,maxcyc)
        for a in until:s.bp[a]=0
        return r
    def r8(s,a):return int(s.m[a])
    def r16(s,a):return int(s.m[a])|int(s.m[a+1])<<8
    def w8(s,a,v):s.m[a]=v&255
    def w16(s,a,v):s.m[a]=v&255;s.m[a+1]=v>>8&255
    def keys(s,p1='',p2='',sy=''):
        s.inp[1]=0xff&~sum(BIT[k] for k in p1.split());s.inp[2]=0xff&~sum(BIT[k] for k in p2.split());s.inp[0]=0xff&~sum(SYS[k] for k in sy.split())
    def tap(s,sy,n=6,gap=6):s.keys(sy=sy);s.run(n);s.keys();s.run(gap)
    def save(s):b=C.create_string_buffer(L.emu_size());L.emu_save(b);return b.raw
    def load(s,b):L.emu_load(b)
    def watch(s,lo,hi,f=3):s.wf[lo:hi]=f
    def log(s,clear=True):
        r=[(e.pc,e.addr,e.val,'rw'[e.rw],e.tag,e.frame,e.bank) for e in L.emu_log()[:L.emu_nlog()]]
        if clear:L.emu_clearlog()
        return r
    def snd(s,clear=True):
        r=[(e.frame,e.val,e.pc) for e in L.emu_snd()[:L.emu_nsnd()]]
        if clear:L.emu_clearsnd()
        return r
    def regs(s):
        o=(C.c_uint16*10)();L.emu_regs(o);return dict(zip('pc sp a bc de hl ix iy iff f'.split(),o))
    def setreg(s,k,v):L.emu_setreg('pc sp a bc de hl ix iy iff'.split().index(k),v)
    def trace(s,n=40):
        o=(C.c_uint32*4096)();k=L.emu_trace(o);return list(o[:k])[-n:]
    def romw(s):return L.emu_romw(),L.emu_romwpc()
    @property
    def frame(s):return L.emu_frame()
    def img(s,layers=7):
        from PIL import Image
        b=C.create_string_buffer(131072);L.emu_draw(b,layers)
        a=PAL[np.frombuffer(b.raw,np.uint16).reshape(256,256)][16:240]
        return Image.fromarray(np.rot90(a).copy())   # ROT270
    def shot(s,fn,k=2,layers=7):
        i=s.img(layers);i.resize((i.width*k,i.height*k),0).save(fn)
def sheet(ims,fn,cols=5,k=1):
    from PIL import Image
    w,h=ims[0].size;r=(len(ims)+cols-1)//cols
    o=Image.new('RGB',(cols*(w+4),r*(h+4)),(80,80,80))
    for i,m in enumerate(ims):o.paste(m,((i%cols)*(w+4),(i//cols)*(h+4)))
    if k!=1:o=o.resize((int(o.width*k),int(o.height*k)))
    o.save(fn)
