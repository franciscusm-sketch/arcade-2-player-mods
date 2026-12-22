# Ghosts'n Goblins: editor de niveles y port a Spectrum

Un proyecto aparte del de dos jugadores, sobre el mismo juego (set `gngb`):

- **El arcade, desmontado y documentado:** hardware, mapa de memoria, bancos de ROM, formatos gráficos, cómo se guardan los niveles, las colisiones, la física de Arthur y las sumas de comprobación.
- **Un editor de niveles** que funciona en el navegador y genera ROM de arcade *homebrew* con tus propios niveles.
- **El nivel 1 portado al ZX Spectrum 48K,** con un motor escrito desde cero en ensamblador Z80.

## El editor de niveles

**[Abrir el editor](editor-gng/index.html)** · funciona en Chrome, Edge o Firefox. No incluye nada del juego: pide **tu** `gng.zip` y todo se procesa en tu ordenador.

![El editor con el nivel 1 cargado](img/gng-extra/editor.png)
<p class="pie">El editor con el nivel 1 cargado: el mapa en el centro, los tiles del nivel a la derecha y el minimapa abajo.</p>

- **Los 7 niveles,** con tres capas: gráficos, colisión y objetos (lápidas, enemigos, plataformas, inicio y punto de control).
- **Herramientas de editor de dibujo:** lápiz, rectángulo, bote, cuentagotas, sellos de varios tiles, copiar y pegar, deshacer.
- **Suelo a mano alzada:** se dibuja la línea por la que se camina y el editor calcula la colisión de cada columna. Así se hacen rampas y plataformas.
- **Exportar una ROM de arcade:** el editor recompila todo al formato del juego (bloques, tablas de colisión, listas de objetos, sumas de comprobación). Recompilar sin cambios da la ROM original byte a byte. Se juega en MAME como `gngb`.
- **Exportar un nivel para el Spectrum,** que luego se convierte en un juego de verdad ([cómo](#tu-propio-nivel-en-un-spectrum)).

### Niveles aleatorios

El botón **Generar** inventa niveles nuevos para los niveles horizontales (1 a 4):

1. **Inventa el relieve:** dónde va el suelo, los fosos, las plataformas y las escaleras.
2. **Lo rellena con *Wave Function Collapse*:** solo junta bloques que aparecen juntos en el original, o cuyos bordes tienen casi los mismos colores.
3. **Comprueba que se puede recorrer** de punta a punta saltando. Si no, lo simplifica y lo vuelve a intentar.

Unas dos terceras partes de las columnas no existen en el original. También puede mezclar estilos de niveles que comparten paleta, como el cementerio con el pueblo.

![Niveles originales y generados](img/gng-extra/generador.jpg)
<p class="pie">Niveles 1 a 4: arriba el original, debajo uno generado. El nivel 2 está mezclado con bloques del cementerio.</p>

## El port a ZX Spectrum

El nivel 1 completo (3.584 píxeles de recorrido) convertido automáticamente desde las ROM del arcade. Incluye:

- Arthur con la física medida en el arcade: andar, saltar, agacharse, escaleras, hasta 3 lanzas, armadura y esqueleto al morir.
- Zombis que salen de la tierra, punto de control a mitad del nivel y muerte al caer al agua.
- Marcador con puntos, tiempo y vidas.

![Arcade y Spectrum](img/gng-extra/arcade_vs_spectrum.png)
<p class="pie">El principio del nivel 1: arriba el arcade, abajo la conversión al Spectrum.</p>

![Sprites convertidos](img/gng-extra/sprites_spectrum.png)
<p class="pie">Los sprites convertidos: un solo color por sprite, con máscara y contorno negro.</p>

Lo que más costó encajar:

- **Color:** el arcade usa 8 colores por tile y el Spectrum solo 2 por cada cuadro de 8×8 píxeles. La conversión elige los dos por tono: los grises pasan a blanco y los marrones a amarillo.
- **Pantalla:** caben 176 líneas de juego. Se recortan el cielo y las copas de los árboles; el suelo y la colina caben enteros. El ancho es el mismo, 256 píxeles, así que no hace falta escalar.
- **Scroll a saltos de 8 píxeles,** como la mayoría de juegos de Spectrum. Cada salto mueve la pantalla y pinta solo la columna nueva. Unos 25 fotogramas por segundo andando y unos 14 durante el scroll.
- **Memoria:** 33,9 KB de los 48 KB del Spectrum. Casi la mitad son sprites, guardados dos veces (mirando a cada lado) para ir más rápido.
- **Falta:** cuervos, plantas, Red Arremer, el jefe, las otras armas y la música.

### Las herramientas, hechas para el proyecto

Todo en Python: un emulador del 6809 y de la placa del arcade (para medir la física y probar las ROM generadas), un desensamblador comentado, un ensamblador Z80 propio y un emulador de Spectrum para las pruebas automáticas. Las pruebas comprueban que Arthur arranca, anda, salta, sube escaleras, muere en el agua y llega a la puerta. Además, después de cada scroll, comparan el fondo píxel a píxel con la imagen de referencia.

## Tu propio nivel en un Spectrum

El juego de Spectrum ya montado no se publica, porque lleva los gráficos del arcade convertidos. Lo que sí está son las herramientas para fabricarlo con **tu** `gng.zip`, con el nivel original o con uno tuyo:

1. En el [editor](editor-gng/index.html), diseña o genera un nivel y elige **Archivo → Exportar para Spectrum (.json)**.
2. Descarga la carpeta [`fuente/gng-spectrum`]({{REPO}}/tree/main/fuente/gng-spectrum) y copia dentro tu `gng.zip`.
3. Arrastra el `.json` encima de `HACER_SPECTRUM.bat`. Necesita Python 3 con `numpy` y `Pillow` (`pip install numpy pillow`).
4. Carga el `zx\build\gng48.tap` que se crea en cualquier emulador de Spectrum 48K.

**Controles:** O izquierda · P derecha · Q subir · A bajar · Espacio saltar · M lanzar.

![Nivel generado, en el Spectrum](img/gng-extra/nivel_generado_spectrum.png)
<p class="pie">Un nivel generado al azar en el editor, convertido y funcionando en un emulador de Spectrum. A veces quedan piezas sueltas, como esa lápida en el aire.</p>

Comprobado desde cero: con el `gng.zip` limpio sale exactamente el mismo `.tap` del nivel 1 que tiene el proyecto, y un nivel generado en el editor de esta web se convierte y arranca. Los niveles muy cambiados son experimentales en el Spectrum: solo funcionan las lápidas, los zombis, el inicio, el punto de control y la meta.
