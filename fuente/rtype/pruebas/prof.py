import sys,re,bisect,os,collections
from run import run
def prof(cp,two,T):
    if os.path.exists('/tmp/tr.txt'): os.unlink('/tmp/tr.txt')
    e=run('prof.lua',rom='/home/claude/rt/'+('h2' if two else 'roms'),env=dict(CP=str(cp),TWO=str(two),T0=str(T)),extra=['-debug','-debugger','none'])
    if 'ERR' in e: print(e[:400])
    lab=[]
    for l in open('../src/rt2p.map'):
        m=re.match(r'\s*[0-9A-F]+\s+([0-9A-F]+)\s+(\w+)$',l)
        if m:
            v=int(m[1],16)
            if 0xfc56<=v<0x10000: lab.append((0x400+v,'n:'+m[2]))
            elif 0x4fd2<=v<0x6c00 and m[2] not in('ALIVE',): lab.append((0x29350+v,'L:'+m[2]))
    calls=set()
    for l in open('game.lst'):
        m=re.match(r'0040:\w{4}  call 0x([0-9a-f]+)$',l)
        if m: calls.add(int(m[1],16)&0xffff)
        m=re.search(r'^0040.*mov word \[(?:bp|si)\], 0x([0-9a-f]+)$',l) or re.search(r'^0040.*mov dx, 0x([0-9a-f]+)$',l)
        if m: calls.add(int(m[1],16))
    for c in calls:
        if c>=0xfa: lab.append((0x400+c,'%04x'%c))
        if 0x1bcc<=c<0x4fd2: lab.append((0x29350+c,'P2:%04x'%c))
    lab=sorted(set(lab));K=[a for a,_ in lab];c=collections.Counter();n=collections.Counter();tot=0;prev=pa=None;v=0
    for l in open('/tmp/tr.txt'):
        m=re.search(r'([0-9A-F]{5}): ',l)
        if '~' in l:
            t=int(l[l.index('~')+1:].split()[0])
            if prev is not None and pa is not None and 0<t-prev<3000:
                i=bisect.bisect_right(K,pa)-1;c[lab[i][1]]+=t-prev;tot+=t-prev
                if K[i]==pa: n[lab[i][1]]+=1
            prev=t
        if m: pa=int(m[1],16); v+=pa==0x52f
    return c,n,tot,v
if __name__=='__main__':
    c,n,t,v=prof(int(sys.argv[1],16),int(sys.argv[2]),int(sys.argv[3]))
    main=sum(x for k,x in c.items() if k=='fa')
    print('vueltas',v,'total/fot',t//60)
    for k,x in c.most_common(int(sys.argv[4]) if len(sys.argv)>4 else 34): print('%-12s %7d cic/vuelta %5.1f llam  %4.1f%%'%(k,x//v,n[k]/v,x*100/t))
