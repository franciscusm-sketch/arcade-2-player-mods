# Pang, a 3 jugadores

**Mitchell, 1989** · set `pang` · Z80 cifrado a 8 MHz · versión del 26-12-2026

El primer Pang ya era de dos jugadores a la vez. Este parche añade **un tercero**, de verde, en toda la vuelta al mundo: las 50 fases y el final. Su continuación, [Super Pang](juego-spang.html), también está a tres.

> **Sin jugar aún.** De momento solo lo han jugado robots, así que puede haber fallos que ninguna prueba ha visto. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

> **Importante:** la placa original no tiene mando para un tercer jugador, así que **el MAME normal no lo lee**. Con él se juega a dos. Para jugar a tres, [descarga el MAME ya preparado](#mame-para-tres-jugadores). El lanzador detecta solo si tu MAME vale para tres.

| | |
|---|---|
| ![Kenia a tres](img/pang/a_tres_1.png) | ![Nueva York a tres](img/pang/a_tres_2.png) |

## Qué cambia en la jugabilidad

| | Original | Con el parche |
|---|---|---|
| Jugadores | 2 a la vez | 3 a la vez; con uno o dos, la misma partida que el original |
| Vidas, puntos y arma | de cada uno | de cada uno, también P3 |
| Si cae uno | se repite la fase y solo él pierde la vida | igual, con tres |
| Tiempo agotado | una vida menos para cada uno | igual, los tres |
| Premio de tiempo | entero para cada uno que siga en juego | igual, también P3 |
| Quedarse sin vidas | *continue* mientras los demás siguen | igual |
| Enemigos | van a por el más cercano de los dos | van a por el más cercano de los tres |
| Ciudad de salida | la elige P1 | la elige P1; si no juega, P3 |

## Cómo se juega

- **START 1** empieza uno; **START 2**, dos (gasta dos créditos). **START 3** empieza P3 solo.
- El que falta entra cuando quiera con su START y un crédito. Los créditos son comunes.
- P3 firma en los récords como los demás, también en el final.
- Teclas de P3 por defecto: I, K, J, L para mover; Ctrl derecho para disparar; 3 = START y 7 = moneda.

## El marcador: antes y después

El original reparte la franja de abajo en tres: P1, la ciudad con el récord y P2. Para que entre P3, los tres jugadores van juntos a la izquierda y la ciudad, la fase y el récord pasan a la derecha, como en Super Pang.

| Original | Con el parche |
|---|---|
| ![Marcador original](img/pang/marcador_original.png) | ![Marcador nuevo](img/pang/marcador_nuevo.png) |

<p class="pie">El mismo instante de la misma partida automática, con dos jugadores. Los globos y los arpones están en el mismo sitio.</p>

## Fallos por el camino

**El tercer jugador que se convertía en letras.** P3 usa los dibujos de P1, pero en una postura el juego elegía el dibujo sumando el número de jugador, y a P3 le tocaba uno que no existe. Solo pasaba un instante, al disparar.

| Antes | Después |
|---|---|
| ![P3 convertido en letras](img/pang/postura_antes.png) | ![P3 bien dibujado](img/pang/postura_despues.png) |

**El arpón fantasma.** Los arpones de P3 se guardaban en un hueco de memoria que parecía libre. En la fase 50, la que más globos junta, el original se queda sin sitio para uno más y lo escribe justo detrás de su tabla: encima del arpón de P3.
Aparecía un arpón que nadie había disparado, **jugando a dos y sin P3**. Lo encontró la comparación con el original, en una sola fase de las 50.

| Antes | Después |
|---|---|
| ![Arpón fantasma arriba a la izquierda](img/pang/arpon_fantasma_antes.png) | ![Sin arpón fantasma](img/pang/arpon_fantasma_despues.png) |

<p class="pie">Arriba a la izquierda, el arpón que no es de nadie.</p>

**Un cuelgue que ya estaba en el original.** Si alguien terminaba de morir en el mismo fotograma en que se daba la fase por acabada, el juego pasaba a un estado que no existe y se colgaba. Con dos jugadores es rarísimo; con tres, los robots dieron con él. Está corregido.

## MAME para tres jugadores

**[Descargar `mamehacks` 0.289 (Windows 10 o posterior, 64 bits, 17 MB)](descargas/mamehacks_0289c.zip)**. Sirve para Cabal, Golden Axe, Pang y Super Pang.
**Si ya lo tenías para otro de los juegos, bájalo otra vez:** el anterior no conoce Pang.

1. Copia `mamehacks.exe` en la carpeta de un MAME normal completo, donde está `mame.exe` con todas sus subcarpetas. No sustituye a nada: se llama distinto.
2. Arrástralo encima del lanzador del juego. Lo recuerda para la próxima vez.

Es una versión modificada y no oficial de MAME, solo con esos cuatro juegos: para los demás, usa el MAME normal. No lleva ninguna ROM. Windows puede avisar de que no conoce el programa, porque no está firmado.
Dentro del zip van la licencia (GPL v2) y los cambios sobre el [código de MAME 0.289](https://github.com/mamedev/mame/tree/mame0289), para quien prefiera compilarlo.

**El sonido.** MAME 0.289 pide además `ym2413.zip`, la tabla de instrumentos del chip de música. Si lo tienes en la carpeta `roms` de tu MAME, se usa ese. Si no, el paquete trae una tabla equivalente hecha con el código libre de MAME: avisa de que la suma no coincide y arranca igual.

## Lo interesante

- **Hermano de Super Pang, pero no gemelo.** La placa es la misma y sirvieron las herramientas y las pruebas de aquel. El programa es otro: otras claves de cifrado, otras direcciones y otra forma de llevar la partida. Aun así, P3 se movía y disparaba en la primera ROM que arrancó.
- **La ROM parecía llena y no lo estaba.** El relleno también va cifrado, así que a simple vista son datos cualquiera. Al descifrarlo aparecieron 12 KB vacíos; el código nuevo ocupa algo más de 2.
- **Un color libre de verdad.** En Super Pang hubo que buscar una paleta para P3 en cada fotograma. Aquí se midieron las 50 fases y había una que nadie usa.
- **161 parches,** casi todos para corregir el mismo razonamiento: «si no es P1, es P2».

## Cómo se probó

- **A uno y a dos jugadores, la misma partida que el original,** fotograma a fotograma: memoria, fondo y sprites, por todas las fases y con muertes y continuaciones. Solo cambian el marcador y el texto del título.
- **P3 solo contra P1 solo en el original,** con las mismas entradas y las cuatro armas: iguales hasta en los puntos.
- **Tres robots,** 100 partidas de 12.000 fotogramas por las 50 fases: sin cuelgues, y con los mismos fotogramas perdidos que el original a dos.
- En MAME 0.289 compilado en Linux: a tres, y los 12 trucos. En el MAME normal, a dos.
- El `mamehacks.exe` de la descarga, con Wine: arranca, P3 entra y los tres juegan.

## Límites conocidos

- P3 no sale en los dibujos del premio ni en el jeep del final. En el mapa solo hay iconos de P1 y P2.
- En las plataformas estrechas, P3 empieza algo encimado con los otros dos.
- La dificultad a tres es la misma que a dos.
- Falta una partida con personas.

## Código fuente

[`fuente/pang`]({{REPO}}/tree/main/fuente/pang): `pang3p.asm` (todo el código y los parches), `build.py` (el montador, con su ensamblador en `tools`), `pang3p.py` (el parche para el código de MAME) y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/pang/NOTAS_JUEGO.md).
Se monta con tus propias ROM: `python build.py <carpeta con las ROM de pang> <salida>`. Necesita `numpy`.
