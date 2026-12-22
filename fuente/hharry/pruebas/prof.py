import sys,re,bisect,os,collections
from run import run
def prof(stg,two,t0):
    if os.path.exists('/tmp/tr.txt'): os.unlink('/tmp/tr.txt')
    run('prof.lua',rom='/home/claude/hh/'+('h2' if two else 'roms'),env=dict(STG=str(stg),TWO=str(two),T0=str(t0)),extra=['-debug','-debugger','none'],snap='/tmp/psnap')
    # etiquetas propias
    lab=[];pend=None;GO=0
    for l in open('../src/hh2p.lst'):
        m=re.match(r'\s*\d+\s+([0-9A-F]{8}) ',l); n=re.match(r'([A-Za-z_][\w]*):',l[40:])
        if n: pend=n[1]
        if m and (n or pend):
            lab.append((0x3d9a0+int(m[1],16),'*'+(n[1] if n else pend))); pend=None
        if '.go:' in l[40:48] and m: GO=0x3d9a0+int(m[1],16)
        if 'section .patch' in l: break
    last=None
    for l in open('game.lst'):
        if l.startswith('; <-'): last=l
        elif re.match(r'[0-9a-f]{4}:',l):
            if last:
                a=int(l[:4],16)*16+int(l[5:9],16)
                src=[int(x,16) for x in last.split()[2:]]
                lab.append((a,'%05x'%a)) if any(True for x in src) else 0
            last=None
    # solo destinos de call
    calls=set()
    for l in open('game.lst'):
        m=re.match(r'([0-9a-f]{4}):[0-9a-f]{4}\s+\S+\s+call 0x([0-9a-f]+)',l)
        if m: calls.add((int(m[1],16)*16+(int(m[2],16)&0xffff)))
        m=re.search(r'mov word (?:ss:)?\[bp\], 0x([0-9a-f]+)',l)
        if m: calls.add(int(m[1],16))
    lab=sorted({(a,n) for a,n in lab if n[0]=='*' or a in calls})
    K=[a for a,_ in lab];c=collections.Counter();tot=0
    prev=None;pa=None;IDLE=set(range(0x116e9,0x11716))|set(range(0x11cfb,0x11d8a))|set(range(0x120e7,0x122a0))|set(range(0x10288,0x10330))|set(range(0x11b00,0x11cfb))|set(range(0x11d8a,0x120e7))
    tr=0
    cur=None
    for l in open('/tmp/tr.txt'):
        if '~' in l:
            t=int(l[l.index('~')+1:].split()[0])
            if prev is not None and pa is not None:
                d=t-prev
                if 0<d<3000:
                    if pa in IDLE: c['(bucle principal)']+=d
                    else:
                        i=bisect.bisect_right(K,pa)-1;c[lab[i][1] if i>=0 else '?']+=d
                    tot+=d
            prev=t; pa=None
            m=re.search(r'([0-9A-F]{5}): ',l)
        else: m=re.match(r'([0-9A-F]{5}): ',l)
        if m: pa=int(m[1],16); tr+=pa==0x89
    c['(vueltas de logica)']=tr
    return c,tot
if __name__=='__main__':
    c,t=prof(int(sys.argv[1]),int(sys.argv[2]),int(sys.argv[3]))
    print('vueltas',c['(vueltas de logica)'],'ciclos/vuelta',(t-c['(bucle principal)'])//max(1,c['(vueltas de logica)']));print('total instr/fotograma',t//60)
    for n,v in c.most_common(int(sys.argv[4]) if len(sys.argv)>4 else 28): print('%-10s %6d %4.1f%%'%(n,v//max(1,c['(vueltas de logica)']),v*100/t))
