import sys
for s in sys.argv[1:]:
    a=open('/tmp/so'+s).read().splitlines(); b=open('/tmp/sh'+s).read().splitlines()
    k=next((i for i,(x,y) in enumerate(zip(a,b)) if x!=y),None)
    print(s,len(a),len(b),'IGUAL' if k is None else 'primera dif en %d'%k, a[-1][-62:] if a else '')
    if k is not None:
        for n,x,y in zip('J cam E B pts t'.split(),a[k].split('|'),b[k].split('|')):
            if x!=y:
                print('   ',n, x.strip()[:230]);print('   ',n, y.strip()[:230])
