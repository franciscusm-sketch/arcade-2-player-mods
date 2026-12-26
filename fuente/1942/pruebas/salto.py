from bench import *
e=start();res=[];
def go(n):
    for i in range(n):
        if e.m[0xe000]&0x80:e.m[0xe0a5]|=4;e.m[S['XS5']]|=4
        f='b1' if i//5&1 else '';e.keys(f,f);e.run(1)
go(1100)
for k in range(32):
    f=e.r8(0xe103);e.m[0xe102]=0x3e;n=0
    while e.r8(0xe103)==f and n<6000:go(1);n+=1
    if e.r8(0xe103)==0x20:res.append((f,n,'final'));break
    m=0
    while not(e.r8(0xe102)>=2 and e.r8(0xe099)==0 and e.r8(0xe098)==0) and m<4000:go(1);m+=1
    res.append((f,n,m,e.r8(S['XSPST'])))
print(res)
e=start();go(1100);e.m[0xe103]=13;e.m[0xe102]=0x3e;go(4000);print(e.r8(0xe103),e.r8(0xe102))
for t in (6,14,30,21):
    e=start();go(1100);e.m[0xe103]=t;e.m[0xe102]=0x3e;go(3900);print('ir a fase',t+2,'->',e.r8(0xe103)+1,e.r8(0xe102))
