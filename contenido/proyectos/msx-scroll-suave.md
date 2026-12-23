# MSX con scroll suave

Una versión modificada del emulador **openMSX** que hace que los juegos de MSX se muevan **píxel a píxel** en lugar de a saltos de 8. No es un parche para un juego: es una función del emulador, y se activa y desactiva con una tecla mientras juegas.

<p><a class="boton" href="descargas/openMSX-scroll-suave-v4-windows.zip">Descargar para Windows (11 MB)</a> &nbsp; <a class="boton" href="descargas/openMSX-scroll-suave-v4-fuente.zip">Código fuente completo (14 MB)</a></p>

<video controls loop muted preload="metadata" poster="img/msx-scroll/comparacion.png" src="media/msx_scroll_comparacion.mp4"></video>
<p class="pie">El mismo momento de la misma partida, a la izquierda como en un MSX y a la derecha con el scroll suave. R-Type, Gradius y Knightmare, jugados por un robot de pruebas. En una captura no se nota la diferencia: hay que verlo en movimiento.</p>

## Qué hace

Muchos juegos de MSX dibujan el escenario con piezas de 8×8 píxeles (*tiles*), y para moverlo cambian las piezas de sitio. Por eso avanza a saltos de 8 píxeles.

El emulador mira cada imagen antes de mostrarla, la compara con la anterior y separa el escenario, los marcadores, los enemigos y los *sprites*. Cuando algo salta 8 píxeles, reparte ese salto entre los fotogramas que faltan hasta el siguiente.

- **No modifica el juego** ni la máquina emulada: la partida es exactamente la misma. Solo cambia lo que se ve.
- **Es genérico:** no lleva nada hecho a medida para cada juego.
- **No es fiel al MSX original,** y esa es la gracia. Con una tecla vuelves a verlo como era.

## Vídeos

### R-Type

<div class="yt"><iframe src="https://www.youtube-nocookie.com/embed/q-DqCCPtKHM" title="R-Type de MSX con scroll suave" allow="accelerometer; encrypted-media; gyroscope; picture-in-picture; fullscreen" allowfullscreen loading="lazy"></iframe></div>
<p class="pie">R-Type con el scroll suave. <a href="https://www.youtube.com/watch?v=q-DqCCPtKHM">Ver en YouTube</a></p>

### 1942

<div class="yt"><iframe src="https://www.youtube-nocookie.com/embed/FRhV0tiDOF4" title="1942 de MSX con scroll suave" allow="accelerometer; encrypted-media; gyroscope; picture-in-picture; fullscreen" allowfullscreen loading="lazy"></iframe></div>
<p class="pie">1942 con el scroll suave. <a href="https://www.youtube.com/watch?v=FRhV0tiDOF4">Ver en YouTube</a></p>

### Knightmare

<div class="yt"><iframe src="https://www.youtube-nocookie.com/embed/mWMrnoSCQaU" title="Knightmare de MSX con scroll suave" allow="accelerometer; encrypted-media; gyroscope; picture-in-picture; fullscreen" allowfullscreen loading="lazy"></iframe></div>
<p class="pie">Knightmare con el scroll suave. <a href="https://www.youtube.com/watch?v=mWMrnoSCQaU">Ver en YouTube</a></p>

## Cómo se usa

1. Descarga el `.zip` y descomprime la carpeta entera.
2. Arrastra tu juego (un archivo `.rom`) encima de **Arrastra aqui un juego MSX1** o **Arrastra aqui un juego MSX2**.
3. A jugar: cursores para moverse y espacio para disparar.

