# Solomon's Key

**Tecmo, 1986** · set `solomon` (US) · Z80 a 4 MHz · versión del 26-12-2026

Dos magos creando y rompiendo bloques en la misma sala. El segundo va de morado con capa amarilla. El original es **por turnos**; el parche los pone **a la vez**.

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

| | |
|---|---|
| ![Solomon's Key a dos](img/solomon/a_dos_1.png) | ![Solomon's Key a dos](img/solomon/a_dos_2.png) |

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito, y así vuelve también quien agota las vidas.
- Vidas, puntos, hadas y bolas de fuego son de cada uno. La sala, los bloques, la llave y el tiempo son de los dos.
- Si cae uno, vuelve junto al otro con 3 segundos de inmunidad. Si caen los dos, se repite la sala.
- Cualquiera abre la puerta y cualquiera sale: la sala acaba para los dos y ambos cobran el tiempo.
- No se puede crear un bloque encima del compañero ni de su bola de fuego. Quien se queda metido en la piedra se reúne con el otro sin perder vida.

## Lo interesante

- **Direcciones variables que ocupan lo mismo:** las rutinas del jugador leían siempre la misma dirección. El parche la hace variable sin gastar un byte más y las corre una vez por mago.
- **Rutinas más rápidas, con el mismo resultado:** la interrupción no daba para dos magos, así que se reescribieron tres rutinas del original.

## Cómo se probó

- **A un jugador, idéntico al original** en 5 partidas largas y 52 salas.
- **P2 solo contra el P1 original:** igual en la mayoría de salas. En el resto se separa un instante al morir o por el orden de las tareas.
- Robots en las 52 salas, la sala 50 y el final. En MAME 0.264, partida a dos.

## Cambios del 26-12-2026

- A veces la orden de un mago la hacía el otro, si coincidía con el final de una tarea del segundo. Era raro: hubo que forzarlo para verlo.
- Se podía crear un bloque encima de la bola de fuego del compañero.
- Los dos salieron de un repaso y tienen su prueba. Esta versión la han jugado robots; la anterior, también el autor. Si ya tenías el juego, vuelve a parchearlo.

## Límites conocidos

- En la primera sala, y donde no hay sitio al lado, los dos empiezan en la misma casilla.
- P2 no sale en las escenas sin control (entrada, salida y final).
- A dos no se pinta `ROUND`: ahí va el marcador de P2.
- Quien vuelve con otro crédito empieza de 0.

## Código fuente

[`fuente/solomon`]({{REPO}}/tree/main/fuente/solomon): `solomon_2p.asm`, `build.py` y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/solomon/NOTAS_JUEGO.md).
