# Kicker (Shao-lin's Road)

**Konami, 1985** · set `kicker` · 6809 a 1,5 MHz · **versión de prueba** del 20-12-2026

El luchador de kung-fu con un compañero. Es el proyecto menos acabado: se puede jugar a dos, pero falta trabajo.

<div class="yt"><iframe src="https://www.youtube-nocookie.com/embed/uFnTsV0i_EY" title="Vídeo" allow="accelerometer; encrypted-media; gyroscope; picture-in-picture; fullscreen" allowfullscreen loading="lazy"></iframe></div>
<p class="pie">Partida jugada por el autor. <a href="https://www.youtube.com/watch?v=uFnTsV0i_EY">Ver en YouTube</a></p>

{{PARCHEADOR}}

![Partida a dos](img/kicker/partida2p.png)

## Qué funciona

- START 2 en el título o a mitad de partida mete a P2. Si P1 se queda sin vidas y P2 sigue, P1 vuelve con START 1.
- Un indicador de daño para cada uno.
- La animación de morir para los dos, cada uno con su color, y la pose de fin de fase ("GUTS!") para los dos.

| | |
|---|---|
| ![Colores probados para P2](img/kicker/p2_colores2.png) | ![Game over antes y después](img/kicker/gameover_antes_despues.png) |
| Colores probados para P2 | GAME OVER sin "PLAYER ONE" (antes y después) |

## Anécdotas en capturas

![Cambio de papeles al morir](img/kicker/muerte_papeles.png)
<p class="pie">Prueba automática: el juego solo sabe manejar a "un jugador", el principal. Cuando el principal muere con el compañero vivo, se cambian los papeles: el otro pasa a principal y el que murió reaparece a su lado como secundario.</p>

![Fallo en la pose GUTS! del segundo jugador](img/kicker/guts_a_dos.png)
<p class="pie">Fallo en el fin de fase: el color y el dibujo de la pose "GUTS!" del segundo jugador salen mal.</p>

## Lo que falta

- Los cuchillos y proyectiles enemigos y el jefe solo apuntan al jugador principal.
- P2 no recoge objetos.
- En la pose "GUTS!" del fin de fase, el segundo jugador puede salir con el color y el dibujo mal.
- Con mucho jaleo puede perder algún fotograma suelto.

## Lo interesante

- **No había sitio:** para meter el código de P2 se quitó la comprobación de RAM y ROM del arranque y el modo de servicio. El arranque va directo a la demo.
- **Inmunidad eterna:** el juego solo cuenta el tiempo del "golpe en curso" para el jugador principal, así que el secundario se quedaba invulnerable para siempre tras el primer golpe.

## Código fuente

[`fuente/kicker`]({{REPO}}/tree/main/fuente/kicker): `kicker2p.asm`, `build.py` y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/kicker/NOTAS_JUEGO.md).
