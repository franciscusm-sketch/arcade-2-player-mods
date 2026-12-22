import os,sys,numpy as np
from concurrent.futures import ThreadPoolExecutor
from run import run
def one(st,seed,inv,n):
    o=[]
    for k,rom in enumerate(('/home/claude/hh/roms','/home/claude/hh/h2')):
        f='/tmp/reg_%d_%d_%d'%(st,seed,k); r=run('/home/claude/hh/work/reg.lua',rom=rom,env=dict(OUT=f,ST=str(st),SEED=str(seed),N=str(n),**({'INV':'1'} if inv else {})))
        if 'ERR' in r: return r
        o.append(np.fromfile(f,dtype=np.uint8).reshape(-1,0x3800)); os.unlink(f)
    # se casan por tramo cargado y contador de logica (la carga dura distinto)
    def keys(a):
        f=a[:,0xf4].astype(int)|(a[:,0xf5].astype(int)<<8); seg=np.cumsum(np.r_[0,(np.diff(f)>0)]); k=seg*65536+(65535-f); k[a[:,0xf0]!=4]=-1; return k
    ka,kb=map(keys,o); _,ia,ib=np.intersect1d(ka,kb,return_indices=True); g=ka[ia]>=0; o=[o[0][ia[g]],o[1][ib[g]]]
    m=len(o[0]); d=(o[0]!=o[1])
    d[:,0x18:0x20]=False; d[:,0x2d26:0x3070]=False  # restos tras el final de la lista de solidos
    for q in (0x28,0x06,0x07,0x08,0x09,0x0a,0x0b,0xc,0xe): d[:,q]=False
    d[:,0x88:0xb4]=False   # carga de columnas del fondo (bucle principal: depende de los ciclos)
    d[:,0x28]=False                 # parpadeo del contador de monedas (va con el VBLANK)
    d[:,0x33d0:0x3400]=False
    if not d.any(): return 'OK %x seed %d %d fot'%(st,seed,m)
    fr=np.argmax(d.any(axis=1)); a=np.nonzero(d[fr])[0]
    if os.getenv('DET'):
        for x in a[:24]: print(hex(x),hex(o[0][fr][x]),hex(o[1][fr][x]))
        print('f4',hex(o[0][fr][0xf4]+256*o[0][fr][0xf5]))
    # diferencias que se curan solas (tarea del bucle principal a medias)?
    nf=np.nonzero(d.any(axis=1))[0]
    return 'FALLO %x seed %d fot %d (%d fotogramas distintos de %d) dirs %s'%(st,seed,fr,len(nf),m,[hex(x) for x in a[:14]])
if __name__=='__main__':
    n=int(sys.argv[1]); J=[(s,sd,i,n) for s in eval(sys.argv[2]) for sd,i in ((1,0),(2,1))]
    with ThreadPoolExecutor(2) as ex:
        for r in ex.map(lambda a:one(*a),J): print(r)
