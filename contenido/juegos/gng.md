# Ghosts'n Goblins

**Capcom, 1985** · set `gngb` · 6809 a 1,5 MHz con ROM por bancos · versión del 20-12-2026

*"Promiscuous Prin-Prin Edition"*: dos Arthur, el segundo con armadura morada, a por la princesa.

{{PARCHEADOR}}

| | |
|---|---|
| ![Título con el subtítulo de la edición](img/gng/titulo.png) | ![Presentación con dos Arthur](img/gng/presentacion.png) |
| Título, con el subtítulo bajo el logotipo | Presentación: un Arthur a cada lado de la princesa |

## Cómo se juega a dos

- **START 2:** los dos a la vez. El que no juega entra en cualquier momento con su START.
- Cada uno con sus vidas, puntos, arma y vidas extra. Si uno muere, reaparece junto al compañero con 3 s de invulnerabilidad, sin música de muerte.
- Los enemigos van a por el más cercano. Armas y tesoros, para quien los coge.
- Calderos de armadura ocultos: salen siempre, y la armadura es para quien la coja.
- Cámara al punto medio; nadie sale por los lados. Si alguien se queda por encima de la pantalla, reaparece junto al otro sin perder vida.

## Lo interesante

- **Solo 4 paletas de sprites, todas ocupadas.** La placa no tiene transparencias ni mezcla de colores, así que P2 tiene que usar una paleta que ya existe. Se eligió la morada, la que más se distingue.

![Paletas posibles para P2](img/gng/paletas_p2.png)
<p class="pie">Las paletas que puede usar P2, todas prestadas de otros sprites del juego.</p>

| | |
|---|---|
| ![P2 sin armadura](img/gng/paleta_p2_juego.png) | ![Marcador con armas y vidas](img/gng/marcador.png) |
| Paleta de P2 en el juego: sin armadura, el segundo Arthur sale en rojo | Marcador a dos: abajo, el cuadro del arma de cada uno; arriba, los puntos de cada uno |

> **Nota del autor:** las opciones de color para P2 son tan pocas y tan feas que quizá sería mejor que usara los mismos colores que P1, aunque fuera un poco más confuso.

- **El fondo se dibuja por columnas,** una cada 16 píxeles de avance. Cuando moría alguien, la cámara saltaba de golpe hacia el otro y se saltaba columnas (captura de abajo). Ahora la cámara se mueve como mucho 8 píxeles por fotograma.

![Columnas sin dibujar](img/gng/fallo_redibujado.png)
<p class="pie">El fallo al generar el escenario: a la derecha faltan columnas del fondo.</p>

- **Los tesoros puntuaban siempre a P1.** Cada tipo de objeto que da puntos tiene su propia rutina, y había que revisarlas todas.
- **Bancos de ROM:** el banco activo no se guarda en ningún sitio, así que llamar a código de otro banco exige saber cuál está puesto en cada situación (la llave del final de fase se recoge con otro banco).
- **Sumas de comprobación:** el juego comprueba su ROM al arrancar; el montador las recalcula.

## Anécdotas en capturas

![Presentación antes y después](img/gng/intro_antes_despues.png)
<p class="pie">El autor pidió un segundo Arthur en la escena del principio. En la primera versión miraba hacia fuera y no tenía su armadura al lado (izquierda). Ahora es una copia reflejada del primero: mira a la princesa, con su armadura en el suelo.</p>

![Puntos que se disparan](img/gng/puntos_locos.png)
<p class="pie">Diez segundos de partida y P1 ya tiene 41.000 puntos, con vidas extra sin parar. Al sumar los puntos de P2, una rutina dejaba cambiado un registro (U) que el reloj usaba como pila, y el reloj escribía encima de los puntos de P1.</p>

![Demo con el subtítulo](img/gng/demo.png)
<p class="pie">La demo (<i>attract mode</i>) también lleva el subtítulo que pidió el autor, bajo el logotipo y sin quitar los créditos de Capcom.</p>

## Límites

- La llave del final de fase la recoge el jugador del hueco principal.
- Las fases 3 a 7 están poco probadas, sobre todo las plataformas verticales.

## Otro proyecto con este juego

Un editor de niveles en el navegador que genera ROM con tus propios niveles (incluso aleatorios), y el nivel 1 portado al ZX Spectrum: **[Ghosts'n Goblins: editor y Spectrum](gng-editor-spectrum.html)**.

## Notas

[`fuente/gng`]({{REPO}}/tree/main/fuente/gng): [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/gng/NOTAS_JUEGO.md) y las pruebas del autor con las respuestas a cada fallo ([`beta-testing.txt`]({{REPO}}/blob/main/fuente/gng/beta-testing.txt)).
