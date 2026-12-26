from gx import *
ok = lambda c, t: print(('OK   ' if c else 'FALLO') + ' ' + t)
g=hack(); g=start(g,1)
ok(g.r8(0x1D41)==0, 'partida de 1 jugador: P2 fuera')
g.frames(120,p1=R)
g.frames(5, sys_=0x40); g.frames(20)            # moneda
cr=g.r16(0x22)
g.frames(3, sys_=0x02); g.frames(80); g.safe()  # START 2
ok(g.r8(0x1D41)==1 and g.r8(0x1D42)==0 and g.r8(0x1D00)==1, 'P2 entra a mitad de partida y aparece (on %d st %d act %d)'%(g.r8(0x1D41),g.r8(0x1D42),g.r8(0x1D00)))
ok(abs(g.r16(0x1D06)-g.r16(0x506))<32, 'junto a P1 (X %d / %d)'%(g.r16(0x1D06),g.r16(0x506)))
ok(g.r16(0x22)==cr-1, 'gasta un crédito (%d -> %d)'%(cr,g.r16(0x22)))
ok(g.r8(0x440)==g.r8(0x50), 'con sus vidas (%d)'%g.r8(0x440))
x=g.r16(0x1D06); g.frames(40,p2=R); g.safe()
ok(g.r16(0x1D06)>x+10, 'y se mueve con su mando')
g.mem[0x448:0x44C]=bytes([0,2,0,0]); v=g.r8(0x440)
g.frames(16); g.safe()
ok(g.r8(0x440)==v+1, 'vida extra para P2 al llegar a 20000 puntos (%d -> %d)'%(v,g.r8(0x440)))
g.save_png('/tmp/join.png')
