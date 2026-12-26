# NOTAS_JUEGO — Kicker / Shao-lin's Road (set `kicker`) a 2 jugadores simultáneos

Objetivo acordado con el usuario: que funcione en **MAME sin modificar MAME**, cambiando solo el
contenido de las ROM del programa (mismos nombres y tamaños). No hace falta que funcione en la placa
real. Por tanto **no se usa la zona `$4000–$5FFF`** (MAME la mapea como ROM, pero llenarla exige
cambiar el driver).

## Máquina (comprobado)

- CPU MC6809E a 1,536 MHz, sin cifrar. Píxel 6,144 MHz, 384×264 → 60,606 Hz, **96 ciclos por línea,
  25.344 por fotograma**. IRQ (HOLD) en la línea 240; NMI cada 32 líneas si el bit 1 de `$0000` está
  activo (el juego no la activa en la demo ni jugando: `ctrl0` se queda con el bit 1 a 0; por confirmar
  en todas las fases).
- Programa: `477l03.d9` ($6000, 8 KB), `477l04.d10` ($8000, 16 KB), `477l05.d11` ($C000, 16 KB).
- Vectores: RESET `$B853`, IRQ `$620D`, NMI `$A75C`.
- DP = `$2A` (variables de página directa en `$2A00–$2AFF`). Pila del juego: `LDS #$29C0`.
- Entradas: `$0700` SYSTEM, `$0701` P1, `$0702` P2 (activas a nivel bajo). DIP por defecto en MAME:
  DSW1 `$FF`, DSW2 `$5A`, DSW3 `$0F` ("Upright Controls" = Single).
- Vídeo: tiles en `$3C00` (vram) / `$3800` (color); scroll por columnas (4..31) en `$2000`; banco de
  paleta en `$1800`; color en PROM. Monitor girado (ROT90).
- **Objetos:** `$3100–$33FF`, 24 huecos de 32 bytes (+0 activo, +4 posición horizontal en pantalla,
  +6 vertical, +8 dibujo, +9 atributo: bits 0-3 color, bit 6 no-volteo X, bit 7 volteo Y).
  `$8FA1` construye con ellos la tabla `$30A0` (4 bytes por hueco) y la IRQ la copia a la **RAM de
  sprites real**: `$2800+offs` (atributo, Y) y `$3000+offs` (X, dibujo), offs 46..0 de 2 en 2. MAME
  dibuja desde ahí; el sprite 0 queda encima.
- **Uso de huecos jugando** (todas las fases medidas, 0_0 a 2_0): 0–1 jugador (cabeza/cuerpo), 2–3
  ataques del jugador, 4 raro, 5–14 enemigos (por parejas), 17–18 objetos de la segunda vuelta,
  22–23 efectos y animación de muerte. **15, 16, 20 y 21 no se usan nunca jugando** (20/21 solo en la
  demo, con `X=$3390`, igual que P1 usa `X=$3110`).
- **NMI:** el juego la activa (`ctrl0`=2) en parte de cada fase jugando (60-70 % de los fotogramas).
  El emulador registra en qué interrupción ocurre cada acceso para no confundirlo con la rutina
  interrumpida.

## Arranque y suma de ROM

- `$B853`: chequeo de RAM y de ROM. Sumas de 16 bits (byte a byte, con acarreo a A) guardadas en
  `$FC63` (D9: $6000–$7FFF), `$FC65` (D10: $8000–$BFFF), `$FC67` (D11: $C000–$FFFF, incluye la propia
  tabla; `$FC69–$FC6A` parecen bytes de compensación). Si falla, `LBNE $B853`: **reinicio en bucle**.
  El aplicador de parches debe recalcular las tres y compensar D11 con un byte libre.

## Estructura del programa

- Todo el juego corre en la **IRQ** (`$620D`): copia `$30A0` → `$2800/$3000`, sonido (`$AE97`), lee
  entradas (`$626B`: `$2A30` sistema, `$2A31` P1, `$2A32` P2, invertidas, con historial `$33..$37`),
  monedas (`$6290`) y ejecuta el estado `$2A02` por la tabla `$BAFD`.
- Bucle principal (`$61BF`): cola de tareas en `$2B40–$2B7F` (texto, etc.), tabla `$BA9F`.
- Estados `$2A02`: 0 = inicio (`$6335`), 1 = demo/créditos (`$635E`), 2 = partida (`$65EA`),
  3 = (rama de servicio en la IRQ, `$634C`/`$B453`).
