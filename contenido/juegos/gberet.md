# Green Beret

**Konami, 1985** · set `gberet` · Z80 a 3 MHz · versión del 26-12-2026

También conocido como Rush'n Attack. Un segundo soldado, de blanco, con su propio cuchillo. El original es **por turnos**; el parche los pone **a la vez**.

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

<div class="yt"><iframe src="https://www.youtube-nocookie.com/embed/KE6KeIRYUmo" title="Vídeo" allow="accelerometer; encrypted-media; gyroscope; picture-in-picture; fullscreen" allowfullscreen loading="lazy"></iframe></div>
<p class="pie">Vídeo del autor. <a href="https://www.youtube.com/watch?v=KE6KeIRYUmo">Ver en YouTube</a></p>

{{PARCHEADOR}}

| | |
|---|---|
| ![P2 se une a la partida](img/gberet/union_p2.png) | ![P2 con arma especial](img/gberet/arma6_p2.png) |
| ![Los dos entre fases](img/gberet/fin_fase.png) | ![Los dos en el rescate final](img/gberet/rescate.png) |

## Qué cambia en la jugabilidad

Las reglas son las del original; solo se añade un compañero. Lo que hubo que decidir:

| | Original (por turnos) | A dos |
|---|---|---|
| Al morir | Se repite el tramo | A los 2 segundos caes **junto al compañero**, en su mismo piso, con 3 segundos de inmunidad (parpadeas). Pierdes el arma especial, como en el original |
| Si caen los dos | — | Cada uno pierde su vida y se repite el tramo |
| Se acaba el tiempo | Pierdes la vida | Caen los dos |
| A quién atacan los enemigos | Al único soldado | Al que esté **en su piso** y, si no, al más cercano |
| Puntos, vidas, vida extra, armas y munición | Tuyos | **De cada uno**: el arma es de quien la coge |
| Fuego amigo | No hay | Tampoco |
| La pantalla | Avanza contigo | Avanza con el que va delante, sin dejar fuera al otro. Si el de atrás lo frena 1,5 segundos, se reúne con él sin perder vida ni arma |
| Música de muerte | En cada muerte | Solo cuando no queda nadie en pie |

- **Por qué así:** con dos soldados se cae más, y repetir el tramo cada vez castigaría al que sigue vivo.
- Con un solo jugador, nada de esto se aplica: es el juego original.

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito, y así vuelve también quien agota las vidas.
- P1 va de verde y P2 de blanco, cada uno con su mando. La munición especial de P1 sale abajo a la izquierda y la de P2, a la derecha.
- Los dos salen también en la escena entre fases y en el rescate final, y los dos firman su récord.

## Lo interesante

- **La ROM estaba llena:** 420 bytes libres para 2.161 de código. Salieron de la comprobación del arranque, de un truco oculto de teclado y de **dos rutinas de dibujo reescritas más cortas**.
- **Solo se intercambian 70 bytes:** disparos y cuchillo de cada jugador se eligen con un puntero.
- **Treinta vueltas por segundo:** la lógica corre un fotograma sí y otro no, así que hay el doble de tiempo.
- **Un fallo que solo vio una prueba:** P2 recibía 40 puntos donde P1 recibía 200, por un registro perdido.
- **Colgado de una escalera (26-12):** al reaparecer, P2 podía caer justo encima de una escalera y quedarse agarrado arriba, sin responder. Lo vio el autor jugando; ahora la caída de reaparición no se agarra a nada.

## Cómo se probó

- **A un jugador, idéntico al original**, comparando la memoria vuelta a vuelta con las mismas entradas. 98.000 vueltas.
- **P2 solo contra el P1 original:** se comporta igual.
- Más de 200 reapariciones en las 4 pantallas, comprobando cada vez que el soldado se puede mover.
- 40 partidas con robots, juntos y en desacuerdo, en las 8 fases. Partida a dos en MAME 0.264 sin modificar. La versión anterior, **jugada por el autor**; las dos correcciones del 26-12, solo probadas con robots.

## Límites conocidos

- El arranque ya no comprueba la RAM ni la ROM.
- La escena entre fases no se puede saltar (tampoco en el original).
- Media del 99–100 % de velocidad; con la pantalla muy llena, el peor segundo baja al 77 %.

## Código fuente

[`fuente/gberet`]({{REPO}}/tree/main/fuente/gberet): `gberet2p.asm`, `build.py` (con su ensamblador `asm.py`, `z80dis.py` y la lista de huecos `libre.json`; se monta con tu propia ROM) y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/gberet/NOTAS_JUEGO.md).
