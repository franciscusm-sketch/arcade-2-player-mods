import sys; sys.path.insert(0,'work')
from comp import *
lo,hi=int(sys.argv[2],16),int(sys.argv[3],16)
d=get(sys.argv[1])
if len(sys.argv)>4: print(len(d.owner),d.conflicts)
for a,i in sorted(d.code.items()):
    r=i.ref
    if isinstance(r,tuple): r=(0x5600 if sys.argv[1]=='1' else 0x1600)+r[1]
    if isinstance(r,int) and lo<=r<=hi: print('%04X %s %s'%(a,i.mn,i.ops),end=' | ')
print()