Aquí no se reparte ningún juego: necesitas **tus propias ROM**. La BIOS que lleva es [C-BIOS](https://cbios.github.io/), que es libre. Si tu juego viene en un `.zip` con varias versiones dentro, saca antes el `.rom`.

Windows puede avisar de que el programa es de un editor desconocido, porque no está firmado. Si prefieres no fiarte, el código fuente está completo para compilarlo tú.

## Las teclas

Cada parte se activa por separado. Así, si una falla en un juego, puedes quitar solo esa. Al pulsarlas sale un aviso arriba con lo que está activo. Al arrancar están puestos **Fondo** y **Tiles**.

| Tecla | Qué suaviza | Para qué sirve |
|---|---|---|
| **F6** | **Todo** | Activa las tres rutinas a la vez. Si ya estaban las tres, las quita: es la forma rápida de comparar con el original. |
| **F7** | **Fondo** | El escenario: suelo, techo, montañas... Es la que más se nota. Funciona en horizontal y en vertical. |
| **F8** | **Tiles** | Lo que está hecho con piezas de 8×8 pero se mueve por su cuenta: muchos enemigos, disparos y premios. Sin ella, el fondo va suave y esos enemigos siguen a saltos. |
| **F9** | **Sprites** | Los objetos que el MSX mueve aparte del fondo, como la nave. Ya suelen ir finos, y la rutina puede retrasarlos uno o dos fotogramas. Es experimental y arranca apagada. |
| **Ctrl+F7** | **Resincronizar** | Olvida todo lo detectado y empieza de cero. Púlsala si algo se queda descolocado. |
| **Ctrl+F9** | *Avance rápido* | En el openMSX normal está en F9. |

Las teclas se cambian en el fichero `scroll_suave.tcl`. Solo funcionan si arrancas con los `.bat`, no abriendo `openmsx.exe` directamente.

## Juegos probados

| Juego | Resultado |
|---|---|
| **R-Type** | Fondo y enemigos suaves. Probada la fase 1 entera, jefe incluido. Algún tirón cuando se amontonan enemigos grandes. |
| **Gradius / Nemesis** | Fondo, enemigos y bonos suaves. Probados unos dos minutos de partida. |
| **1942** | Scroll vertical suave. El cartel del principio puede dejar restos un momento. |
| **Knightmare** | Scroll vertical suave. |
| **Nemesis 3** | Su scroll ya era suave de fábrica, así que casi no se toca. |
| **The Maze of Galious** | Va por pantallas, sin scroll: se ve igual. |

| | |
|---|---|
| ![R-Type](img/msx-scroll/rtype.png) | ![Gradius](img/msx-scroll/gradius.png) |
| ![1942](img/msx-scroll/1942.png) | ![Knightmare](img/msx-scroll/knightmare.png) |

## Lo que no hace bien

- **Enemigos amontonados:** cuando dos se pisan, el juego dibuja piezas que mezclan a los dos. Mirando solo la imagen no se puede saber qué es de cada uno, y a veces se deforman un momento.
- **Un poco de retraso:** lo suavizado se dibuja hasta unos 8 píxeles por detrás de su posición real. En algún choque o disparo muy justo se puede notar.
- **MSX2:** está menos probado. En los modos de 212 líneas, las 4 últimas no se suavizan, y los modos de 512 píxeles de ancho no están soportados.

Es un experimento. Si encuentras un juego que se ve mal, **[cuéntalo aquí]({{ISSUE}})**: qué juego es, en qué momento pasa, qué teclas tenías activas y, si puedes, una captura.

## Cómo se hizo

El código lo escribió **Claude** (IA de Anthropic). El autor tuvo la idea, jugó cada versión y encontró los fallos. Para corregirlos se grababan partidas automáticas, y cada versión nueva se medía contra las mismas grabaciones: cuántos píxeles se mueve cada cosa en cada fotograma.

Algunos ejemplos de lo que apareció por el camino:

- **R-Type** cambia el mapa en un fotograma y los gráficos en el siguiente. Hubo que esperar a que la imagen estuviera completa.
- En una **fila de enemigos idénticos**, el emulador confundía a cada uno con su vecino. Ahora recuerda la forma, la animación, la dirección y el ritmo de cada uno.
- Las **estrellas de Gradius** parpadean de una forma que parecía un scroll. Ahora solo deciden las piezas macizas.

El código:

- **[Descargar el código fuente completo](descargas/openMSX-scroll-suave-v4-fuente.zip):** openMSX con los cambios ya puestos, el mismo del que sale el ejecutable.
- **[`fuente/msx-scroll-suave`]({{REPO}}/tree/main/fuente/msx-scroll-suave):** solo los cambios, como parche, y las notas para compilarlo. Lo principal está en `ScrollSmoother.cc`.

## Gracias, openMSX

Nada de esto existiría sin **[openMSX](https://openmsx.org/)**. Su equipo lleva muchos años haciendo un emulador de MSX muy preciso y publicándolo como software libre, y por eso se puede hacer un experimento así. Aquí solo se ha añadido una pieza encima de su trabajo. Muchas gracias a David Heremans, Wouter Vermaelen, Maarten ter Huurne, Manuel Bilderbeek y a [todos los que han colaborado](https://github.com/openMSX/openMSX/graphs/contributors).

Gracias también al equipo de **[C-BIOS](https://cbios.github.io/)**, la BIOS libre que permite arrancar los juegos sin copiar la de un MSX real.

Esta **no es una versión oficial** de openMSX ni la respalda su equipo. Si algo falla aquí, avisa en esta web y no a ellos. Para usar un MSX fiel al original, descarga [el openMSX oficial](https://openmsx.org/).

**Licencia:** openMSX y estos cambios se distribuyen bajo la GPL versión 2. Las licencias de todo lo que incluye están en la carpeta `licencias` de la descarga.
