# Editor de niveles (v2) y ROMs homebrew

`editor/gng_editor.html` — se abre con Chrome, Edge o Firefox. No contiene datos del juego: lee **tu** `gng.zip` (set gngb) y todo se procesa en el navegador.

## Idea general
El editor trabaja sobre **el mundo completo del arcade** (32 × 11 chunks = 512 × 176 casillas de 16×16 px) con un **selector de nivel** arriba (o `RePág` / `AvPág`): cada nivel se muestra con su paleta, enmarcado, y lo que no es del nivel aparece oscurecido y no se puede pintar. Hay **tres capas independientes**:

| Capa | Qué guarda |
|---|---|
| 1 · Gráficos | tile (código 0-1023), grupo de color, volteos y prioridad de cada casilla |
| 2 · Colisión | por casilla: altura de suelo (1-16 px), escalera (lado izq./der.), pared |
| 3 · Objetos | los de cada nivel: lápidas, rocas, tesoros, balsa, plataformas móviles, burbujas de lava, cuervos, murciélagos, plantas, ogros, calaveras de fuego, columnas de fuego, Red Arremer, demonio azul, Astaroth… más el **inicio** y el **punto de control** de cada nivel, y para el Spectrum zonas de zombis y meta |

Al exportar, el editor **recompila** todo al formato del arcade (chunks, bloques, tablas de colisión, listas de objetos) o lo guarda para el Spectrum. Ya no hace falta pensar en chunks ni bloques.

## Herramientas (barra izquierda)

| Tecla | Herramienta | Uso |
|---|---|---|
| V | Seleccionar | Arrastra para marcar una zona; arrastra dentro de ella para moverla. Con zona marcada: Ctrl+C / Ctrl+X / Supr y el panel de la derecha (color, voltear, poner/quitar colisión, rellenar, usar como sello) |
| B | Lápiz | Pinta el tile o el sello. Arrastra para trazos continuos. Botón derecho borra |
| R | Rectángulo | Rellena la zona (con el sello repetido si es de varios tiles) |
| F | Bote | Rellena las casillas contiguas iguales |
| L | Línea de suelo | En la capa de colisión: dibuja a mano alzada la superficie por la que se camina. Cada columna de 16 px recibe un suelo a la altura exacta de tu trazo → rampas, cuestas, plataformas. Mayús = recta. Botón derecho = borra los suelos que toca |
| I | Cuentagotas | Clic: coge tile+color (o colisión). Arrastrar: coge la zona como **sello** de varios tiles con su colisión |
| E | Goma | Borra (tile vacío / sin colisión / objeto) |
| O | Objetos | Clic en vacío coloca el tipo elegido; arrastrar mueve (se apoya solo en el suelo); Supr o botón derecho borra; las zonas de zombis se estiran desde su borde derecho |
| Espacio / botón central | Mano | Desplazar la vista |

Más atajos: `1 2 3` cambian de capa · `X` / `Y` voltean el pincel o la selección · `[` `]` grupo de color · `Ctrl+V` pegar (el contenido sigue al ratón; cada clic suelta una copia; Esc termina) · `Ctrl+A` seleccionar todo · `Ctrl+Z` / `Ctrl+Y` deshacer/rehacer · `H` mostrar colisiones · rueda = desplazar, Ctrl+rueda = zoom · `?` ayuda. Abajo hay un minimapa: clic o arrastrar para saltar.

### Operaciones en bloque
- **Selección + panel**: cambiar el grupo de color de toda la zona, voltearla, poner la colisión del pincel en todas las casillas, quitarlas, "colisión según el arcade", "suelo arriba del todo", rellenar con el pincel.
- **Reemplazar en todo el nivel**: cambia todas las casillas con un tile por el tile del pincel.
- **Recalcular colisiones desde los tiles**: vuelve a las colisiones originales del arcade.
- **Sellos**: con el cuentagotas arrastrando, o "Usar como sello" en una selección; en la paleta de tiles también se pueden arrastrar varios.

## Generar un nivel aleatorio (🎲 Generar)
Para los niveles horizontales (1 a 4). Hay dos modos.

