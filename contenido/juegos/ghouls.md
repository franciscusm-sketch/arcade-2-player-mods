# Ghouls'n Ghosts

**Capcom, 1988** · set `ghouls` (World) · 68000 a 10 MHz (placa CPS-1) · versión del 24-12-2026

Dos Arthur a la vez en la segunda parte de Ghosts'n Goblins. El segundo lleva la armadura verde.

> **Todavía sin jugar por el autor.** Está probado con robots y comprobaciones automáticas en MAME, no por personas. Si encuentras un fallo, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

| | |
|---|---|
| ![Ghouls'n Ghosts a dos](img/ghouls/a_dos_1.png) | ![Ghouls'n Ghosts a dos](img/ghouls/a_dos_2.png) |

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito, y así vuelve también quien agota las vidas.
- Vidas, armas, armadura, magia y puntos son de cada uno.
- Si cae uno, reaparece junto al otro con 3 segundos de inmunidad. Si caen los dos, se repite el tramo.
- Si uno se queda atrás y frena la pantalla, se reúne con el otro sin perder vida.
- Cualquiera coge la llave, y el arma final vale la lleve quien la lleve.

## Lo interesante

- **Enemigos en dos pasadas:** su código lee al jugador en unos 400 sitios. En vez de tocarlos uno a uno, cada enemigo corre entero con los datos del jugador al que persigue.
- **Plataformas para dos sin reescribirlas:** la rutina original se llama dos veces, una por jugador.
- **Las lenguas de la fase 4** arrastran a cada uno por su lado, también si están en dos de sentido contrario.
- **Un contador que parecía del jugador** era de los esqueletos: al duplicarlo, salían el doble.

## Cómo se probó

- **A un jugador, idéntico al original**, comparando la memoria vuelta a vuelta con las mismas entradas.
- **P2 solo contra el P1 original:** se comporta igual.
- Robots por todas las fases, cambios de fase, llave, final y *continue*, en MAME 0.264.

## Límites conocidos

- **Los jefes de las fases 4 y 5 y Lucifer no se han llegado a derrotar en las pruebas.** Los robots pelean con ellos sin cuelgues.
- En la partida perdida solo firma el récord quien tiene más puntos.
- La presentación, el mapa y el final salen con un solo Arthur.
- Los puntos de un jefe de varias partes pueden ir al más cercano y no a quien lo remata.

## Código fuente

[`fuente/ghouls`]({{REPO}}/tree/main/fuente/ghouls): `gng2p.s`, `ganchos.py`, `build.py` y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/ghouls/NOTAS_JUEGO.md).
