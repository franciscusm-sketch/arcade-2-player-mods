# Flying Shark

**Toaplan / Taito, 1987** · set `fshark` (World) · 68000 a 7 MHz · versión del 25-12-2026

Dos biplanos, el segundo naranja, en el matamarcianos de Toaplan (*Sky Shark* en Estados Unidos). El original es **por turnos**; el parche los pone **a la vez**.

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

| | |
|---|---|
| ![Los dos biplanos en la pista de salida](img/fshark/a_dos_1.png) | ![Los dos biplanos sobre un poblado con tanques](img/fshark/a_dos_2.png) |

## Qué cambia en la jugabilidad

Las reglas son las del original; solo se añade un compañero. Lo que hubo que decidir:

| | Original (por turnos) | A dos |
|---|---|---|
| Al morir | Se corta la música y se repite el tramo | Reapareces **junto al compañero**, con 3 segundos de inmunidad (parpadeas). La partida y la música siguen |
| Si caen los dos | — | Cada uno pierde su vida y se repite el tramo, como en el original |
| A quién apuntan los enemigos | Al único avión | **Al más cercano** |
| Puntos | Tuyos | De quien **da el último golpe**, también en las explosiones en cadena |
| Bombas, arma y vidas extra | Tuyas | **De quien coge el objeto** |
| Qué premios salen | Según tu arma y tus bombas | Según las **del que menos tiene** |
| Aterrizaje | Aterrizas y cobras las bombas que te quedan | Bajan **en pareja** y cada uno cobra las suyas (en pantalla sale el recuento de uno) |
| Fuego amigo | No hay | Tampoco |
| Sin vidas | Fin de tu partida | Quedas fuera, pero vuelves con tu START y un crédito, con 0 puntos |

- **Por qué así:** repetir el tramo cada vez que cae uno castigaría al que sigue volando.
- **Los premios miran al que menos tiene** porque, si mandara el que va mejor armado, el otro se quedaría sin mejoras.
- Con un solo jugador nada de esto se aplica: es el juego original.

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito.
- P1 es el avión azul; P2, el naranja, cada uno con su mando.
- Abajo, las vidas en la primera fila y las bombas en la segunda: P1 a la izquierda, P2 a la derecha.
- En la cuenta de *continue* sigue el que pulse su START; el otro puede entrar después.
- Si los dos hacen récord, firma primero P1 y después P2.

![Las dos firmas](img/fshark/firmas.png)
<p class="pie">Los dos han hecho récord: primero firma el jugador 1 y después el 2.</p>

## Lo interesante

- **Pareja de vuelo:** en despegues y aterrizajes manda uno, con el código original, y el otro le acompaña a 40 píxeles. Así no hubo que rehacer la escena.
- **Sin el escalón de velocidad:** si una vuelta se pasaba de tiempo, el original perdía un fotograma entero. A dos se pasó de perder un 25 % en los picos a un 2–4 %.
- **ROM llena:** los 4 KB de código nuevo ocupan el sitio de las pantallas de servicio, la prueba de memoria y textos que esta versión nunca enseña. Quedan 94 bytes libres.
- **El juego se vigila a sí mismo:** relee 20 palabras sueltas de su código y suma toda la ROM a trozos mientras juegas. Si algo no cuadra, se estropea minutos después. El montador se niega a tocar esas palabras.

![Aproximación, pista y despegue en pareja](img/fshark/aterrizaje.png)
<p class="pie">Aterrizaje a dos: se acercan juntos, ruedan por la pista y vuelven a despegar.</p>

## Fallos por el camino

![El suelo antes y después](img/fshark/fondo_antes_despues.png)
<p class="pie">El primer arranque a dos (izquierda): los aviones volaban, pero el suelo eran rayas. Al quitar la prueba de memoria se borró también una tabla de 12 bytes que estaba en medio y decía de qué banco sale el fondo. También se separaron más los aviones, que salían pegados.</p>

![El recuento antes y después](img/fshark/recuento_antes_despues.png)
<p class="pie">El recuento de bombas del aterrizaje no acababa nunca y regalaba puntos sin parar: P1 iba por 167.960 (izquierda). Aprovechaba unos registros que dejaba preparados la rutina del marcador, y esa rutina ya no se ejecutaba.</p>

Otros dos no se ven en una captura y los encontraron las pruebas automáticas:

- **Balas congeladas:** al entrar P2 a mitad de partida, los disparos que ya estaban en el aire se quedaban quietos para siempre. Era un atajo para ganar velocidad que no contaba con ellos.
- **Aviones sin mando:** si acababa una partida a dos y la siguiente la empezaba uno solo, al entrar el segundo los dos aviones dejaban de responder. Quedaba puesta una marca de la partida anterior.

## Cómo se probó

- **A un jugador, idéntico al original:** 12.000 vueltas con muertes y *continue*, y otras 60.000 por las 50 zonas, dan la misma memoria y los mismos sprites.
- **P2 solo contra el P1 original:** la misma partida durante las tres vidas.
- 22 comprobaciones de funciones, y dos robots por las 50 zonas y parte de la segunda ronda.
- **Velocidad:** 98–100 % a dos; en lo más cargado, 96–97 %.
- Todo en MAME 0.264 sin modificar. Después, **probado por el autor** en su MAME.

## Límites conocidos

- Se pierden las pantallas de servicio (rejilla y lista de DIP) y la prueba de memoria del arranque. Los DIP siguen funcionando desde el menú de MAME.
- Quien vuelve tras quedarse sin vidas empieza de 0, y los puntos de antes no se firman.
- Se dibujan como mucho 7 bombas por jugador, aunque puedes llevar 10.
- Ya no hay partida por turnos: START 2 es siempre a la vez.

## Código fuente

[`fuente/fshark`]({{REPO}}/tree/main/fuente/fshark): `fs2p.s`, `build.py` y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/fshark/NOTAS_JUEGO.md).

Para montarlo hace falta `binutils-m68k-linux-gnu`: descomprime tu `fshark.zip` en una carpeta y ejecuta `python3 build.py <esa carpeta> <salida>`. Comprueba que la ROM es la World.
