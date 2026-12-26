# Slap Fight

**Toaplan / Taito, 1986** · set `slapfigh` (A77, clon de `alcon`) · Z80 a 6 MHz · versión del 25-12-2026

Dos naves, la segunda celeste, en el matamarcianos de armas acoplables de Toaplan. El original es **por turnos**; el parche los pone **a la vez**.

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

| | |
|---|---|
| ![Slap Fight a dos](img/slapfigh/a_dos_1.png) | ![Slap Fight a dos](img/slapfigh/a_dos_2.png) |

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito, y así vuelve también quien agota las vidas.
- Vidas, armas, estrellas y puntos son de cada uno. Abajo hay dos filas de armas: la última es de P1 y la de encima, de P2.
- Al caer uno, vuelve junto al otro con 3 segundos de inmunidad. Si caen los dos a la vez, se repite el tramo.
- Las balas y los kamikazes van a por el más cercano. La estrella es de quien la coge.
- Al final firman los dos.

## Lo interesante

- **Código escondido en la ROM de sonido:** la principal estaba llena. El procesador de sonido copia el parche a la memoria compartida al arrancar.
- **Un juego que se vigila:** relee unos 40 bytes de su propio código por todas partes y se cuelga si cambian. El montador se niega a tocarlos.
- **La otra mitad de los sprites:** la placa dibuja 512 y el juego usaba 256. P2 usa los demás.

## Cómo se probó

- **A un jugador y con P2 solo, idéntico al original:** 7 partidas de 44.000 vueltas de cada tipo.
- 60 comprobaciones de funciones y robots a dos por las 40 áreas.
- En MAME 0.264: 9.000 fotogramas a dos al 99,9 % de velocidad.

## Límites conocidos

- Se pierden el modo de servicio y el modo por turnos.
- El secreto de morir sin puntuar solo funciona jugando uno solo.
- A dos, la mini-nave aliada no se maneja con el segundo mando.
- MAME pide aparte una pieza interna del microcontrolador (`m68705p5`). El parcheador la saca de tu propio zip.
- El juego está dentro del zip de `alcon`. Si tu romset es *split*, elige `slapfigh.zip` y `alcon.zip`.

## Código fuente

[`fuente/slapfigh`]({{REPO}}/tree/main/fuente/slapfigh): `slap2p.asm`, `build.py` y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/slapfigh/NOTAS_JUEGO.md).
