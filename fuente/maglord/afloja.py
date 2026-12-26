import subprocess,re
F=__import__('os').path.dirname(__import__('os').path.abspath(__file__))+'/ml2p.s'
for _ in range(20):
    r=subprocess.run(['m68k-linux-gnu-as','-m68000','--register-prefix-optional','-o','/tmp/x.o',F],capture_output=True,text=True)
    n=set(int(x) for x in re.findall(r':(\d+): Error: value -?\d+ out of range',r.stderr))
    if not n: print(r.stderr[:500]); break
    L=open(F).read().split('\n')
    for i in n: L[i-1]=L[i-1].replace('.s\t','\t',1)
    open(F,'w').write('\n'.join(L))
