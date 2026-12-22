import sys,re,os
from run import run
st,seed,fr=int(sys.argv[1],16),sys.argv[2],int(sys.argv[3])
src=open('solo2.lua').read().replace("   NV=(NV or 0)+1","   NW=(NW or 0)+1 if NW==%d then manager.machine.debugger:command('trace '..os.getenv('OUT')..'.tr,maincpu,noloop,{tracelog \"~%%04X %%04X %%04X %%04X %%04X %%04X\\n\",aw,bw,cw,dw,bp,ix}') elseif NW==%d then manager.machine.debugger:command('trace off') end\n   NV=(NV or 0)+1"%(fr,fr+1))
L=[]
for k,rom in enumerate(('roms','h2')):
    run(src,rom='/home/claude/hh/'+rom,env=dict(OUT='/tmp/v%d'%k,ST=str(st),SEED=seed,N=str(fr+30),TWO=str(k)),extra=['-debug','-debugger','none'])
    l=[];reg=''
    for x in open('/tmp/v%d.tr'%k):
        for part in re.finditer(r'~([0-9A-F ]+)|([0-9A-F]{5}): (.*)',x):
            if part[1]: reg=part[1].strip()
            else:
                a=int(part[2],16)
                if a<0x10000 and not 0x40<=a<=0x54 and not 0x2cf8<=a<=0x2d08: l.append((a,part[3].strip(),reg))
    L.append(l)
a0=int(sys.argv[4],16)
def seg(l):
    i=next(i for i,x in enumerate(l) if x[0]==a0 and (len(sys.argv)<6 or x[2].split()[4]==sys.argv[5])); return l[i:]
A,B=map(seg,L);skip={0x2f11}
i=j=0
while i<len(A) and j<len(B):
    if A[i][0]==B[j][0]: i+=1;j+=1;continue
    # rutinas reescritas: avanzar hasta reencontrarse
    f=None
    for d in range(1,400):
        for u in range(d+1):
            v=d-u
            if i+u+3<len(A) and j+v+3<len(B) and [A[i+u+q][0] for q in range(3)]==[B[j+v+q][0] for q in range(3)]: f=(u,v);break
        if f: break
    if f and (0x2cd0<=A[i][0]<0x3020 or 0x200<=A[i][0]<0x212 or 0x47a<=A[i][0]<0x483): i+=f[0];j+=f[1];continue
    for x in A[max(0,i-5):i+5]: print('A %05x %-30s %s'%x)
    for x in B[max(0,j-5):j+5]: print('B %05x %-30s %s'%x)
    break
print('---- 3118')
def sub(l,a,n): 
    i=next(i for i,x in enumerate(l) if x[0]==a); return l[i-3:i+n]
for nm,l in (('A',A),('B',B)):
    for x in sub(l,0x3118,12)+sub(l,0x318f,3)+sub(l,0x31cc,6)+sub(l,0x32ee,4): print(nm,'%05x %-28s %s'%x)
