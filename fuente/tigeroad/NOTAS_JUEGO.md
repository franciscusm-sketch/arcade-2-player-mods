# Tiger Road, 2 jugadores simultáneos: notas técnicas (24-12-2026, corregido el 26-12-2026)

## Ficha
- Set `tigeroad` (programa `tre_02.6j` par + `tre_04.6k` impar, 256 KB). 68000 a 10 MHz sin cifrar, 166.000 ciclos por fotograma. Z80 de sonido por latch. **Sin** protección.
- Una vuelta de lógica por VBLANK (IRQ2, vector `$68`). Mini sistema operativo **cooperativo** con tareas (`trap #0-#9`, tabla en `$31BC`): los textos corren entre fotogramas, nunca a mitad de la lógica.
- A5 = `$FFC000` siempre: toda la RAM es `$xxxx(a5)`. Objetos por A6.
- Paleta en RAM: copia en `$39C(a5)` que cada VBLANK se vuelca entera a `$FF8400`. 160 sprites; paletas de sprites 10 y 11 nunca usadas.
- La **Y crece hacia arriba**. Fondo entero en ROM: no hay carga de columnas.
- Este set **salta el test de ROM** (`$58C: jmp $752`): no hay sumas que recalcular.
- El original **bloquea el monedero** durante la partida (`$5138`, bits 4-5 de `$FE4000`). Cambiado a `$5146`.

## RAM (desplazamientos sobre A5)
| Dirección | Qué |
|---|---|
| `0/2/6/A/E` | estados: `0`=4 demo, 8 partida; `2`: 2 jugar, 4-6 récord, 8 continue; `6`: 0 mapa/elección, 2 fase, 4 escenas, 6 vida perdida; `A`: 2 jugando, 6 transición, `$C` jugando tras escena, `$A` diálogo |
| `17` | contador de vueltas · `20/21` moneda y START · `24/26` mandos P1/P2 · `2A/2B` mando en uso y anterior |
| `9A/9B` | fase / tramo · `9C` tiempo · `96` vidas · `9E-A6` puntos y siguiente vida extra |
| `B3` | energía máxima · `B7` arma · `B8` mejoras · `8C` lado del marcador · `7A-7C` enemigos que te agarran |
| `C8` muerto · `C9` fin de fase · `CD` salida · `CF` hay jefe · `D0/D1` energía del jefe · `D8` puerta cerrada · `DE` invencible |
| `61C-67B` | **jugador**: +0 estado (1 normal, 2 invulnerable, 3 muriendo), +2/+3/+4 rutina, +6 X, +A Y, +1C modo, +25 en el suelo, +27 sentido (2-3 trepando), +2E datos de la salida, +44 energía, +57 inmunidad, +58 tramo de vuelo |
| `67C` arma · `6AC` 3 efectos · `73C` sombra | todo contiguo hasta `76B` |
| `76C` 20x40 enemigos · `C6C` 20x30 · `102C` 22x30 · `144C` 12x20 · `15CC` 30x40 · `1D4C` 20x30 · `210C` 2x40 jefe · `218C` 10x30 · `236C` 30x30 | |
| `2C56/2C5A` | cámara · `3126-312C` topes |
| `3A00-3DEA` | **RAM del hack** (libre en el original; la pila no baja de `$FFFFA0`) |

## Rutinas
`$2BD00`/`$2BEEC` fotograma de juego · `$2C33C` objetos · `$2F626` **todas las colisiones** · `$2D630` aparición de enemigos · `$31FA8` lista de sprites · `$80D0` jugador · `$CF70` cámara · `$2DB6` encolar tarea · `$30CA8` marca de golpe · `$2EF6` ¿hay suelo? · `$82B4` tipo de entrada de cada tramo (1 = vuelo, 2 = caída por el pozo).

