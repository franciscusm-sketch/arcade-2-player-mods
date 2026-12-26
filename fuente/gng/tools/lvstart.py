from gx import *
def lvstart(lv, mk=hack, players=2):
    g=mk(); g.frames(400)
    for _ in range(players): g.frames(5,sys_=0x40); g.frames(20)
    st = 2 if players==2 else 1
    for f in range(2000):
        g.frames(1,sys_=st if (f%8<4 and f<200 and not g.r8(0x28)) else 0)
        if g.r8(0x28)==1 and g.r8(0x71)==0 and g.r8(8)==0: g.w8(0x72,lv)
        if g.r8(8)==1 and g.r8(0xB)==1 and g.r8(0x71): break
    return g
