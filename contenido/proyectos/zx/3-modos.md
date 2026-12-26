# Qué hace cada modo

Los juegos no tratan el color todos igual, así que no hay un método que valga para todos. Unos **pintan a sus personajes** y manchan el decorado. Otros los dejan **sin color propio** y son ellos los que se tiñen. En las capturas, el original está a la izquierda y el resultado a la derecha.

| Lo que ves en el juego | Método |
|---|---|
| No lo sé | **Automático** |
| El decorado cambia de color al pasar un personaje | **1, limpiar el fondo** |
| Hay objetos quietos dentro de un recuadro de color | **2, quitar recuadros** |
| Los personajes se confunden con el decorado | **3, colorear personajes** |
| Los demás fallan | **4, memoria de color** |

## Automático

Observa unos segundos si el juego da color a sus personajes. Si lo hace, usa el método 1; si no, el 3. Si resulta que casi toda la pantalla se tomaría por personaje, se queda en el 1, que es el más prudente.

## Método 1: limpiar el fondo

El decorado recupera su color y el personaje conserva el suyo. Para ello aprende cómo es cada cuadro cuando no hay nadie delante.

![Método 1 con fondo liso](img/zx-clash/fondo-liso.png)
<p class="pie">Fondo liso: desaparecen los recuadros que arrastra cada personaje.</p>

![Método 1 con personajes que se tocan](img/zx-clash/se-tocan.png)
<p class="pie">Personajes que se tocan: el muro rojo deja de teñirse de azul y rosa.</p>

![Método 1 con el mapa en movimiento](img/zx-clash/mapa.png)
<p class="pie">Mapa en movimiento: lo aprendido se desplaza con el <em>scroll</em>.</p>

**Para juegos como** Ghosts'n Goblins, Sabre Wulf o Who Dares Wins II. Sus versiones:

- **Con dibujo:** alrededor del personaje se ve el dibujo del decorado, en vez de un borde liso.
- **Un color:** cada personaje se queda con el color que más usa.
- **Transparente:** el fondo se ve por los huecos del personaje.
- **Sencilla:** sólo compara imágenes, sin analizar el programa.

## Método 2: quitar recuadros

Hace lo mismo que el 1 y además borra los recuadros de color que no se mueven. El método 1 los respeta, porque no puede saber si forman parte del decorado.

![Método 2](img/zx-clash/recuadros.png)
<p class="pie">Los objetos pierden su recuadro. El que tiene un personaje delante todavía lo conserva: se quita cuando el personaje se aparta.</p>

**El riesgo** es que borre algo de decorado. Las versiones «Sólo pequeños», «Normal» y «Grandes» cambian el tamaño máximo de lo que se borra.

## Método 3: colorear personajes

Para juegos que dibujan a sus personajes sin color. Averigua qué parte del programa los dibuja y les pone uno.

![Método 3 en la demo](img/zx-clash/sin-color.png)
<p class="pie">En el original, cada personaje toma el color de lo que tiene detrás. Con el método 3, todos son blancos y se distinguen.</p>

### En un juego de verdad: Cobra

<div class="dos" markdown="1">
![Cobra, original](img/zx-clash/cobra-original.png)
![Cobra, método 3 con todos iguales](img/zx-clash/cobra-metodo3.png)
![Cobra, método 3 con el protagonista aparte](img/zx-clash/cobra-metodo3-prota.png)
![Cobra, método 1](img/zx-clash/cobra-metodo1.png)
</div>
<p class="pie">Arriba, el original y el método 3 en su versión «Todos igual». Abajo, «Protagonista aparte» y el método 1. En el original, el protagonista sale medio amarillo y medio azul, porque toma el color de lo que tiene detrás; al enemigo de arriba y al cochecito les pasa lo mismo. El método 1 no lo arregla, porque Cobra no da color a sus personajes.</p>

**Lo que aún falla:** alguna parte de un personaje se queda a veces con el color del fondo, y pueden aparecer rayas blancas a su lado durante un momento.

- **Todos igual:** un solo color, el que elijas. Es la versión más estable.
- **Protagonista aparte:** averigua quién eres tú, porque es el que se mueve con tus teclas, y te da otro color.
- **Un color por personaje:** cada tipo de personaje, el suyo.
- **Sin explorar** y **Todo lo que se mueve:** alternativas por si las otras colorean decorado.

## Método 4: memoria de color

Cada punto recuerda el color que tenía. No necesita aprender nada, así que funciona desde el primer instante, pero deja más rastros.

![Cobra con el método 4](img/zx-clash/cobra-metodo4.png)
<p class="pie">El mismo momento de Cobra con el método 4. Aquí apenas cambia nada: es un último recurso.</p>

## Sin filtro

El juego tal como se veía en un Spectrum. Con **F1** cambias entre el filtro y el original en cualquier momento.
