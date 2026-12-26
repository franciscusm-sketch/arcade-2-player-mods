# Golden Axe, a 3 jugadores

**Sega, 1989** · set `goldnaxe1d` · 68000 (System 16B) · versión del 07-12-2026

Golden Axe ya era de dos jugadores a la vez. Este parche añade **un tercero**.

<div class="yt"><iframe src="https://www.youtube-nocookie.com/embed/_pLEq495J1U" title="Vídeo" allow="accelerometer; encrypted-media; gyroscope; picture-in-picture; fullscreen" allowfullscreen loading="lazy"></iframe></div>
<p class="pie">Partida jugada por el autor. <a href="https://www.youtube.com/watch?v=_pLEq495J1U">Ver en YouTube</a></p>

{{PARCHEADOR}}

> **Importante:** la placa original no tiene mando para un tercer jugador, así que **el MAME normal no lo lee**. Con el MAME de siempre, el juego parcheado funciona igual que el original. Para jugar a tres, [descarga el MAME ya preparado](#mame-para-tres-jugadores). También puedes compilar MAME (o HBMAME) con el driver `goldnaxe3p`, incluido en [`fuente/goldnaxe`]({{REPO}}/tree/main/fuente/goldnaxe).

| | |
|---|---|
| ![Elegir personaje a tres](img/goldnaxe/01_select_player.png) | ![Presentación](img/goldnaxe/02_intro.png) |
| ![Tres jugadores](img/goldnaxe/03_gameplay.png) | ![Resultados](img/goldnaxe/04_results.png) |

## Qué hace

- **P3 con su propio mando, monedas y START,** y su zona en el marcador: los tres marcadores caben abajo en tres zonas iguales.
- **Nadie repite personaje:** el carrusel de selección solo ofrece los libres. P3 tiene su propio carrusel en el centro.
- P3 tiene muerte, reaparición y *continue*, y recoge pociones y comida.
- **Los enemigos tienen en cuenta a P3:** lo persiguen, le pegan, le ocupan los huecos de ataque. Las **38 rutinas de enemigos** que eligen a quién atacar se parchean automáticamente con un script.
- P3 monta en las bestias, y su fuego de dragón tiene huecos propios.
- En la presentación, P3 entra corriendo con los demás; al final, sale en la tabla de resultados.

## MAME para tres jugadores

**[Descargar `mamehacks` 0.289 (Windows 10 o posterior, 64 bits, 17 MB)](descargas/mamehacks_0289c.zip)**. Sirve para Cabal, Golden Axe, Pang y Super Pang.

1. Copia `mamehacks.exe` en la carpeta de un MAME normal completo, donde está `mame.exe` con todas sus subcarpetas. No sustituye a nada: se llama distinto.
2. Arrástralo encima del lanzador del juego. Lo recuerda para la próxima vez.

Es una versión modificada y no oficial de MAME, solo con esos cuatro juegos: para los demás, usa el MAME normal. No lleva ninguna ROM. Windows puede avisar de que no conoce el programa, porque no está firmado.
Dentro del zip van la licencia (GPL v2) y los cambios sobre el [código de MAME 0.289](https://github.com/mamedev/mame/tree/mame0289), para quien prefiera compilarlo.

## Lo interesante

- **No basta con cambiar la ROM: hay que "cablear" al tercer jugador en MAME.** El juego solo lee los mandos que existen en su mueble, y Golden Axe tiene dos. La placa System 16B sí tiene una entrada más que Golden Axe deja sin usar (en `$C41005`): es la que usa *Bullet*, el único juego de System 16B para tres jugadores. El parche lee ahí el mando de P3, pero el MAME normal no conecta nada a esa entrada. El driver `goldnaxe3p` es justo eso: le dice a MAME que esa entrada es el mando del jugador 3, y que dos bits libres son su moneda y su START.
- El jugador 3 vive en un hueco de la tabla de objetos que el juego original no usaba.
- Su fuego de montura caía al principio en un hueco que el juego daba a los enemigos: con muchos en pantalla, no salía.
- La paleta del retrato de P3 era la de P1 hasta la primera prueba en MAME.

## Límites

- P3 no entra en la tabla de récords del final.
- Jefes y final del juego con P3, por revisar jugando.

## Código fuente

[`fuente/goldnaxe`]({{REPO}}/tree/main/fuente/goldnaxe): `hack3j.s`, el parche de enemigos, el driver `goldnaxe3p_segas16b.cpp` para compilar y [`LEEME_3JUGADORES.md`]({{REPO}}/blob/main/fuente/goldnaxe/LEEME_3JUGADORES.md).
