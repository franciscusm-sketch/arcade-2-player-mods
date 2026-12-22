# Ghosts'n Goblins (arcade, Capcom 1985) — documentación técnica

Basado en el driver de MAME (`gng src/gng.cpp`), en el romset `gng.zip` (que corresponde al set **gngb**, *World set 3*: `gg3.bin`, `gg4.bin`, `gg5.bin`) y en lo observado ejecutando el juego en un emulador 6809 propio (`tools/gngmachine.py`). Todo lo que aparece como "medido" o "observado" se ha comprobado ejecutando el código real.

## 1. Hardware

| Componente | Detalle |
|---|---|
| CPU principal | Motorola MC6809 a 1,5 MHz (12 MHz / 2 / 4). IRQ en cada vblank (60 Hz) |
| CPU de sonido | Z80 a 3 MHz con 2 × YM2203. Recibe un byte por el latch `$3A00` |
| Vídeo | 256×224 visibles. Capa BG de tiles 16×16 con scroll, capa FG de caracteres 8×8 (texto/HUD), 128 sprites de 16×16 |
| Paleta | 256 entradas RGB444 en dos bancos de RAM (`$3800` = R/G, `$3900` = B) |

### 1.1 Mapa de memoria de la CPU principal

| Dirección | Uso |
|---|---|
| `$0000-$1DFF` | RAM de trabajo (la página directa es `$00xx`, DP = 0) |
| `$1E00-$1FFF` | RAM de sprites (128 × 4 bytes). Se copia al buffer de vídeo escribiendo en `$3C00` (DMA) |
| `$2000-$23FF` / `$2400-$27FF` | FG: códigos / atributos de caracteres (32×32, por filas) |
| `$2800-$2BFF` / `$2C00-$2FFF` | BG: códigos / atributos de tiles (32×32, **por columnas**: índice = col·32 + fila) |
| `$3000` | Entrada SYSTEM: b0 start1, b1 start2, b5 service, b6 coin1, b7 coin2 (activo a 0) |
| `$3001` / `$3002` | Jugador 1 / 2: b0 derecha, b1 izquierda, b2 abajo, b3 arriba, b4 disparo, b5 salto |
| `$3003` / `$3004` | DIP switches 1 y 2 |
| `$3800-$38FF` | Paleta: nibble alto = R, nibble bajo = G |
| `$3900-$39FF` | Paleta: nibble alto = B |
| `$3A00` | Latch de sonido |
| `$3B08-$3B09` | Scroll X del BG (9 bits) · `$3B0A-$3B0B` scroll Y |
| `$3C00` | Disparo del DMA de sprites |
| `$3D00-$3D07` | Latch: b0 flip, b1 reset del Z80 de sonido, contadores de monedas |
| `$3E00` | Selector de banco para `$4000-$5FFF` |
| `$4000-$5FFF` | ROM paginada (5 bancos) |
| `$6000-$FFFF` | ROM fija. Vectores: RESET `$6000`, IRQ `$65C4` |

### 1.2 ROMs y bancos (set gngb)

| Fichero | Contenido |
|---|---|
| `gg4.bin` (16 KB) | `$0000-$1FFF` = **banco 4** (tablas de colisión...), `$2000-$3FFF` = ROM fija `$6000-$7FFF` |
| `gg3.bin` (32 KB) | ROM fija `$8000-$FFFF` |
| `gg5.bin` (32 KB) | **bancos 0-3**: banco *n* = `gg5.bin + n·$2000` |
| `gg1.bin` | Caracteres 8×8 (2 bpp) |
| `gg11, gg10, gg9, gg8, gg7, gg6` | Tiles 16×16 (3 bpp; cada par de ficheros es un plano) |
| `gg17, gg16, gg15` / `gg14, gg13, gg12` | Sprites 16×16 (4 bpp; planos 1-2 / 3-4) |
| `gg2.bin` | Programa del Z80 de sonido |

Contenido de los bancos paginados:

| Banco | Contenido |
|---|---|
| 0 | Definiciones de **chunks** (128 × 64 bytes) |
| 1 | Tablas de **bloques** (4 tablas de 256 bloques × 8 bytes) |
| 2 | **Mundo** (`$4000-$40FF`), punteros a tabla de bloques por chunk (`$4200-$42FF`), **objetos por nivel** (`$4B00-$4FFF`), libre `$5A82-$5FFF` |
| 3 | Código (test de arranque, intro...) `$4800-$5635`, paletas por nivel (`$6000` en gg5 = `$4000` banco 3 → ver §3.5) y la tabla de checksums `$5FF0-$5FFF` |
| 4 | Tablas de colisión por código de tile (`$42C0`, `$43C0`) |

### 1.3 Test de arranque y checksums
El arranque suma cada banco (16 bits) y lo compara con una tabla en el banco 3:

| Dirección (banco 3) | Offset en gg5.bin | Suma de |
|---|---|---|
| `$5FF0` | `$7FF0` | banco 4 (`gg4.bin $0000-$1FFF`) |
| `$5FF2` | `$7FF2` | banco 3 hasta `$5FEF` (excluye la propia tabla) |
| `$5FF4` | `$7FF4` | banco 2 |
| `$5FF6` | `$7FF6` | banco 1 |
| `$5FF8` | `$7FF8` | banco 0 |
| `$5FFA/$5FFC/$5FFE` | `$7FFA...` | ROM fija `$6000-$7FFF`, `$8000-$BFFF`, `$C000-$FFFF` |

Si no coincide, el juego se queda en un bucle (pantalla negra). **Para hacer ROMs homebrew hay que recalcular estas sumas** (lo hacen el editor y `gngmap.fix_checksums`).

## 2. Gráficos