- Subestados de partida `$2A08` (tabla `$BD79`): 0 `$6700`, 1 `$676D`, 2 `$67A5` (presentación de
  fase), 3 `$683E`, **4 `$6850` jugando**, 5 `$6A3C`, **6 `$6AC9` muriendo**, 7 `$6C1A` tras morir
  (reinicia fase, cambia de turno o acaba).
- Jugando (`$6850`): `$6E7B` (elige mando), `$7613`, `$AFA1`, `$8FF6`, `$68DF` (cámara), `$69AE`
  (dibuja columnas de fondo al desplazar), `$8F92`, `$8FA1`.

## Créditos y modo alterno

- `$2A21` créditos, `$2A41` juego libre. `$635E`: START1 → `$2A1C/$2A1D` = 0/0 (un jugador);
  START2 (2 créditos) → `$2A1C`=0, `$2A1D`=1 (dos alternos). `$2A1E` = partida en curso.
- **`$2A1C` = jugador actual** (0/1). **`$2A1D` = partida a dos.**
- **Bloque del jugador actual: `$2A78–$2AB7` (64 bytes)**; almacén del otro: **`$2BC0–$2BFF`**.
  `$6E49` los intercambia (usa la pila como temporal). `$6E19` los borra al empezar. `$2A78` = vidas
  (por confirmar el resto del bloque: puntos en `$2A81..`, fase, daño...).
- Cambio de turno: `$6E36` (intercambia bloques, `$2A1C` ^= 1).
- Mando (`$6E7B`): `$2A38` = `$2A31` (P1) o `$2A32` (P2) según `$2A1C`, **solo** si DSW3 bit 1
  (`$2A2F`&2) o cabina cocktail (`$2A43`); con "Upright Controls: Single" los dos usan el de P1.
  `$2A39` = valor anterior.

## Fases

- `$2A79` paso dentro de la vuelta (0-4), `$2A7A` vuelta. El fin de fase es el subestado 5 (`$6A3C`),
  que avanza `$79/$7A`. Para pasar de fase en las pruebas: `$2A08`=5, `$2A0B`=0, `$2A0E`=0 (el mismo
  camino que el juego; comprobado hasta la vuelta 2 sin cuelgues). Estados `states/stage_V_P.st`.

## Qué lee y escribe cada rutina de "jugando" (medido, sin NMI)

- `$761C` (jugador): escribe huecos 0–3 (`$3100–$317F`), `$2AD2` (objetivo de cámara), cola de
  tareas, efectos 22/23 y un byte de algunos enemigos (`$31B8`...). Lee `$2A98`, `$2A9A-9B` (bloque),
  `$2AB9`, `$2AC2`, `$2A20`, `$2A42`, `$2A38-39` (mando) y posiciones de enemigos.
- `$90AF`: golpes jugador↔enemigos (escribe jugador y enemigos).
- `$A3F7` (IA de enemigos): **del jugador solo lee `$3104`** (posición horizontal).
- `$AFA1`: lee `$3104/$3106` y el +0 de `$3380/$33A0` (huecos 20/21: hay que revisar por qué).
- `$8FF6`: puntos/vidas (`$2A7E-82`, `$2A87`), `$3130-31`, efectos.
- `$68DF` (cámara): mueve el +4 de los 24 huecos (también los de P2).
- `$8FA1`: tabla de sprites.

## Más datos del jugador y del juego (comprobados)

- Mando: `$7F96` calcula pulsaciones nuevas con `$2A38 & ~$2A39` (`$2A38` lo pone `$6E7B`).
- El jugador se crea al empezar la fase en `$746B` (activo `$80`, +4 `$80`, +6 `$20/$30`, dibujos
  `$08/$00`, `$310A`=`$C1FF`); el resto de campos a 0. Esa es la plantilla para crear a P2.
- Inicio de partida `$6709`: inicializa **los dos** bloques (P1 en `$2A78`, P2 en `$2BC0`): vidas
  (`$2A40`), puntos `$2A81-84` / `$2BC9-CC`, vida extra `$2A7D-80` / `$2BC5-C8`.
- Puntos: **tarea 4** de la cola (`$65F2` encola, `$6FCC` ejecuta en el bucle principal): suma a
  `$2A81` y dibuja en `$3F60` (P1) o `$3CE0` (P2) según `$2A1C`. Récord en `$2AF0-F3`.
  La tarea se encola desde la rutina del jugador (`$7B07`), así que en el contexto de P2.
