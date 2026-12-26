# Arcades clásicos a 2 o 3 jugadores a la vez

Juegos de recreativa que se jugaban **por turnos**, modificados para jugar **a la vez** en el MAME de siempre (y Cabal, Golden Axe, Pang y Super Pang, que pasan de dos a tres jugadores).
Aquí tienes los parches para probarlos, cómo se hicieron y todo lo aprendido por el camino, para que puedas hacer lo mismo con otro juego.

Todo el trabajo técnico (investigar el código del juego, programar al segundo jugador, probar y corregir) lo hizo **Claude** (IA de Anthropic) a partir de un *prompt* que ha ido mejorando con cada juego. El autor dirige el proceso, juega las versiones y encuentra los fallos.

<video controls preload="metadata" poster="img/hharry/juego_a_dos.png" src="media/hharry_2jugadores.mp4"></video>
<p class="pie">Hammerin' Harry a dos jugadores (partida automática de prueba, en MAME). En las páginas de Commando, RoboCop, Shinobi, Golden Axe y Kicker hay vídeos jugados por el autor.</p>

## Qué se ha buscado (y qué no)

El objetivo es solo que cada juego **funcione bien a dos jugadores a la vez**. No se ha tocado su dificultad ni su equilibrio, así que a dos suele ser **bastante más fácil**. Tampoco se han duplicado los premios: si sale una vida extra, sale una sola, y se la lleva quien la coge.

La excepción es **[Arkanoid II](juego-arknoid2.html)**, uno de los pocos en los que cambian las reglas. [Arkanoid](juego-arkanoid.html) es simplemente el de siempre con dos a la vez, cada uno con su bola; en el segundo las bolas se comparten y está pensado para cooperar.

Los vídeos son poco representativos de una partida real: los ha jugado una sola persona manejando a los dos, o un robot de pruebas. Ninguno muestra a dos personas jugando de verdad a la vez.

## Los juegos

{{TABLA_JUEGOS}}

Los ha probado el autor, varios de ellos por encima, menos los que dicen «sin jugar aún», que solo han jugado robots. Van bastante bien, pero puede quedar algún detalle por pulir. Ahí es donde más ayuda [avisar de un fallo]({{ISSUE}}).

## Cómo jugar, en 3 pasos

1. Necesitas **MAME** (cualquier versión reciente para Windows) y **tu propia copia del juego** (el `.zip` del romset). Aquí no se reparte ningún juego.
2. Ve a **[Jugar](jugar.html)**, elige tu `.zip` y descarga el paquete ya parcheado. Se hace en tu navegador: el juego no se sube a ningún sitio.
3. Descomprime el paquete y abre el `.bat`. La primera vez te pide dónde está `mame.exe`.

MAME avisará de que la suma (CRC) de algunas ROM no coincide: es normal, son las modificadas. Pulsa una tecla y a jugar.

## Qué hay en esta web

- **[Jugar](jugar.html):** el parcheador y las instrucciones.
- **Una página por juego:** qué cambia, capturas, límites conocidos y el código fuente del parche.
- **[Cómo se hace](guia.html):** el método, la lista de lo que siempre hay que revisar, memoria, rendimiento, pruebas y los errores que nos encontramos.
- **[El prompt](prompt.html):** las instrucciones completas que se le dan a la IA para convertir un juego nuevo.
- **Otros proyectos:** el [editor de niveles de Ghosts'n Goblins y su port a Spectrum](gng-editor-spectrum.html), un [emulador de MSX con scroll suave](msx-scroll-suave.html) y un [emulador de ZX Spectrum sin *color clash*](zx-sin-clash.html) que además permite redibujar los juegos.

## ¿Y HBMAME?

Me encantaría que estos parches llegaran a [HBMAME](https://hbmame.1emulation.com/), o a cualquier otro sitio donde la gente pueda jugarlos. Intenté crear una cuenta en su foro para compartirlos, pero nunca me llegó el correo de confirmación.

Si formas parte de HBMAME, o sabes cómo ayudarme con la cuenta, [escríbeme aquí]({{REPO}}/issues/new?template=contacto.yml). También puedes llevarlos tú directamente: Shinobi y Golden Axe ya tienen el driver preparado para HBMAME, en su carpeta de [`fuente`]({{REPO}}/tree/main/fuente).

¿Has encontrado un fallo? **[Cuéntalo aquí]({{ISSUE}})**: qué juego, en qué fase, qué jugador y, si puedes, una captura (F12 en MAME).
