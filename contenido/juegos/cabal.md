# Cabal, a 3 jugadores

**TAD, 1988** · set `cabal` · 68000 a 10 MHz · versión del 23-12-2026

Cabal ya era de dos jugadores a la vez. Este parche añade **un tercero**, de amarillo.

> **Todavía sin jugar por el autor.** Está probado con robots y comprobaciones automáticas en MAME, no por personas. Si encuentras un fallo, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

> **Importante:** la placa original no tiene mando para un tercer jugador, así que **el MAME normal no lo lee**. Con él se juega a dos, como el original. Para jugar a tres hay que compilar MAME con el set `cabal3p`: `python cabal3p.py <carpeta de MAME>` lo añade al código. Está en [`fuente/cabal`]({{REPO}}/tree/main/fuente/cabal). El lanzador detecta solo si tu MAME lo tiene.

| | |
|---|---|
| ![Cabal a tres](img/cabal/a_tres_1.png) | ![Cabal a tres](img/cabal/a_tres_2.png) |

## Cómo se juega

- **START 1** empieza uno; **START 2**, dos (2 créditos). **START 3** empieza P3 solo o entra en cualquier momento, también durante el mapa.
- Los créditos son comunes. P3 va de amarillo, con mira amarilla y su marcador arriba en el centro.
- Teclas de P3 por defecto: I, K, J, L para mover; Ctrl derecho, Mayús derecha e Intro para los botones; 3 = START y 7 = moneda.

## Lo interesante

- **El tercer jugador es una copia automática del segundo.** El juego tiene una copia del código para cada jugador. Un guion copia la de P2 a la ROM libre y cambia las direcciones: 109 referencias y solo 6 retoques a mano.
- **El mando se detecta solo:** si MAME no tiene el puerto de P3, la ROM funciona igual, a dos.
- **El autor de cada golpe va en 2 bits:** 1 es P1, 2 es P2 y el 3 estaba libre para P3.

## Cómo se probó

- **A uno y a dos jugadores, idéntico al original**, comparando la memoria vuelta a vuelta con las mismas entradas. A dos, las 20 fases, el final y los récords.
- Tres robots por las 20 fases y el final, al 100 % de velocidad, en un MAME 0.289 compilado en Linux.
- Relevos, *continue* y firma de los tres.

## Límites conocidos

- La dificultad a tres es la que el original usa a dos.
- P3 firma el récord después de P1 y P2, en el panel de "PLAYER 1".
- La moneda de P3 no hace sonido.
- La compilación del driver en Windows está sin comprobar.

## Código fuente

[`fuente/cabal`]({{REPO}}/tree/main/fuente/cabal): `cabal3p.s`, `build.py`, `cabal3p.py` (el parche para el código de MAME) y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/cabal/NOTAS_JUEGO.md).
