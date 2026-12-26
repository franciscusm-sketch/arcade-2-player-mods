# Arkanoid

**Taito, 1986** · set `arkanoid` (World, older) · Z80 a 6 MHz · versión del 25-12-2026

Dos naves y dos bolas contra el mismo muro. La segunda nave es la dorada. El original es **por turnos**; el parche los pone **a la vez**.

**Es el Arkanoid de siempre, con dos jugando al mismo tiempo:** cada uno con su bola y sus vidas. Si buscas uno en el que haya que ayudarse, mira [Arkanoid II](juego-arknoid2.html), que tiene otras reglas.

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

| | |
|---|---|
| ![Arkanoid a dos](img/arkanoid/a_dos_1.png) | ![Arkanoid a dos](img/arkanoid/a_dos_2.png) |

## Qué cambia en la jugabilidad

| | Original | A dos jugadores |
|---|---|---|
| Turnos | Juega uno y, al morir, el otro | Los dos a la vez, en el mismo muro |
| Perder una vida | Al caer tu última bola | Igual: **muere quien pierde las bolas de su color**. Al otro no le pasa nada |
| Después de morir | La ronda vuelve a empezar con los ladrillos que quedaban | La partida no se para: esa nave explota y vuelve con otra bola |
| Bolas del compañero | No hay | Botan también en tu nave: puedes salvársela, pero sigue siendo suya, con sus puntos |
| Cápsulas | Para ti | Solo para quien la coge |

Los niveles, los enemigos y la dificultad son los originales, así que con dos naves es más fácil.

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito, y así vuelve también quien agota las vidas.
- Cada uno tiene su bola, sus vidas, sus puntos, su cápsula activa y sus disparos. La bola de P1 brilla en azul y la de P2 en dorado.
- Las naves se cruzan sin chocar y las bolas botan en cualquiera de las dos: **puedes salvar la bola de tu compañero**. Los puntos son del dueño de la bola.
- La cápsula es de quien la coge. Por la puerta sale cualquiera, y cobran los dos.
- P1 juega con el ratón o las flechas y P2 con otro ratón o con D y G. Para continuar: fuego + START.

## Lo interesante

- **El bucle entero, dos veces:** el parche corre toda la partida dos veces por fotograma, una por jugador, cambiando 102 bytes. Los dos jugaban ya en la primera versión.
- **Dos mandos giratorios por un solo chip:** el microcontrolador lee un mando u otro según una línea; el parche la cambia y lo lee dos veces.
- **Solo 16 sprites en toda la placa:** el parche tiene su propia lista, con prioridades. Lo primero que se sacrifica son las sombras.
- **Un juego que se vigila:** suma su propio código a media partida y lo compara con copias. Los fallos no saldrían al arrancar, sino varias rondas después.

## Cómo se probó

- **A un jugador, idéntico al original** en las 33 rondas, comparando la memoria con las mismas entradas.
- **P2 solo contra el P1 original:** 11 de 12 partidas idénticas; en la otra, una puerta se abre un instante antes.
- Robots a dos en las 33 rondas, Doh y el final. En MAME 0.264, partida a dos con el microcontrolador real.

## Límites conocidos

- Con la pantalla muy cargada, enemigos o disparos pueden parpadear.
- Ya no hay partida por turnos: START 2 es siempre a la vez.
- MAME pide aparte una pieza interna del microcontrolador (`m68705p5`). El parcheador la saca de tu propio zip.

## Código fuente

[`fuente/arkanoid`]({{REPO}}/tree/main/fuente/arkanoid): `ark2p.asm`, `build.py` (con su ensamblador; se monta con tu propia ROM) y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/arkanoid/NOTAS_JUEGO.md).
