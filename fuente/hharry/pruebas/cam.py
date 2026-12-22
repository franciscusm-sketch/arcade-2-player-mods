import subprocess,sys,os
from concurrent.futures import ThreadPoolExecutor
roms=sys.argv[1:]; S=[0,1,2,3,0x100,0x101,0x102,0x103,0x104,0x105,0x200,0x201,0x202,0x300,0x301,0x302,0x303,0x304,0x400,0x401,0x402,0x500,0x501,0x502]
def go(a):
    r,s,m=a; e=dict(os.environ,STG=str(((s&255)<<8)|(s>>8)),MODO=str(m))
    if r=='orig': e['UNO']='1'; c=['python3','run.py','cam.lua']
    else: c=['python3','run.py','cam.lua',r]
    o=subprocess.run(c,env=e,capture_output=True,text=True).stdout
    l=[x for x in o.splitlines() if x.startswith(('CAM','LUAERR'))]; return a,(l or ['NADA'])[0]
J=[(r,s,m) for r in roms for m in eval(os.environ.get('MS','(1,2,3,4)')) for s in S if not (r=='orig' and m in(2,3))]
T={}
with ThreadPoolExecutor(2) as ex:
    for (r,s,m),l in ex.map(go,J):
        w=l.split()
        if len(w)<13: print(r,hex(s),m,l); continue
        t=T.setdefault((r,m),[0,0,0,[]]); x,y=int(w[10]),int(w[12]); t[0]+=int(w[8]);t[1]+=x;t[2]+=y
        t[3].append((x+y,hex(s),x,y))
for k,t in T.items(): print(k,'mov',t[0],'vuelcosX',t[1],'vuelcosY',t[2],'peores',[a[1:] for a in sorted(t[3],reverse=True)[:4]])
