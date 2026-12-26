# Tiger Road

**Capcom, 1987** · set `tigeroad` (US) · 68000 a 10 MHz · versión del 26-12-2026

Dos monjes con hacha. El segundo lleva pantalón verde y, al volar, capa morada.

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

> **Corregido el 26-12-2026** (sin rejugar aún por el autor): los dos pueden coger las escaleras, el gigante de la fase 1 ya no deja a nadie agarrado para siempre ni cuelga el juego, y la fase termina aunque estéis separados al morir el jefe. Si te descargaste la versión anterior, vuelve a parchear.

{{PARCHEADOR}}

| | |
|---|---|
| ![Fase 1 a dos](img/tigeroad/fase1.png) | ![Los dos volando](img/tigeroad/vuelo.png) |
| ![Escena final](img/tigeroad/final.png) |   |

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito, y así vuelve también quien agota las vidas.
- Energía, vidas, arma, puntos y vida extra son de cada uno. Las mejoras del entrenamiento, para los dos.
- Si cae uno, reaparece junto al otro al segundo y medio, con unos 3 segundos de inmunidad. Si caen los dos, se repite el tramo.
- Si estáis demasiado separados durante un segundo, el que está más lejos de la salida aparece junto al otro.
- El tiempo es común: si se agota, los dos pierden una vida.

## Lo interesante

- **Solo 2 cambios de jugador por fotograma:** primero juegan P1 y los enemigos que van a por él; después, P2 y los suyos.
- **El monedero estaba bloqueado:** el original no acepta monedas durante la partida. Se dejó abierto para poder entrar a mitad.
- **La barra de P2 la pinta el original:** se guarda la fila de P1, se deja pintar, se copia debajo y se repone.
- **Una lista que se gasta:** el jugador va tachando las escaleras al mirarlas. Con dos, el segundo encontraba la lista vacía y no podía subir.
- **El gigante distraído:** agarraba a uno, le quedaba más cerca el otro y cambiaba de objetivo. El primero se quedaba en el aire sin que nadie lo soltara. Los robots no lo notaron, porque el otro seguía jugando.
- **Quien abre la salida manda:** el código que viene después solo mira a un jugador, así que tiene que ser ese.

## Cómo se probó

- **A un jugador, idéntico al original**, comparando la memoria vuelta a vuelta con las mismas entradas. 90.000 vueltas en la primera versión y unas 43.000 en la corregida, con el monedero abierto en las dos; en una partida difiere una vuelta suelta, en la tarea que escribe los textos.
- Dos robots por todos los tramos, los jefes de las cinco fases, el entrenamiento y el final, en MAME 0.264.
- Cada escalera de la fase 1 con los dos jugadores y el otro en 10 posiciones: 160 casos, todos bien (antes, 119).

## Límites conocidos

- El objeto de invencibilidad protege a los dos.
- Quien entra a mitad hereda las mejoras, pero empieza con el arma básica.
- A un jugador hay una diferencia: el monedero queda abierto.

## Código fuente

[`fuente/tigeroad`]({{REPO}}/tree/main/fuente/tigeroad): `tr2p.s`, `build.py`, `pruebas/` y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/tigeroad/NOTAS_JUEGO.md).
