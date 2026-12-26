rm -f /tmp/rob_*
INM=1 T=1 LIV=1 N=16000 CF=1 TAG=q bash work/robs.sh "6 3 7 5 1 0" "51 52 53 54"
T=1 LIV=1 N=16000 TAG=r bash work/robs.sh "6 5 8 9 2 4" "61 62"
echo FINBAT
