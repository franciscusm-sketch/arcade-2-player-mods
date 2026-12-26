# 1942 (Capcom, 1984) a 2 jugadores simultáneos: notas

**Versión del 26-12-2026.** Set `1942` (Revision B). MAME sin modificar, mismos nombres y tamaños. Cambian `srb-03.m3`, `srb-04.m4`, `srb-05.m5` (programa) y
`sb-8.k3` (PROM de color de sprites: filas 8 y 9, que el juego no usa, para el avión verde de P2; aprobado por el usuario).

## Uso
- `1942_2P/JUGAR_1942_2P.bat`: arrastra `mame.exe` una vez; luego basta con abrirlo. `PROBAR_CON_TRUCOS.bat`: igual, con trucos (Tab > Cheat).
- START2 con 2 créditos empieza a dos; START2 con 1 crédito entra a mitad. Quien agota las vidas vuelve con su START y un crédito.
- P1 disparo/rizo: Ctrl/Alt. P2: R/F/D/G y A/S (teclas de MAME por defecto).

## Reglas a dos
- Independiente para cada uno: vidas, rizos, disparo doble, escoltas, puntos, vida extra. Sin fuego amigo.
- Al caer uno, el otro sigue; reaparece a su lado con 3 s de inmunidad (parpadeo). Si caen los dos, -1 vida a cada uno y se repite el tramo.
- Enemigos: apuntan al que tienen más cerca en horizontal. Despegue y aterrizaje en formación (guía uno; el otro va a 18+18 puntos).
- Premio por porcentaje y de final para los dos; el de rizos, a cada uno por los suyos (el texto muestra los del guía).
- Marcador inferior: icono, vidas de reserva y rizos de cada uno en su lado. Los dos firman récord, cada uno con su mando.

## Límites conocidos
- El modo alterno original se sustituye por el simultáneo.
- Hay enemigos verdes del mismo tono que P2 (la PROM solo tiene 16 colores de sprite).
- Quien vuelve con otro crédito empieza a 0 y pierde la firma de su puntuación anterior.
- A dos, con una sola escolta viva al acabar la fase, vuelven las dos en la siguiente.
- Si faltan huecos de sprite, algún disparo de P2 puede no dibujarse un fotograma.
- Carga: aviones al 100 %; enemigos al 99-99,8 % de media, peor segundo 63-90 % según la partida, con dos robots disparando siempre.

## Máquina
Z80 a 3 MHz (50.304 ciclos/fotograma), sin cifrar. IM 0: `rst 10h` línea 240 (copia EB00-EB7F a CC00), `rst 08h` línea 109 (sonido).
Bancos en `C806`: 0 = srb-05 (el normal), 1 = srb-06, 2 = srb-07 (también el modo de servicio, ACFE). El juego cambia de banco siempre con `di`.
Multitarea: 16 tareas en `EFC0` (4 bytes); `rst 18` duerme B fotogramas, `rst 38` lanza la tarea A en BC, `rst 28` mata A, `rst 30` se mata.
La tarea de número menor interrumpe a las demás. 0 = jugador/flujo, 1 = enemigos y balas, 3 = aparición de enemigos, 4 = fondo.
Arranque: XOR de 0000-BFFF = byte `001C`; `build.py` lo compensa.

## Direcciones
- `E000` estado (bit 7 jugando, bit 2 continuar), `E001` jugadores, `E010/11` créditos (dos dígitos), `E048`/`E050` puntos P1/P2, `E040` récord.
- Jugador: `E10C-E10F` (código, color, x, y), `E101` vidas, `E110` vida extra, `E100` bit 0 = jugador, `E0A6` 1/2, `E093` rizando, `E09B` rizos,
  `E0A5` muerto/inmune, `E120`/`E130` escoltas, `E164` bit 7 doble, `E260` disparos (3 + 6 de escolta, 16 bytes).
- `E102` avance, `E103` fase (0-31), `E098` despegue, `E099` aterrizaje (1-7), `E7B4` jefe. Enemigos `E400` (16 x 48), balas `E300` (15 x 16).
- Rutinas: 1BF7 pasada del jugador, 2DF5 enemigos, 3425 disparos contra enemigo, 3396 enemigo contra avión, 3894 bala contra avión,
  6730 muerte, 14FE comienzo de fase, 1BDC fin del despegue, 6996 fin de partida, 6A8B firma, 12D1 puntos, 2D55 vida extra.
- Sprites hardware: 0-15 toda la pantalla; 16-23 y 24-31 solo una mitad cada uno (izquierda/derecha una vez girada).

## Hack (`fuente/1942_2p.asm`, montador `build.py`)
- Contexto alterno: el cargado vive en las variables originales; el otro en `XS` (E720), `XSW` (EC68), `XSP` (E780). Un solo cambio por fotograma:
  se hacen las dos pasadas y la tarea de enemigos ve a uno en los pares y al otro en los impares. Balas, cuerpos y disparos se comprueban para los dos siempre.
- Variables por jugador `E0B0-E0B8`; comunes `E0C8-E0DF` y `E0F2-E0F7`. Disparos de P2 en `E180-E20F`; la cola de sonido pasa de E200 a E240.
- Sprites de P2 colocados en la interrupción sobre los huecos libres de ese fotograma (`OV`). Pila propia en E224-E23F.
- **Autor de cada baja** (`PTSH`, `PTSF`, 26-12): la tarea del jugador interrumpe a la de enemigos y cambia el cargado a mitad de un choque. El autor sale de la tabla de la bala (IY), se
  apunta por enemigo en `ED58-ED87` (pila de la tarea 11, sin uso) y los puntos se dan con las interrupciones cerradas. El premio de la formación roja va a quien derribó el último.
- **Pila de la tarea 1** en `EDE8-EE48` (las de las 7 y 8, que nadie arranca): a dos le quedaban 2 bytes de 48. Tabla de pilas en `00D3`.
- `EWAIT`: si la vuelta de enemigos se pasa del fotograma por poco, la siguiente no espera otro entero.
- ROM: 7190-71FF, 7430-77FF y 6955-698D (fija); B500-BFFF de srb-05 (relleno que nadie lee). Libre: ver lo que imprime `build.py`.

## Montar y probar (Linux o WSL)
- Solo montar: `python3 build.py 1942.zip salida` (con `asm.py` y `z80dis.py` al lado; no hace falta nada más). Todo, con emulador: `bash fuente/montar.sh` y luego `python3 fuente/pruebas/...`
- `reg2.py`: a un jugador, idéntico al original (RAM, vídeo, sprites), 2 partidas de 200.000 fotogramas, 26 fases. Con CPU acelerada: a velocidad normal el azar depende de los ciclos.
- `solo3.py`: P2 solo contra P1 en la ROM original, 40.000 fotogramas. Diferencias conocidas: color de la explosión y a dónde apuntan los enemigos cuando ya no queda nadie.
- `func.py`: 30 comprobaciones. `repaso.py`: autor de golpes y puntos, sprites sin dueño y pilas (con la versión del 24-12 da puntos mal repartidos). `repaso2.py`: reaparecer y mando en 118 sitios,
  partidas sin tocar nada, 10 casos de firma y el final con cada uno de guía. `stress.py`: robots con muertes y entradas, y las 32 fases y el final. `ritmo2.py`: velocidad.
- MAME 0.264 real: partida a dos, fin de partida y trucos. Los `.bat`, con Wine y un MAME ficticio.
- Jugado por el usuario por encima en GroovyMAME 0.287 (versión del 24-12), sin fallos concretos. La del 26-12 la han jugado solo robots.
