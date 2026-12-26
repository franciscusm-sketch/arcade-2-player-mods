# Super Pang, a 3 jugadores

**Mitchell / Capcom, 1990** · set `spang` · Z80 cifrado a 8 MHz · versión del 26-12-2026

Super Pang ya era de dos jugadores a la vez. Este parche añade **un tercero**, de verde, en sus dos modos: **Tour** (la historia, pantalla a pantalla) y **Panic** (no paran de salir globos).

> **Jugado por el autor muy por encima.** Lo poco que probó iba bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

> **Importante:** la placa original no tiene mando para un tercer jugador, así que **el MAME normal no lo lee**. Con él se juega a dos. Para jugar a tres, [descarga el MAME ya preparado](#mame-para-tres-jugadores). El lanzador detecta solo si tu MAME vale para tres.

| | |
|---|---|
| ![Panic a tres](img/spang/a_tres_panic_1.png) | ![Panic a tres](img/spang/a_tres_panic_2.png) |

## Qué cambia en la jugabilidad

| | Original | Con el parche |
|---|---|---|
| Jugadores | 2 a la vez | 3 a la vez; con uno o dos, la misma partida que el original |
| Vidas, puntos y arma | de cada uno | de cada uno, también P3 |
| Caer en Tour | esperas a la fase siguiente o a que caiga el compañero | igual, con tres: la fase sigue mientras quede uno en pie |
| Caer en Panic | vuelves mientras el otro siga en pie | igual, con tres |
| Quedarse sin vidas | en Tour, *continue*; en Panic, fuera | igual |
| Premio de fase | para quien revienta más globos | igual, entre los tres; si P3 empata con el ganador, para los dos |
| Pedir globos en Panic | con abajo | también P3 |
| Enemigos | van a por uno de los dos | van a por el más cercano de los tres |
| Tiempo agotado | caen los dos | caen los tres |
| Dificultad | sube al jugar a dos | a tres, la misma que a dos |

## Cómo se juega

- **START 1** empieza uno; **START 2**, dos. **START 3** empieza P3 solo o entra a mitad de partida.
- Los créditos son comunes. P3 firma en los récords como los demás.
- Teclas de P3 por defecto: I, K, J, L para mover; Ctrl derecho para disparar; 3 = START y 7 = moneda.

## El marcador: antes y después

La primera versión dejaba abajo el marcador de siempre y ponía el de P3 **arriba, dentro del marco**. Cabía, pero los globos pasaban por delante y P3 quedaba aparte. El autor pidió otra cosa: los tres jugadores juntos a la izquierda, y el tiempo y el nivel a la derecha.

| Antes | Después |
|---|---|
| ![Marcador antiguo en Panic](img/spang/marcador_antes.png) | ![Marcador nuevo en Panic](img/spang/marcador_despues.png) |
| ![Marcador antiguo en Tour](img/spang/marcador_antes_tour.png) | ![Marcador nuevo en Tour](img/spang/marcador_despues_tour.png) |

<p class="pie">Cada pareja es el mismo instante de la misma partida automática. Arriba, un globo tapa los puntos de P3 en la versión antigua.</p>

Para que entren tres paneles de 11 letras hubo que apretar: el arma pierde su marco y las caritas de las vidas ya no hacen gestos. El original a dos era así:

![Marcador original, a dos](img/spang/marcador_original.png)

Moverlo no fue cambiar unas coordenadas. El original dibuja cada cosa por su lado (puntos, vidas, arma, *continue*, firma), y hubo que anular esos dibujos uno a uno. Ahora cada panel se compone entero en memoria y se copia de golpe, uno por fotograma.
De paso apareció una sorpresa: **el juego guardaba en la propia pantalla las letras de la firma** y luego las leía de ahí. Al mover el marcador hubo que darles un sitio en memoria.

## MAME para tres jugadores

**[Descargar `mamehacks` 0.289 (Windows 10 o posterior, 64 bits, 17 MB)](descargas/mamehacks_0289c.zip)**. Sirve para Cabal, Golden Axe, Pang y Super Pang.
**Si tu zip es anterior a `mamehacks_0289b`, bájalo otra vez:** no conoce Super Pang. El actual añade [Pang](juego-pang.html).

1. Copia `mamehacks.exe` en la carpeta de un MAME normal completo, donde está `mame.exe` con todas sus subcarpetas. No sustituye a nada: se llama distinto.
2. Arrástralo encima del lanzador del juego. Lo recuerda para la próxima vez.

Es una versión modificada y no oficial de MAME, solo con esos cuatro juegos: para los demás, usa el MAME normal. No lleva ninguna ROM. Windows puede avisar de que no conoce el programa, porque no está firmado.
Dentro del zip van la licencia (GPL v2) y los cambios sobre el [código de MAME 0.289](https://github.com/mamedev/mame/tree/mame0289), para quien prefiera compilarlo.

**El sonido.** MAME 0.289 pide además `ym2413.zip`, la tabla de instrumentos del chip de música. Si lo tienes en la carpeta `roms` de tu MAME, se usa ese. Si no, el paquete trae una tabla equivalente hecha con el código libre de MAME: avisa de que la suma no coincide y arranca igual.

## Lo interesante

- **No era la placa que parecía.** El encargo decía CPS-1, la de Ghouls'n Ghosts. Es una placa de Mitchell con un Z80 **cifrado**: el mismo byte se descifra de una forma si es una instrucción y de otra si es un dato. El ensamblador tiene que saber cuál es cada uno.
- **El tercer jugador casi estaba previsto.** El código del jugador trabaja con una ficha en memoria, y detrás de la de P2 había sitio libre para otra. El trabajo fue buscar en toda la ROM los sitios que piensan «si no es P1, es P2»: 196 parches en total.
- **El 4 estaba cogido.** El juego marca los globos con 0 para P1 y 2 para P2, así que a P3 le toca el 4. Pero los enemigos usaban el 4 para decir «de nadie». Hubo que mudar esa marca al 6.
- **El verde se busca en cada fotograma.** No hay colores libres para P3. El parche mira qué paletas no usa nadie en ese instante, las tiñe y las devuelve después.
- **Un enemigo que solo miraba a P1.** Uno de los que se lanzan en picado no hacía caso a P3 cuando jugaba solo. No lo vio ningún robot: salió al comparar a P3 solo con P1 solo en el original.

## Cómo se probó

- **A uno y a dos jugadores, la misma partida que el original,** comparando la memoria vuelta a vuelta en las 40 fases y en Panic. Solo cambian el marcador y el texto del título.
- **P3 solo contra P1 solo en el original,** con las mismas entradas y en fases distintas.
- **Tres robots,** 88 partidas de 6.000 fotogramas entre las 40 fases y Panic: sin cuelgues y con un 0,1 % de fotogramas perdidos.
- En MAME 0.289 compilado en Linux: los dos modos a tres y los 13 trucos. En el MAME normal, a dos.

## Límites conocidos

- La dificultad a tres es la que el original usa a dos.
- P3 no sale en los dibujos del final ni en las victorias del mapa.
- En las fases 12, 18, 39 y 40, P3 sale encima de un compañero: la plataforma es muy pequeña.
- Falta una partida larga con tres personas.

## Código fuente

[`fuente/spang`]({{REPO}}/tree/main/fuente/spang): `spang3p.asm` (todo el código y los parches), `build.py` (el montador, con su ensamblador en `tools`), `spang3p.py` (el parche para el código de MAME) y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/spang/NOTAS_JUEGO.md).
Se monta con tus propias ROM: `python build.py <carpeta con las ROM de spang> <salida>`.
