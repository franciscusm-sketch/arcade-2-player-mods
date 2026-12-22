"""Uso: python dl.py DIR [n] [banco]  -> listado rápido"""
import sys; import os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from gngmachine import GnG, load_regions
import m6809dis as D
main=load_regions()[0]
def mk(bank):
    m=bytearray(0x10000); m[0x6000:]=main[0x6000:0x10000]
    src=0x4000 if bank==4 else 0x10000+bank*0x2000
    m[0x4000:0x6000]=main[src:src+0x2000]; return m
a=int(sys.argv[1],16); n=int(sys.argv[2]) if len(sys.argv)>2 else 40
bank=int(sys.argv[3]) if len(sys.argv)>3 else 0
m=mk(bank)
for i in range(n):
    t,l,tg,c,ref=D.dis(lambda x:m[x],a)
    print("%04X  %-12s %s"%(a," ".join("%02X"%m[a+j] for j in range(l)),t))
    a+=l
