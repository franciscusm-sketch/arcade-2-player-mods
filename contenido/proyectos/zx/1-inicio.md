# Spectrum sin color clash

## ¿Por qué remasterizar un juego si se pueden remasterizar todos?

Lo normal es elegir un juego y rehacerlo a mano. Este proyecto prueba otra cosa: un **emulador de ZX Spectrum que mira cómo dibuja cada juego** y separa por su cuenta los personajes del decorado. Con eso quita la mezcla de colores y, si quieres, cambia los gráficos por otros con más detalle. No lleva parches ni ajustes hechos a medida para ningún juego.

<p><a class="boton" href="spectrum-sin-clash/index.html">Abrir el emulador</a> &nbsp; <a class="boton" href="descargas/spectrum-sin-clash.zip">Descargarlo para usarlo sin conexión</a></p>

<div class="dos" markdown="1">
![Cobra en el Spectrum](img/zx-clash/cobra-antes.png)
![Cobra con sprites y decorado redibujados](img/zx-clash/cobra-despues.jpg)
</div>
<p class="pie">El mismo instante de la misma partida de Cobra. A la izquierda, el juego original. A la derecha, el emulador ha cambiado al vuelo los personajes y el decorado por otros redibujados con IA. El juego no se ha modificado.</p>

## Cobra remasterizado, en vídeo

<div class="yt"><iframe src="https://www.youtube-nocookie.com/embed/SJXinCsjVUs" title="Cobra de ZX Spectrum remasterizado con el emulador" allow="accelerometer; encrypted-media; gyroscope; picture-in-picture; fullscreen" allowfullscreen loading="lazy"></iframe></div>
<p class="pie">Cobra con los gráficos redibujados. <a href="https://www.youtube.com/watch?v=SJXinCsjVUs">Ver en YouTube</a> · <a href="zx-remasterizar.html">Cómo se hace</a></p>

## Qué es el *color clash*

El Spectrum guarda el dibujo punto a punto, pero el color no: cada cuadro de 8 × 8 puntos sólo puede tener dos. Cuando un personaje pasa por delante de un árbol, los dos comparten cuadro y el árbol se tiñe del color del personaje.

![A la izquierda, el original; a la derecha, con el filtro](img/zx-clash/fondo-dibujo.png)
<p class="pie">Escena de la demo que trae el emulador. A la izquierda, los ladrillos y el árbol cambian de color al pasar los personajes. A la derecha, con el filtro, cada cosa conserva el suyo.</p>

## Qué puedes hacer con él

- **[Jugar sin color clash](zx-usar.html).** Abres tu juego y el modo automático elige qué hacer.
- **[Elegir entre varios métodos](zx-modos.html),** con capturas de lo que hace cada uno.
- **[Remasterizar](zx-remasterizar.html):** exportar en hojas los personajes, los mapas y las piezas del decorado, redibujarlos y volver a meterlos en el juego.
- **[Pedírselo a una IA](zx-prompt.html)** con unas instrucciones ya preparadas.
- **[Resolver problemas](zx-problemas.html)** siguiendo un diagrama.
- **[Ver cómo funciona por dentro](zx-algoritmos.html)** y qué se ha aprendido por el camino.

## Lo que tienes que saber

- **Es un experimento.** Va bien en bastantes juegos y mal en otros. Las escenas de la demo están hechas para enseñar cada problema; los juegos reales son más difíciles.
- **No incluye juegos.** Necesitas los tuyos (`.z80`, `.sna`, `.tap`, `.tzx` o un `.zip` con ellos). Todo ocurre en tu navegador y no se envía nada a ningún sitio.
- **No emula discos del +3.** Sólo los modelos 48K y 128K.

## Otro proyecto parecido: ZXRay

**[ZXRay](https://zxray.win/)** persigue algo muy cercano y está mucho más pulido. Es un emulador gratuito para Windows, Linux y Mac que mejora la imagen en tiempo real, reduce el *color clash* y emula muchas más máquinas. Si sólo quieres jugar con mejor imagen, pruébalo.

La diferencia está en el objetivo. Según su página, ZXRay mejora los gráficos por sí mismo y permite guardarlos como PNG. Aquí la idea es que **salgan, los redibujes tú y vuelvan a entrar** en el juego en marcha. Su web no menciona esa vuelta (consultada en diciembre de 2026). Los dos proyectos son independientes.

## Derechos

- **ROM del Spectrum:** © Amstrad plc. *Amstrad have kindly given their permission for the redistribution of their copyrighted material but retain that copyright.*
- **Cobra** (Ocean, 1986) y sus gráficos son de sus autores y titulares. Las capturas, las hojas y el vídeo de estas páginas están sólo para explicar qué hace el emulador, porque sin un ejemplo real no se entiende. **Si eres uno de ellos y quieres que las quite, [avísame]({{ISSUE}}) y las elimino.**
- Los gráficos de las demos son propios.
