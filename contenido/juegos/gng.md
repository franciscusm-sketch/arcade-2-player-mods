# Ghosts'n Goblins

**Capcom, 1985** · set `gngb` · 6809 a 1,5 MHz con ROM por bancos · versión del 20-12-2026

*"Promiscuous Prin-Prin Edition"*: dos Arthur, el segundo con armadura morada, a por la princesa.

{{PARCHEADOR}}

| | |
|---|---|
| ![Presentación](img/gng/presentacion.png) | ![Marcadores de los dos](img/gng/marcadores.png) |

## Cómo se juega a dos

- **START 2:** los dos a la vez. El que no juega entra en cualquier momento con su START.
- Cada uno con sus vidas, puntos, arma y vidas extra. Si uno muere, reaparece junto al compañero con 3 s de invulnerabilidad, sin música de muerte.
- Los enemigos van a por el más cercano. Armas y tesoros, para quien los coge.
- Calderos de armadura ocultos: salen siempre, y la armadura es para quien la coja.
- Cámara al punto medio; nadie sale por los lados. Si alguien se queda por encima de la pantalla, reaparece junto al otro sin perder vida.

## Lo interesante

- **Solo 4 paletas de sprites, todas ocupadas.** La placa no tiene transparencias ni mezcla de colores, así que P2 tiene que usar una paleta que ya existe. Se eligió la morada, la que más se distingue.

![Paletas posibles para P2](img/gng/paletas_p2.png)

- **El fondo se dibuja por columnas,** una cada 16 píxeles de avance. Cuando moría alguien, la cámara saltaba de golpe hacia el otro y se saltaba columnas (captura de abajo). Ahora la cámara se mueve como mucho 8 píxeles por fotograma.

![Columnas sin dibujar](img/gng/fallo_redibujado.png)

- **Los tesoros puntuaban siempre a P1.** Cada tipo de objeto que da puntos tiene su propia rutina, y había que revisarlas todas.
- **Bancos de ROM:** el banco activo no se guarda en ningún sitio, así que llamar a código de otro banco exige saber cuál está puesto en cada situación (la llave del final de fase se recoge con otro banco).
- **Sumas de comprobación:** el juego comprueba su ROM al arrancar; el montador las recalcula.

## Límites

- La llave del final de fase la recoge el jugador del hueco principal.
- Las fases 3 a 7 están poco probadas, sobre todo las plataformas verticales.

## Notas

[`fuente/gng`]({{REPO}}/tree/main/fuente/gng): [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/gng/NOTAS_JUEGO.md) y las pruebas del autor con las respuestas a cada fallo ([`beta-testing.txt`]({{REPO}}/blob/main/fuente/gng/beta-testing.txt)).