- Vida extra por puntos: `$900A` (dentro de `$8FF6`). Muerte: `$2AC2` → `$68CE` (subestado 6).
- Tiempo de la fase: `$2A85` (16 bits). Con menos de `$0280`, `$3068`=1; a 0, muerte.
- Daño del jugador: `$3101` (0..3, 4 = OUT); el marcador "DAMAGE" se dibuja en `$7715` en una
  posición fija.
- Cámara: posición en el mundo = `+4` + `$2AD0/1`. `L6936` lleva `$3104` hacia `$2AD2` (≈`$80`), con
  la cámara entre 0 y `$70`. En el borde de la fase el juego deja al jugador en `+4` ≈ `$15`.
- Tabla de sprites `$8FA1`: empaqueta solo los huecos activos (del 23 al 0) en `$30A0` y rellena el
  resto con Y=0; `$8FB5` hace el relleno.
- **Objetos recogibles (huecos 18-21):** `$B030` (recoger) y `$B1AD` (mover) recorren los cuatro
  huecos y tratan como objeto a cualquiera activo; `$B120` y `$B3DA` los crean solo en huecos vacíos.
  Por eso 20/21 no estaban libres del todo aunque nunca se vieran ocupados.
- `$2A1E` = partida en curso (0 = demo: el jugador lo mueve la grabación de `$6E9B`).

## Diseño de P2 (implementado en el hito 1)

- P2 en los huecos **20/21** (cabeza/cuerpo); sus partes 2/3 (pierna, estrella) en RAM `$29C2`
  (64 bytes) y se añaden a la tabla de sprites solo si queda sitio. 15/16 **no** sirven: los usa el
  objeto de premio (`$7666`, cuando `$3133`=2). Con P2 jugando, los bucles de objetos recogibles usan
  solo 18/19 (`ITEMN`); con un jugador, los cuatro como siempre.
- Datos de P2 en el almacén del modo alterno (`$2BC0`...) y en `$2ADA-DD` (mando, muerto, cámara).
- Cada fotograma, en "jugando": ejecutar `$761C` (y la parte de jugador de `$90AF`/`$8FF6`) una segunda
  vez con el contexto de P2 intercambiado (huecos 0–3 ↔ P2, bloque `$2A78` ↔ `$2BC0`, mando).
- Enemigos: antes de cada enemigo en `$A3F7`, `$3104` = posición del jugador más cercano.
- Cámara: objetivo = punto medio; límites para que nadie salga de pantalla.
- Muerte: reaparecer junto al compañero sin reiniciar la fase; partida acabada solo sin nadie.
- Marcador: el de 2P del modo alterno, siempre visible; daño y vidas de P2.
- Color de P2: el color 0 de sus sprites pasa a `P2COL` (3 por defecto) al construir la tabla; el
  2 (parpadeo) se deja. Los colores 10-15 no tienen transparente; los enemigos usan 0 y 1.
- Puntos de P2: la tarea 4 encolada con `$2A1C`=1 lleva el bit 7 en B; la tarea suma entonces a
  `$2BC9` y dibuja en la zona de P2.
- Inicio de partida: `P2ACT` se borra (`$670C`); START2 en el título deja `P2PEND`.
- RAM del hack: `$29C2-$2A01` (P2X) y `$2AD6-$2AEF` (página directa). Solo las borra el reinicio.
- Presupuesto de CPU: de media sobra ~43 % del fotograma (~10.900 ciclos). Falta medir el peor caso.

## Espacio de ROM (sin tocar MAME)

- Libre: `$FC6B–$FFEF` = **901 bytes**.
- Recuperable sin cambiar el juego: el chequeo de RAM/ROM del arranque (`$B853–$BA3B`, ~490 bytes;
  se puede dejar una inicialización mínima de ~40). Solo desaparece la pantalla "ROM CHECK".
- Reserva (solo con permiso del usuario): el **modo de servicio** (entrada `$B453`, código hasta
  `$B852` y datos `$F8E5–$FC62`), unos 1.900 bytes.
- Estimación del hack: 1.000–1.500 bytes. **Hito 1: 508 bytes usados, quedan 393 en la zona libre.**

## Construcción

- `tools/build.py`: ensambla `hack/kicker2p.asm`, comprueba que solo toca la zona libre o ganchos
  (`ORG $xxxx ; GANCHO`), recalcula las sumas de arranque (compensa en `$FC69/$FC6A`) y escribe
  `out/roms/kicker/` (set completo) y `out/programa.bin`. `--null` reproduce el original exacto.
  Comprobado en el emulador: sin corregir las sumas se reinicia en bucle; corregidas arranca.

