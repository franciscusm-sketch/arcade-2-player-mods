N=${N:-3000}; for s in ${SEEDS:-1 2 3}; do
HACK=0 OUT=/tmp/so$s SEED=$s N=$N work/m.sh rp work/solo.lua >/tmp/slo$s & HACK=1 OUT=/tmp/sh$s SEED=$s N=$N work/m.sh ${HK:-h1} work/solo.lua >/tmp/slh$s; wait
python3 - $s <<'P'
import sys; s=sys.argv[1]
a=open('/tmp/so'+s).read().splitlines(); b=open('/tmp/sh'+s).read().splitlines()
D=[i for i,(x,y) in enumerate(zip(a,b)) if x!=y]
print('semilla',s,len(a),len(b),'IGUAL' if not D and a else 'distintas %d, primera %s'%(len(D),D[:12]), '| fin',a[-1][-60:])
if D:
    # primera diferencia que dura
    k=next((i for i in D if i+3 in D and i+1 in D and i+2 in D),D[0]); print(' o',a[k][:400]);print(' h',b[k][:400])
P
done
