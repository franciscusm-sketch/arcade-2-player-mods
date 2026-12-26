"""Caída al agua: P2 muere y reaparece junto a P1 sin reiniciar la fase; y al revés."""
from gx import *
ok = lambda c, t: print(('OK   ' if c else 'FALLO') + ' ' + t)
def push(g, who, target, n=900):
    """empuja a los dos hacia delante (la cámara les sigue); 'who' sigue hasta target"""
    for f in range(n):
        g.w8(0xAD,60); g.w8(0x1D32,60)
        for base in (0x506, 0x1D06):
            x=g.r16(base)
            lim = target if base == who else target - 120
            if x < lim: g.w16(base, x+2)
        g.frames(1)
        if g.r16(who) >= target: break
g=hack(); g=start(g,2)
push(g, 0x1D06, 1640)
lives2=g.r8(0x440); lives1=g.r8(0x60)
prev=None; died=False; resp=False
for f in range(500):
    g.w8(0xAD,60)            # P1 invulnerable y quieto en tierra
    g.frames(1, p2=R); g.safe()
    if g.r8(0x1D42)==1: died=True
    if died and g.r8(0x1D42)==0 and g.r8(0x1D00)==1: resp=True; break
    if g.r8(8)!=1: break
ok(died, 'P2 muere al caer al agua (Y=%d)' % g.r16(0x1D09))
ok(g.r8(8)==1 and g.r8(0x60)==lives1, 'la fase no se reinicia y P1 conserva sus vidas (estado %d, vidas P1 %d)' % (g.r8(8), g.r8(0x60)))
ok(g.r8(0x440)==lives2-1, 'P2 pierde una vida (%d -> %d)' % (lives2, g.r8(0x440)))
ok(resp and abs(g.r16(0x1D06)-g.r16(0x506))<4, 'P2 reaparece junto a P1 (X %d / %d)' % (g.r16(0x1D06), g.r16(0x506)))
# ahora cae P1
push(g, 0x506, 1745, 200)
died=False; resp=False
for f in range(500):
    g.w8(0x1D32,60)
    g.frames(1, p1=R); g.safe()
    if g.r8(0x1D5B)==1: died=True
    if died and g.r8(0x1D5B)==0: resp=True; break
    if g.r8(8)!=1: break
ok(died and g.r8(8)==1, 'P1 cae al agua: espera a reaparecer sin reiniciar la fase (estado %d)' % g.r8(8))
ok(resp, 'P1 reaparece junto a P2 (X %d / %d, vidas P1 %d)' % (g.r16(0x506), g.r16(0x1D06), g.r8(0x60)))
g.save_png('/tmp/agua.png')
