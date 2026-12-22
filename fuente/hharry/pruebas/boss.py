import subprocess,sys,os,re
from concurrent.futures import ThreadPoolExecutor
def go(a):
    r,s,seed,d=a
    o=subprocess.run(['python3','run.py','boss.lua',r],env=dict(os.environ,STG=str(s),SEED=str(seed),D2=d),capture_output=True,text=True).stdout
    p=[re.findall(r'^P%d\s(.*)'%k,o,re.M) for k in(1,2)]; m=re.search(r'FIN\s(\d+)',o)
    if not p[0] or not p[1]: return a,'SIN DATOS '+str(len(o))
    f=[]
    pose=[]
    for q in p:
        h=[x for x in q[0].split() if '@' in x]
        n={c:sum(x.startswith(c+'@') for x in h) for c in('1e4b','1e5a','1e79','1df5','1dd8')}
        t=[int(x.split('@')[1]) for x in h if x.startswith('1e5a')]
        pose.append(t[0] if t else 9999); xs=re.findall(r'\[x(\S+) y(\S+?)\]',q[0]); f.append((n['1e79'],xs[-1] if xs else None))
    ok=m and abs(pose[0]-pose[1])<=2 and min(f[0][0],f[1][0])>150
    return a,('OK ' if ok else 'MAL')+' fin %s pose %s %s %s'%(m and m.group(1),pose,f,'forz' if 'FORZADO' in o else '')
J=[(r,s,k,d) for r in sys.argv[1:] for s in(0x600,0x701,0x602,0x603,0x604,0x805) for k,d in((7,'R'),(21,'L'),(5,'R'))]
with ThreadPoolExecutor(2) as ex:
    for a,l in ex.map(go,J): print(a[0][-2:],hex(a[1]),a[2],a[3],l,flush=True)
