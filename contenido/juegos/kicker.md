# Kicker (Shao-lin's Road)

**Konami, 1985** · set `kicker` · 6809 a 1,5 MHz · versión 3 del 26-12-2026

El luchador de kung-fu, ahora con un compañero a la vez. Se juega bien a dos, pero aún hay cosas del juego que solo van con un jugador: los cuchillos y el jefe solo atacan a uno, y los objetos solo los recoge ese.

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

<div class="yt"><iframe src="https://www.youtube-nocookie.com/embed/uFnTsV0i_EY" title="Vídeo" allow="accelerometer; encrypted-media; gyroscope; picture-in-picture; fullscreen" allowfullscreen loading="lazy"></iframe></div>
<p class="pie">Partida jugada por el autor (con una versión anterior). <a href="https://www.youtube.com/watch?v=uFnTsV0i_EY">Ver en YouTube</a></p>

{{PARCHEADOR}}

![Partida a dos](img/kicker/partida2p.png)

## Qué cambia en la jugabilidad

| | Original (por turnos) | A dos |
|---|---|---|
| Cuándo se juega | Uno y luego otro | Los dos a la vez, en la misma fase |
| A quién atacan los enemigos | Al único jugador | Cada uno va a por el más cercano |
| Cuchillos, proyectiles y jefe | Al jugador | Solo al jugador «principal» (ver abajo) |
| Objetos | Los recoge el jugador | Solo los recoge el principal |
| Morir | Se repite la fase | Si el otro sigue vivo, no se repite nada: el que muere cae, pierde una vida y reaparece a su lado |
| Puntos y vidas | De cada uno | De cada uno, también la vida extra por puntos |
| Tiempo agotado | Se repite la fase | Igual, para los dos |
| GAME OVER | «GAME OVER PLAYER ONE/TWO» | «GAME OVER» cuando no queda nadie |

- **El principal:** el juego solo sabe manejar a un jugador. El hack le hace jugar dos veces por fotograma, una con cada uno, cambiando sus datos. El «principal» es el que el juego cree que está jugando: al empezar, P1; si muere con el compañero vivo, se cambian los papeles.
- **Por qué los cuchillos y objetos no van con los dos:** esas rutinas miran directamente al principal y no queda mucho sitio en la ROM. Se deja como límite conocido.

## Cómo se juega

- **START 2** en el título (2 créditos) empieza a dos. A mitad de partida, el que falta entra con su START y un crédito; así vuelve también quien se quedó sin vidas.
- P2 lleva otro color (el 4 de la paleta; gris cuando le queda un golpe y parpadea).
- Arriba, cada uno tiene su indicador **DAMAGE**: el de P1 («1P») encima y el de P2 («2P») debajo. Las vidas de P1 a la izquierda y las de P2 a la derecha.
- Teclas por defecto de MAME para P2: R/F/D/G, A y S; 6 moneda, 2 START.

## Capturas del proceso

| | |
|---|---|
| ![Colores probados para P2](img/kicker/p2_colores2.png) | ![Game over antes y después](img/kicker/gameover_antes_despues.png) |
| Colores probados para P2 | GAME OVER sin "PLAYER ONE" (antes y después) |

![Cambio de papeles al morir](img/kicker/muerte_papeles.png)
<p class="pie">Prueba automática: el juego solo sabe manejar a "un jugador", el principal. Cuando el principal muere con el compañero vivo, se cambian los papeles: el otro pasa a principal y el que murió reaparece a su lado como secundario.</p>

![Pose GUTS! antes y después](img/kicker/guts_antes_despues.png)
<p class="pie">Fin de fase. Izquierda, captura del autor con la versión 2: el segundo jugador sale cortado en el borde, sin brazos y con los colores de P1. Derecha, la versión 3: la pose completa (los brazos van en otros dos sprites), con su color y al lado del compañero.</p>

![Muerte del segundo jugador](img/kicker/muerte_p2.png)
<p class="pie">El que muere con el compañero vivo cae y se retuerce con la animación original del juego, con su color; luego desaparece y reaparece junto al otro, parpadeando unos segundos.</p>

![Marcador a uno y a dos](img/kicker/dos_indicadores.png)
<p class="pie">Arriba, el marcador original. Abajo, a dos: el indicador de P1 sube una fila y el de P2 va debajo. Solo las cuatro primeras filas de texto se quedan quietas; las de debajo se mueven con el escenario.</p>

## Lo interesante

- **No había sitio:** para meter el código de P2 se quitó la comprobación de RAM y ROM del arranque y el modo de servicio. El arranque va directo a la demo.
- **Inmunidad eterna:** el juego solo cuenta el tiempo del "golpe en curso" para el jugador principal, así que el secundario se quedaba invulnerable para siempre tras el primer golpe. Por eso el autor veía que cambiaba «según cómo te unes»: le pasaba al que hiciera de secundario. Ahora cada uno cuenta sus temporizadores.
- **Un solo sitio para el color:** varias rutinas montan la lista de sprites (partida, inicio y fin de fase, muerte), pero todas usan la misma subrutina para añadir cada objeto. El color de P2 se pone ahí, también el del parpadeo de poca energía.
- **Marcador de P2 al entrar:** el original solo pinta "2P" y sus puntos en las partidas por turnos; el que entraba a mitad no tenía marcador hasta que hacía puntos.
- **Herramientas propias:** no se pudo descargar un ensamblador de 6809, así que se escribieron un emulador, un ensamblador y un desensamblador para este juego.

## Cómo se probó

- **A un jugador, idéntico al original** (memoria y pantalla) durante 8.000 fotogramas con muertes y fin de partida.
- 34 pruebas automáticas: muertes de cada uno en los dos papeles, cambio de papeles, game over, puntos de cada uno, entrada a mitad, fin de fase, cámara, y que el secundario quieto entre enemigos siga recibiendo golpes.
- Robots a dos en todas las fases guardadas: sin cuelgues; pierde 1 o 2 fotogramas de cada 100 con mucho jaleo.
- En GroovyMAME 0.287, jugado por encima por el autor.

## Límites conocidos

- Los cuchillos, proyectiles y el jefe solo apuntan al principal.
- P2 no recoge objetos.
- Si se agota el tiempo, la fase se repite para los dos, como en el original.
- Con mucho jaleo puede perder algún fotograma suelto.
- Sin modo de servicio: el interruptor de servicio no hace nada.

## Código fuente

[`fuente/kicker`]({{REPO}}/tree/main/fuente/kicker): `kicker2p.asm`, `build.py` (con su ensamblador `asm6809.py`; se monta con tu propio `kicker.zip`: `python build.py kicker.zip`) y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/kicker/NOTAS_JUEGO.md).
