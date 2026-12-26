# Commando

**Capcom, 1985** · set `commando` (World) · Z80 a 3 MHz con instrucciones cifradas · versión del 21-12-2026

Super Joe ya no va solo: un segundo soldado, de verde, a su lado en todo el recorrido. El original es **por turnos**; el parche los pone **a la vez**.

> **Jugado por el autor.** Va bien, aunque puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

<div class="yt"><iframe src="https://www.youtube-nocookie.com/embed/2pboswndY5o" title="Vídeo" allow="accelerometer; encrypted-media; gyroscope; picture-in-picture; fullscreen" allowfullscreen loading="lazy"></iframe></div>
<p class="pie">Partida jugada por el autor. <a href="https://www.youtube.com/watch?v=2pboswndY5o">Ver en YouTube</a></p>

{{PARCHEADOR}}

| | |
|---|---|
| ![Commando a dos](img/commando/a_dos.png) | ![Commando a dos](img/commando/a_dos_2.png) |

## Qué cambia en la jugabilidad

Las reglas son las del original; solo se añade un compañero. Lo que hubo que decidir:

| | Original (por turnos) | A dos |
|---|---|---|
| Al morir | Se repite el tramo y se corta la música | Reapareces **junto al compañero**, con 2,5 s de inmunidad (parpadeas). Ni se repite el tramo ni se corta la música |
| Si caen los dos | — | Cada uno pierde su vida y se repite el tramo, como en el original |
| A quién disparan los enemigos | Al único soldado | **Al más cercano** de los que siguen vivos |
| Puntos, granadas, vidas, vida extra | Tuyos | **De cada uno**: lo que coges es para ti |
| Fuego amigo | No hay | Tampoco |
| La pantalla | Avanza contigo | Avanza con el que más empuja, sin dejar atrás al otro. Si alguien la frena 1,5 s, se reúne con el compañero sin perder vida |
| Salida de zona | La cruzas tú | La puede abrir cualquiera; salen los dos |

- **Por qué así:** repetir el tramo cada vez que cae uno castigaría al que sigue vivo, y con dos soldados se cae mucho más.
- **Sin la regla del rezagado** dos jugadores podrían bloquear la partida para siempre, uno empujando hacia arriba y el otro atascado detrás de un muro.
- Con un solo jugador, nada de esto se aplica: es el juego original.

## Cómo se juega

- **START 2** con 2 créditos empieza a dos; con 1 crédito, el segundo entra a mitad de partida con su START. El que agota sus vidas vuelve igual.
- P1 es el soldado azul; P2, el verde, cada uno con su mando.
- El helicóptero del principio y del final: saltan los dos, uno por cada lado. En la presentación también sale el verde.
- A dos, el sitio de las medallas de zona es el marcador de P2.
- `READY` y `GAME OVER` sin «PLAYER n». Los dos entran en la tabla de récords.

## Lo interesante

- **La ROM estaba llena.** El código nuevo (2.815 bytes) va repartido en huecos: el **modo de prueba oculto** (se quitó), código muerto y entradas de tablas a las que nunca se llega.
- **Instrucciones cifradas:** el Z80 de Capcom descifra solo los bytes que lee como instrucción. El montador cifra el código nuevo con la misma fórmula, sin tocar los datos.
- **Jugador "sombra":** el principal sigue en su sitio de memoria y P2 es una sombra. La rutina del jugador se llama dos veces, y en los fotogramas impares los enemigos "ven" a la sombra. Si el principal se queda sin vidas, la sombra pasa a ser principal y nadie lo nota.
- **Sprites prestados:** ningún hueco de sprite estaba siempre libre. Los de P2 se copian cada fotograma en huecos libres y se devuelven al empezar el siguiente.
- **Había dos helicópteros:** el del principio y el del final del juego usan rutinas distintas. Arreglar uno y olvidar el otro es un error típico.
- **Cola de tareas:** si la lógica se adelanta al bucle principal, cede un fotograma para que el fondo no se quede atrás para siempre.

![Presentación antes y después](img/commando/presentacion_antes_despues.png)
<p class="pie">La pantalla de presentación decía "PLAYER" con un solo soldado (izquierda, captura del autor). Ahora pone "PLAYERS" y sale el soldado verde junto al azul.</p>

![Los dos saltan del helicóptero](img/commando/helicoptero.png)
<p class="pie">Al principio, cada soldado salta del helicóptero por un lado. Como el helicóptero del final usa otra rutina, hubo que arreglarlo dos veces.</p>

## Cómo se probó

- **A un jugador, idéntico al original:** 4 partidas de 25.000 fotogramas con las mismas entradas dan la misma memoria y el mismo dibujo (salvo la presentación, que cambia a propósito).
- 36 comprobaciones de funciones y una prueba de resistencia de 150.000 vueltas con 591 muertes.
- **Velocidad:** 98 % de media con dos robots disparando sin parar; el peor segundo, 82 %. A un jugador, 100 %. El original ya usaba el 65–85 % del procesador.
- En MAME 0.264 sin modificar, partida y salto inicial. Después, **jugado por el autor** en su MAME.

## Límites conocidos

- El modo de prueba oculto ya no existe: su ROM es ahora la del parche.
- Ya no hay partida por turnos: START 2 es siempre a la vez.
- Los textos entre zonas no se pueden saltar (tampoco en el original).
- Con la pantalla muy llena puede ir algo más lento (ver arriba).

## Código fuente

[`fuente/commando`]({{REPO}}/tree/main/fuente/commando): `commando2p.asm`, `build.py` (con su ensamblador `asm.py`, `z80dis.py` y la lista de huecos `libre.json`; se monta con tu propia ROM) y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/commando/NOTAS_JUEGO.md).

Para montarlo: descomprime tu `commando.zip` en una carpeta y ejecuta `python build.py <esa carpeta> <salida>`. Comprueba que la ROM es la World y escribe `cm04.9m` y `cm03.8m`.
