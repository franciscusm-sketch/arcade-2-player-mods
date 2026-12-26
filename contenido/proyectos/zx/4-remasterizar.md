# Remasterizar un juego

Mientras juegas, el emulador guarda cada postura de los personajes y va cosiendo el mapa sin nadie encima. Eso se exporta, se redibuja con cuatro veces más detalle y se vuelve a importar. **El juego sigue siendo el mismo:** sólo cambia lo que se ve.

1. **Juega** hasta que hayan salido los personajes y los sitios que quieras. El [Turbo](zx-usar.html#el-boton-turbo) ayuda.
2. **Exporta** la hoja de sprites, el mapa o las piezas.
3. **Redibuja,** a mano o [con una IA](zx-prompt.html).
4. **Importa** el resultado. Se ve al momento.

## La hoja de sprites

![Hoja de sprites de Cobra](img/zx-clash/cobra-hoja.png)
<p class="pie">Una hoja de Cobra recién exportada. Cada casilla es una postura.</p>

![La hoja redibujada](img/zx-clash/cobra-hoja-remix.jpg)
<p class="pie">Otra hoja de Cobra, redibujada con ChatGPT. Es de una versión anterior, sin letras ni números; esas hojas también se pueden importar.</p>

**Las letras y los números** identifican cada casilla, como en Excel: letras para las filas y números para las columnas. Sirven para entenderse con la IA («la B3 ha salido con otra ropa») y para que el emulador te diga cuál no ha podido leer. No forman parte de los dibujos.

> Las capturas de Cobra están aquí sólo para explicar cómo funciona. Sus gráficos son de sus autores y titulares. Si eres uno de ellos y quieres que las quite, [avísame]({{ISSUE}}) y las elimino.

## Para qué sirven los «códigos QR»

La tira de cuadritos que hay encima de cada dibujo no es un código QR de verdad, pero hace lo mismo: **le dice al emulador qué dibujo es ese**. Cada cuadrito es un sí o un no.

![Qué guarda la tira de cuadritos](img/zx-clash/tira.svg)
<p class="pie">La tira real de una casilla de la hoja de arriba, ampliada.</p>

- **Dirección del gráfico:** en qué lugar de la memoria del juego está esa postura. Es su nombre. Cuando el juego vuelve a dibujar lo que hay ahí, el emulador pone tu versión.
- **Ancho y alto:** cuánto recortar de la casilla, en puntos del Spectrum.
- **Punto de anclaje:** dónde colocar el dibujo para que caiga justo encima del original.
- **Comprobación:** una cuenta con todo lo anterior. Si la IA ha estropeado la tira, no cuadra y la casilla se descarta, en vez de colocar un dibujo equivocado.

La tira de la esquina superior izquierda es distinta: dice cuánto miden las casillas y cuántas columnas hay. Si se estropea, el emulador lo deduce buscando las demás.

**Por eso no se pueden tocar.** Si una casilla pierde su tira, ese personaje se queda sin su dibujo. En los juegos que se reconocen por la forma, la tira lleva un número calculado a partir de la silueta en lugar de la dirección.

## Los mapas

![Mapa de Cobra cosido por el emulador](img/zx-clash/cobra-mapa.png)
![El mapa redibujado](img/zx-clash/cobra-mapa-remix.jpg)
<p class="pie">Arriba, el mapa que ha cosido el emulador mientras se jugaba, con algún resto de personajes. Abajo, redibujado.</p>

Los mapas **no llevan tiras**. Al importar uno, el emulador lo compara con lo que ha visto y busca dónde encaja, así que puede volver con otro tamaño. El número de mapa y la posición que van en el nombre le ayudan a acertar.

- **Exportar todos los mapas:** uno por nivel o por pantalla.
- **Exportar lo que falta:** el mayor trozo que aún no has redibujado, con un poco de solape para que case.
- **Referencia de estilo:** cuando ya has importado algo, cada exportación añade una lámina con el antes y el después. Dásela a la IA para que mantenga el estilo.

## Las piezas

Hay juegos que montan sus pantallas repitiendo los mismos dibujos. «Exportar piezas» saca cada uno una sola vez, con su tira, y el emulador rehace con ellos todas las pantallas. Prueba «Piezas grandes» con Sabre Wulf, «Bloques» con Ghosts'n Goblins y «Losetas» con Goody.

## Las carpetas y los nombres

Con «Carpeta de guardado…» eliges una carpeta y el emulador crea dentro una por juego, y en cada una otra llamada **Remix** (en Chrome y Edge):

```
SpriteSheets/
└── Cobra/
    ├── Cobra - sprites.png
    ├── Cobra - paisaje 4 x-82 y0 w1128 h144.png
    ├── Cobra - piezas 1 de 3.png
    └── Remix/
        ├── Cobra - sprites - remix.png
        ├── Cobra - sprites - remix 2.png
        └── Cobra - paisaje 4 x-82 y0 w1128 h144 - remix.png
```

- **En la carpeta del juego,** lo que sale del emulador. No lo cambies: es tu original.
- **En Remix,** lo redibujado, con **el mismo nombre y « - remix» al final**.
- **Otra versión:** « - remix 2», « - remix 3»…
- **No cambies el principio del nombre.** En los mapas, `4 x-82 y0 w1128 h144` es el número de mapa, su posición y su tamaño.

Si hay algo en Remix, el botón de importar se abre directamente ahí. En las hojas de sprites y de piezas el nombre es sólo para ti: el emulador se guía por las tiras.
