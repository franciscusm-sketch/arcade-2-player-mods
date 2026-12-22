# Shinobi

**Sega, 1987** · set `shinobi` · 68000 (System 16A) · versión del 12-12-2026

Un segundo Joe Musashi, de rojo, con el código completo del primero: andar, saltar entre pisos, shuriken, cuerpo a cuerpo, magia ninja y arma potenciada.

<div class="yt"><iframe src="https://www.youtube-nocookie.com/embed/s1DdTJdI3yw" title="Vídeo" allow="accelerometer; encrypted-media; gyroscope; picture-in-picture; fullscreen" allowfullscreen loading="lazy"></iframe></div>
<p class="pie">Partida jugada por el autor. <a href="https://www.youtube.com/watch?v=s1DdTJdI3yw">Ver en YouTube</a></p>

{{PARCHEADOR}}

| | |
|---|---|
| ![Dos ninjas](img/shinobi/01_two_players.png) | ![Magia ninja](img/shinobi/03_ninja_magic.png) |
| ![Misión 2](img/shinobi/04_mission2.png) | ![Bonus a dos](img/shinobi/05_bonus_stage.png) |

## Cómo se juega a dos

- **START 2** en el título: los dos (2 créditos). En partida, P2 entra junto a P1.
- Cada uno con **sus 4 shurikens en vuelo** (en el original eran 4 para todos y uno se quedaba sin disparar), sus vidas, puntos, magia y arma.
- Los enemigos apuntan al más cercano y prefieren al que está en su mismo piso.
- Los rehenes los rescata cualquiera; el premio es para quien lo rescata.
- Al morir, reaparece en su piso y sobre el suelo, con la altura sacada de los datos de la fase (no de la del compañero, que puede estar saltando).
- **Final de fase:** los dos hacen la animación de salida.
- **Bonus a dos:** cada uno lanza sus shurikens, con un contador propio. La vida extra, para el que más ninjas derriba.
- La espera entre fases y la ficha de la misión se saltan con el botón de cualquiera.

## Lo interesante

- **Shinobi no necesita tocar MAME,** a diferencia de Golden Axe a tres. El mando de P2 ya existía en la placa System 16A: el original solo lo leía en el mueble de mesa (*cocktail*), en el turno del segundo jugador. El parche lo lee siempre, y MAME ya lo tiene conectado.
- Fue el primer juego con **intercambio de contexto**: la misma rutina del jugador se ejecuta dos veces, cambiando sus datos entre medias.
- **La magia congela también al compañero,** igual que congela a los enemigos. Sus efectos siguen al que la lanzó.
- **Relevo:** si P1 pierde su última vida y P2 sigue, P2 pasa al hueco principal con su mando, su color y su marcador.
- A un jugador, la RAM sale idéntica byte a byte a la del original.

## Anécdotas en capturas

![P2 saliendo de la fase](img/shinobi/salida_p2.png)
<p class="pie">Prueba automática de la salida de una fase, fotograma a fotograma: el ninja rojo hace la misma animación que el original, y la fase no termina hasta que acaban los dos.</p>

## Límites

- Jugando a lo loco se pierde un 22 % de los fotogramas (el original, a uno y en las mismas fases, pierde un 18 %).
- Si se acaba el tiempo, solo pierde vida el jugador principal, como en el original.
- La pausa de 16 fotogramas al recibir un golpe congela toda la pantalla.

## Código fuente

[`fuente/shinobi`]({{REPO}}/tree/main/fuente/shinobi): `hack2j.s` (ensamblador 68000), `asm68k.py` (un ensamblador escrito para el proyecto), el driver para HBMAME y la documentación ([`LEEME_2JUGADORES.md`]({{REPO}}/blob/main/fuente/shinobi/LEEME_2JUGADORES.md)).
