# Rastan

**Taito, 1987** · set `rastan` (World rev. 1) · 68000 a 8 MHz · versión del 24-12-2026

Dos bárbaros, uno de rojo y otro de azul. El original es **por turnos**; el parche los pone **a la vez**.

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

| | |
|---|---|
| ![Ronda 1 a dos](img/rastan/ronda1.png) | ![Ronda 6 a dos](img/rastan/ronda6.png) |
| ![El final, con los dos](img/rastan/final.png) |   |

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito, y así vuelve también quien agota las vidas.
- Vidas, energía, puntos, arma y objetos son de cada uno.
- Si cae uno, el otro sigue y a los pocos instantes reaparece a su lado con 3 segundos de inmunidad. Si caen los dos, se repite el tramo.
- La cámara sigue al que tira hacia delante; si el otro se queda atrás, aparece junto a él.
- Los dos firman su récord y salen en el final.

## Lo interesante

- **Con uno solo vivo corre la rutina original completa.** Por eso P2 solo juega igual que P1.
- **Sprites con dueño que no pintan nada:** los de P2 usan los huecos del rótulo GAME OVER de la demo y otros que tapaban líneas fuera de la pantalla.
- **Un cuelgue que venía del original:** abría las interrupciones un instante antes de salir de la suya. Con más carga, se anidaban y desbordaban la pila.
- **El segundo Rastan del final no es un sprite:** la figura está hecha con piezas del fondo. Se llama otra vez a la rutina que la pinta, diez columnas a la izquierda, con una paleta calculada a partir de la de P1.
- **Un tope puesto demasiado pronto:** al principio, el jugador que llegaba al borde dejaba de empujar y la cámara no arrancaba nunca. El límite de pantalla tiene que aplicarse después de mover la cámara.
- **El montador escribe código:** genera el cambio de jugador a partir de una lista de variables.

## Cómo se probó

- **A un jugador, idéntico al original**, comparando la memoria vuelta a vuelta con las mismas entradas. 60 recorridos por las 6 rondas.
- **P2 solo contra el P1 original:** se comporta igual. En 49 de 50 recorridos; en el otro, el mando del robot entró un fotograma antes.
- Las 6 rondas a dos con robots, los 6 jefes (con la vida rebajada) y el final, en MAME 0.264.

## Pendiente de arreglar

- **Se puede reaparecer encima del fuego.** En la escena con mucho fuego abajo, quien vuelve tras morir puede caer sobre él. El juego a dos no usa puntos de control: se reaparece en la misma escena, y ahí existe ese riesgo.

## Límites conocidos

- En las zonas más cargadas (cueva de la ronda 5) baja al 95 % de velocidad.
- La escena entre rondas enseña a un solo Rastan.
- A dos no se pinta el rótulo ROUND: ahí va la barra de P2.
- Quien vuelve tras quedarse sin vidas empieza de 0.

## Código fuente

[`fuente/rastan`]({{REPO}}/tree/main/fuente/rastan): `rastan2p.s`, `build.py` y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/rastan/NOTAS_JUEGO.md).