- Jugador: huecos `$3100` (cabeza) y `$3120` (cuerpo). Al morir, `$6AEF` los copia a `$33C0/$33E0`.
- Cámara: `$2AD0/$2AD1` posición (16 bits, hasta `$0070`), `$2AD2` objetivo, `$2AD3` desplazamiento
  del fotograma (se suma al campo +4 de los 24 huecos), `$2AD4` scroll del hardware.

## RAM libre candidata (no escrita tras el arranque en ~80.000 fotogramas de partidas)

`$29C0–$2A01` (66, justo encima de la pila), `$28CB–$28F5` (43), `$2AD6–$2AF9` (36), `$2862–$2876`
(21), `$2A3E–$2A4F` (18). Falta confirmar que tampoco se **leen** (zonas inicializadas al arrancar,
como la tabla de récords `$2B00–$2B3F`, no están libres).
`$28FB–$295F` está justo bajo la pila: no usar.

## ROM libre

- `$FC6B–$FFEF`: 901 bytes de `$FF` en D11. Hay fragmentos de código muerto sueltos (por ejemplo
  `$61FF`, 14 bytes; `$641C`, 15 bytes) que se pueden recuperar.

## Herramientas (carpeta `tools/`)

- `mkstates.py` regenera todos los estados; `stages.py` pasa de fase; `slots.py` uso de huecos;
  `measure.py` qué lee/escribe cada rutina; `romuse.py` mapa de ROM usada.

- `emu/k6809.c` + `kemu.py`: emulador (núcleo 6809 propio). `video.py`: capturas. `coverage.py`,
  `ramfree.py`: cobertura y mapa de RAM. `dis6809.py`, `mklst.py`: desensamblado (`work/kicker.lst`).
  `asm6809.py`: ensamblador (validado con `test_asm.py`: las 8.386 instrucciones del original y el
  programa entero, byte a byte).
- `tests.py`: batería (arranque, regresión a 1 jugador, entrada de P2, mandos independientes,
  puntos, estrés en 11 fases, game over). `mkcheat.py` genera `cheat/kicker.xml`.
- Los estados guardan la memoria entera, **ROM incluida**: `kemu.load_state` repone la ROM del
  emulador al cargar (si no, un estado del original devuelve la ROM original).
- Lee el estado solo en un punto seguro: `k.sync()` / `k.runs(n)` paran en el bucle principal, fuera
  de la IRQ (si no, se puede leer a mitad del intercambio de P1/P2).
- Estados en `states/` (se regeneran con `mkstates.py`): `credit1`, `credits2`, `1p_play`, `2p_alt_play`, `stage_V_P`.


## Hito 2 (implementado)

- **Papeles:** principal = huecos 0/1 (el juego original lo trata como "el jugador"), secundario =
  huecos 20/21. `$2A1C` = identidad del principal (0 = P1, 1 = P2). Mando, puntos, vidas y color
  siguen a la identidad. Si muere el principal y el otro sigue vivo, `SWAP` permanente (cambio de
  papeles) y el muerto pasa a secundario. Muerte "de verdad" (`$68CE`) solo sin nadie más o con el
  tiempo agotado.
- **Secundario muerto** (`ODEAD`, 120 fotogramas: parpadea 60, oculto 60): vida menos en `$2BC0`;
  reaparece junto al principal con `OINV` (invulnerable 120 fotogramas). Sin vidas: `P2ACT`=0;
  vuelve con el START que falte.
- **Enemigos:** `TARGETS` (cada 4 fotogramas) elige el jugador más cercano por pareja de enemigos
  (`$2AE0-E4`, con histéresis de 16). Filtros en las cabeceras de `$90C9` y `$9940`. Pasada 1 normal
  (principal); después, **un solo intercambio de contexto por fotograma**, y con él: rutina del
  secundario (`$761C`), su vida extra (`$900A`), contacto (`$992B`) y los enemigos que van a por él
  (`$90BE`). `$3031/$3032` (agarrado) son de cada jugador.
- **CPU:** el intercambio completo de contexto cuesta unos 2.100 ciclos (8 bytes por vuelta). Antes
  se hacía 4 veces por fotograma y se comía el 38 %: con dos jugadores se perdía el 4 % de los
  fotogramas. Ahora se pierde menos del 1 % (`tools/lag.py`).
- **Cámara a dos:** propia (`CAM`): lleva el punto medio a `$80` a 3 píxeles por fotograma como mucho
  y aplica el desplazamiento con `$68E4`. La del juego vuelve a centrar de golpe en sus límites
  (`$6999`): con dos jugadores eso daba saltos.
