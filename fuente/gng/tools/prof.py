"""Perfilador: ciclos por rutina (etiquetas del hack + rangos de rutinas originales)."""
from gx import *
import random, collections, bisect, sys
import re
def load_labels():
    """{banco: [(dir, etiqueta)]} a partir del listado (banco None = ROM fija)."""
    lab={None:[],1:[],2:[],3:[],4:[]}
    for ln in open(RAIZ+'/build/gng2p.lst', encoding='utf-8'):
        m=re.match(r'^(?:(\d):)?([0-9A-F]{4}) .{17} (\S+)', ln)
        if not m: continue
        raw=ln[23 if not m.group(1) else 25:]
        if raw[:1] in ' \t;*' : continue
        b=int(m.group(1)) if m.group(1) else None
        lab[b].append((int(m.group(2),16), raw.split()[0]))
    for b in lab: lab[b].sort()
    return lab
ORIG=[(0x90AB,'arthur'),(0x9C68,'armas'),(0xA0A6,'enem_loop'),(0x8C00,'colis_suelo'),(0xE2B4,'fijos'),(0xEF07,'colis_EF'),(0xF0FB,'F0FB'),(0xF3CE,'F3CE'),(0xF530,'F530'),(0xF6A2,'F6A2'),(0xF762,'F762'),(0xF796,'sprites'),(0xF841,'F841dibujo'),(0x8021,'camara'),(0x8158,'cam2')]
def run(g, n, f1, f2, label):
    lab=load_labels()
    acc=collections.Counter(); last=[None,0]
    def tr(c):
        pc=c.pc
        if last[0] is not None: acc[last[0]]+=c.cycles-last[1]
        last[0]=(pc, g.bank if 0x4000<=pc<0x6000 else None); last[1]=c.cycles
    g.cpu.trace=tr
    for i in range(n): g.frames(1,p1=f1(i),p2=f2(i))
    g.cpu.trace=None
    # agrupar: rutinas del hack por etiqueta (banco ignorado), resto por página de 256
    byname=collections.Counter()
    FREE={None:(0x77EC,0xFFF7),1:(0x4F00,0x5FFF),2:(0x48C0,0x5FFF),3:(0x5E02,0x5FEF),4:(0x5E37,0x5FFF)}
    for (pc,b),cy in acc.items():
        lo,hi=FREE.get(b,(1,0))
        if lo<=pc<=hi:
            L=lab[b]; i=bisect.bisect_right([a for a,_ in L],pc)-1
            nm='hack:'+(L[i][1] if i>=0 else '?')
        else: nm='%02X00'%(pc>>8)
        byname[nm]+=cy
    tot=sum(byname.values())
    print(label,'ciclos/fotograma', tot//n)
    for nm,cy in byname.most_common(28): print('  %-18s %6d'%(nm,cy//n))
if __name__=='__main__':
    random.seed(2)
    inp=[random.choice([R,R,R|F1,R|F2,F1,L,0]) for _ in range(3000)]
    inp2=[random.choice([R,R,R|F1,R|F2,F1,L,0]) for _ in range(3000)]
    pl=int(sys.argv[1]) if len(sys.argv)>1 else 2
    g=hack(); g=start(g,pl); g.frames(100)
    run(g,300,lambda i: inp[i//4], (lambda i: inp2[i//4]) if pl==2 else (lambda i:0), 'hack %dJ'%pl)
