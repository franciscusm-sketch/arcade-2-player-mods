"""Prueba básica a 2 jugadores simultáneos."""
from gx import *
import sys
g = hack()
g = start(g, players=2)
ok = lambda c, t: print(('OK   ' if c else 'FALLO') + ' ' + t)
ok(g.r8(0x1D40) == 1, 'SIMUL=1 tras START 2 (SIMUL=%d P2ON=%d <$26=%d)' % (g.r8(0x1D40), g.r8(0x1D41), g.r8(0x26)))
ok(g.r8(0x1D41) == 1 and g.r8(0x1D00) == 1, 'P2 en juego y su Arthur activo')
g.frames(2, p2=F1); g.frames(4); g.safe()
act = [g.r8(0x1C00 + i * 0x40) for i in range(4)]
act1 = [g.r8(0x530 + i * 0x40) for i in range(4)]
ok(any(act) and not any(act1), 'P2 dispara a sus huecos de armas %s (P1 %s), recuento P2=%d P1=%d' % (act, act1, g.r8(0x1D29), g.r8(0x529)))
g.frames(60); g.safe()
ok(g.r8(0x1D29) == 0 and not any(g.r8(0x1C00 + i * 0x40) for i in range(4)), 'las lanzas de P2 desaparecen y su recuento vuelve a 0 (%d)' % g.r8(0x1D29))
g.frames(2, p1=F1); g.frames(4); g.safe()
ok(any(g.r8(0x530 + i * 0x40) for i in range(4)) and not any(g.r8(0x1C00 + i * 0x40) for i in range(4)), 'P1 dispara a los suyos')
g.frames(60)
x1, x2 = g.r16(0x506), g.r16(0x1D06)
print('   X P1=%d P2=%d  Y P1=%d P2=%d  vidas P1=%d P2=%d' % (x1, x2, g.r16(0x509), g.r16(0x1D09), g.r8(0x60), g.r8(0x440)))
g.frames(60, p2=R)
ok(g.r16(0x1D06) > x2 + 20 and abs(g.r16(0x506) - x1) < 4, 'P2 anda con su mando (P2 X %d->%d, P1 X %d->%d)' % (x2, g.r16(0x1D06), x1, g.r16(0x506)))
g.frames(60, p1=R)
ok(g.r16(0x506) > x1 + 20, 'P1 anda con el suyo (X %d)' % g.r16(0x506))
g.save(RAIZ+'/st_2p.pkl')
g.save_png('/tmp/t2p.png')
