# NOTAS_JUEGO — Ghosts'n Goblins (gngb), hack de 2 jugadores simultáneos

## Hardware y ROM
- **CPU:** MC6809 a 1,5 MHz, unos 25.000 ciclos por fotograma.
  - Toda la lógica del juego va dentro de la IRQ de VBLANK (`$65C4`, RTI en `$65FA`).
  - El bucle principal solo ejecuta tareas encoladas (`$6909`).
- **Memoria:**
  - ROM fija: `$6000-$7FFF` (gg4+$2000) y `$8000-$FFFF` (gg3).
  - Banco en `$4000-$5FFF`:
    - bancos 0-3 = gg5 + n·$2000;
    - banco 4 = gg4 `$0000`;
    - selección en `$3E00`.
  - El banco activo no se guarda en RAM.
- **Checksums:** tabla en el banco 3, `$5FF0`. Los recalcula `tools/build.py`.

## RAM original relevante
- **P1 Arthur:** `$0500-$052F` (X=`$0510`).
  - `-10,X` X; `-7,X` Y; `-13/-12` estado/subestado; `-16` activo.
  - `25,X` = contador de trozos de armadura (no de lanzas); `30,X` = plataforma en la que está.
- **Armas P1:** 4 × `$40` desde `$0530`.
- **Enemigos:** 40 × `$30` en `$0880`.
- **Fijos:** 30 × `$20` en `$1000`.
- **Datos por jugador:**

  | Dirección | Contenido |
  |---|---|
  | `$60` | vidas |
  | `$63-65` | vida extra |
  | `$68-6B` | puntos |
  | `$73` | arma |
  | `$90` | muerte |
  | `$99`, `$AC`/`$AD`/`$AE` | armadura, invulnerabilidad, dirección del golpe |

  El bloque `$60-$8F` se intercambia con `$0440-$046F` en el modo alterno original (`$6888`).
- **Partida:** `<$26` = 2 jugadores alternos, `<$27` = jugador actual, `<$28` = partida (0 = demo).
- **Entradas:** `<$42` sistema, `<$46` P1, `<$48` P2. `$691C` copia la del jugador actual a `<$4B`.
  - `$691C` se llama con el banco 3 activo (juego) o con el 4 (secuencia de la llave, `$7476`/`$74B1`).
- **Estados (`<$08` dentro de `$70E3`):**
  - 1 = juego (`$7245`);
  - 2 = fin de fase (`$72C9`); el jugador tiene que tocar la llave, `$74B1`;
  - 3 = muerte/reinicio.
- **Muerte del jefe:** `$E844` → `$E851` pone `<$08=2`.
- **Sonido de muerte:** `$9BAC` (golpe) y `$F77D` (caída) → `$7A19` (fin de partida) / `$7A29` (muerte); cortan la música.

## Diseño del hack
- **P2 completo en RAM libre:**

  | Dirección | Contenido |
  |---|---|
  | `$1C00-$1CFF` | armas P2 |
  | `$1D00-$1D2F` | Arthur P2 (X=`$1D10`) |
  | `$1D30-$1D35` | contexto DP de P2 (`$99`, `$AC`, `$AD`, `$AE`, `$90`, `$73`) |
  | `$1D40-$1D74` | variables del hack (ver `src/gng2p.asm`) |

- **Rutinas originales reutilizadas:** se llaman con X/Y = P2, intercambiando el contexto (CTXIN/CTXOUT, SWAPV).
- **Llamadas lejanas:** `FAR2` (ROM fija) salta del banco 4 al 2 y vuelve al 4. Todos los que lo llaman están en el banco 4.
- **Espacio libre usado:**

  | Zona | Libre | Usado |
  |---|---|---|
  | ROM fija `$FF11-$FFF7` | 231 | 225 |
  | banco 2 | 1300 aprox. | 1162 |
  | banco 3 | 494 | 397 |
  | banco 4 | 457 | 456 |

  El banco 4 está lleno: lo nuevo, al banco 2 mediante FAR2.
  - Ojo: en el banco 2, `$5C30-$5CBF` se lee como tabla.
- **Ganchos:** la lista completa está en `ganchos.txt`.
- **1 jugador = original:** todos los ganchos toman el camino original si `P2ON=0`. Se comprueba con la regresión de RAM.

## Cambios de esta entrega
- **Fallo encontrado:** la secuencia de la llave se colgaba. El gancho de `$6924` (SELIN, banco 3) se ejecutaba con el banco 4 activo y borraba la entrada.
  - **Arreglo:** en `$5E37` hay una entrada con la misma dirección en los dos bancos:
    - banco 3: `JMP SELIN`;
    - banco 4: SELIN4, sin JOIN.
- **Jefe muerto con P1 esperando a reaparecer:** antes se colgaba, porque solo P1 puede coger la llave. Ahora `$E851` → ENDLVB lo hace reaparecer.
- **Música de muerte:** DSNDX/DSNDP1 la omiten si el compañero sigue vivo.
- **Banco de pruebas:** `gx.load` ya no pisa la ROM al restaurar un estado. Antes, los estados guardados con una ROM anterior ejecutaban código viejo.

