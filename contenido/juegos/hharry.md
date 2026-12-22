# Hammerin' Harry

**Irem, 1990** · set `hharry` · NEC V30 a 8 MHz (placa Irem M81) · versión del 22-12-2026

El carpintero Harry y su mazo, ahora con un segundo Harry de verde. El original es de dos jugadores **por turnos**; el parche los pone **a la vez**.

<video controls preload="metadata" poster="img/hharry/juego_a_dos.png" src="media/hharry_2jugadores.mp4"></video>
<p class="pie">Partida automática de prueba: el jugador 2 salta la intro, juegan los dos, mueren y reaparecen, matan al jefe y celebran juntos.</p>

{{PARCHEADOR}}

## Cómo se juega a dos

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito.
- P1 va de rojo y P2 de verde. Con el poder de velocidad, P2 se vuelve morado.
- Vidas, puntos, casco, velocidad y martillo son de cada uno. Los premios, de quien los coge.
- **Si cae uno, el otro sigue:** ni se corta la música ni se repite la fase. Reaparece junto al compañero con 3 segundos de inmunidad. Si caen los dos, se repite el tramo como en el original.
- **Cámara:** sigue al que tira hacia delante, o al que sube o baja. Si el otro se queda atrás frenando más de medio segundo, aparece a su lado.
- **Fin de fase:** al caer el jefe, los dos andan a su sitio y posan a la vez.
- Cualquiera de los dos salta la intro y las escenas con su botón.
- **Marcador:** `[1P puntos] [vidas P1 · caras · vidas P2] [2P puntos] [TIME]`. El hueco del récord pasa a ser la puntuación de P2.
- P2 sale también en la presentación, entre fases y en el final.

| | |
|---|---|
| ![Presentación con los dos](img/hharry/presentacion.png) | ![Entre fases](img/hharry/entre_fases.png) |
| ![Fase 2 a dos](img/hharry/fase2_a_dos.png) | ![Cada uno con su poder](img/hharry/poderes_de_cada_uno.png) |

## Cómo se hizo

El V30 es un x86 de 16 bits. Toda la lógica del juego corre en la interrupción de cada fotograma, y el código original **siempre trabaja con "el jugador" en la misma dirección de memoria** (`A000:0BE0`).

**La idea: intercambio de contexto.** En vez de reescribir al jugador, se ejecuta su rutina dos veces por fotograma. Antes de cada pasada se guarda el bloque del jugador cargado (posición, estado, poderes, mando, marcador; 144 bytes) y se carga el del otro. Así P2 hace exactamente lo mismo que P1: andar, saltar, golpear, morir, posar, todo con el código original.

- **Enemigos:** cada uno mira al jugador más cercano. Para que esto no costara un intercambio completo por enemigo, se hace un **cambio ligero** que solo toca x, y, giro y poderes.
- **53 parches** en el código original, más 7,8 KB de código nuevo en un hueco libre de la ROM. El montador (`build.py`) comprueba los bytes originales de cada parche antes de escribir.
- **Rendimiento:** la primera versión perdía el **46 %** de los fotogramas con los dos golpeando. Midiendo los ciclos de cada rutina se bajó al **0–5 %** (ver [Cómo se hace](guia.html#rendimiento)).

## Los fallos que salieron al jugarlo

Los robots de prueba pasaban los 45 tramos del juego sin problemas, pero al jugarlo de verdad aparecieron cuatro fallos. Ninguno lo habían visto los robots, porque **los dos robots avanzaban siempre juntos**.

1. **El jugador 2 empujaba hacia atrás al 1.** Cada vez que la cámara avanzaba, una rutina auxiliar dejaba un valor en el registro `AL`, que era justo el que guardaba cuánto había que desplazar al compañero. El que estaba quieto retrocedía 4 píxeles por fotograma.
2. **Al jugador 1 le costaba avanzar.** La cámara seguía el **punto medio** entre los dos: el que iba delante arrastraba media cámara y el otro quedaba clavado en el borde.
3. **Cámara loca en las escaleras.** Con uno arriba y otro abajo, el punto medio saltaba de un lado a otro. La nueva cámara sigue al que empuja hacia fuera, deja la vertical quieta si caben los dos y recuerda quién mandaba.
4. **Al matar al jefe, solo uno celebraba.** Para que no posaran uno encima del otro, se desplazaba la x de cada uno 28 píxeles, pero ese desplazamiento también se usaba para buscar el suelo. El jugador 2 buscaba suelo donde no lo había y se quedaba "cayendo" para siempre (la captura de la izquierda).

![Fin de fase: antes y después](img/hharry/jefe_antes_despues.png)
<p class="pie">Izquierda: la captura que mandó el autor (solo posa uno). Derecha: los dos posando tras el arreglo.</p>

![Cambios bruscos de la cámara, antes y después](img/hharry/camara.png)
<p class="pie">Cambios bruscos de sentido de la cámara en 24 tramos, con los jugadores haciendo cosas distintas.</p>

Después vinieron dos detalles más:

- **El jugador 2 no podía saltar la intro.** El juego mira solo el botón del "jugador activo" en tres sitios. Ahora, a dos, mira los dos.
- **Posaban uno encima del otro** si uno llegaba chocando con los sacos del centro. Lo encontró Claude al grabar el vídeo de esta página: el que se apartaba lo hacía hacia el lado equivocado.

![Los dos posando en el mismo sitio](img/hharry/pose_encima.png)
<p class="pie">Fotograma del vídeo antes del arreglo: los dos Harry, rojo y verde, posando en el mismo sitio.</p>

## Cómo se probó

Todo con MAME 0.264 para Linux y guiones Lua, sin jugar a mano:

- **A un jugador, idéntico al original:** las dos ROM con las mismas entradas, comparando la RAM y los sprites en cada vuelta de la lógica, durante 5.000 fotogramas por fase.
- **El jugador 2 solo contra el jugador 1 original:** el mejor detector de fallos del intercambio de contexto.
- **Robots en los 45 tramos:** sin cuelgues, nadie fuera de pantalla.
- **Robots en desacuerdo:** uno avanza y otro quieto, cada uno hacia un lado, uno trepando.
- **Jefes matados de verdad** en las 6 fases, con los jugadores en distintas posiciones.

## Límites conocidos

- Con muchísimos objetos y los dos golpeando sin parar, hay ratos cortos a media velocidad (el peor, el principio de la fase 2).
- El temblor de golpear el suelo es uno para los dos: hasta que no acaba, no puede haber otro.
- Si uno se queda sin vidas y vuelve, sus puntos anteriores no entran en el récord.
- El mapa entre fases no se puede saltar (tampoco en el original).

## Código fuente

[`fuente/hharry`]({{REPO}}/tree/main/fuente/hharry): `hh2p.asm` (todo el código nuevo, ensamblador NASM), `build.py` (lo monta sobre tus ROM) y `pruebas/` (el banco de pruebas en Lua y Python). Las notas técnicas completas, con mapa de memoria y rutinas, están en [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/hharry/NOTAS_JUEGO.md).