## Diseño
- **Contexto simétrico**: `swapo` intercambia `$61C-$76B` y las variables sueltas. Solo **2 intercambios por fotograma** (estimado: unos 4.500 ciclos cada uno).
- Cada objeto tiene un byte en `TB` (índice `(dir-$C76C)/16`): objetivo (el más cercano, revisado cada 8 vueltas, con histéresis de 24 px) y quién le pegó. Pasada 1: jugador cargado y sus objetos. Pasada 2: el otro y los suyos. Los bucles del original no se tocan: se llama a sus tablas con otros bucles.
- Las colisiones se ejecutan una vez por jugador.
- `st`: 0 fuera, 1 jugando, 2 muerto esperando, 3 llegando. Si `$2BD00` no se llamó en la vuelta anterior (escena, transición), 1 pasa a 3 y se reagrupan al acabar.
- **Escenas**: se copian los sprites del jugador cargado desplazados 20 px, con la paleta de P2.
- **Paleta de P2**: hueco que nadie use en ese fotograma, escrita en el VBLANK después del volcado del juego.
- Puntos: bit 8 de la tarea = jugador. Marcador de P2: se pinta en la fila de P1, se copia a la suya y se repone.
- Quien provoca la salida (`CD`) o el fin de fase (`C9`) pasa a ser el cargado.

## Corregido el 26-12-2026 (tras probarlo el usuario)
- **Escaleras** (`$144C`, solo eso hay en esa lista): la rutina del jugador **gasta** la lista `$53/$56` al recorrerla, y además cada escalera iba solo con el jugador más cercano. El otro no podía subir. Ahora se registran todas una vez y la lista se repone antes de cada jugador (`phase`, `esp/esn`).
- **Gigante de 0.1** (`$18xxx`, `$3F(a6)` = agarrando): es el único que suelta a su presa, escribiendo 2 en `$621`. Cambiaba de objetivo a mitad del agarre, así que el agarrado se quedaba así para siempre y el golpe iba al otro; si este subía una escalera (`$61F`=8), salía con `$620`=4 y el juego se colgaba en `$AAD2`. Arreglo en tres partes:
  - `tag`: quien tiene de objetivo a un agarrado (`$61F`=`$A`) no cambia.
  - `h_gig` (`$18766`, `$1878A`, `$187B0`, `$187E2`): si el cargado ya no está agarrado, el gigante lo deja.
  - `suelta`: a los 100 fotogramas sin que nadie lo suelte (lo normal son 72), cae solo.
- **Victoria** (`$61E`=`$A`): la pone el jefe solo al jugador cargado. La reunión del rezagado se la quitaba si estaban separados, y la fase no acababa. `lejos` no actúa durante la victoria, y el otro no puede usar la salida (`phase`, `$D8`).

## Código
`$34F84-$35FFF` y `$C0-$3FF` (vectores sin usar). `python3 fuente/build.py` (necesita `binutils-m68k-linux-gnu`) lee `tigeroad.zip` y escribe `roms/tigeroad.zip`; comprueba los bytes originales de los 44 ganchos.

## Pruebas (carpeta `fuente/pruebas`; las rutas salen solas de la carpeta del juego)
- `reg.py`: un jugador contra el original (con el monedero abierto), RAM + sprites + texto. Idéntico en 90.000 vueltas.
- `fun.lua`: vidas, relevo, continue, récord, entrada a mitad, tiempo. `stress.py`: robots. `ruta.py`: jefes, victoria, entrenamiento y final.
- `escaleras.py`: cada escalera de 0.1 con P1 y con P2 y el otro en 10 posiciones (160 casos). `hund.py`: robots con enemigos por las escaleras; mide el agarre más largo. `camara.py`: el quieto no se mueve.
- **Saltos falsos**: entrar directo a 0.7, 1.10, 2.7 o 3.18 cuelga también el original (falta el diálogo del jefe). Tramos válidos: 0.0-0.7, 1.0-1.10, 2.0-2.7, 3.0-3.18, 4.0-4.3.
