# Hack de 2 jugadores simultáneos para Shinobi: cómo se usa

Shinobi (System 16A, set `shinobi`, sin protección) pasa de 2 jugadores **alternos** a **cooperativo
simultáneo**. P2 es un segundo Joe Musashi con traje rojo y usa el mando de P2.

## Probarlo ya en MAME (sin compilar nada)
`trabajo\probar_en_mame.bat` reconstruye las ROMs desde `trabajo\programa_modificado.bin` y lanza el juego
desde `trabajo\salida\` sin tocar tu romset. Si tu MAME no tiene el set `shinobi2p`, arranca `shinobi` con las
ROMs parcheadas: MAME avisa de CRC distintos (es normal) y el mando de P2 ya funciona.
Teclas de P2 por defecto en MAME: R F D G (direcciones), A S Q (botones), 2 = START2, 6 = COIN2.

## Para tener el set `shinobi2p` en MAME
1. (Una vez) `D:\CLAUDE\MAME\instalar_herramientas.bat`, si no lo tienes ya del Golden Axe.
2. `mame\compilar_mame_shinobi.bat`: añade `shinobi2p` al driver `segas16a.cpp` de `D:\CLAUDE\MAME\SRC`
   y compila `D:\CLAUDE\MAME\SRC\shinobi.exe` (solo ese driver). La primera vez tarda entre 30 y 90 minutos.

## Cada vez que cambie el hack
1. `trabajo\hack2j\ensamblar.bat`: hack2j.s → `trabajo\programa_modificado.bin` (con `asm68k.py`, incluido)
2. `emulador\probar_hack.bat`: pruebas automáticas en el emulador mínimo
3. `trabajo\probar_en_mame.bat`: juego real en MAME (con `debug` abre el depurador)
4. `python trabajo\herramientas\crear_paquete_hbmame.py`: regenera `hbmame\shinobi2p\` y `hbmame\shinobi2p_hbmame.zip`
   (**el paquete de `hbmame\` es del 12-12 y no lleva los arreglos posteriores**: regenerarlo solo cuando se pida)

## Qué hace
- **Empezar y entrar:** START2 en el título empieza una partida a dos (2 créditos, como el original).
  START2 durante una partida de 1 jugador hace entrar a P2 junto a P1 (1 crédito; gratis en juego libre).
  Si P2 se queda sin vidas, puede volver igual (como un continue).
- **Armas:** cada jugador tiene sus 4 shurikens en vuelo (antes los compartían y uno se quedaba sin disparar).
- **P2 es un Joe Musashi completo:** ejecuta el mismo código del jugador original (andar, agacharse, saltar
  entre pisos, shuriken, cuerpo a cuerpo, magia ninja, arma potenciada). Cada uno tiene sus vidas, puntos,
  magia y arma.
- **Enemigos:** cada enemigo apunta al jugador más cercano (prefiere al que está en su mismo piso), y sus
  ataques, balas y patadas alcanzan a los dos.
- **Puntos:** cada uno se lleva los de los enemigos que derriba (también con sus shurikens). Las vidas extra
  van por la puntuación de cada uno.
- **Rehenes:** los puede rescatar cualquiera; los puntos y el premio (arma potenciada o vida extra) son para
  quien lo rescata.
- **Morir:** si el compañero sigue vivo, el que pierde una vida reaparece a su lado sin reiniciar la fase,
  en su mismo piso y sobre el suelo, con la altura sacada de los datos de la fase (no de la del compañero,
  que puede estar saltando o muriendo). Si ahí hay un foso o el suelo cambia, aparece donde está el compañero
  o en el suelo visible más cercano. Al empezar la fase, P2 aparece delante de P1. Mientras uno cae, la cámara no se mueve salvo que el otro
  llegue al borde.
- **Final de fase:** cualquiera de los dos puede abrir la salida. Los dos hacen la animación (salir andando o
  entrar por la puerta del fondo) y la fase termina cuando acaban ambos.
- **Relevo:** si P1 pierde su última vida y P2 sigue jugando, P2 pasa al hueco principal (con su mando, su
  color y su marcador) y P1 puede volver con START1 y un crédito.
- **Fase de bonus a dos:** los dos lanzan shurikens a la vez, cada uno con hasta 4 en vuelo (7 huecos en total, que no son de los ninjas ni de los abanicos del PERFECT). Las manos de P1 empiezan a la izquierda y las
  de P2, con la manga roja, a la derecha. Cada uno puntúa por sus aciertos y bajo sus vidas se ve un contador
  con los ninjas que lleva ("1P 07", "2P 05"). Si la superan, la vida extra es para el que más ninjas derribó
  (para los dos si empatan); si fallan, nadie la gana.
- **Música:** si muere uno y el otro sigue en pie, la música de la fase continúa (suena el golpe en vez de la
  melodía de muerte). Solo se para, como en el original, cuando ya no queda nadie en pie.
- **Cámara:** sigue el punto medio de los dos, también en vertical, y nunca saca a nadie de la pantalla en
  horizontal: el que va delante se para en el borde en vez de empujar al otro; si no caben los dos, la cámara
  se queda quieta. Si el principal cae, el otro sigue moviendo la cámara. En vertical intenta que quepan
  los dos; si están en pisos separados más de una pantalla, manda el principal.
- **Magia:** congela a los enemigos y también al otro jugador mientras dura (como en el original, que no tenía
  a nadie más). Sus efectos (símbolos, rayos, remolino) y sus copias siguen al que la lanzó; las copias salen
  con su color. Con el parpadeo oscuro de la magia se oscurecen los dos jugadores, como en el original. Los
  enemigos que mata dan los puntos al que la lanzó.
- **Entre fases:** la espera y la ficha de la misión se saltan con el botón de cualquiera de los dos, también la
  primera presentación tras START2 (P2 aún no está activo en ella).
- **Cuerpo a cuerpo:** patada, puñetazo y katana salen para los dos (el juego miraba solo si había enemigos al
  alcance de P1).
- **Fin de fase:** los dos cobran el tiempo sobrante y los premios de 5.000 (sin magia) y 20.000 (sin shurikens).
- **Al reaparecer:** 3 segundos de inmunidad con parpadeo.
- **Marcador:** P1 a la izquierda y P2 a la derecha (las posiciones del modo alterno original), cada uno con
  sus vidas.
- **Con un solo jugador el juego es idéntico al original** (comprobado con `emulador\regresion.py`: la RAM
  sale igual byte a byte).

## Estado y límites conocidos
- Probado en el emulador mínimo en todas las fases de las 5 misiones (por sus puertas reales), la fase de
  bonificación a dos, salidas de fase, muertes, relevo, entradas y continues.
  Pruebas automáticas: `prueba_p2.py`, `prueba_salida.py`, `prueba_bonus.py`, `prueba_musica.py`,
  `prueba_colores.py`, `prueba_reaparecer.py`, `regresion.py`, `estres_2p.py` (las 19 fases jugando al azar: nadie fuera de pantalla y
  fotogramas perdidos), `vigilar_ram_hack.py` y `mapa_ram.py`. `rutas_fases.py` crea los estados de cada fase.
  Probado por el usuario en MAME (sin jugarlo a fondo, 26-12-2026); fallos que contó corregidos hasta el 15-12.
- Ralentizaciones: jugando a lo loco (los dos disparando, saltando y lanzando magias sin parar) se pierde un
  17% de los fotogramas (22% antes de optimizar el 13-12); el juego original con un jugador, en las mismas
  fases, pierde un 18%.
- Si el principal lanza una magia mientras la cámara aún no le ha alcanzado en vertical, la cámara se queda
  quieta durante la magia (el original no la mueve en ese estado).
  `perfil.py` muestra en qué rutinas se va el tiempo.
- Si se acaba el tiempo, solo el jugador principal pierde una vida y la fase se reinicia (como el original);
  si era su última vida, sale la pantalla de continuar aunque P2 tenga vidas.
- Cuando cualquiera recibe un golpe, la pausa de 16 fotogramas del original congela toda la pantalla.

- El emulador mínimo emula los errores de dirección del 68000 (acceso de palabra a dirección impar), como la
  máquina real: si el código llega al vector de error, las pruebas se paran con un aviso. Sin eso, un
  `clr.w` sobre una variable en dirección impar colgaba MAME al empezar el bonus y el emulador no lo veía.

## Cómo está hecho (resumen técnico)
- P2 es una segunda copia del objeto jugador ($C0 bytes) guardada en `$FFE800`, con sus variables propias
  (puntos, vidas, mando, magia, arma) en `$FFE8C0` con el mismo orden que el bloque del juego en `$FFD740`.
  Cada fotograma, tras mover a P1, ambos se intercambian con `$C000`/`$D740`, se ejecuta la rutina original
  del jugador y se deshace el cambio. Así el código original, que usa direcciones absolutas, sirve para P2.
- En el bucle de objetos, cada enemigo elige objetivo; si apunta a P2, mientras se ejecuta se intercambian
  solo los campos del jugador que leen o escriben los enemigos (14 palabras largas) o, para las armas y
  efectos de los jugadores, los 5 que leen esos objetos (medido en todas las fases y con todas las magias).
- Los colores de P2 se rehacen en la interrupción de VBLANK, justo antes de copiar los sprites: así salen bien
  también cuando el juego no mueve los objetos mientras carga paletas (inicio de fase, entrada del bonus).
- La colisión de ataques contra el jugador comprueba siempre a los dos; cada golpe recuerda quién lo dio.
- Sprites 62 y 63 (que el juego nunca asigna) y paletas de sprites 61 y 62: la paleta que use P2 en cada
  momento (andar, de frente, magia...) se recolorea al vuelo (grises y azules a rojo; piel y efectos igual).
  La caché de paletas del juego usa 61 huecos en vez de 63.
- Los objetos que crea el código del jugador (armas, magia) recuerdan su dueño y le siguen a él.
- RAM del hack: `$FFE800-$FFEC02`. El juego original nunca escribe en `$FFE504-$FFEC1F`: comprobado jugando
  todas las fases de las 5 misiones con la ROM original (`emulador\mapa_ram.py`) y con el hack y dos
  jugadores (`emulador\vigilar_ram_hack.py`). Código nuevo desde `$39100` (libre hasta `$3FBFF`).
- Unos 5,4 KB de código nuevo y 34 cambios cortos en el código original (casi todos `jsr`/`jmp`); `aplicar_parche.py`
  los lista y comprueba que el código nuevo solo cae en bytes libres.
- No pude usar vasm (bloqueado en el entorno de trabajo), así que el hack se ensambla con `asm68k.py`, un
  ensamblador 68000 propio con sintaxis compatible con vasm. Reensambla las 7.617 instrucciones del
  programa original y salen idénticas byte a byte.

## Carpetas
| Carpeta | Contenido |
|---|---|
| `emulador\` | Emulador mínimo de System 16A (C + Python) y pruebas automáticas |
| `trabajo\` | ROMs originales, programa original/modificado, listado `shinobi.lst`, `salida\` para MAME |
| `trabajo\hack2j\` | Fuente del hack (`hack2j.s`), ensamblador `asm68k.py`, `aplicar_parche.py` |
| `trabajo\herramientas\` | `rom_tool.py` (ROMs ↔ programa) y `crear_paquete_hbmame.py` |
| `mame\` | Compilación de un MAME reducido con el set `shinobi2p` |
| `hbmame\` | Paquete para enviar a HBMAME (`shinobi2p_hbmame.zip`) y su contenido desplegado |
