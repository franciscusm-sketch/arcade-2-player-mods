# Tiger Road

**Capcom, 1987** · set `tigeroad` (US) · 68000 a 10 MHz · versión del 24-12-2026

Dos monjes con hacha. El segundo lleva pantalón verde y, al volar, capa morada.

> **Todavía sin jugar por el autor.** Está probado con robots y comprobaciones automáticas en MAME, no por personas. Si encuentras un fallo, [cuéntalo aquí]({{ISSUE}}).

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
- **Quien abre la salida manda:** el código que viene después solo mira a un jugador, así que tiene que ser ese.

## Cómo se probó

- **A un jugador, idéntico al original**, comparando la memoria vuelta a vuelta con las mismas entradas. 90.000 vueltas (con el monedero abierto en las dos).
- Dos robots por todos los tramos, los jefes de las cinco fases, el entrenamiento y el final, en MAME 0.264.

## Límites conocidos

- El objeto de invencibilidad protege a los dos.
- Quien entra a mitad hereda las mejoras, pero empieza con el arma básica.
- A un jugador hay una diferencia: el monedero queda abierto.

## Código fuente

[`fuente/tigeroad`]({{REPO}}/tree/main/fuente/tigeroad): `tr2p.s`, `build.py` y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/tigeroad/NOTAS_JUEGO.md).
