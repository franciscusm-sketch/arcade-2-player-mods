# R-Type (rtype) a 2 jugadores simultáneos: notas

Todo lo necesario para seguir en otra sesión. Direcciones `0040:xxxx` (casi todo el programa) y RAM `4000:xxxx`, en hexadecimal.

## Ficha
- Set `rtype` (World, Irem **M72**), driver `src/mame/irem/m72.cpp`. El ZIP trae clones en subcarpetas; se usan los ficheros de la raíz.
- **CPU:** NEC V30 a 8 MHz, sin cifrar. 145.400 ciclos por fotograma, 55 Hz. Sin CPU de protección. Sonido: Z80 con el programa en RAM, que copia el V30 al arrancar.
- **ROM de programa:** `00000-3FFFF` (4 ficheros, par/impar), sin bancos. Vectores en `00000`, reset en `3F00:0800`. Código `0040:0000-FC55`, datos en `1000:`, tablas de decorado y paletas en `2000:/3000:`, servicio en `3900:`.
- **RAM:** `40000-43FFF` (pila desde 4000; no pasa de 3FC6). Sprites `C0000` (128 x 8 bytes; **los últimos van delante**), paletas `C8000/CC000`, planos `D0000/D8000`.
- **Lógica:** entera en la IRQ de VBLANK (`0040:00FE`). `[2F18]`=1 mientras corre; si llega otro VBLANK, se pierde un fotograma. El bucle principal (`00D0`) vacía una cola de tareas (`0384`: cx = rutina, dx y bx = datos) que pinta fondo, textos y puntos.
- **Original:** 2 jugadores alternos, vidas y CONTINUE.
- **Suma de arranque:** suma de todos los bytes; la palabra de `3FFFE` es su complemento. La recalcula `build.py`.

## RAM original importante
| Dir. | Qué es |
|---|---|
| `0000` | objeto principal (estado de la máquina): `F03` empieza turno, `10FA` **jugando**, `1191..11E2` han muerto, `1446` ¿récord?, `1660` firma, `132A/136E` CONTINUE, `76C` título, `A8B` demo |
| `0010` | 1 = nave en pie; 2 = sale con el despegue |
| `0020-051F` | **bloque del jugador**: 40 objetos fijos de 20h bytes. `20` nave (24 x, 28 y, 33 bits, 35 misiles, 36 velocidad, 37 tocada, 39 rayo listo, 3C arma, 3D carga, 3E force, 3F force pegada), `60` force, `80` historial, `A0/C0` misiles, `E0` rayo, `120/140` bits, `160-45F` 24 disparos |
| `0540-1D3F` | objetos sueltos (96 x 40h, lista enlazada por +1A/+1C). +0 rutina, +4 x, +8 y, +6 paleta |
| `1D40-1DFF` | estelas de la force y los bits |
| `2114` | paletas de sprites en uso (16 pares id, usos) |
| `2EB6` | contador de lógica · `2EC1/2EC5` scroll · `2EEC` velocidad de avance |
| `2F20` | jugador del turno (ahora solo se usa al firmar y en CONTINUE) |
| `2F32/2F3A` | vidas P1/P2 · `2F34/2F3C` puntos BCD · `2F38` punto de control · `2F42` vuelta · `2F46/48` siguiente vida extra |
| `2F4B` | posición en el recorrido (fase 1 = 600, 2 = 1500, 3 = 1F80, 4 = 2A00, 5 = 3480, 6 = 3F00, 7 = 4980, 8 = 5400) |
| `2FC0` congela todo · `2FC1` piloto automático · `2FC2` fin del juego · `2FC4` borrar enemigos · `2FC6` inmunidad general · `2FCD` fase |
| `2FD8/3018` | puntos por fase de P1/P2 |

Un objeto cambia de estado escribiendo la dirección de su rutina en `[bp]`.

## Rutinas originales
`03A6` crear objeto · `03EC` borrar · `0303` sonido · `0672/0689` mover · `1BCC/1BE9/1C1B/1CA6` dibujar sprites · `1D89` dirección hacia otro objeto (32 pasos) · `1E6C/1EB5` decorado bajo un punto · `1F1B-4FD1` **todo el código del jugador** · `22CD` explosión · `4FD2` barra BEAM · `51EE/523E` coger/soltar paleta · `5947` recoger objeto · `F485-F577` choques contra las cajas del jugador · `F694, F6DA, F75F, F7E4, F7F1` golpe a un enemigo · `F130` fase superada · `F1C9` recuento · `E8BD` sumar puntos · `EC7B` marcador.

