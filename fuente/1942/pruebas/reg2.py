# regresion larga: invulnerable, recorre fases (turbo). Compara volcados completos y dice direcciones distintas
import sys
from bench import *
import random,pickle
h=int(sys.argv[1]);seed=int(sys.argv[2]);N=int(sys.argv[3])
e=Emu(HACK if h else None);L.emu_cpl(800);random.seed(seed);e.run(120);e.tap('coin1');e.run(20);e.tap('start1');out=[];pp=''
for a in range(N):
    if a%10==0:pp=' '.join(x for x in('left','right','up','down') if random.random()<.3)+(' b1' if a//10&1 else '')+(' b2' if random.random()<.03 else '')
    e.keys(p1=pp)
    if a%40000<36000:e.m[0xe0a5]|=4
    e.run(1)
    if a%50==0:out.append(bytes(e.m[0xcc00:0xcc80])+bytes(e.m[0xd000:0xdc00])+bytes(e.m[0xe000:0xe0b0])+bytes(e.m[0xe0e0:0xe180])+bytes(e.m[0xe260:0xe700])+bytes(e.m[0xe800:0xec60]))
pickle.dump((out,e.r8(0xe103),e.r8(0xe101)),open('/tmp/r2_%d_%d.pkl'%(h,seed),'wb'))
