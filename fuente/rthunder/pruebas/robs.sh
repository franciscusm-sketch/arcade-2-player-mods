# robs.sh "areas" "semillas"  (2 a la vez)
for s in $2; do for a in $1; do while [ $(jobs -rp | wc -l) -ge 2 ]; do sleep 0.3; done
(AREA=$a SEED=$s work/m.sh ${HK:-h1} work/robot.lua | grep -v -E "CRC|WRONG|XDG|Average" | cut -c1-250 | sed "s/^/[a$a s$s] /" > /tmp/rob_${TAG:-x}_${a}_$s) & done; done; wait; cat /tmp/rob_${TAG:-x}_*
