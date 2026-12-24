# Datos de cada juego para la web y los kits
JUEGOS=[
 dict(id='hharry',nombre="Hammerin' Harry",anio=1990,fab='Irem',set='hharry',cpu='NEC V30 (Irem M81)',jug=2,
      estado='Completo',nota='Probado con robots en los 45 tramos y jugado por el autor. Cámara y fin de jefe corregidos tras jugarlo.',mame='normal',fecha='21-12-2026'),
 dict(id='commando',nombre='Commando',anio=1985,fab='Capcom',set='commando',cpu='Z80 cifrado',jug=2,
      estado='Completo',nota='Jugado por el autor. Zonas 1 a 8 y final recorridas a dos.',mame='normal',fecha='21-12-2026'),
 dict(id='robocop',nombre='RoboCop',anio=1988,fab='Data East',set='robocop',cpu='68000 + HuC6280',jug=2,
      estado='Jugable',nota='De principio a fin en pruebas automáticas. Faltan por revisar jugando algunos jefes.',mame='normal',fecha='21-12-2026'),
 dict(id='gng',nombre="Ghosts'n Goblins",anio=1985,fab='Capcom',set='gngb',alt='gng',cpu='6809 con bancos',jug=2,
      estado='Jugable',nota='"Promiscuous Prin-Prin Edition". Fases 3 a 7 poco probadas.',mame='normal',fecha='20-12-2026'),
 dict(id='shinobi',nombre='Shinobi',anio=1987,fab='Sega',set='shinobi',cpu='68000 (System 16A)',jug=2,
      estado='Completo',nota='Probado en todas las fases con un emulador propio. Incluye bonus a dos.',mame='normal',fecha='12-12-2026'),
 dict(id='goldnaxe',nombre='Golden Axe',anio=1989,fab='Sega',set='goldnaxe1d',cpu='68000 (System 16B)',jug=3,
      estado='Completo (3 jugadores)',nota='El tercer jugador necesita un MAME compilado con su mando (driver incluido). En el MAME normal se juega como el original.',mame='compilar',fecha='07-12-2026'),
 dict(id='kicker',nombre='Kicker / Shao-lin\'s Road',anio=1985,fab='Konami',set='kicker',cpu='6809 Konami-1',jug=2,
      estado='En pruebas',nota='Versión de prueba: los enemigos solo apuntan al principal y P2 no recoge objetos.',mame='normal',fecha='20-12-2026'),
]
# Hechos el 23 y 24-12-2026: probados con robots, pendientes de jugar por el autor
_P='Pendiente de que lo juegue el autor.'
JUEGOS+=[
 dict(id='1942',nombre='1942',anio=1984,fab='Capcom',set='1942',cpu='Z80 con bancos',jug=2,
      estado='Completo, sin jugar aún',nota='Robots por las 32 fases y el final. '+_P,mame='normal',fecha='24-12-2026'),
 dict(id='cabal',nombre='Cabal',anio=1988,fab='TAD',set='cabal',set_mame='cabal3p',cpu='68000',jug=3,
      estado='Completo (3 jugadores), sin jugar aún',nota='El tercer jugador necesita un MAME compilado con el set cabal3p. '+_P,mame='compilar',fecha='23-12-2026'),
 dict(id='ghouls',nombre="Ghouls'n Ghosts",anio=1988,fab='Capcom',set='ghouls',cpu='68000 (CPS-1)',jug=2,
      estado='Jugable, sin jugar aún',nota='Los jefes 4, 5 y Lucifer no se han derrotado en las pruebas. '+_P,mame='normal',fecha='24-12-2026'),
 dict(id='gberet',nombre='Green Beret',anio=1985,fab='Konami',set='gberet',cpu='Z80 (Konami GX577)',jug=2,
      estado='Completo, sin jugar aún',nota='Robots por las 8 fases. '+_P,mame='normal',fecha='23-12-2026'),
 dict(id='rtype',nombre='R-Type',anio=1987,fab='Irem',set='rtype',cpu='NEC V30 (Irem M72)',jug=2,
      estado='Completo, sin jugar aún',nota='Robots por las 8 fases y el final. '+_P,mame='normal',fecha='23-12-2026'),
 dict(id='rastan',nombre='Rastan',anio=1987,fab='Taito',set='rastan',cpu='68000',jug=2,
      estado='Completo, sin jugar aún',nota='Robots por las 6 rondas, jefes y final. '+_P,mame='normal',fecha='24-12-2026'),
 dict(id='tigeroad',nombre='Tiger Road',anio=1987,fab='Capcom',set='tigeroad',cpu='68000',jug=2,
      estado='Completo, sin jugar aún',nota='Robots por todos los tramos, jefes y final. '+_P,mame='normal',fecha='24-12-2026'),
 dict(id='trojan',nombre='Trojan',anio=1986,fab='Capcom',set='trojan',cpu='Z80 con bancos',jug=2,
      estado='Completo, sin jugar aún',nota='Robots por las 12 fases; jefes 1 a 4 vencidos. '+_P,mame='normal',fecha='24-12-2026'),
]
# Orden alfabetico en el menu, la tabla y el parcheador
JUEGOS.sort(key=lambda g:g['nombre'].lower())