### Nivel nuevo (por defecto)
Hace un nivel distinto de verdad: alrededor de dos tercios de las columnas resultantes no existen en ningún sitio del original. Funciona en tres pasos:

1. **Relieve inventado.** Se decide columna a columna (32 px) en qué fila de bloques va el suelo, dónde hay fosos, plataformas en el aire, plataformas altas con escalera y escalones. Los deslizadores **Relieve**, **Fosos** y **Plataformas** regulan cuánto de cada cosa.
2. **Relleno con Wave Function Collapse** sobre la rejilla de bloques 2×2 del tramo (n columnas × 8 filas). Un bloque puede ir junto a otro si cada pareja de tiles de la costura aparece junta en el original, o si los píxeles a los dos lados de la costura son casi del mismo color (máximo 2 de 16 distintos). Cada bloque sólo va en las filas donde aparece en el original, y en la fila de arriba/abajo de la franja sólo los que allí tienen un borde libre (así no quedan torres o árboles cortados). El relieve limita qué bloques valen en cada casilla:
   - suelo en la fila pedida;
   - nada sólido por encima, salvo plataformas;
   - escaleras sólo donde se piden.
3. **Comprobación de recorrido.** El tramo se acepta sólo si se puede atravesar de punta a punta: subidas que se pueden saltar y huecos de como mucho N bloques. En los bordes del tramo se admite lo mismo que en el original; por ejemplo, el lago de lava del nivel 4.

Si no sale a la primera, se simplifica el relieve y se ensanchan los bordes libres, hasta 40 intentos por tramo. En las pruebas (20 semillas × 4 niveles × 4 configuraciones) salió siempre, en 0,1-0,5 s (unos 1,5 s el nivel 2, que tiene más bloques).

**Estilo:** "Mezclar con…" añade los bloques de otro nivel que use la misma paleta, sin que cambie ningún color. Así se combinan el cementerio con las torres y el pueblo (niveles 1 y 2) o las dos cuevas (niveles 3 y 4).

**Regenerar también torres y edificios:** los chunks que continúan en otra fila del mundo se rehacen obligando a que su fila de bloques superior case con lo que hay encima. Si es imposible (las fachadas del pueblo ocupan dos filas), se vacía la parte de arriba (cielo) y se genera abajo un edificio completo. Si tampoco sale, ese chunk se conserva.

Siempre se conservan el chunk de inicio, el final (salida o jefe) y el del punto de control. Los objetos se recolocan como en el modo anterior. Las balsas y plataformas móviles se quitan de los tramos nuevos. Las burbujas de lava van sobre los fosos.

### Remezcla del original
El generador anterior. Recompone la fila con columnas enteras de 32 px del nivel, unidas sólo por costuras que existen en el original. Cambia el orden, pero no inventa formas nuevas. Admite el ajuste **orden original**: con 0 se mezcla todo; con un valor alto se respeta, por ejemplo, que el cementerio va antes que el bosque.

### Opciones comunes
- **Semilla:** la misma semilla da el mismo nivel.
- **Huecos máximos.**
- **Recolocar enemigos y objetos**, con una **densidad** (100 % = como el original): cada tipo vuelve a ponerse sobre los suelos nuevos, a la misma altura relativa que tenía.

`Otra vez` deshace y prueba otra semilla. Ctrl+Z deshace la generación. Todo se puede retocar después a mano. A veces queda alguna pieza suelta (un trozo de tejado en el aire) por la regla de bordes parecidos; se borra con el lápiz.

Comprobado: niveles 1-4 generados (también mezclando estilos), recompilados a ROM desde el navegador y jugados en el emulador del arcade. También se exportaron los cuatro al Spectrum y arrancan.

## Archivo
- **Cargar ROM (gng.zip)** — también se puede arrastrar el zip a la ventana.
- **Guardar / Abrir proyecto (.json)** — además se guarda solo en el navegador.
- **Volver al nivel original de la ROM**.
- **Exportar ROM arcade homebrew (.zip)** — copia de tu romset con `gg4.bin`, `gg5.bin` y los gráficos de tiles modificados. Muestra un resumen (variantes de tiles creadas, bloques por tabla, objetos) y avisa si algo no cabe.
- **Exportar para Spectrum (.json)** — exporta el nivel que estás viendo; luego, en la carpeta `Proyecto`: `python tools/build_all.py --solo-zx --project gng_nivelN_zx.json`. El Spectrum usa la franja horizontal del nivel (la fila de chunks donde empieza, tramo contiguo).
- **Exportar imagen del nivel (.png)**.

