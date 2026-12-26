# Arkanoid II

**Taito, 1987** · set `arknoid2` (World) · dos Z80 a 6 MHz · versión del 26-12-2026

Dos naves, la segunda turquesa, y las bolas de los dos en el mismo muro. El original es **por turnos**; el parche los pone **a la vez**.

**Aquí las reglas cambian de verdad.** En casi todos los juegos de esta web solo se ha añadido un jugador, y lo que varía es la dificultad. Este se ha pensado para **jugar en equipo**: las bolas son de los dos y conviene salvar también las del otro. Si prefieres cada uno con su bola, mira [Arkanoid](juego-arkanoid.html).

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

| | |
|---|---|
| ![Arkanoid II a dos](img/arknoid2/a_dos_1.png) | ![Arkanoid II a dos](img/arknoid2/a_dos_2.png) |

## Qué cambia en la jugabilidad

| | Original y Arkanoid 1 a dos | Arkanoid II a dos |
|---|---|---|
| De quién es la bola | De quien la saca | **Del último que la toca:** cambia a su color y le da los puntos a él |
| Cuándo se muere | Al quedarte sin tus bolas | Solo cuando no queda **ninguna** bola, de nadie. Entonces explotan las dos naves |
| Quién pierde la vida | El que se queda sin bolas | Solo **el que se quedó antes sin bolas de su color**. El dueño de la última en caer la conserva |
| Quedarse sin bolas | Pierdes una vida | Sigues jugando: toca una del compañero y vuelves a tener bola |
| Bolas nuevas (cápsula D y otras) | Todas tuyas | **De colores alternos:** una para quien cogió la cápsula, otra para el compañero, y así |

- **Por qué así:** quedarte sin bolas no te elimina, así que hasta el último momento hay remontada; y coger la D ayuda a los dos, no solo a uno.
- **También hay algo de pique:** cada bola que tocas pasa a ser tuya. Si le quitas todas al compañero, la vida la perderá él.
- **Los jefes** tienen regla aparte: si un disparo alcanza a uno, explotan los dos, pero pierde la vida el alcanzado.
- **Una cápsula que hubo que cambiar:** la D solo salía con una bola en juego. A dos sale también cuando hay una por jugador; si no, casi no se vería.
- Con un solo jugador, nada de esto se aplica: es el juego original.

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito, y así vuelve también quien agota las vidas.
- P1 es la nave naranja, con bolas amarillas. P2, la turquesa, con bolas turquesas. Cada ronda empieza con una bola para cada uno.
- El láser, la nave ancha y demás son solo para quien coge la cápsula.
- Por la puerta sale cualquiera, y cobran los dos.
- P1 juega con el ratón o las flechas y P2 con otro ratón o con D y G. Para continuar: fuego + START.

## Lo interesante

- **Bolas con dueño:** en vez de repetir el juego para cada uno, como en el primero, aquí hay un solo montón de bolas y se apunta de quién es cada una.
- **Pilas de 32 bytes:** cada tarea del juego tiene muy poca memoria de trabajo, y el original ya se pasa un poco. La partida a dos lleva la suya aparte.
- **Animaciones a la vez:** mientras la nave de P1 aparece o explota, la de P2 es una copia desplazada y con otro color.

## Cómo se probó

- **A un jugador, idéntico al original** en las 34 rondas y 180.000 fotogramas.
- **P2 solo contra el P1 original:** 11 de 12 partidas iguales; en la otra, un fotograma de diferencia.
- Robots con unas 380 muertes, los dos jefes, el final y las firmas. En MAME 0.264, partida a dos. También se ha abierto en GroovyMAME 0.287.

## Límites conocidos

- Con 20 o 32 bolas el juego va a la mitad de velocidad. El original también se frena, algo menos con 20.
- Ya no hay partida por turnos: START 2 es siempre a la vez.

## Código fuente

[`fuente/arknoid2`]({{REPO}}/tree/main/fuente/arknoid2): `ark2_2p.asm`, `build.py` (con su ensamblador; se monta con tu propia ROM) y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/arknoid2/NOTAS_JUEGO.md).