## Rendimiento (ciclos de IRQ, 1500 fotogramas)

| Caso | Media | p95 | Fotogramas por encima de 25.000 |
|---|---|---|---|
| Original 1J | 18.022 | 20.804 | 1 |
| Hack 1J | 18.849 | 21.702 | 2 |
| Hack 2J | 23.542 | 27.790 | 461 |

Con 2 jugadores la IRQ se pasa del fotograma en uno de cada tres. Se ejecutan todas las IRQ, pero al bucle principal le queda poco tiempo. Hay que mirar en MAME si se nota.

## Versión 2 (beta-testing): cambios y datos nuevos
- **RAM nueva:**

  | Dirección | Contenido |
  |---|---|
  | `$1D75` | VXOK: cámara a dos ya inicializada en la fase |
  | `$1D76/$1D77` | contadores "fuera de pantalla por arriba" |
  | `$1D78` | MAPPV: botones del fotograma anterior en el mapa |
  | `$1D79/$1D7A` | HSW/HSWCC: marcador con los puntos cambiados de lado, y CC guardado |

- **ROM libre nueva:**
  - Banco 1, `$5EB0-$5FE7` (relleno de ceros). Solo lo lee la suma de control (PC `$1A23`, copiada a RAM); comprobado jugando las 7 fases y la demo.
  - Banco 2, `$5C95-$5CBF`. La tabla leída es `$5C33-$5C94`.
  - Banco 3, `$5E02-$5E36`, el hueco antes de la entrada común `$5E37`.
  - **Ojo:** `$5FF0-$5FFF` del banco 3 es la tabla de sumas de control. `build.py` ahora da error si se escribe ahí. Antes no avisaba, la tabla pisaba código y el juego se colgaba.
- **FAR2** con banco: `FDB $8000+destino` → banco 1; si no, banco 2. Siempre vuelve al banco 4.
- **Textos** en el banco 3:
  - Cada registro es `[dirección pantalla (2)][atributo][texto]0`. El índice está en `$48DD` y la impresora en `$489B`; con B bit 7 se borra.
  - Tareas del bucle principal (`$6909`, D = tarea·256 + parámetro). La tabla de rutinas está en `$6188`:
    - 0 = marcador completo (borra la pantalla);
    - 2 = texto B;
    - `$0C` = sumar puntos (tabla `$5457`; B=0 suma 0 desde `$2C-$2F` y solo repinta).
- **Pantallas:**
  - Logotipo: `$5180` (banco 3), 4 filas × 22 desde `$2106`. El subtítulo va en `$2182`.
  - Mapa entre fases: estado 0, subestado 2 (`$71C7`, nivel 6 `$71FA`), temporizador `<$09` = 300.
  - Presentación: `$7A6B` (banco 4, `<$71=0`). Dibuja en `$7AC7` (Arthur `$0510`, princesa `$15C2`, `$0540`). La princesa X está en `$15B8`; su visible, en `$15B3`.
- **Partida:**
  - Modos `<$05` (tabla `$70F1`):
    - 0 = empezar (`$6C03` borra nivel/puntos);
    - 1 = juego;
    - 2 = récord;
    - 3 = nombre;
    - 4 = continuar (`$7813`; `$7882`: disparo + START con crédito, `$6C33` repone vidas y puntos).
  - Muerte con reinicio: estado 3, `$77A5` (`DEC <$60`).
  - Nivel elegido: escribir `<$72` mientras `<$28=1`, `<$71=0` y `<$08=0` (en la presentación).
- **Cámara:**
  - X: `$819E` pone la cámara en objetivo−128 de golpe y dibuja una sola columna por cada cruce de 16 px. Por eso el objetivo virtual (VX) se limita a ±8 px por fotograma.
  - Y: la cámara ya va con tabla de velocidades (`$86C4`).
  - Muerte por caída: Y − `<$9E` ≤ 32.
- **Trucos para puntuar en un "hueco" ajeno:** intercambiar los bytes de puntos (`$68-$6B` ↔ `$0448-$044B`) y `<$27`, llamar a la rutina original y deshacer, con las IRQ cortadas (SWSC). Lo mismo para el marcador al empezar la fase (HUDN/HUDE).
- **Rendimiento a dos:** media de unos 21.800 ciclos por IRQ y p95 de 29.000. En la prueba se pierden unos 29 de 1.500 fotogramas (2 %).

## Versión 3: cambios y datos nuevos
- **Tareas del bucle principal:**
  - El despachador (`$6171`) deja **A=3** (lo usa para poner el banco 3, guardado en `<$D9`), así que el número de tarea no llega en A.
  - Las tareas 7 (vidas, `$513B`) y 8 (cuadro del arma, `$523F`) se han desviado en la tabla (`$6196/$6198`) a TASK7F/TASK8F, en la ROM fija `$77EC`.
  - Esas entradas ponen `<$D9`=2 y el banco 2, llaman a TASK7B/TASK8B y vuelven al banco 3. La IRQ repone al salir el banco que diga `<$D9`.
  - **Las tareas no deben tocar U:** la del reloj (`$52B9`) lo usa como pila (`PSHU`). SWSC/SWID cambiaban U y el reloj escribía encima de los puntos de P1.
