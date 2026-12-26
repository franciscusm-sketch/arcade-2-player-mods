# Black Tiger

**Capcom, 1987** · set `blktiger` (US) · Z80 a 6 MHz · versión del 24-12-2026

Dos bárbaros con mayal y cuchillos. El segundo va de verde. El original es **por turnos**; el parche los pone **a la vez**.

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

| | |
|---|---|
| ![Black Tiger a dos](img/blktiger/a_dos_1.png) | ![Black Tiger a dos](img/blktiger/a_dos_2.png) |

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito, y así vuelve también quien agota las vidas.
- Vidas, energía, puntos, zenny, llaves, pociones, arma y armadura son de cada uno.
- Si cae uno, reaparece junto al otro con 3 segundos de inmunidad. Si caen los dos, se repite el tramo.
- En la **tienda** compra primero quien libera al hombre de piedra y después el otro, cada uno con su mando y su dinero.
- La cámara va al punto medio. Si insistes contra el borde, tu compañero aparece a tu lado.
- Las puertas y las mazmorras las cruzan los dos.

## Lo interesante

- **Una cámara para cada uno:** en el original no se mueve el jugador, sino el fondo. Cada bárbaro cree tener su propia cámara y la de verdad es la media.
- **Colores prestados que tenían dueño:** la paleta de P2 parecía libre en las 8 fases, pero la usan los jefes grandes. Con ellos, P2 cambia a otra. Los robots mataron a los 8 jefes sin notarlo: se vio al mirar las capturas.
- **Un fallo dormido del original:** a veces cambia el comportamiento de un objeto que ya no existe y toca al que ocupa su sitio. A dos salía más; está protegido solo en ese modo.
- **Casi sin sitio:** quedan 117 bytes libres en la parte fija de la ROM.

## Cómo se probó

- **A un jugador, idéntico al original** en 16 partidas de 12.000 fotogramas.
- Robots en todas las zonas de las 8 fases, y los 8 jefes vencidos por P1 y por P2, en un emulador propio.
- En MAME 0.264: partida a dos, mandos y un jefe.
- El autor, por encima, en su GroovyMAME 0.287. Falta una partida completa jugada a mano.

## Límites conocidos

- A dos va al 92–98 % de velocidad de media. Con la pantalla muy cargada baja a ratos al 60 %.
- A dos caben 24 objetos pequeños a la vez, en lugar de 33.
- El modo de prueba dirá que tres ROM están mal: es normal.

## Código fuente

[`fuente/blktiger`]({{REPO}}/tree/main/fuente/blktiger): `bt2p.asm`, `build.py` y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/blktiger/NOTAS_JUEGO.md).
