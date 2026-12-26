# Spectrum sin color clash

Abre `index.html` con doble clic (Chrome, Edge o Firefox). No hay que compilar ni instalar nada.


### Colores por personaje (js/prota.js, 25-12)
En el Método 3, versiones «Protagonista aparte» y «Un color por personaje». Usa las poses que reconoce js/hd.js y no toca el filtro: recolorea encima.
- Poses del mismo personaje: las que se suceden en bucle, y las que se relevan y nunca coinciden en pantalla.
- Protagonista: con cada combinación de teclas mantenida se mide cuánto avanza cada personaje respecto al mapa. Es él si las teclas explican su movimiento, está casi siempre en pantalla y nunca hay dos. Si no hay pruebas suficientes, no se colorea a nadie.
- Un clic en la imagen manda sobre lo medido («Es el protagonista», o un color propio). Se guarda por juego en el navegador (`zx-prota`).
- No sirve en juegos cuyas poses no se reconocen por memoria.

### Turbo, letras en las hojas y carpeta Remix (26-12)
- **Turbo** (botón o F4): un clic, al triple; otro, todo lo que dé el ordenador; otro, normal. No suena, pero el filtro y las capturas miran todos los fotogramas, así que las hojas salen igual que a velocidad normal.
- **Letras y números:** las hojas de sprites y de piezas llevan letras en las filas y números en las columnas, en un margen aparte. Al importar se ignoran, y si una casilla no se puede leer se dice cuál (B3). Las hojas antiguas, sin margen, siguen valiendo.
- **Carpeta Remix:** al exportar se crea `SpriteSheets\<juego>\Remix`. Lo redibujado va ahí con el nombre del original y ` - remix` al final (`Cobra - sprites - remix.png`); las versiones siguientes, ` - remix 2`, ` - remix 3`. No cambies el principio del nombre: en los paisajes lleva el número de mapa y su posición. Si la carpeta tiene algo, el selector de importar se abre en ella.
- **Copiar instrucciones para la IA:** el texto para pedir el redibujado.
- **Mapas repetidos** (js/map.js, `tidy`): si un mapa está contenido en otro con el mismo dibujo y color se descarta, salvo que tenga paisaje importado. Antes, con el juego en su demostración o tras muchas vidas, llegaban a acumularse 60: buscar en todos daba parones de una décima de segundo.

## Archivos
- `js/z80.js`: CPU. `js/spectrum.js`: máquina 48K/128K, vídeo, sonido y teclado. `js/formats.js`: .z80 .sna .tap .tzx .zip
- `js/declash.js`: el filtro anti-clash. Entra bitmap + atributos + celdas escritas; sale la imagen. No toca el juego.
- `js/demo.js`: escena de prueba. `js/app.js`: interfaz. `tests/z80test.js`: test de CPU con SingleStepTests/z80.

## Cómo funciona "Fondo aprendido"
1. Por cada celda 8x8 se guarda cómo es el fondo sin sprites (bitmap y atributo).
2. Lo que difiere es sprite: píxeles añadidos (color del sprite) y sustraídos (configurable). Lo que coincide conserva el color del fondo.
3. El papel del sprite sólo se conserva dentro de su contorno; fuera se ve el papel del fondo.
4. Una celda pasa a ser fondo si es un tile repetido, si vuelve a un estado conocido, o si lleva tiempo quieta y el juego ya no la redibuja.
5. **Rastreo de rutinas:** se anota qué instrucción del juego escribió cada celda. Las rutinas tras las que la celda coincide con el fondo son de decorado; las demás, de sprites. Se guarda por juego en el navegador.
6. **Pantallas visitadas:** al volver a una sala conocida se recupera su fondo.
7. **Color habitual:** si dos sprites se tocan, cada uno conserva su tinta, sólo cuando la posición es clara.
8. El scroll por celdas completas desplaza el fondo aprendido. 

