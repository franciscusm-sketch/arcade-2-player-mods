# Shinobi

**Sega, 1987** · set `shinobi` · 68000 (System 16A) · versión del 15-12-2026

Un segundo Joe Musashi, de rojo, con el código completo del primero: andar, saltar entre pisos, shuriken, cuerpo a cuerpo, magia ninja y arma potenciada. El original es **por turnos**; el parche los pone **a la vez**.

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

<div class="yt"><iframe src="https://www.youtube-nocookie.com/embed/s1DdTJdI3yw" title="Vídeo" allow="accelerometer; encrypted-media; gyroscope; picture-in-picture; fullscreen" allowfullscreen loading="lazy"></iframe></div>
<p class="pie">Partida jugada por el autor, con una versión anterior. <a href="https://www.youtube.com/watch?v=s1DdTJdI3yw">Ver en YouTube</a></p>

{{PARCHEADOR}}

| | |
|---|---|
| ![Dos ninjas](img/shinobi/01_two_players.png) | ![Magia ninja](img/shinobi/03_ninja_magic.png) |
| ![Misión 2](img/shinobi/04_mission2.png) | ![Bonus a dos](img/shinobi/05_bonus_stage.png) |

## Qué cambia en la jugabilidad

| | Original (por turnos) | A dos |
|---|---|---|
| Shurikens en vuelo | 4 | **4 cada uno** (antes del parche los compartían y uno se quedaba sin disparar) |
| A quién atacan los enemigos | Al único jugador | Al más cercano, prefiriendo al de su mismo piso |
| Morir | Se reinicia la fase | Si el otro sigue en pie, reapareces a su lado sin reiniciar nada, con 3 s de inmunidad |
| Rehenes | Premio para ti | Los rescata cualquiera; puntos y premio para quien lo rescata |
| Premios de fin de fase (tiempo, sin magia, sin shurikens) | Para ti | Para los dos, cada uno según lo suyo |
| Magia ninja | Congela a los enemigos | Congela también **al compañero** mientras dura; los enemigos que mata dan puntos al que la lanzó |
| Bonus de los shurikens | 5 en vuelo; vida extra si los derribas a todos | Los dos a la vez, **hasta 4 cada uno**, con su contador; la vida extra, para el que más derriba (los dos si empatan) |
| Se acaba el tiempo | Pierdes una vida | Solo la pierde el principal, como en el original |

- Con un solo jugador es el juego original: la memoria sale idéntica, byte a byte.

## Cómo se juega

- **START 2** en el título: los dos (2 créditos). En partida, P2 entra junto a P1 con su START y un crédito, y así vuelve también si agota las vidas.
- **Pantalla:** la cámara sigue el punto medio de los dos y nunca saca a nadie. Si no caben, se queda quieta y el de delante se para en el borde.
- **Final de fase:** abre la salida cualquiera; los dos hacen la animación y la fase termina cuando acaban ambos.
- **Relevo:** si P1 pierde su última vida y P2 sigue, P2 pasa al hueco principal con su mando, su color y su marcador.
- La espera entre fases y la ficha de la misión se saltan con el botón de cualquiera, también la primera, justo después de START 2.
- **Música:** si cae uno y el otro sigue en pie, la música de la fase continúa.

## Lo interesante

- **Shinobi no necesita tocar MAME,** a diferencia de Golden Axe a tres. El mando de P2 ya existía en la placa System 16A: el original solo lo leía en el mueble de mesa (*cocktail*), en el turno del segundo jugador. El parche lo lee siempre, y MAME ya lo tiene conectado.
- Fue el primer juego con **intercambio de contexto**: la misma rutina del jugador se ejecuta dos veces, cambiando sus datos entre medias. Los enemigos que apuntan a P2 cambian solo los campos que leen (14), y las armas y la magia de cada uno, 5.
- **El color rojo se hace al vuelo:** la paleta que use P2 en cada momento se recolorea en la interrupción, justo antes de copiar los sprites.
- **Reaparecer sobre el suelo:** la altura sale de los datos de los pisos de la fase, no de la del compañero, que puede estar saltando o cayendo a un foso.

## Fallos encontrados jugando

Después de la primera versión, el autor lo jugó y fue contando fallos; casi todos se reprodujeron en un emulador propio antes de arreglarlos.

| Antes | Después |
|---|---|
| ![PERFEC atascado](img/shinobi/perfect_antes.jpg) | ![PERFECT completo](img/shinobi/perfect_despues.png) |

<p class="pie">Captura del autor (izquierda): al completar el bonus a dos, «PERFEC» sin la T y el juego parado. Para que cada uno tuviera 5 shurikens, el parche usaba 9 huecos de objetos, y los dos últimos eran los de los abanicos del PERFECT. A veces un abanico caía ahí, desaparecía, y el juego esperaba para siempre al séptimo. Ahora son 7 huecos y 4 por jugador (derecha, prueba automática).</p>

- **Al pasar del jefe al bonus, la partida volvía a la demo.** Una variable de 16 bits en dirección impar: el 68000 real se cuelga y el emulador de pruebas no lo veía. Desde entonces el emulador también se para en esos casos.
- **El ninja rojo reaparecía debajo del suelo** al copiar la altura del compañero, que estaba cayendo.
- **P1 empujaba a P2 con la cámara, pero no al revés:** cuando no cabían los dos, la cámara volvía a seguir a P1.
- **P2 no tenía patada, puñetazo ni katana:** el juego decide el ataque cuerpo a cuerpo mirando si hay enemigos al alcance, y solo lo miraba para P1.
- Solo P1 cobraba el tiempo sobrante, y solo P1 podía saltar la primera presentación.

## Anécdotas en capturas

![P2 saliendo de la fase](img/shinobi/salida_p2.png)
<p class="pie">Prueba automática de la salida de una fase, fotograma a fotograma: el ninja rojo hace la misma animación que el original, y la fase no termina hasta que acaban los dos.</p>

## Cómo se probó

- Emulador propio de la System 16A (C y Python, con el núcleo 68000 de MAME), con errores de dirección activados.
- Robots por las 19 fases de las 5 misiones, por sus puertas reales, el bonus a dos (también el final perfecto con los dos disparando), salidas, muertes en cientos de sitios, relevo y entradas.
- Prueba de que nadie empuja al otro, de saltar cada espera con el botón de P2 y de que a un jugador la memoria sale idéntica a la del original.

## Límites conocidos

- Jugando a lo loco (los dos disparando, saltando y lanzando magias sin parar) se pierde un 17 % de los fotogramas; el original, a uno y en las mismas fases, pierde un 18 %.
- Si se acaba el tiempo, solo pierde vida el jugador principal, como en el original.
- La pausa de 16 fotogramas al recibir un golpe congela toda la pantalla.
- Los colores de las copias de la magia no siempre salen perfectos.

## Código fuente

[`fuente/shinobi`]({{REPO}}/tree/main/fuente/shinobi): `hack2j.s` (ensamblador 68000), `asm68k.py` (un ensamblador escrito para el proyecto) y `build.py`, que lo monta con tu `shinobi.zip`: `python3 build.py shinobi.zip`. También el driver para HBMAME, las notas del juego ([`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/shinobi/NOTAS_JUEGO.md)) y la documentación ([`LEEME_2JUGADORES.md`]({{REPO}}/blob/main/fuente/shinobi/LEEME_2JUGADORES.md)).