## Cómo está hecho
- **Sin intercambio de contexto.** P2 tiene su propio bloque (`D` = +3100h: `3110-361F`; estelas en `3640-36FF`) y **su propia copia del código del jugador** (`1BCC-4FD1`), en el segmento `2935`, con los mismos desplazamientos. `build.py` la genera del original y cambia 418 instrucciones (direcciones de RAM, llamadas hacia fuera, sprites, mando). Por eso no hay relevo ni "principal": P1 es siempre P1 y P2 siempre P2.
- **Mando de P2:** `3721-3726`, igual que `2F21-2F26`.
- **Bucle de objetos** (`nLOOP`): tras los de P1, `POST` corre los 40 de P2 y prepara objetivo y choques.
- **Objetivo:** los 75 sitios donde un enemigo leía la posición del jugador leen `TG`. `nENS` elige al más cercano solo cuando alguien pregunta, y lo recuerda 8 fotogramas.
- **Choques:** cada rutina mira primero lo de P1 y luego lo de P2 (si + D); quien acierta queda apuntado en `AUT` (un byte por objeto) y de ahí salen los puntos (la tarea de puntos lleva al autor en bx).
- **Morir:** si queda el otro volando, ni para el avance, ni la música, ni se congela (`H_DIE1`, `H_SCR`, `H_FRZ`, `H_END`). `H_PLAY` descuenta la vida, espera 90 vueltas y reaparece al lado con 180 de inmunidad (`INV`). Si caen los dos, `DOOM`=1 y se sigue el camino original desde el punto de control.
- **Sprites de P2:** se montan en `C0000-3F` (que el juego no usa) y, si la lista deja sitio, se copian a `380-3BF` para que vayan delante de los enemigos.
- **Paletas nuevas:** 6C (nave y disparos de P2), 6D (force y bits; si faltan huecos usa la común).
- **Arranque:** el código nuevo cae detrás del programa de sonido, que se copia por bytes pares hasta `2FFFF`. `H_BOOT` copia solo lo que era y rellena con FF como antes.
- **Marcador a dos:** barra BEAM, vidas y puntos de cada uno; récord en el centro.

## Rendimiento
- Optimizado sin cambiar resultados: fundidos de paleta (`5360/540E`), decorado (`1EB5`), búsqueda de paleta (`51EE`), vuelta de la force (`2AC2`).
- Solo a dos: rejilla de choques (`REJ`, 16 columnas x 16 filas; `H_Q` descarta los enemigos que no tienen nada cerca) y lista de disparos vivos (`SLIST`).
- `bench.lua`: ver cifras en el LEEME.

## Variables nuevas
`3700` MP (partida a dos), `3701` P2RUN, `3702` WHO, `3704` CTN, `3705` DOOM, `3706/7` DEADP, `3708/A` TMR, `370C/E` INV, `3710/11` IM1/IM2, `3713` TMODE, `3718/371C` objetivo x/y, `3740` AUT, `37A0` SLIST, `3804` REJ, `3830` OBJT.

## Huecos
- `0040:FC56-FFFF`: 938 bytes, usados 865. `0040:50CA-51ED` era una rutina de depuración sin uso (ahora `nDEC`, sobran ~125). `0040:10FC-1124`, código muerto usado.
- `2AF02-2FFFF`: 20,7 KB; copia de P2 + código nuevo; libres 3,6 KB al final.
- `1EFC0-1FFFF` (4,1 KB) libre. `3C4A0-3D434` (paletas a cero, ids 6E-BF) libre.

## Pruebas (`fuente/pruebas`, MAME de Linux con guiones Lua)
- `reg.py`: un jugador, original contra hack, RAM y sprites en cada vuelta, desde los 16 puntos de control.
- `solo2.py`: P2 solo en el hack contra P1 en el original.
- `fun.lua`, `ext.lua`, `sc.lua`: una comprobación por función. `full.lua`: dos robots por todo el juego. `bench.lua`, `prof.py`: carga. `ch.lua`: trucos. `nuevas.lua`: GAME OVER del último, firma en los dos órdenes, partida sin tocar nada.
- `fuente/rec2.py` genera `game.lst` desde la ROM original; `build.py` lo llama si falta.
- El DIP "Invulnerability" del propio juego hace que un robot al azar se pase las 8 fases: la mejor prueba de estrés.

## Diferencias de un jugador que no son fallos
- La suma de puntos y el pintado del fondo van en el bucle principal: si la IRQ dura distinto, los puntos pueden aparecer un fotograma antes o después, y una bala que sale por el borde derecho puede chocar o no con la columna que se está pintando.
- Si P2 mete moneda y pulsa START, entra (antes no hacía nada).
