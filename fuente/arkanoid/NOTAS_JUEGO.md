# Arkanoid (World, older) a 2 jugadores — notas técnicas

## Ficha
- Set `arkanoid`: `a75__01-1.ic17` (0000–7FFF) y `a75__11.ic16` (8000–FFFF; el mapa solo llega a BFFF). Región en BFFF = 33.
- Z80 a 6 MHz, 384 × 264 líneas: **101.376 ciclos por fotograma, 59,19 Hz**. Sin cifrar. RAM C000–C7FF y E840–EFFF; vídeo E000; sprites E800 (16 de 8×16); AY.
- 68705 de protección (`a75__06`). MAME pide además `m68705p5/bootstrap.bin`: son los bytes 785–7F7 de ese mismo volcado (CRC f70a8620) y va en `roms`.
- Color en PROM. Pantalla girada: "x" de la RAM es la altura e "y" la horizontal, creciendo hacia la derecha.
- D008: bits 0–1 volteo, **2 = qué dial lee el 68705**, 3 monedero, 5 banco gráfico, 6 banco de paleta, 7 reset del 68705. D00C: START, monedas, semáforos (6 libre para escribir, 7 dato listo si 0). D010: botones (bit 0 P1, bit 2 P2).
- **Órdenes al 68705:** se manda `orden + tabla[7E98 + C4C7]`, con C4C7 sumando uno por orden. Orden 16 = leer el dial (dato y corrección). Si no recibe nada en unos 2 s se cuelga a propósito.

## Tareas (10, cooperativas, dentro de la IRQ)
`rst 30` arranca la tarea A, `rst 08` la mata, `rst 20` cede un fotograma, `rst 18` cede A fotogramas. Tabla en 0330.
0 = 9192 principal · 1 = 30F7 título · 3 = 3623 enemigos (8809 en Doh) · **4 = 05B5 partida** · 5 = 8082 editor de rondas (nadie la arranca) · 6 = 4EEA brillo de ladrillos · 7 = 76E2 textos de la historia.
Bucle de partida: 078E–09A1; el final de cada vuelta es 09A0.

## Variables
| Dirección | Qué es |
|---|---|
| C43A, C43B | Vaus: extremo derecho e izquierdo |
| C43D, C449, C455 (12 bytes) | bolas; +2 velocidad, +3 dirección, +B tiempo pegada |
| C461 / C47C | dial anterior / actual |
| C463–C468 | forma del Vaus (1 láser, 2 ancho) y transformación |
| C469, C46A | 2 = tres bolas · C46B–D bolas vivas |
| C47D–C4BC | copia de los sprites: sombras C47D, 81, 85; enemigos C489–A0; cápsula C4A1; bolas C4A5–B0; Vaus C4B1–BC |
| C4C0 | botón (bit 0 a 0 = pulsación sin atender) · C4C4 distinto de 0 = la IRQ lee el dial |
| C4CE | puerta abierta · C4D7 / C4DB puntos P1 / P2 |
| C4FE (3 × 3) | enemigos: bits 4–6 tocado · C658 cápsula (bit 7 cayendo) · C659 cápsula activa |
| ECFD | 0 = Doh vencido · ED6B golpes a Doh |
| ED6F | 4 = uno; bit 0 dos jugadores; bit 1 turno de P2 (decide a quién van los puntos) |
| ED71 vidas · ED72 ronda (0–32) · ED83 ladrillos · ED88 mapa | EF62 fin de vida · EF66 demo |

## Diseño a dos
- El bucle 085C–099D corre **dos veces por vuelta**, una por jugador, cambiando un contexto de 102 bytes (`SAVE`, `LOAD`, `SETC`). CT1 C150, CT2 C1C0, plantilla CT0 C230. Fuera del bucle siempre está cargado P1, salvo mientras P2 sale por la puerta.
- `DST[n]`: 0 vivo, 1 explota, 2 espera, FF fuera. `PASS` decide; `DSTEP` hace la muerte y la vuelta (copia la plantilla).
- `PADL`: cada bola prueba también el Vaus del otro. `LCAP`: la cápsula cae una vez por vuelta, en la pasada de quien la tenga encima. `AUT`: quién tocó a cada enemigo.
- `MIX`: lista propia de 16 sprites: Vaus, bolas y cápsula fijos; enemigos y disparos por turnos si no caben; sombras con lo que sobre. Color de P2: paleta 27, y 30 en Doh.
- `IRQT`: segunda lectura del dial con D008.2 a 1, botones por separado y copia de la lista. `RUNT`: si una vuelta se pasa del fotograma, la siguiente no espera.
- `GOVER`, `CONTB`, `CONT2`: firma de los dos y continuar.
- RAM del hack: C150–C3B9. Pilas de tareas por debajo de C11E.

## ROM
Zonas usadas: 18BF–1F42 (volcado de paleta de desarrollo), 8082–84A2 y 84D2–871E (editor de rondas). Quedan 165 bytes en 1E9D. Más si hiciera falta: modo de prueba, 2A66–2D57.
Los mapas de ronda (234 bytes) están **repartidos entre el código** y parecen relleno.

## Comprobaciones del juego (las respeta `build.py`)
- Sumas de 4 KB: páginas 0, 1, 2, 4, 6, 8 y 9; los bytes están en 14D3, 23B4, 3546, 5574, 75D7, 9DDE y A573. Se recalculan.
- El 68705 recibe la ROM entera al arrancar y mira la suma **y el número de bytes FF**. Se compensa en 3547–3623 y 33EA–342D.
- Nueve trozos de código se comparan con una copia (lista `CMP`): no se tocan.

## Probado
- Un jugador: 3 semillas × 60.000 fotogramas, 33 rondas, idéntico (solo cambia el fotograma en que se ve un dibujo a medias).
- P2 solo contra P1 original: 12 partidas; 11 idénticas y otra (ronda 5) con los mismos puntos y una puerta de enemigos que se abre una vuelta antes.
- 27 pruebas de función. Estrés: 11 partidas de 60.000 fotogramas con muertes, entradas y continuaciones, sin cuelgues.
- MAME 0.264 real con el 68705: partida a dos, y trucos de créditos y de elegir ronda.
- Velocidad: 99,7–100 % de media; peor segundo, 97 %. Carga del 62–74 % (original, 34–45 %).

## Pendiente
- El usuario lo ha probado por encima (26-12-2026): bien en general, puede quedar algún fallo pequeño. Ninguno concreto apuntado. El `.bat` es el de Ghouls'n Ghosts con otro juego; no se ha repetido la prueba con Wine. Sin paquete HBMAME.
