import re,sys,collections
lo,hi=int(sys.argv[1],16),int(sys.argv[2],16)
c=collections.Counter();n=collections.Counter();tx={};prev=pa=None
for l in open('/tmp/tr.txt'):
    m=re.search(r'([0-9A-F]{5}): (.*)',l)
    if '~' in l:
        t=int(l[l.index('~')+1:].split()[0])
        if prev is not None and pa is not None and 0<t-prev<3000: c[pa]+=t-prev;n[pa]+=1
        prev=t
    if m: pa=int(m[1],16);tx[pa]=m[2].strip()
for a in sorted(c):
    if lo<=a<hi: print('%05x %6d %5.1f %s'%(a,n[a],c[a]/n[a],tx[a]))
