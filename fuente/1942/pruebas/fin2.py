from bench import *
import random
# salta a la ultima fase para ver el final a dos
e=start();ims=[]
for a in range(1000):e.keys('b1' if a//5&1 else '','b1' if a//5&1 else '');e.m[0xe0a5]|=4;e.m[S['XS5']]|=4;e.run(1)
e.m[0xe103]=0x1f;e.m[0xe102]=0x3e;e.m[0xe04b]=5;e.m[0xe053]=3
n=0
for a in range(30000):
    m=e.m
    if m[0xe000]&0x80 and m[0xe099]==0:m[0xe0a5]|=4;m[S['XS5']]|=4
    e.keys('b1' if a//5&1 else '','b1' if a//5&1 else '');e.run(1)
    if e.r8(0xe103)==0x20:
        n+=1
        if n%190==0:ims.append(e.img())
        if len(ims)==27:break
sheet(ims,'/tmp/a.png',9);print(a,e.r8(0xe103),len(ims))