- **ROM fija libre nueva:** `$77EC-$7812`, la rutina de cambio de jugador del modo alterno. Ya no se usa: `<$26` siempre vale 0 y sus dos llamadas (`$77D7`, `$78F9`) se han cambiado por `BRA`.
- **ROM libre nueva:**
  - Banco 2, `$48C0-$4AFF`: ceros antes de la tabla de objetos de `$4B00`. Sin lecturas, salvo la suma de control.
  - Banco 1, `$4FE0-$4FFF` y `$57C8-$57FF`.
- **Marcador:**
  - Cuadro del arma: marco 4×4 (tabla `$5295`, atributo `$0E`) e icono 2×2 (tabla `$52A5`, atributo `$0F`).
  - Colores del icono: `$51FB` + arma·8 → paleta 15 (`$04BC` RG / `$04FC` B). Las paletas de texto son `$0480-$04BF` RG y `$04C0-$04FF` B, 4 colores cada una.
  - A dos, el icono de P2 usa la paleta 7, que no usan ni el juego ni los textos.
  - Vidas: filas 28-29, cabezas `8A 8B / 9A 9B`, atributo `$0D`. Se pintan vidas−1 (como mucho 7, y 5 a dos).
- **Disparadores ocultos:**
  - Objetos fijos con rutina `$E3BF`. Se disparan si el jugador está a ±12 px en X (y en Y; hay que saltar).
  - El tipo 0 (`$E402`) crea el caldero/armadura en `$1612` (objeto de tipo 0, cogido en `$E79E`). Antes solo salía si `<$AC` (sin armadura).
  - Gancho `$E3CB` → TGC: el jugador más cercano.
- **Coger la armadura (`$E7A6`):** con el contexto de quien la coge (`$98F3` mira `<$AC`).
- **Presentación:**
  - Copias de `$0500` (Arthur) y `$0530` (su armadura, en el hueco de armas de P2 `$1C00`), reflejadas alrededor de la princesa.
  - Los sprites se reflejan alrededor de la X en pantalla de cada objeto: x' = 2·(X−`<$9C`) − 16 − x, y se cambia el bit 2 del atributo.
- **Constructor:**
  - Comprueba que cada tramo no se pasa de su hueco (B1FIN, B2NFIN...).
  - El ensamblador rechaza etiquetas repetidas: antes cogía la última sin avisar.

## Versión 4 (26-12-2026): color de P2 y código en la carpeta
- **Dos versiones de la ROM:**
  - `roms\gngb.zip`: P2 morado (paleta 2).
  - `roms_mismo_color\gngb.zip`: P2 con los colores de P1 (`P2COL EQU $00`).
  - Solo cambian `gg4` (un byte, `ORA #P2COL` en DRAWA) y la suma de `gg5`.
  - Se lanzan con `jugar_2p.bat` y `jugar_2p_mismo_color.bat`. La variable `CARPETA_ROMS` del `.bat` elige la carpeta.
- **Paletas de sprites (medido a dos en las 7 fases, 4.668 fotogramas):**
  - P1 usa la 0.
  - La 2 la usan siempre otros sprites (zombis, etc.).
  - La 1 está libre en el 69 % de los fotogramas y la 3 en el 16 %.
  - Las paletas de sprites están en RAM (copia en `$16B2` RG / `$16F2` B, se suben a `$3840`/`$3940` en `$6693`).
  - **Idea no hecha:** cambiar en cada fotograma a una paleta libre con la armadura dorada, comprobando el fotograma actual y el anterior porque los sprites van con un fotograma de retraso.
    - Haría falta unos 100 bytes de ROM que ya no quedan.
    - Cuando no hubiera paleta libre, P2 cambiaría de color de golpe.
- **El código ya está en el disco:** `2p\fuente` (`src\gng2p.asm`, `tools\` y, en la raíz de `fuente`, los `st_*.pkl` que usan algunas pruebas; esos no se publican porque llevan RAM del juego). Antes solo estaba en el entorno de Claude.
  - Montar: `python fuente\tools\build.py --zip ..\gng.zip --out build`.
  - Versión con el mismo color: cambiar `P2COL` a `$00` en una copia del fuente.
- **Tablas del juego en el hack:** FRTAB, ICTAB y WPTAB son `RMB` y las rellena `build.py` desde la ROM original (`COPIAS`). El fuente no lleva datos sacados de la ROM.

## Pendiente
- Fases 3-7: solo probadas por encima a dos (el usuario las ha probado por encima el 26-12).
- Optimizar la IRQ con 2 jugadores.
- P2 no se dibuja durante la secuencia de la llave.
- Si P2 muere mientras P1 espera a reaparecer, suena la música de muerte; queda por comprobar que la música vuelve.
- Mostrar las vidas de P2.
- Paquete HBMAME: driver, IPS, ZIP, README, capturas. Solo cuando se pida.
