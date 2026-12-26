N=${N:-6000}; for s in ${SEEDS:-1 2 3}; do
OUT=/tmp/o$s SEED=$s N=$N work/m.sh rp work/reg.lua >/tmp/lo$s & OUT=/tmp/h$s SEED=$s N=$N work/m.sh ${HK:-h1} work/reg.lua >/tmp/lh$s; wait
python3 - $s <<'P'
import sys; s=sys.argv[1]
a=open('/tmp/o'+s).read().splitlines(); b=open('/tmp/h'+s).read().splitlines()
k=next((i for i,(x,y) in enumerate(zip(a,b)) if x!=y),None)
print('semilla',s,len(a),len(b),'IGUAL' if k is None and len(a)==len(b) else ('DIFIERE en %s\n  %s\n  %s'%(k,a[k] if k is not None else '',b[k] if k is not None else '')), '| fin:',a[-1][:90]); print('  distintas:',sum(x!=y for x,y in zip(a,b)))
P
done
