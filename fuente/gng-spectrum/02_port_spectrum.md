# Port a ZX Spectrum 48K — nivel 1 (versión 0.1)

Ficheros listos para cargar: `zx/build/gng48.tap` (cargador BASIC + código) y `zx/build/gng48.sna` (snapshot 48K).

**Controles:** O izquierda · P derecha · Q subir escalera · A bajar / agacharse · ESPACIO saltar · M lanza.

## 1. Qué hay en esta versión
- El nivel 1 **completo** del arcade (3584 px: cementerio, colina con 3 escaleras, agua, bosque y la puerta del final) convertido automáticamente desde las ROMs.
- Arthur con la física medida en el arcade (andar, saltar con dirección fija, agacharse, subir/bajar escaleras, lanzar hasta 3 lanzas), armadura (primer golpe la pierde, segundo muere), esqueleto al morir, punto de control a mitad del nivel (entrada al bosque), muerte al caer al agua.
- Zombis que salen de la tierra cerca de Arthur dentro de las zonas definidas (como en el arcade), andan siguiendo el suelo y mueren de una lanza (+100 puntos).
- Rampas y escalones: Arthur sube y baja desniveles de hasta 5 px al andar (para niveles hechos con el editor).
- Lápidas sólidas (bloquean el paso y se puede subir encima).
- Marcador con puntos, tiempo (2:00) y vidas. *GAME OVER* y *STAGE CLEAR*.

## 2. Decisiones de recorte (para revisar)

| Elemento del arcade | En Spectrum v0.1 | Motivo / alternativa |
|---|---|---|
| Resolución 256×224 | 256×176 de juego + 16 px de marcador | Se recortan las líneas 0-63 del nivel (cielo y copas altas). El suelo y la colina caben enteros |
| Escala | 1:1 en horizontal | El arcade también mide 256 px de ancho: no hace falta escalar |
| Colores (8 por tile) | 2 por carácter 8×8 (ink/paper), conversión automática por tono | Grises → blanco, marrones → amarillo. Se puede retocar a mano en `build_zx_level.py` |
| Decorado (verjas, cruces, árboles, montañas) | Se conserva | Ocupa poco: 224 stiles de 16×16 en todo el nivel. Si hace falta memoria/velocidad se puede eliminar (ver §6) |
| Lápidas (sprites en el arcade) | Integradas en el fondo, alineadas a 16 px | Ahorra dibujar sprites; desplazamiento máximo de 8 px respecto al original |
| Scroll suave (1 px) | Scroll a saltos de 8 px (1 carácter) | Lo que hacían la mayoría de juegos de Spectrum; ver §5 |
| Sprites de 4 bpp | 1 bpp con máscara y contorno negro; color por atributo (Arthur blanco, zombis cian) | Choque de atributos clásico |
| Cuervos, plantas, Red Arremer, cerdos del bosque, jefe | **Pendiente** | Gráficos ya identificados (§ doc 01). Sólo hay zombis en el cementerio |
| Armas (antorcha, hacha, daga, escudo) | Sólo lanza | Gráficos localizados |
| Música / sonido YM2203 | Pitidos por el beeper | Una melodía de 48K con el beeper costaría CPU; en 128K se podría usar el AY |

## 3. Memoria (48K)

| Dirección | Contenido | Tamaño |
|---|---|---|
| `$6000-$71F6` | Código | 4,6 KB |
| `$720F-$AFBF` | Sprites (36 frames + 36 espejados, con máscara) | 15,6 KB |
| `$AFC0-$D01F` | Stiles: píxeles (224 × 32) + atributos + flags | 8,2 KB |
| `$D020-$D5A3` | Bloques (185 × 4) + mapa (112 × 6) | 1,4 KB |
| `$D5A4-$E497` | Variables y buffers (save-under 3,2 KB, tablas de filas) | 3,8 KB |
| hasta `$E497` | fin del programa | **33,9 KB** |
| `$EE00-$FBFF` | Tablas de desplazamiento de sprites (generadas al arrancar) | 3,5 KB |
| `$FC00-$FCFF` | Tabla de espejo de bits | 256 B |
| `$FD00-$FDFC` / `$FDFD` / `$FE00` | Pila / `JP isr` / tabla IM2 | |

