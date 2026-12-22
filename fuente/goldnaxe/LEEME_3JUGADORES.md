# Hack de 3 jugadores para Golden Axe: cómo se usa

## Una sola vez
1. Instala MSYS2 desde https://www.msys2.org/ en `C:\msys64`.
2. Ejecuta `D:\CLAUDE\MAME\instalar_herramientas.bat`. Instala el compilador, Python con numpy y Pillow, y el ensamblador vasm.
3. Ejecuta `D:\CLAUDE\MAME\compilar_mame.bat`. Añade al driver las entradas del jugador 3 y compila `D:\CLAUDE\MAME\SRC\goldnaxe.exe`. La primera vez tarda entre 30 y 90 minutos.

## Cada vez que cambie el hack
1. `trabajo\hack3j\ensamblar.bat`: hack3j.s → `trabajo\programa_modificado.bin`
2. `emulador\probar_hack.bat`: pruebas automáticas en el emulador mínimo
3. `trabajo\probar_en_mame.bat`: juego real en MAME (con `debug` abre el depurador)

## Estado
- **Fase 1 (hecha):** el mando de P3 se lee del puerto $C41005 y se guarda en un bloque de control propio en $F900, con histórico, detección de carrera (doble toque) y combinación salto+ataque. Con P3 sin usar, el juego se comporta exactamente igual que el original (prueba de regresión).
- **Fase 2 (hecha):** COIN3 suma créditos (el bit 7 de SERVICE ya no reinicia el juego). Si hay créditos, parpadea "PUSH 3P START" abajo en el centro, y con START3 el jugador 3 entra: gasta el crédito, recibe sus vidas y queda activo (estado en $F980). **Todavía no aparece su personaje en pantalla.**
- **Fase 3 (hecha):** el personaje de P3 aparece en pantalla (slot de objetos $C800, que el juego original no usa) y se controla con el mando de P3. Coge un personaje que no lleve P1. Tiene muerte con pérdida de vida y reaparición, "CONTINUE? n" con cuenta atrás y START3, reaparece al empezar cada fase, y la partida no acaba mientras P3 siga jugando.
- **Fase 4 (hecha):** marcador para 3 jugadores. Abajo hay tres zonas iguales de 13 columnas (P1, P2 y P3), cada una con barra de vida (5 bloques de 2 columnas en vez de 3), vidas y retrato. Los textos PUSH START, INSERT COIN, CONTINUE y SELECT PLAYER de cada jugador van en su zona. Arriba, la caja de MAGIA de P3 va a la derecha de la de P2.
- **Fase 5 (hecha):** nadie repite personaje. Al entrar a mitad de partida (P1, P2 o P3), el carrusel de SELECT PLAYER solo ofrece los personajes libres. Si solo queda uno, se asigna directamente y el jugador entra sin carrusel. P3 tiene su propio carrusel en su zona.
- **Fase 6 (hecha):** los enemigos tienen en cuenta a P3. Lo persiguen, ocupan sus huecos de ataque, le pegan y lo pueden matar; P3 también puede golpear a P1/P2 y al revés (fuego amigo, como en el original). P3 conserva su energía entre fases. El personaje de P3 pasa al hueco de objetos $CC00 para que el juego no lo cuente como enemigo. Las 38 rutinas de enemigos que eligen a quién atacar se parchean automáticamente (`generar_enemigos.py`).
- **Correcciones tras la primera prueba en MAME (hechas):** el retrato de P3 tiene su propia paleta (antes usaba la de P1); P3 recoge pociones y comida; la cámara sigue a los tres jugadores (media de los que juegan); P3 puede saltar el mapa con un botón; marcador reordenado como vidas + retrato + barra en cada zona.
- **Selección inicial con 3 jugadores (hecha):** START3 empieza partida desde el título (P3 solo) o se une durante el SELECT PLAYER. Los carruseles quedan P1 a la izquierda, P3 en el centro y P2 a la derecha; nadie puede repetir personaje y, si se acaba el tiempo, a cada uno se le asigna uno distinto.
- **Pantalla final (hecha):** los enemigos que derriba P3 cuentan para P3 (antes se los apuntaba P2). En la tabla CLASS, el personaje de P3 sale a la derecha de P2 con su espada en la fila de su clase, y encima se muestra "3P" con su fuerza (y GREAT!/WONDERFUL!/PERFECT! si llega). Su partida también cuenta en la estadística de la tabla, igual que al continuar.
- **Fuego del dragón con P3 y presentación (hecho):** P3 pasa a los slots 36-37 de la tabla de objetos y su fuego de montura a 38-39 (igual que P1 y P2 usan +$100). Antes el fuego de P3 caía en un hueco que el juego daba a los enemigos y, con muchos en pantalla, no salía. Mientras P3 está en la partida, el juego no reparte enemigos en 36-39. En la presentación con Alex, P3 entra corriendo con los demás.
- **Pendiente:** P3 no entra en la tabla de récords del final del juego (introducir nombre). Por revisar jugando: jefes y final del juego con P3.
- **Siguiente:** probar en MAME la selección inicial y la pantalla final.
