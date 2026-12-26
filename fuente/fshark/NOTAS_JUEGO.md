# Flying Shark a 2 jugadores: notas técnicas (26-12-2026)

Set `fshark` (World). Driver `src/mame/toaplan/twincobr.cpp`. Montador: `fuente/build.py`. Código: `fuente/fs2p.s`.

## Ficha
- 68000 a 7 MHz, 54,9 Hz: 127.700 ciclos por fotograma. Z80 + YM3812. DSP TMS320C10 (sprites, ángulos y choque de objetos): para la CPU mientras trabaja.
- ROM 00000–1ffff, **llena**. RAM 30000–33fff. Sprites 40000 (512 × 8 bytes). Paleta 50000 (xBGR555). Texto, fondo y primer plano por puertos 7000x/7e00x.
- Pantalla girada: X (offset 4) es horizontal, 80h = 1 px; Y (offset 6) crece hacia arriba.
- Lógica en el bucle principal (410): 37 tareas de 8 bytes en 3003a (copia de trabajo en 30032–30039), después 4a04 (disparos), 99bc (objetos y balas) y cae (estado). Espera en 2330.
- IRQ4 en 100: scroll, monedas, sonido y **choques** (2a16). La IRQ está cerrada (7800c = 4) mientras corre la lógica: pasarse un poco cuesta un fotograma entero.
- El modo original es alterno: bloque 30418–30449 ↔ 3044a–3047b (rutina 2406). El rótulo 2UP y su marcador ya existían.
- El juego comprueba su propio código (palabras sueltas en 1866–1e78 y cuatro sumas en marcha). Las sumas se han quitado; las palabras no se tocan y `build.py` lo verifica.
- **Los nombres de las dos ROM de programa cambian según la versión de MAME** (`b02_18-1.p8`/`.m8`, `b02_17-1.m8`/`.p8`). La carpeta `roms` lleva las cuatro.

## RAM
| Dirección | Qué |
|---|---|
| 30496 (40h) | avión: +0 dibujo, +2 color, +4 X, +6 Y, +8 estado (bit 15 vivo, 14 tocado, 13 cayendo), +a contador, +18 sprite, +3c bombas, +3e arma |
| 307d6, 304d6 (24×20h), 30ef6 (3×20h) | sombra, disparos y bombas de P1 |
| 30bf6, 30f56, 31016 (×40h) | enemigos. 307f6 (24×20h): balas. 31316: objetos |
| 30410, 3040e, 3040f, 30412 | estado del juego; 30410 = 5 en partida, 4 pantalla de START |
| 30428 / 3045a, 30420 / 30452 | vidas y puntos de P1 / P2. 30442 / 30474: puntos pendientes |
| 3042c, 3042e, 303c6 | zona (0–31h), vuelta, avance en la zona |
| 3043c | .w: 1 en vuelo; 2, 4 y 8, aterrizaje. 30481 bit 0: empieza el aterrizaje; bit 6: nadie dispara; bit 7: pantalla parada |
| **31600–31a5f** | **hack.** 31600 avión de P2, 31640 sombra, 31660 tarea y mando, 3166c privado del no cargado, 31680 privado del cargado (IN, INV, WING), 31690 CTX, 31692 M2, 316c0 autor del golpe, 31700 disparos, 31a00 bombas |

Libre: 31a60–31f00 y 33a64–33fff (medido en dos vueltas completas). Pila: hasta 31f8e.

## Diseño
- **Contexto simétrico** (`SWAP`): avión, sombra, tarea, mando, vidas y privados. Se usa solo en la tarea 3 (dos cambios por vuelta). Disparos y choques usan punteros (`BULP`, `BMBP`, `OBJP`, `IOBJ`...).
- **Enemigos:** los `lea 30496,a5` pasan a `jsr TARGET`, que devuelve al más cercano. Las lecturas del nivel de arma van a una copia (`PWRSH`), la menor de los dos.
- **Puntos:** `OWN` guarda quién dio el último golpe a cada hueco; `SCWHO` elige el acumulado. Vale también para objetos y explosiones en cadena.
- **Muerte:** `DIE`. Si queda otro vivo, reaparece con la plantilla del juego (4370, sin música). Si caen los dos, sigue el camino original.
- **Despegue y aterrizaje:** manda uno (`LEAD`) con el código original; el otro (`WINGR`) le acompaña a 40 px.
- **Cámara lateral:** el original la saca de la X del avión; a dos, de la media, con 3 px por fotograma como mucho.
- **Rendimiento, solo a dos:** el avance de cada bala se calcula una vez (`VEC`) y, si una vuelta se pasa de tiempo, la siguiente empieza sin esperar otro fotograma (`IRQH`, `WAITH`).
- **Color de P2:** paleta 28h (libre), la de P1 con rojo y azul cambiados. Se escribe al arrancar.

## Probado (MAME 0.264, con la ROM definitiva)
- Un jugador contra la original: RAM y sprites idénticos en 12.000 vueltas con muertes, fin de partida y continuación. Y en 60.000 vueltas invencible, por las 50 zonas y parte de la segunda ronda (comparando una de cada cinco). Solo difieren al empezar unas direcciones del mapa que deja la demo.
- P2 solo contra P1 en la original: iguales durante las tres vidas, con tres semillas; en una, un avión enemigo sale distinto dos vueltas (su azar mira la X de P1).
- 22 comprobaciones de funciones (`func.lua`), P2 entrando con balas en vuelo, las 50 zonas a dos y parte de la segunda ronda, aterrizajes con muertes al azar.
- Velocidad a dos: 98–100 %; en lo más cargado (zonas 42–44), 96–97 % (peor tramo de 4,5 s).

## Límites y pendientes
- El usuario lo ha probado en su GroovyMAME 0.287, por encima (26-12-2026). Falta jugarlo a fondo.
- Quien vuelve con START empieza con los puntos a 0; los anteriores no se firman.
- Se dibujan como mucho 7 bombas por jugador (se pueden tener 10).
- El decorado de impactos en edificios sigue al jugador más cercano, no al que dispara.
- Quedan 94 bytes de ROM en huecos.
