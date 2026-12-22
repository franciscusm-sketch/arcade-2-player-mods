# Arcades clásicos a 2 jugadores a la vez

Juegos de recreativa que se jugaban **por turnos**, modificados para jugar **a la vez** en el MAME de siempre (y Golden Axe, que pasa de dos a tres jugadores).
Aquí tienes los parches para probarlos, cómo se hicieron y todo lo aprendido por el camino, para que puedas hacer lo mismo con otro juego.

Todo el trabajo técnico (investigar el código del juego, programar al segundo jugador, probar y corregir) lo hizo **Claude** (IA de Anthropic) a partir de un *prompt* que ha ido mejorando con cada juego. El autor jugó las versiones, encontró los fallos y dirigió el proceso.

<video controls preload="metadata" poster="img/hharry/juego_a_dos.png" src="media/hharry_2jugadores.mp4"></video>
<p class="pie">Hammerin' Harry a dos jugadores (partida automática de prueba, en MAME). En las páginas de Commando, RoboCop, Shinobi y Golden Axe hay vídeos jugados por el autor.</p>

## Los juegos

{{TABLA_JUEGOS}}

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

¿Has encontrado un fallo? **[Cuéntalo aquí]({{ISSUE}})**: qué juego, en qué fase, qué jugador y, si puedes, una captura (F12 en MAME).
