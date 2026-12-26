# python3 escaleras.py   cada escalera de 0.1, por P1 y P2, con el otro en 10 posiciones (0 mal = bien)
from run import *
print(run(W+'/escal2.lua',rom=R1,snap='/tmp/tr_esc',env=dict(HK=1)))