9. **Rastreo de gráficos:** cada byte de pantalla recuerda de qué dirección de memoria salió, aunque pase por búferes. Con eso se agrupan los fotogramas de cada personaje.
10. **Siluetas:** para cada byte de gráfico se aprende qué píxeles son tinta, cuáles tapan y cuáles son transparentes, viéndolo sobre fondos distintos. Sirve para colorear el sprite entero y para quitarlo del fondo aprendido.
11. **Scroll suave y parallax:** el fondo aprendido se desplaza píxel a píxel, cada franja a su velocidad.
12. **Tipo de juego:** se mide si el juego pinta atributos al dibujar sprites (Ghosts'n Goblins, Sabre Wulf) o si toman el color del fondo (Cobra, Renegade, Rastan), y se aplican reglas distintas.
13. **Pintar un sprite:** clic en un sprite de la imagen con filtro y elegir color. Se guarda por juego en el navegador. Si un personaje usa otros gráficos al girarse, hay que pintar cada lado una vez.

## «Colorear sprites» (js/declash.js, función directo)
Para juegos cuyos sprites toman el color del fondo. No compara con el fondo:
1. La CPU sigue el origen de cada byte registro a registro: por cada línea de 8 píxeles se sabe qué rutina la dibujó y de qué dirección salió el gráfico, también a través de búferes y de la pila.
2. Cada rutina se clasifica en segundos como sprite, decorado, marcador (siempre en las mismas celdas) o franja animada. La mejor pista: la que mezcla su dibujo con lo que ya hay debajo (máscara, OR, XOR) dibuja sprites; la que lo sobrescribe, decorado.
3. Las líneas de sprite se pintan leyendo el gráfico original de la memoria del juego, así que la silueta es exacta.
4. Todos los sprites llevan el mismo color, elegible. Si el juego dibuja en negro sobre papel claro, el color va al cuerpo.
5. Línea negra o cuerpo claro se decide para el juego entero, con lo acumulado, y se recuerda. Así un personaje no sale en negativo al pasar de un muro claro a un cielo oscuro. Se puede forzar con «Los personajes salen en negativo».
Si el juego sí pinta sus sprites (Ghosts'n Goblins, Sabre Wulf, Pyjamarama), se usa «Fondo aprendido».

## Pantallas con suelo repetido
Si el juego reescribe casi toda la pantalla en unos fotogramas (600 de 768 celdas en 8 fotogramas, partiendo de poca actividad), se empieza un fondo nuevo aunque a la vista cambien pocas celdas. Una celda de decorado que sólo cambia de color con un sprite pegado se considera teñida por él.

## Biblioteca de gráficos en memoria
Los juegos suelen guardar los gráficos de sprites y los del decorado en bloques separados. Cuando el filtro reconoce unos cuantos, explora la memoria que queda entre ellos (huecos de hasta 384 bytes) y clasifica lo que aún no ha salido en pantalla. Comprobado después con lo que sí salió, en 16 juegos: 9 de cada 10 predicciones correctas. Las evidencias directas siempre mandan sobre la predicción.
Pintar un personaje usa lo mismo: el color se extiende por su bloque de memoria, así que sirve para todas sus poses.

## Métodos y versiones
Están en METHODS, al principio de js/app.js. Cada versión es sólo un juego de ajustes; para añadir otra basta una línea, y aparece sola en la página y en «Ver todos los filtros a la vez».
«Automático» usa «limpiar el fondo» o «colorear personajes» según si el juego da color a sus sprites. Si lo que se tomaría por personaje es casi toda la pantalla (`D.flood`: Uridium, Phantomas 2), se queda con «limpiar el fondo» durante toda la sesión.

## Sprites a más resolución (js/hd.js, experimental)
1. Las líneas dibujadas por rutinas que mezclan se agrupan por continuidad de direcciones. Cada grupo es una pose, y su nombre es la dirección de su gráfico, así que no importa cuándo salga.
2. Para cada rutina se busca qué byte vecino es la máscara, comprobando que explique lo que se ve. Con dato y máscara se reconstruye la figura sin fondo.
0. «Carpeta de guardado…» fija dónde se escriben hojas y paisajes (Chrome y Edge; en otros navegadores van a Descargas). Cada juego va en su subcarpeta, con el nombre del archivo del juego sin lo que lleve entre paréntesis; al importar se abre ahí. No se sobrescribe nada.
3. «Exportar hoja» las pone en un PNG a 4x. La tira de cuadritos de cada casilla codifica dirección, tamaño y anclaje; por eso no se puede redimensionar la hoja.
4. Al jugar se borra el sprite original, se rellena con el fondo aprendido y se dibuja encima el nuevo.
Hay dos formas de reconocer:
- Por memoria: el gráfico y su máscara están juntos en memoria (Cobra, Tracer, Ghosts'n Goblins, Rastan, Renegade, Jack the Nipper II).
- Por forma, cuando el juego desplaza el gráfico al vuelo y se pierde su dirección (Sabre Wulf, Who Dares Wins II, Komando 2, Pyjamarama): se resta el decorado del mapa y lo que sobra es el sprite. Se elige solo.
Personajes hechos con varias piezas (Rastan, Renegade) salen por piezas. Panama Joe y Jack the Nipper I no se reconocen.

## Decorado a más resolución (js/map.js, experimental)
Mientras se juega se cose un mapa sin personajes. En cada fotograma se busca qué desplazamiento hace casar lo que se ve con lo ya cosido; si no casa, se busca entre los mapas guardados y, si no está, se empieza otro. Las filas que no se mueven con el mapa son marcador y se excluyen. Cada punto gana confianza con el tiempo, así un letrero no borra el mapa.
- Rellena lo que tapa un sprite sustituido: ya no queda halo de color liso.
- «Exportar el mapa» o «Exportar esta pantalla» dan un PNG a 4x. Al importar se compara el dibujo con los mapas y se busca dónde encaja, así que puede volver a otro tamaño, con otro nombre o con bandas añadidas.
- Por forma: las siluetas que no vuelven a salir se olvidan (tope 260) y se prueban antes las recientes; sin eso Sabre Wulf iba cada vez más lento.
- Piezas del decorado (js/tiles.js): trozos cuyos bytes vienen de direcciones seguidas de memoria. Se distinguen también por colores y sentido (espejo). Se exportan en hojas con el mismo sistema de tiras que los sprites y, al importarlas, se monta con ellas la capa de cada pantalla; los paisajes importados van por encima. Sirve en juegos que copian las piezas tal cual (Sabre Wulf).
- «Bloques» es otra búsqueda, independiente: celdas de 8x8 cuyas líneas salen de ocho bytes seguidos y que van consecutivas en memoria por filas o columnas (de 8 en 8 bytes, o de 9 en 9 con el color detrás). Parte del decorado que explica: Ghosts'n Goblins 88 %, Phantomas 2 y Stop the Express alrededor del 40 %, Rastan 30 %. «Losetas» (Goody) es la tercera: la celda que se repite más de 4 veces en pantalla va suelta, como textura, y las demás se agrupan en objetos por contacto. No mira las filas de marcador ni los colores que dejan los sprites al pasar.
- Pantalla apagada (tinta = papel en casi todas las celdas): el juego cambia de escena, así que «Game Over», menús y títulos no se mezclan con el mapa. Al volver se busca primero el sitio donde se estaba.
- Las piezas del todo negras no se exportan, ni las celdas que cambian con la cámara quieta (relojes, marcadores); esto último, sólo en «Losetas».
- Scroll a saltos (Renegade 3 corre media pantalla de golpe): si no se ha visto scroll suave, se compara con la última pantalla situada corriéndola de 6 a 24 columnas (`leap`).
- Isométricos (Batman, Alien 8, Knight Lore): los personajes, los arcos y los muebles se dibujan igual. Si durante varios segundos de juego buena parte de lo que pinta esa rutina está quieta y es de un solo color, lo que lleva más de un segundo quieto se toma por decorado (`calmed`). Un personaje parado puede quedarse en el mapa hasta que se vuelva a ver ese sitio vacío.
- Panel fijo a un lado (Terra Cresta, Rambo, Komando 2, Soldier of Fortune): si la imagen se desplaza y unas columnas con dibujo pegadas a un borde no cambian, son marcador y quedan fuera del mapa (`sides`). Si en esa ventana una sola rutina pinta casi todo mezclando (Rambo), el mapa se fía de lo que está quieto y puede guardar rastros de personajes.
- Rutina que vuelca la pantalla entera ya mezclada (Cop-Out): no sirve para distinguir sprites; el mapa se fía de lo que está quieto y puede guardar restos.
- Scroll vertical (Rainbow Islands): lo que asoma junto al marcador se toma de la pantalla, no de la fila del marcador. Las filas que el juego pinta con retraso no cuentan como marcador.
- El mapa abre pantalla nueva aunque el marcador sea grande e igual en todas (se compara fila a fila, sólo en juegos sin scroll).
- Sprites fantasma: hay juegos que dejan personajes sin borrar en columnas tapadas (tinta = papel). Un sprite sólo se dibuja si más de un 35 % de lo que ocuparía a la vista lo ha pintado el juego (`H.shown`).
- Las imágenes importadas se guardan. Si una aún no encaja, o el nivel vuelve a empezar, o el seguimiento abre otro mapa, se vuelve a colocar sola (se prueba con el trozo cercano a la cámara, parecido mínimo 0,5 a 0,6).
- «Exportar todos los mapas» saca uno por nivel. Si ya hay paisajes importados, cualquier exportación añade una lámina «referencia de estilo» (original y redibujado lado a lado) para que la IA siga el mismo estilo.
- Se pueden importar hasta 40 imágenes por juego, varias a la vez. Se reconocen por el dibujo, no por la memoria: niveles distintos no chocan.
- «Exportar lo que falta» saca el mayor trozo recorrido que no tiene paisaje, con 48 puntos de solape a cada lado.
- Perderse: en las explosiones el mapa no salta si lo que se ve no queda explicado casi del todo, y un juego que sólo se mueve en horizontal no salta en vertical. El suelo de Cobra va al doble de velocidad que el fondo y se sigue aparte.
- Sólo se pinta donde la pantalla coincide con el mapa: si el juego cambia algo, se ve lo del juego.
- Va bien con scroll por celdas o suave (Cobra, Rastan) y por pantallas. Los fondos con varias capas a distinta velocidad quedan a medias.

## Carga de cintas
- Los bloques estándar entran al instante. Los turbo (Speedlock, Alkatraz, etc.) se leen con la señal real, pero saltando la espera entre pulsos: el resultado en memoria es idéntico y tardan segundos.
- Ambas cosas se pueden desactivar en «Controles y máquina» para ver la carga original, con rayas y sonido.
- Si el ZIP trae varias versiones, aparece un selector bajo la imagen.

## Demos
Al abrir la página arranca la Demo 2; la 1 sigue en su botón.
Demo 1 (js/demo.js): una escena con tres personajes. Demo 2 (js/demo2.js): seis escenas (fondo liso, fondo con dibujo, recuadros, personajes sin color, personajes que se tocan y mapa que se mueve) y tres aspectos de personaje. Todos los gráficos son propios. La función ideal() da la imagen sin clash, para medir los filtros.

## Límites conocidos
- Who Dares Wins II: al pasar el soldado por un tronco puede quedar algo de azul, y una bala o granada pegada a él puede tomar su color.
- Pintar un personaje: si otro comparte su bloque de memoria, se pintan los dos. Se separan con «Pintar sólo lo que he pulsado».
- Al entrar en una pantalla, un sprite que ya estaba ahí se toma por fondo hasta que se mueve.
- Dos sprites que se tocan: si uno queda totalmente repintado por el otro, se respeta el color del juego.
- Objetos que el juego dibuja con la rutina de sprites (la orquídea de Sabre Wulf) pueden tomar un momento el color del sprite que los pisa.
- «Colorear sprites» tarda unos segundos de partida en reconocer las rutinas de sprites; hasta entonces mantiene el color del juego.
- Los colores pintados todavía no se incluyen en «Exportar perfiles».
- La contención de memoria es aproximada. No hay +3 ni disco.

ROM (c) Amstrad plc. Amstrad have kindly given their permission for the redistribution of their copyrighted material but retain that copyright.
