# Datos de cada juego para la web y los kits
JUEGOS=[
 dict(id='hharry',nombre="Hammerin' Harry",anio=1990,fab='Irem',set='hharry',cpu='NEC V30 (Irem M81)',jug=2,
      estado='Completo',nota='Robots en los 45 tramos y los 6 jefes. Jugado por el autor: cámara, fin de jefe y saltar escenas corregidos tras jugarlo; probado otra vez por encima.',mame='normal',fecha='21-12-2026'),
 dict(id='commando',nombre='Commando',anio=1985,fab='Capcom',set='commando',cpu='Z80 cifrado',jug=2,
      estado='Completo',nota='Jugado por el autor. Zonas 1 a 8 y final recorridas a dos.',mame='normal',fecha='21-12-2026'),
 dict(id='robocop',nombre='RoboCop',anio=1988,fab='Data East',set='robocop',cpu='68000 + HuC6280',jug=2,
      estado='Completo',nota='Robots por las 7 fases, final y récords; los jefes 2, 3, 4, 6 y 7 no los han vencido. Jugado por encima por el autor, no a fondo.',mame='normal',fecha='21-12-2026'),
 dict(id='gng',nombre="Ghosts'n Goblins",anio=1985,fab='Capcom',set='gngb',alt='gng',cpu='6809 con bancos',jug=2,
      estado='Jugable',nota='"Promiscuous Prin-Prin Edition". Dos versiones de color para P2: morado o igual que P1. Fases 3 a 7 poco probadas. Jugado por encima por el autor, no a fondo.',mame='normal',fecha='26-12-2026'),
 dict(id='shinobi',nombre='Shinobi',anio=1987,fab='Sega',set='shinobi',cpu='68000 (System 16A)',jug=2,
      estado='Completo',nota='Robots en las 19 fases y el bonus a dos. Jugado por el autor: cámara, cuerpo a cuerpo de P2, premios y PERFECT del bonus corregidos tras jugarlo; probado otra vez por encima.',mame='normal',fecha='15-12-2026'),
 dict(id='goldnaxe',nombre='Golden Axe',anio=1989,fab='Sega',set='goldnaxe1d',cpu='68000 (System 16B)',jug=3,
      estado='Completo (3 jugadores)',nota='El tercer jugador necesita el MAME preparado que se descarga en su página. En el MAME normal se juega como el original. Jugado por encima por el autor, no a fondo.',mame='compilar',fecha='07-12-2026'),
 dict(id='kicker',nombre='Kicker / Shao-lin\'s Road',anio=1985,fab='Konami',set='kicker',cpu='6809 Konami-1',jug=2,
      estado='Jugable',nota='Versión 3: dos indicadores de daño, muerte y fin de fase para los dos. Los cuchillos y el jefe solo apuntan al principal, y P2 no recoge objetos. Jugado por encima por el autor, no a fondo.',mame='normal',fecha='26-12-2026'),
]
# Hechos del 23 al 25-12-2026: probados con robots y jugados por encima por el autor el 25 y 26
_P='Jugado por encima por el autor, no a fondo.'
JUEGOS+=[
 dict(id='1942',nombre='1942',anio=1984,fab='Capcom',set='1942',cpu='Z80 con bancos',jug=2,
      estado='Completo',nota='Robots por las 32 fases y el final. '+_P,mame='normal',fecha='26-12-2026'),
 dict(id='cabal',nombre='Cabal',anio=1988,fab='TAD',set='cabal',set_mame='cabal3p',cpu='68000',jug=3,
      estado='Completo (3 jugadores)',nota='El tercer jugador necesita el MAME preparado que se descarga en su página. '+_P,mame='compilar',fecha='23-12-2026'),
 dict(id='ghouls',nombre="Ghouls'n Ghosts",anio=1988,fab='Capcom',set='ghouls',cpu='68000 (CPS-1)',jug=2,
      estado='Jugable',nota='Los jefes 4, 5 y Lucifer no se han derrotado en las pruebas. '+_P,mame='normal',fecha='24-12-2026'),
 dict(id='gberet',nombre='Green Beret',anio=1985,fab='Konami',set='gberet',cpu='Z80 (Konami GX577)',jug=2,
      estado='Completo',nota='Robots por las 8 fases. '+_P,mame='normal',fecha='26-12-2026'),
 dict(id='rtype',nombre='R-Type',anio=1987,fab='Irem',set='rtype',cpu='NEC V30 (Irem M72)',jug=2,
      estado='Completo',nota='Robots por las 8 fases y el final. '+_P,mame='normal',fecha='23-12-2026'),
 dict(id='rastan',nombre='Rastan',anio=1987,fab='Taito',set='rastan',cpu='68000',jug=2,
      estado='Completo',nota='Robots por las 6 rondas, jefes y final. '+_P,mame='normal',fecha='24-12-2026'),
 dict(id='tigeroad',nombre='Tiger Road',anio=1987,fab='Capcom',set='tigeroad',cpu='68000',jug=2,
      estado='Completo',nota='Robots por todos los tramos, jefes y final. '+_P,mame='normal',fecha='26-12-2026'),
 dict(id='trojan',nombre='Trojan',anio=1986,fab='Capcom',set='trojan',cpu='Z80 con bancos',jug=2,
      estado='Completo',nota='Robots por las 12 fases; jefes 1 a 4 vencidos. '+_P,mame='normal',fecha='26-12-2026'),
]
JUEGOS+=[
 dict(id='arkanoid',nombre='Arkanoid',anio=1986,fab='Taito',set='arkanoid',cpu='Z80 + 68705',jug=2,
      estado='Completo',nota='Robots por las 33 rondas, Doh y el final. '+_P,mame='normal',fecha='25-12-2026'),
 dict(id='arknoid2',nombre='Arkanoid II',anio=1987,fab='Taito',set='arknoid2',cpu='2 × Z80',jug=2,
      estado='Completo (reglas cooperativas)',nota='Robots por las 34 rondas, los dos jefes y el final. '+_P,mame='normal',fecha='26-12-2026'),
 dict(id='bionicc',nombre='Bionic Commando',anio=1987,fab='Capcom',set='bionicc',cpu='68000',jug=2,
      estado='Completo',nota='Robots por las 5 fases y el final. '+_P,mame='normal',fecha='26-12-2026'),
 dict(id='blktiger',nombre='Black Tiger',anio=1987,fab='Capcom',set='blktiger',cpu='Z80 con bancos',jug=2,
      estado='Completo',nota='Robots por las 8 fases; los 8 jefes vencidos. '+_P,mame='normal',fecha='24-12-2026'),
 dict(id='fshark',nombre='Flying Shark',anio=1987,fab='Toaplan',set='fshark',cpu='68000 + DSP',jug=2,
      estado='Completo',nota='Robots por todas las zonas. '+_P,mame='normal',fecha='25-12-2026'),
 dict(id='rygar',nombre='Rygar',anio=1986,fab='Tecmo',set='rygar',cpu='Z80 con bancos',jug=2,
      estado='Completo',nota='Robots por las 27 rondas y el final. '+_P,mame='normal',fecha='26-12-2026'),
 dict(id='spang',nombre='Super Pang',anio=1990,fab='Mitchell / Capcom',set='spang',set_mame='spang3p',cpu='Z80 cifrado (Mitchell)',jug=3,
      estado='Completo (3 jugadores), sin jugar aún',nota='El tercer jugador necesita el MAME preparado que se descarga en su página. Robots por las 40 fases y el modo Panic.',mame='compilar',fecha='26-12-2026'),
 dict(id='slapfigh',nombre='Slap Fight',anio=1986,fab='Toaplan',set='slapfigh',alt='alcon',cpu='Z80 + 68705',jug=2,
      estado='Completo',nota='Robots por las 40 áreas. '+_P,mame='normal',fecha='26-12-2026'),
 dict(id='solomon',nombre="Solomon's Key",anio=1986,fab='Tecmo',set='solomon',cpu='Z80',jug=2,
      estado='Completo',nota='Robots por las 52 salas y el final. '+_P,mame='normal',fecha='26-12-2026'),
]
# Orden alfabetico en el menu, la tabla y el parcheador
JUEGOS.sort(key=lambda g:g['nombre'].lower())