- **Vidas en el marcador:** `$72E1` (tareas 9 y 11) sustituido por `LIVES`: P1 en `$3FA2`, P2 en
  `$3D22` (números en `$3F62` / `$3CE2`).
- **Fin de fase:** la pose "GUTS!" del principal usa los huecos 20/21 para el bocadillo. El secundario
  se aparca en 15/16 (`PARK`) copiando la pose del principal cada fotograma.
- **GAME OVER** sin "PLAYER ONE/TWO" (`$6BC9` salta el segundo texto). Textos: tabla `$BE6C`, ASCII
  menos `$30` (`@` = espacio, `/` = posición, `?` = fin).
- **Espacio:** se quitaron el chequeo de RAM y el de sumas de ROM del arranque. Zonas libres:
  `$FC47-$FFEF`, `$B7E1-$B852`, `$B8D3-$B96C`, `$B98F-$B9F0`, `$B9FE-$BA1C`. `build.py` coloca solo
  cada rutina (trozos que empiezan con `* --- `) en esas zonas. Quedan ~44 bytes; reserva: el modo de
  servicio (con permiso del usuario).
- Pendiente: un solo indicador DAMAGE, proyectiles y jefe solo contra el principal, objetos solo para
  el principal.

## Hito 3 (implementado)

- **Modo de servicio quitado** (con permiso): `$BA24 BEQ→BRA` deja `$33FF`=0 siempre. Libera el
  código `$B453-$B7AE` y sus datos `$F8E5-$FC46` (comprobado: el juego normal no los lee).
  `$B7AF-$B7E0` (borrado de pantalla) se usa al arrancar y se conserva.
- **Temporizadores por jugador de `$9042`** (`$3102`, `$3158`→`CLR $3032`, `$3159`, `$3130/$3131`):
  el original solo los cuenta para el principal (desde `L8FF6`). `$3032` = "golpe en curso": mientras
  no es 0, `L992B` (`$9995`) ignora los contactos. Sin contarlos para el secundario, este quedaba
  inmune tras el primer golpe. `PTIM` los cuenta en la pasada del secundario. Los temporizadores de
  los huecos 22/23 (`$905C`, `$9097`) son comunes y NO se duplican.
- **`$8FC2`** (añade un hueco a la tabla de sprites) es común a todos los que construyen la tabla
  (`$65B2`, `$686F`, `$6A48`, `$6AD5`, `$6DE9`): el color de P2 se pone ahí (`ATTR`), según el hueco
  y `$1C`. Color 0→4, color 2 (parpadeo de poca energía, `$7632`)→5.
- **Fin de fase:** la pose GUTS usa también los huecos 2/3 (brazos). El secundario aparcado en 15/16
  copia cada fotograma la pose, el piso y la posición del principal ±$1C; sus brazos van en P2X y se
  añaden en la tabla del fin de fase (`$6A48` → `SPRTABE`).
- **Animación de muerte:** la n.º 7 de la tabla `$C1E3` (`L6623` arranca, `L662A` avanza; dos dibujos
  que se alternan), cabeza en el hueco y cuerpo a +$10 en X (como `$6B42`). Se usa en 20/21.
- **HUD:** filas de texto 0-3 fijas (la 4 en adelante se desplaza con el fondo). Fila 3 = DAMAGE
  (`L724C` dibuja los 9 dibujos de `$C0C0` en `$3D83`), boxes por color en `$3E23-$20·n`
  (`$7721`, `$7B7E`, `$7BA6`), OUT en `$39C3` (`$773A`, `$6B57`) y parpadeo de OUT en `$6B83`.
  Cabezas de enemigos restantes en `$3E62` (`LA5E8`, cada fotograma). Con dos: P1 fila 2, P2 fila 3,
  cabezas fila 1, rótulos 1P/2P en columnas 11/10. Las columnas 22-25 las usan los iconos de vidas.
- **Rótulos y puntos:** `$61CA` (bucle principal) hace parpadear solo el rótulo del jugador `$1C`
  ("1P" en `$3FA0/$3F80`, "2P" en `$3D20/$3D00`). El rótulo y los puntos de P2 (`$3CE0`, con `L7031`)
  solo los pinta `$6EF3` si `$6B` (partida alterna). El hack los pinta al entrar (`SECSC`) y deja fijo
  cada fotograma el rótulo del secundario (`SECLBL`).
- **Montador:** `build.py [carpeta o kicker.zip]`; funciona en la carpeta del juego y en `fuente/kicker`
  del repositorio (todo en la misma carpeta, con `asm6809.py`, `isa6809.py` y `kemu.py`).
