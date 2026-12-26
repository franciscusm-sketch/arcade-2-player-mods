# por fotograma: paletas de sprites que usan los demás (no los Arthur), a dos, en las 7 fases
from lvstart import *
import random, collections
tot=0; free=collections.Counter(); anyfree=0; usage=collections.Counter()
for lv in range(7):
    random.seed(lv+10)
    g=lvstart(lv)
    rng={}
    g.cpu.hooks[0x5F52]=lambda c: (g.bank==4) and rng.__setitem__('a',c.y)
    g.cpu.hooks[0x5F5C]=lambda c: (g.bank==4) and rng.__setitem__('b',c.y)
    g.cpu.hooks[0xF7AA]=lambda c: rng.__setitem__('e',c.y)
    for f in range(2000):
        g.w8(0xAD,60); g.w8(0x1D32,60); g.w8(0x60,3); g.w8(0x440,3)
        if f%15==0: p=random.choice([R,R|F1,R|F2,F1,L|F1,R])
        g.frames(1,p1=p,p2=p)
        if f%3==0 and 'e' in rng and 'a' in rng:
            used=set()
            for a in range(0x1E3C, rng['e'], 4):
                if rng['a']<=a<rng['e'] and False: pass
            # entradas de Arthur: desde a (inicio DRAWA) hasta e (fin de F7A7..), ambos Arthur
            for a in range(0x1E3C, 0x1E3C+0x200, 4):
                if rng['a']<=a<rng['e']: continue
                if g.r8(a+2) in (0xF8,0): continue
                used.add((g.r8(a+1)>>4)&3)
            tot+=1
            for q in range(4):
                if q not in used: free[q]+=1
                else: usage[q]+=1
            if len(used)<4: anyfree+=1
    print('nivel',lv,'hecho',flush=True)
print('fotogramas',tot,'con alguna paleta libre',anyfree)
for q in range(4): print('paleta',q,'libre en',free[q],'(%.0f%%)'%(100*free[q]/tot))
