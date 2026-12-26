# Flying Shark

**Toaplan / Taito, 1987** · set `fshark` (World) · 68000 a 7 MHz · versión del 25-12-2026

Dos biplanos, el segundo naranja, en el matamarcianos de Toaplan (*Sky Shark* en Estados Unidos). El original es **por turnos**; el parche los pone **a la vez**.

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

| | |
|---|---|
| ![Flying Shark a dos](img/fshark/a_dos_1.png) | ![Flying Shark a dos](img/fshark/a_dos_2.png) |

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito, y así vuelve también quien agota las vidas.
- Vidas, bombas, arma, disparos y puntos son de cada uno.
- Si cae uno, reaparece junto al otro con 3 segundos de inmunidad. Si caen los dos, se repite el tramo.
- Despegan y aterrizan en pareja, y cada uno cobra sus bombas.
- Si los dos hacen récord, firma primero P1 y después P2.

## Lo interesante

- **Pareja de vuelo:** en despegues y aterrizajes manda uno con el código original y el otro le acompaña.
- **Sin el escalón de velocidad:** si una vuelta se pasaba de tiempo, el original perdía un fotograma entero. A dos se pasó de perder un 25 % en los picos a un 2–4 %.
- **ROM llena:** el sitio sale de las pantallas de servicio, que se pierden.

## Cómo se probó

- **A un jugador, idéntico al original** en 12.000 vueltas, con muertes y *continue*.
- **P2 solo contra el P1 original:** iguales durante las tres vidas.
- Dos vueltas a dos por todas las zonas, en MAME 0.264. Velocidad del 98–100 %; en lo más cargado, 96–97 %.

## Límites conocidos

- Se pierden las pantallas de servicio y la prueba de memoria del arranque.
- Quien vuelve tras quedarse sin vidas empieza de 0.
- Se dibujan como mucho 7 bombas por jugador, aunque puedes llevar 10.

## Código fuente

[`fuente/fshark`]({{REPO}}/tree/main/fuente/fshark): `fs2p.s`, `build.py` y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/fshark/NOTAS_JUEGO.md).