Libres: unos 2,4 KB (`$E498-$EDFF`). Los sprites espejados (7,8 KB) se podrían quitar a cambio de invertir bits al dibujar (tabla en `$FC00`), si hace falta sitio para enemigos.

## 4. Formato de los datos (generados por las herramientas)
- `levelmap.bin`: por cada columna de bloques (32 px), 6 índices de bloque de arriba a abajo (112 columnas).
- `blocks.bin`: 4 índices de stile por bloque (TL, TR, BL, BR).
- `stpix.bin`: 32 bytes por stile (chars TL, TR, BL, BR × 8 líneas). `stattr.bin`: 4 atributos.
- `sflags.bin`: b0-4 altura de suelo (de la tabla del arcade), b5 escalera, b6 sólido (lápida).
- `sprites.bin`: por frame `yoff, alto, bytes_vacíos_izq, ancho_bytes` y luego pares (máscara, dato) por byte. Máscara 1 = píxel del sprite.

- `level_objs.asm`: `CHECK_X`, `GOAL_X` y la tabla `ZONES` de zonas de zombis.

Las lápidas se leen de la tabla de objetos de la ROM (o del proyecto del editor) y se integran en el fondo como sólidas.

El mapa del Spectrum **se reconstruye de una imagen** (deduplicando celdas de 16×16 y 32×32), así que cualquier cambio en el arcade (o con el editor) se traslada ejecutando `tools/build_zx_level.py`.

## 5. Motor y rendimiento (medido en el emulador)
- Lógica a 50 Hz fija (se ejecutan los pasos de lógica que hayan pasado desde el último dibujado; la física del arcade está multiplicada ×1,2 en velocidad para conservar los tiempos reales).
- **Scroll**: al cambiar la cámara 1 columna se desplaza la zona de juego con `LDI` desenrollado y se pinta sólo la columna nueva: **~128K T-states** (≈1,8 frames). Redibujado completo (sólo al empezar): ~350K T.
- **Sprites**: enmascarados, con tablas de desplazamiento (3,5 KB) y fondo guardado/restaurado ("save-under"). ~150 T por byte y línea. Arthur ≈ 20K T.
- Resultado: unos **25 dibujados por segundo** andando por el cementerio y ~14 durante el scroll.

### Mejoras posibles de velocidad
1. Scroll de 4 px en dos pasos con dos juegos de stiles (pre-desplazados) — más suave, +8 KB.
2. Sincronizar el desplazamiento con el haz (empezar justo tras `HALT`) para evitar el *tearing*.
3. Sprites a 2 px de resolución horizontal con 4 copias pre-desplazadas de Arthur (el más visible).
4. Quitar decorado no jugable (montañas, copas de los árboles) → celdas vacías que no hace falta copiar.
5. Versión 128K: doble buffer de pantalla (página 7) → sin parpadeo, y música por el AY.

## 6. Cómo se genera todo
```
cd Proyecto
python tools/build_all.py
```
Con un nivel hecho en el editor: `python tools/build_all.py --solo-zx --project mi_nivel.json`.

Lee las ROMs de `../gng.zip` (o de `GNG_ROMDIR`/`GNG_ZIP`) y regenera assets, desensamblado, datos del Spectrum, `.bin`, `.tap` y `.sna`. Requiere Python 3 con `numpy` y `Pillow`. El ensamblador Z80 (`tools/z80asm.py`) es propio y está validado contra el desensamblador en los 1600 opcodes documentados.

Pruebas automáticas en el emulador de Spectrum (`tools/run_zx.py`): arrancar, andar, saltar, subir/bajar las escaleras, morir en el agua, llegar a la puerta, y verificación píxel a píxel del fondo tras cada scroll contra la imagen de referencia.

## 7. Siguientes pasos propuestos
1. Enemigos del bosque y del cementerio que faltan: cuervos (se lanzan desde las lápidas/árboles), plantas que escupen, Red Arremer, cerdos, y el jefe.
2. Extraer de la ROM la tabla de objetos por nivel (posiciones de lápidas y enemigos) en lugar de medirla.
3. Armas recogibles y jarrones.
4. Pantalla de título y melodía.
5. Decidir los recortes de §2 (colores, decorado, velocidad del scroll).
