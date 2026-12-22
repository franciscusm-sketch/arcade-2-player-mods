import sys,shutil,glob,os
from concurrent.futures import ThreadPoolExecutor
from run import run
SUB={0:7,1:8,2:7,3:7,4:7,5:9}
J=[(s,k) for s in range(6) for k in range(SUB[s])]
def f(a):
    s,k=a; sn='/tmp/ss_%d%d'%a
    r=run('stress.lua',rom='/home/claude/hh/h2',env=dict(STG=str(s|k<<8),SEED=str(3+k),N='2600',INVM='1',SN='1300'),snap=sn)
    return '\n'.join(l for l in r.split('\n') if 'fase' in l or 'ERR' in l or 'MALO' in l)
with ThreadPoolExecutor(2) as ex:
    for r in ex.map(f,J): print(r,flush=True)
from PIL import Image
im=[]
for s,k in J:
    for g in sorted(glob.glob('/tmp/ss_%d%d/*.png'%(s,k)))[:2]: im.append(Image.open(g).convert('RGB').resize((288,192)))
n=len(im)
for part in range(2):
    P=im[part*(n//2+n//2%2):][:n//2+n//2%2]
    o=Image.new('RGB',(288*8,192*((len(P)+7)//8)))
    for i,m in enumerate(P): o.paste(m,(i%8*288,i//8*192))
    o.save('subs%d.png'%part)