## Cómo se recompila para el arcade
1. **Colisiones → códigos de tile.** En el arcade la colisión va ligada al código del tile (tabla de suelos `gg4 $02C0`, de paredes `$03C0`; escalera = código `$40-$7D`, par/impar = izq./der.). Si una casilla pide una colisión distinta de la de su tile, se crea una **variante**: un código libre al que se copia el dibujo y se le da esa colisión. Hay ~52 códigos libres normales y 10 de escalera.
2. **Bloques.** Las casillas se agrupan en bloques de 2×2 y se reparten entre las 4 tablas de bloques del banco 1 sin tocar los que usan otros niveles (cada chunk puede usar una tabla distinta: capacidad total ≈ 360 bloques).
3. **Chunks.** Se deduplican (máximo 128 distintos en todo el mundo; el original usa 104) y se actualizan las celdas "alias" (vecinas que repiten un chunk de nivel).
4. **Objetos.** Las 14 listas (2 por nivel) se reescriben en `$4B1C-$4FCD` y, si no caben, en la zona libre del banco 2 (`$5A82`). Límites del arcade: 30 objetos fijos y ~30 enemigos por nivel.
5. **Inicio y punto de control** de cada nivel en la tabla de la ROM fija (`$6CED` / `$6D09`).
6. **Sumas de control** de los bancos 0-4 y de la ROM fija (por eso el zip incluye también `gg3.bin` y `gg4.bin`).

Verificado: recompilar sin cambios reproduce los 7 niveles, las 14 listas de objetos y la tabla de inicios byte a byte; con niveles generados la ROM arranca los 7 niveles en el emulador.

Verificado en el emulador del arcade: recompilar sin cambios da un nivel idéntico; con una rampa, una lápida nueva y un cuervo movido, la ROM arranca, la lápida bloquea a Arthur, el cuervo aparece donde se puso y Arthur aterriza sobre la rampa.

## Diferencias entre arcade y Spectrum
- **Rampas**: en el Spectrum Arthur sube y baja andando escalones de hasta 5 px por columna. El motor original del arcade no tiene cuestas: los suelos se atraviesan desde abajo y Arthur sólo sube unos pocos píxeles al andar, así que en el arcade una rampa se usa saltando a ella o para bajar.
- **Objetos**: el port de Spectrum usa lápidas, zonas de zombis, inicio, punto de control y meta. El resto de enemigos y objetos se guardan pero de momento sólo funcionan en el arcade.
- **Niveles 2-7 en Spectrum**: los niveles 2, 3 y 4 se pueden exportar (su franja horizontal) y se ven y se recorren, pero son experimentales: sin plataformas móviles, sin sus enemigos y con colores convertidos automáticamente. Los niveles 5-7 son verticales y el motor del port sólo hace scroll horizontal.
- **Franja visible**: el Spectrum sólo muestra y = 64-239 (botón *Zona Spectrum*).

## Probar la ROM
- **MAME**: renombra el zip a `gngb.zip` (en una carpeta de roms aparte) y ejecuta `mame gngb`. Avisará de CRC incorrecto pero arranca.
- **Herramientas del proyecto**: descomprime el zip en una carpeta y usa `GNG_ROMDIR=carpeta` con `tools/play.py`, `tools/gngmachine.py` o `tools/build_all.py`.

## Limitaciones
- Sólo se pueden pintar las celdas que pertenecen a algún nivel; ampliar un nivel a celdas vacías del mundo necesitaría cambiar la lógica de cámara del juego.
- Dos tipos de objeto siguen sin identificar (`04` del pueblo y `0E` del puente): se muestran con su código y se pueden mover, copiar y borrar.
- El generador no hace niveles verticales (5-7) y conserva los chunks de inicio, final y punto de control.
- El mapa del Spectrum recorta la franja superior de la fila del nivel (y < 64): lo que se dibuje ahí no se verá en el port.
