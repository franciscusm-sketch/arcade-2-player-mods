# Rygar

**Tecmo, 1986** · set `rygar` (US set 1) · Z80 a 6 MHz · versión del 24-12-2026

Dos guerreros con el *diskarmor*, el segundo de azul. El original es **por turnos**; el parche los pone **a la vez**.

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

| | |
|---|---|
| ![Rygar a dos](img/rygar/a_dos_1.png) | ![Rygar a dos](img/rygar/a_dos_2.png) |

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito, y así vuelve también quien agota las vidas.
- Vidas, puntos, armas y vida extra son de cada uno.
- Quien cae vuelve junto al otro con 3 segundos de inmunidad. Si caen los dos, se repite el tramo.
- La pantalla avanza con quien empuja. Si alguien la frena casi un segundo, se reúne con su compañero.
- En las cuerdas subís y bajáis juntos, con el mando de cualquiera.
- Los premios de ronda y el del final son para los dos.

## Lo interesante

- **El jugador no se mueve:** está clavado en la pantalla y se mueve el mapa. Los enemigos dan por hecho la velocidad, así que la cámara va a esa velocidad o parada.
- **Las escenas, de una vez:** todas esperan en la misma rutina. Con un solo gancho, P2 sale en todas.
- **Código en la ventana de datos:** el Z80 ejecuta parte del parche desde una zona pensada para leer mapas.

## Cómo se probó

- **A un jugador, idéntico al original** en 11 tramos de 20.000 fotogramas.
- **P2 solo contra el P1 original:** idéntico en 10 rondas.
- Robots a dos en las 27 rondas, jefe final y final completo. En MAME 0.264, partida a dos.

## Límites conocidos

- En las rondas 1, 6 y 25 hay algún segundo suelto al 80–90 % de velocidad.
- En la ronda 27, P2 lleva otro color, porque el jefe usa el suyo.
- Si los dos lleváis la invencibilidad, la cuenta atrás comparte sitio.
- Desaparece el modo por turnos.

## Código fuente

[`fuente/rygar`]({{REPO}}/tree/main/fuente/rygar): `rygar2p.asm`, `build.py` y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/rygar/NOTAS_JUEGO.md).