### 2.1 Formatos (de `gfx_layout` en gng.cpp)
- **Caracteres** 8×8, 2 bpp, 16 bytes cada uno, 1024 en total. Píxel *x* de la fila *y*: plano alto en el bit `4+x'` y bajo en `x'` del word de la fila (x' = 0-3 en el primer byte, 8-11 en el segundo). Color = `$80 + grupo·4 + pen`, pen 3 = transparente.
- **Tiles** 16×16, 3 bpp, 32 bytes por plano, 1024 tiles. Los tres planos están en los tercios de la región de 96 KB (`gg11+gg10`, `gg9+gg8`, `gg7+gg6`). Columnas 0-7 en el byte *y*, 8-15 en el byte *y+16*. Color = `grupo·8 + pen` (8 grupos).
- **Sprites** 16×16, 4 bpp, 64 bytes, 1024 sprites. Planos en las dos mitades de la región (+4/+0 del nibble). Color = `$40 + grupo·16 + pen`, **pen 15 = transparente**.

### 2.2 Atributos
- **Tile BG** (`$2C00+i`): b0-2 grupo de color, **b3 prioridad** (pens ≠ 0 y ≠ 6 se dibujan delante de los sprites), b4 flip X, b5 flip Y, **b6-7 = bits 8-9 del código**.
- **Char FG** (`$2400+i`): b0-3 color, b4 flip X, b5 flip Y, b6-7 bits altos del código.
- **Sprite** (4 bytes en `$1E00`): `[0]` código bajo, `[1]` atributos (b0 = bit 8 de X, b2 flip X, b3 flip Y, b4-5 grupo de color, b6-7 bits 8-9 del código), `[2]` Y, `[3]` X. Se dibujan del último al primero (el 0 queda delante).

### 2.3 Paleta
Formato RGBx_444: R = nibble alto de `$38xx`, G = nibble bajo de `$38xx`, B = nibble alto de `$39xx`. La del fondo del nivel 1 está en **gg5.bin `$6000` (R/G) y `$6040` (B)** (64 entradas = grupos 0-7 de los tiles). El grupo 2 (agua) se anima en RAM. La paleta completa capturada de la RAM está en `tools/analisis/pal_stage1_raw.bin`.

### 2.4 Sprites compuestos (metasprites)
Los personajes se forman con varios sprites de 16×16. El patrón habitual es **2×2: `base`, `base+1` arriba y `base+8`, `base+9` abajo** (32×32). Hoja completa: `assets/metasprites_32x32.png`.

| Base | Personaje / acción (observado en partida) |
|---|---|
| `$010` | Arthur con armadura de pie |
| `$000,$002,$004,$006` | andar (ciclo 0-1-2-3-2-1, 3 frames cada uno) |
| `$014` / `$012` | salto vertical / salto hacia delante |
| `$016` | agachado · `$024/$026` disparar agachado · `$020/$022` disparar de pie |
| `$036` | subiendo escalera (se alterna con flip) |
| `$100-$136` | lo mismo **sin armadura** (+`$100`) |
| `$140-$146` | esqueleto (muerte) |
| `$054` (+`$055`) | lanza (2×1) |
| `$0B0-$0B6`, `$0A6` | zombi andando / saliendo de la tierra |
| `$0C0` | cuervo · `$0D0` planta carnívora |
| `$172/$174/$176` | lápidas (son **sprites**, no tiles) |
| `$1C0-$1D2` | explosiones / humo |
| `$280-$2B4` | Red Arremer |

## 3. Niveles

### 3.1 Jerarquía
```
MUNDO  (banco 2 $4000-$40FF)  rejilla de 32 x 8 ids de chunk
  └─ CHUNK (banco 0 $4000 + id*64)  256x256 px = 8x8 bloques
        └─ BLOQUE (banco 1, tabla del chunk)  32x32 px = 2x2 tiles
              └─ TILE (gráfico 16x16 + atributo)
```
- **Mundo**: una rejilla de **32 columnas × 11 filas** de chunks (`$4000-$415F`; las filas 11-15 son `$00`). **La fila 0 es la de abajo**: la Y del arcade crece hacia arriba (Y = fila·256 + Y local), y X = columna·256 + X local; las coordenadas de objetos y de Arthur son absolutas en este mundo (8192 × 2816 px). El juego apunta a la celda actual con `<$6C` y lee las vecinas (±1 y ±32). `$67` = chunk vacío. Imagen completa: `assets/mundo_completo.png`.

| Nivel | Celdas (columna, fila) | Paleta | Inicio / control |
|---|---|---|---|
| 1 Cementerio y bosque | fila 0, col. 0-13 | 0 | `$4000`+(96,64) / `$4007`+(128,64) |
| 2 Torres de hielo y pueblo | fila 0 col. 14-27, fila 1 col. 14-16 y 20-25 | 0 | `$400E` / `$4012` |
| 3 Cueva y caverna verde | fila 2 col. 0-12, filas 3-5 col. 4/6-12 | 2 (3 en las filas 4-5) | `$4040` / `$4044` |
| 4 Cueva del puente | fila 2, col. 13-25 | 2 | `$404E` / `$4053` |
| 5 Cavernas (subida) | filas 2-6 col. 26-28, filas 6-7 col. 29-30 | 3 | `$405A` |
| 6 Torre del castillo | filas 8-10, col. 29-30 | 12 | `$40DD` |
| 7 Sala de Astaroth | fila 10, col. 31 | 13 | `$415F` |

Varias celdas fuera de los niveles repiten un chunk de nivel (p.ej. fila 1 col. 0 = `$00`, filas 2-4 col. 31 = `$20`): el juego las dibuja como vecinas, así que deben seguir al chunk que repiten.
- **Tabla de bloques del chunk**: banco 2 `$4200 + 2·id` (puntero big endian, `$4000/$4800/$5000/$5800` en el banco 1). Todo el nivel 1 usa la tabla `$4000`.
- **Chunk**: 64 bytes = 8 columnas × 8 bloques. **Cada columna va de abajo a arriba.**
- **Bloque**: 8 bytes. `[0]` código del tile abajo-izquierda, `[1]` arriba-izquierda, `[2]` abajo-derecha, `[3]` arriba-derecha, `[4..7]` sus atributos en el mismo orden (así los escribe la rutina con `STD ,--U`).

### 3.2 Rutinas de dibujo del fondo
| Dirección | Rutina |
|---|---|
| `$62B0` | Dibuja los chunks al entrar en un nivel |
| `$6309` | `draw_chunk`: B = id, busca la tabla de bloques (banco 2) |
| `$633F` | `draw_block`: lee el id (banco 0, `,X+`), copia 2×2 tiles (banco 1) a BGVRAM con `STD ,--U` |
| `$6378` | X = `$4000 + id·64` |
| `$6381` | U = dirección en BGVRAM de la mitad del tilemap (el BG de 512×512 son 2×2 chunks) |
| `$8677` | Durante el scroll vuelca una columna preparada en RAM (`$0388` códigos / `$03B8` atributos) |

### 3.3 Colisiones
No hay mapa de colisión aparte: **se deduce del código del tile** (`$8CA7` suelo, `$8D1A` pared, `$8DD2` convierte coordenadas de mundo en dirección de BGVRAM).
- **Tabla de suelo**: banco 4 `$42C0` (gg4.bin `$02C0`), 256 bytes. Sólo para tiles con bits de código 8-9 = 0. Valor = altura sólida desde abajo dentro del tile (0 = no es suelo; `$0E`/`$0F` = suelo completo). Se compara con la Y dentro del tile (Y del mundo hacia arriba).
- **Segunda tabla**: banco 4 `$43C0` (paredes/techos, pocos valores en el nivel 1).
- **Escaleras** (rutina `$9311`): un tile es escalera si sus bits de código 8-9 son 0 y el código está entre **`$40` y `$7D`**; código par = columna izquierda, impar = derecha (Arthur se centra según la paridad). En el nivel 1 hay 3, de 2 tiles de ancho: columnas 44-45, 56-57 y 66-67, filas 8-12 (los `$1E/$1F` de encima son sólo decoración).
- **Lápidas**: son objetos (ver §3.4), con colisión propia.
- Coordenadas: el mundo mide Y **hacia arriba**; `Y_arriba = 272 − y_pantalla`. El suelo del cementerio está en Y=62 (pantalla 210); la cima de la colina en la fila de tiles 8.

### 3.3b Tabla de niveles y paletas
- **Inicio y punto de control** (ROM fija `$6CE9`): dos punteros (`$6CED` inicio, `$6D09` punto de control, elegidos por `<$81`) a 7 entradas de 4 bytes: celda del mundo (`$4000 + fila·32 + col`), X e Y de Arthur dentro del chunk. La rutina está en `$6D29`; el nivel actual está en `<$72` (escribir ahí al empezar la partida lleva a cualquier nivel).
- **Paletas de fondo**: banco 3 `$4000 + n·$80` (64 bytes R/G + 64 bytes B); se copian a RAM `$1632` (`$6656`). Paleta de sprites: gg4.bin `$0080/$00C0`.

### 3.4 Objetos y enemigos colocados
Tabla en **banco 2 `$4B00`**: 4 bytes por nivel = puntero a la lista de *generadores de enemigos* y puntero a la lista de *objetos fijos*. Cada lista: 1 byte con el número de entradas y 6 bytes por entrada: `tipo, subtipo, X (16 bits, centro), Y (16 bits, hacia arriba, 62 = suelo del cementerio)`. Al empezar el nivel se crean todos (rutinas `$6E3B` y `$6E6E`) en dos grupos de huecos libres: 30 para fijos (`<$98`) y 40 para enemigos (`<$93`).

| Lista | Tipo / sub | Objeto (nivel 1) |
|---|---|---|
| fijos | `01` / 0, 1, 2 | lápidas (sprites `$172`, `$174`, `$176`) |
| fijos | `00` / 0-3 | tesoros ocultos / puntos (`$3B`...) |
| fijos | `02` / 0 | balsa móvil del agua (`$168`) |
| enemigos | `01` / 5 | cuervo (`$0C0`) |
| enemigos | `11` / 0 | planta carnívora (`$0D0`/`$0D8`) |
| enemigos | `05` / 1 | Red Arremer (`$190`...) |
| fijos | `01` / 3 | roca de la cueva (`$178`) |
| fijos | `03` / 0, 1 | plataformas móviles de las torres de hielo (`$160`) |
| fijos | `04` / 0-3 | objeto del pueblo (sin identificar) |
| fijos | `05` / 0-6 | burbujas de lava (`$0E4`) |
| enemigos | `01` / 2 | murciélago (`$0E0`) |
| enemigos | `01` / 3 | cuervo del pueblo |
| enemigos | `06` / 0 | demonio azul / Satán (`$280`) |
| enemigos | `09` / 0 | calavera de fuego (`$0A7`) |
| enemigos | `0A` / 0 | ogro / Big Man (`$1E0`) |
| enemigos | `0D` / 0 | Astaroth (`$2C0`) |
| enemigos | `0E` / 0 | enemigo del puente (sin identificar) |
| enemigos | `12` / 0 | columna de fuego (`$090`) |

Identificados atribuyendo cada sprite al objeto que lo dibuja (en `$F911` el registro X apunta al objeto: tipo en +5, subtipo en −14, X en −10, Y en −7).

Los zombis no están en las listas: los genera el código cerca de Arthur. Todas las listas ocupan `$4B1C-$4FCD`; además hay 1406 bytes libres (`$FF`) en el banco 2 `$5A82-$5FFF`, donde el editor reubica las listas cuando se añaden objetos.

### 3.5 Sumas de control
La tabla de banco 3 `$5FF0` (gg5 `$7FF0`) guarda 8 sumas de 16 bits: bancos 4, 3 (hasta `$5FEF`), 2, 1, 0 y ROM fija `$6000-$7FFF`, `$8000-$BFFF`, `$C000-$FFFF`.

## 4. Jugador (Arthur)

Estructura en **`$0500`** (objeto 0):

| Offset | Campo |
|---|---|
| `$06-$07` | X en el mundo (píxeles) |
| `$08` | flags (b5 observado al girar) |
| `$09-$0A` | Y en el mundo (hacia arriba), `$0B` = fracción |

Física medida a 60 Hz:
- Andar: **1,125 px/frame** (9 px cada 8 frames).
- Salto: velocidad inicial **4,25 px/frame**, gravedad **0,24 px/frame²**, altura ≈ 40 px, 34 frames en el aire. La dirección se fija al despegar.
- Con armadura recibe un golpe y queda desnudo; el segundo golpe mata.

## 5. Desensamblado
`disasm/gng_main.asm` (ROM fija) y `disasm/gng_bank3.asm` (código del banco 3), generados con trazado recursivo desde los vectores más un mapa de cobertura obtenido ejecutando atracción y partidas (14,7 KB de código identificado en la ROM fija). Incluye EQU para todo el hardware y la RAM identificada, y comentarios en las rutinas clave. Lo que queda como `FCB` son datos (tablas de animación, textos, paletas, posiciones de objetos...) o código no ejecutado en las pruebas (niveles 2-6, jefe...).

Herramientas para seguir investigando:
- `python tools/dl.py 8CA7 40 4` → listado rápido de una dirección con el banco indicado.
- `tools/gngmachine.py` → máquina completa (CPU, bancos, entradas, vídeo) con *hooks* por PC y por escritura, `render()` a PNG.
- `tools/play.py` → meter moneda, empezar y mantener controles.

## 6. Pendiente de documentar
- Rutinas de aparición de zombis (dónde y cuándo; no usan tabla).
- Programa de sonido (Z80): lista de códigos del latch.
- Rutinas de IA de cada enemigo y del jefe (Unicornio/cíclope).
