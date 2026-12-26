# Cabal, a 3 jugadores

**TAD, 1988** · set `cabal` · 68000 a 10 MHz · versión del 23-12-2026

Cabal ya era de dos jugadores a la vez. Este parche añade **un tercero**, de amarillo.

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

> **Importante:** la placa original no tiene mando para un tercer jugador, así que **el MAME normal no lo lee**. Con él se juega a dos, como el original. Para jugar a tres, [descarga el MAME ya preparado](#mame-para-tres-jugadores). El lanzador detecta solo si tu MAME vale para tres.

| | |
|---|---|
| ![Cabal a tres](img/cabal/a_tres_1.png) | ![Cabal a tres](img/cabal/a_tres_2.png) |

## Qué cambia en la jugabilidad

| | Original | Con el parche |
|---|---|---|
| Jugadores | 2 a la vez | 3 a la vez; con uno o dos, idéntico al original |
| Vidas, granadas, puntos y vidas extra | de cada uno | de cada uno, también P3 |
| Al morir | reaparece y la fase sigue | igual |
| Si caen todos en un jefe | la pelea empieza de nuevo | igual, pero basta con que quede en pie uno de los tres |
| Quedarse sin vidas | el compañero sigue | siguen los que queden; el caído vuelve con su START y un crédito |
| *Continue* | cuando no queda nadie | igual; también vale START 3 |
| Premios | del que los coge | igual |
| Puntos de un enemigo | del que lo derriba | igual; si dos aciertan en el mismo instante, de uno solo |
| A quién disparan | a uno de los dos o al aire | a uno de los tres o al aire |
| Dificultad | sube al jugar a dos | a tres, la misma que a dos |

Se nota sobre todo en los jefes: tres disparando a la vez y más margen para que quede alguien en pie.

## Cómo se juega

- **START 1** empieza uno; **START 2**, dos (2 créditos). **START 3** empieza P3 solo o entra en cualquier momento, también durante el mapa.
- Los créditos son comunes. P3 va de amarillo, con mira amarilla y su marcador arriba en el centro.
- Teclas de P3 por defecto: I, K, J, L para mover; Ctrl derecho, Mayús derecha e Intro para los botones; 3 = START y 7 = moneda.

## MAME para tres jugadores

**[Descargar `mamehacks` 0.289 (Windows 10 o posterior, 64 bits, 17 MB)](descargas/mamehacks_0289c.zip)**. Sirve para Cabal, Golden Axe, Pang y Super Pang.

1. Copia `mamehacks.exe` en la carpeta de un MAME normal completo, donde está `mame.exe` con todas sus subcarpetas. No sustituye a nada: se llama distinto.
2. Arrástralo encima del lanzador del juego. Lo recuerda para la próxima vez.

Es una versión modificada y no oficial de MAME, solo con esos cuatro juegos: para los demás, usa el MAME normal. No lleva ninguna ROM. Windows puede avisar de que no conoce el programa, porque no está firmado.
Dentro del zip van la licencia (GPL v2) y los cambios sobre el [código de MAME 0.289](https://github.com/mamedev/mame/tree/mame0289), para quien prefiera compilarlo.

## Compilar

Solo si no quieres usar el de la descarga, o si no tienes Windows. Hace falta el código de MAME (probado con la versión 0.289) y, en Windows, MSYS2 con sus herramientas de compilación.

1. `python cabal3p.py <carpeta de MAME>` añade el set `cabal3p` y el mando de P3. No toca los sets originales, guarda copia de lo que cambia y se puede repetir.
2. `make SUBTARGET=mamehacks SOURCES=src/mame/seibu/cabal.cpp REGENIE=1` compila un MAME pequeño, solo con este juego.
3. Arrastra el `mamehacks.exe` resultante encima del lanzador.

Para tener también Golden Axe en el mismo ejecutable, añade su driver a `SOURCES`, separado por una coma.

## Lo interesante

- **El tercer jugador es una copia automática del segundo.** El juego tiene una copia del código para cada jugador. Un guion copia la de P2 a la ROM libre y cambia las direcciones: 109 referencias y solo 6 retoques a mano.
- **El mando se detecta solo:** si MAME no tiene el puerto de P3, la ROM funciona igual, a dos.
- **El autor de cada golpe va en 2 bits:** 1 es P1, 2 es P2 y el 3 estaba libre para P3.

## Cómo se probó

- **A uno y a dos jugadores, idéntico al original**, comparando la memoria vuelta a vuelta con las mismas entradas. A dos, las 20 fases, el final y los récords.
- Tres robots por las 20 fases y el final, al 100 % de velocidad, en un MAME 0.289 compilado en Linux.
- Relevos, *continue* y firma de los tres.
- El `mamehacks.exe` de la descarga es el que usa el autor. MAME arranca con él, P3 entra con su moneda y su START, y acepta los 12 trucos.

## Límites conocidos

- La dificultad a tres es la que el original usa a dos.
- P3 firma el récord después de P1 y P2, en el panel de "PLAYER 1".
- La moneda de P3 no hace sonido.
- Izquierda y derecha a la vez cuelgan el juego, también el original. MAME lo impide si no activas `joystick_contradictory`.

## Código fuente

[`fuente/cabal`]({{REPO}}/tree/main/fuente/cabal): `cabal3p.s`, `build.py`, `cabal3p.py` (el parche para el código de MAME), `cabal3p_nuevo.bin` (el código ya ensamblado, para montar sin ensamblador con `--bin`) y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/cabal/NOTAS_JUEGO.md).
