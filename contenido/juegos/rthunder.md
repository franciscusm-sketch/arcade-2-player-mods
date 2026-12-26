# Rolling Thunder

**Namco, 1986** · set `rthunder` (rev 3) · 2 × 6809 a 1,536 MHz (placa Namco System 86) · versión del 26-12-2026

Dos agentes a la vez contra Geldra, donde antes se jugaba por turnos. P1 lleva camisa roja; P2, azul.

> **Sin jugar aún.** De momento solo lo han jugado robots, así que puede haber fallos que ninguna prueba ha visto. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

| | |
|---|---|
| ![Área 1, a dos](img/rthunder/a_dos_1.png) | ![Área 2, a dos](img/rthunder/a_dos_2.png) |
| ![Área 3, a dos](img/rthunder/a_dos_3.png) | ![Área 5, a dos](img/rthunder/a_dos_4.png) |

## Qué cambia en la jugabilidad

| | Original | A dos |
|---|---|---|
| Turnos | alternos | los dos a la vez; con uno, la misma partida que el original |
| Vidas, energía, balas, ametralladora y puntos | de cada uno | de cada uno; los puntos, para quien dispara |
| Si cae uno | se repite el tramo | vuelve junto al otro al cabo de 1 segundo, con 3 de inmunidad |
| Si caen los dos | — | se repite el tramo |
| Quedarse sin vidas | turno del otro, o continuar | el otro sigue; se vuelve con START y un crédito |
| Enemigos | van a por el jugador | van a por el más cercano |
| Puertas y munición | las usa el jugador | entra uno cada vez, y la munición es de quien la coge |
| Tiempo | del jugador | el mismo para los dos |
| Cámara | sigue al jugador | no deja a nadie fuera de la pantalla |

La dificultad es la misma, así que a dos es más fácil.

## Cómo se juega

- **START 1** empieza uno; **START 2**, dos (gasta dos créditos).
- El que falta entra cuando quiera con su START y un crédito.
- Si uno frena al otro contra el borde 0,7 segundos, aparece junto a su compañero. Si cada uno tira para su lado, no pasa nada: la cámara se queda quieta.
- Al acabar firman los dos, y continúa quien pulse su START.

## Lo interesante

- **Dos procesadores que se esperan.** Uno mueve a los jugadores y otro lleva el marcador y parte de los enemigos, y se turnan sesenta veces por segundo. P2 usa el código de P1, y sus datos solo se cambian mientras el otro procesador está parado.
- **La cámara solo sabe decir «no».** Antes de mover el fondo, el juego pregunta si queda mapa. Si avanzar dejaría fuera al compañero, ahora contesta que no queda, y el jugador anda por la pantalla como al final del área.
- **Una compra que nadie usaba.** El microcontrolador de las monedas ya sabía cobrar créditos en plena partida, pero el juego nunca se lo pide. Cobraba 3; con 9 bytes cobra 1, y así entra el segundo jugador.
- **P2 es el último enemigo.** Ocupa la ficha 39 y última de la tabla de enemigos, que ahora solo reparte las demás.
- **El fotograma perdido.** Si una vuelta se alarga, el original borra el aviso del fotograma siguiente y lo pierde entero. A dos, el aviso se atiende al entrar: en la zona más cargada, de un 30 % de fotogramas perdidos se pasó a un 6 %.

## Fallos por el camino

Todos los encontraron las pruebas, y todos están corregidos.

**El reinicio silencioso.** La máquina se reiniciaba sola de vez en cuando, y como el robot volvía a empezar la partida, parecía que todo iba bien. Se vio al contar cuántas veces arrancaba.

**Uno de los reinicios ya estaba en el original.** Los enemigos se crean por pasos. Si el fotograma cambia justo a mitad, el juego ve uno a medio hacer, lo borra y pierde la cuenta. Es rarísimo, pero ahora no puede pasar, tampoco con un jugador.

**Un enemigo en el sitio de P2.** Con la tabla llena, un enemigo se quedaba con la ficha de P2 mientras este esperaba para volver.

**Dos en la misma puerta.** Si entraban a la vez a por munición, se la cruzaban. Por eso ahora entra uno cada vez.

## Cómo se probó

- **A un jugador, comparado con el original** con las mismas entradas: igual, salvo de 1 a 3 momentos por cada 4.000 en que un enemigo o un trozo de fondo se carga un fotograma antes.
- **P2 solo contra el P1 original:** se comporta igual en las 10 áreas.
- **Dos robots** por las 10 áreas, el jefe final, el final y la vuelta al título.
- **36 partidas largas a dos,** sin cuelgues ni reinicios.
- Entrar a mitad, caer uno, caer los dos, firmar y continuar con cada START.
- **Velocidad:** 99–100 %; en lo más cargado del área 6, 93–95 %. Ahí el original, con uno, baja al 81 %.

Todo en MAME 0.264.

## Límites conocidos

- Falta una partida con personas, y escuchar el sonido: las pruebas van en silencio.
- Los robots no llegaron a la salida de las áreas 4, 7 y 8; con un solo jugador tampoco. La 2 y la 10 las acabaron empezando a mitad.
- La cara de P2 sale oscura. Los colores están en una memoria fija de la placa, y ese es el juego de colores que mejor le queda.

## Código fuente

[`fuente/rthunder`]({{REPO}}/tree/main/fuente/rthunder): `cpu1.asm` y `cpu2.asm` (el código nuevo de cada procesador), `build.py` (el montador), `tools/` (ensamblador y desensamblador), `pruebas/` (los robots) y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/rthunder/NOTAS_JUEGO.md).

Se monta con eso y tu ROM: `python3 build.py rthunder.zip salida`. Solo necesita Python.
