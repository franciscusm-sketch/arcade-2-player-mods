# dd.sh semilla vuelta
OUT=/tmp/ddo SEED=$1 N=$(($2+12)) DUMP=$2 work/m.sh rp work/reg.lua >/dev/null; OUT=/tmp/ddh SEED=$1 N=$(($2+12)) DUMP=$2 work/m.sh ${HK:-h1} work/reg.lua>/dev/null
python3 -c "
a=open('/tmp/ddo.ram','rb').read();b=open('/tmp/ddh.ram','rb').read()
f=lambda i: 0x4000+i if i<0x2000 else i
print([(hex(f(i)),a[i],b[i]) for i in range(len(a)) if a[i]!=b[i] and not(0x5696<=f(i)<=0x569f or 0x56b5<=f(i)<=0x56df or 0x56ea<=f(i)<0x5a00)][:30])"
