import sys,json,os
RAIZ=os.path.dirname(os.path.abspath(__file__))+'/..';sys.path.insert(0,RAIZ+'/tools')
from emu import *
S=json.load(open(RAIZ+'/simbolos.json')) if os.path.exists(RAIZ+'/simbolos.json') else {}
HACK=romload(RAIZ+'/out/1942')
def pal2():
    import emu
    sp=open(RAIZ+'/out/1942/sb-8.k3','rb').read();emu.PAL[1280:1536]=emu._c[np.array([0x40|v for v in sp])]
pal2()
def start(two=True,hack=True):
    e=Emu(HACK if hack else None);e.run(120)
    e.tap('coin1');e.run(20)
    if two:e.tap('coin1');e.run(20)
    e.tap('start2' if two else 'start1');return e
