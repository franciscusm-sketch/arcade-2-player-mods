# Rolling Thunder (rthunder, rev 3) - notas técnicas

## Ficha
- Namco System 86 (`namco/namcos86.cpp`). CPU1 y CPU2: 6809 a 1,536 MHz (25.600 ciclos por fotograma cada una). MCU HD63701 (CUS60): mandos, monedas, sonido.
- **Lógica a 60 Hz dentro de la IRQ de VBLANK de las dos CPU**, que se esperan con semáforos: CPU1 escribe `<06`, CPU2 escribe `<07`. El bucle principal de cada una solo carga columnas del fondo, objetos y enemigos.
- Memoria compartida: `$4000-$5FFF` en la CPU1 = `$0000-$1FFF` en la CPU2. Página directa: `$56xx` en la CPU1, `$16xx` en la CPU2 (la misma).
- Pilas: CPU1 `$5700-$57FF`; CPU2 `$0300-$03FF` (esa zona solo la ve la CPU2).
- ROM libre original: CPU1 `$F3EB-$FFEE` (3 KB); CPU2 `$ED53-$FFEE` (4,7 KB); además, unos 90 KB en bancos `$0F, $16-$1F` de la CPU1, sin usar.
- Paletas en PROM. La de un sprite sale del campo 4 de su ficha: cambiar el color de un personaje es cambiar un byte.
- Modo original: 2 jugadores alternos. Vidas ("MAN") y continuar.

## Fichas de 32 bytes (X apunta a la base + 16)
P1 `$4410`; enemigos `$4430-$48F0`; **P2 usa la última, `$48F0`**. Campos: -16 puerta/objeto · -14 gravedad · -10 vx · -8 vy · -6 x · -4 y · -2 dibujo ·
0 tipo (bit 7 = fuera de pantalla, FF = libre) · 1 estado · 2,3 parámetros · 4 paleta · 5 plano/piso · 6 golpes · 7 estado pedido · 8 contador · 9 paso · 10 duración ·
11 caja de golpe (bit 7 = intocable) · 12,13 marcas · 15 **libre: bit 0 = quién le dio el último, bit 1 = a quién mira** (hack).
Balas y objetos: `$4900` (16 bytes; el 8 guarda el dueño). Fuego: `$4C00`. Decorado y puertas: `$5000`.
Tipos < $20 los mueve la CPU2 (`$B278`); de $20 a $2F, la CPU1 (`$B618`).
Estados del jugador: 00 parado, 04 andar, 10 agachado, 18/1C disparar, 20/24 saltar, 28/2C caer entre pisos, 34 caer, 4C-54 escaleras, 58/5C y A8/AC puerta, 60-6C morir, 78 golpe, 9C salir.

## Variables (página directa)
`02` modo (2-4 demo, 5 START, 6 partida) · `04/05` subestado de cada CPU (0 preparar, 1 cargar vida, 2 elegir área, 7 READY, **8 jugar**, 9 muerte, A game over, B área superada, C final) ·
`0A-0D` mando · `11` tiempo BCD · `14/15` daño pendiente · `80/82` cámara · `88/8A` desplazamiento del fotograma · `91` salida · `1F` jefe final ·
`C0` hombres · `C1` energía · `C2/C4` historia y área · `CA` balas · `CC/CE` ametralladora · `CF` mitad de área · `D0` vidas extra. P2 guarda sus hombres en `$54A0`, y sus puntos en `$5458`.
Las del hack están en `fuente/comun.inc`.

## Cómo está hecho
- **La rutina del jugador (`$989D`, CPU2) es relativa a X:** se llama dos veces. Antes de la de P2 se intercambian mando, daño, energía, balas, arma y fracciones de cámara (`SWAP`). La CPU1 está parada esperando en ese momento.
- **Todo lo que mira a P1 con dirección fija está clonado al montar** (`;@CLON` en el fuente): el montador desensambla la rutina original y cambia ficha, daño y energía.
- **Enemigos:** cada uno mira al más cercano con histéresis (`NEAR1`, `NEAR2`) y choca con los dos.
- **Cámara:** se mira en las cuatro rutinas que dicen si el fondo puede avanzar (`CKR`, `CKL`, `CKU`): si dejaría fuera al otro, contestan "tope de mapa" y el jugador anda por la pantalla. Hacia abajo nunca se bloquea.
- **Rezagado:** 0,7 s frenando la cámara, o 0,8 s fuera de pantalla: se reúne con el otro.
- **Crédito a mitad:** el MCU ya tiene una compra en partida que el juego no usa (`$419A`, `$419B`). Vale 3 créditos por defecto; 9 bytes en `rt3_4.6b` la ponen a 1.
- **Sin escalón de velocidad:** ver `ACK1` y `EN2`. Solo a dos.
- Sumas de arranque de las dos CPU y del MCU, compensadas en un byte libre.

## Trampas (fallos que ya pasaron)
- `JSR $97D0` devuelve Z y quien llama lo mira. Lo encontró la regresión a un jugador.
- No reconocer la IRQ al salir si no se reconoció al entrar en **esa** interrupción: una CPU se adelantaba un fotograma a la otra. Lo encontró la prueba de P2 solo.
- Dos en la misma puerta cruzaban la munición: entra uno cada vez.
- En los trucos, la CPU se llama `cpu1`, no `maincpu`, y `=0B` se lee como binario: hay que poner `0x0b`.

- **Fallo dormido del original (`CREAR`):** el bucle principal crea a los enemigos por pasos; si la interrupción entraba a mitad, los borraba y la cuenta quedaba mal: CPU1 colgada en `$B66C` y reinicio por perro guardián. Ahora se crean con las interrupciones cerradas, también a uno.
- Con las 39 fichas llenas, un enemigo cogía la de P2 mientras esperaba para volver: CPU2 colgada en `$8220` (`LIM`).

## Probado (en MAME 0.264)
- Un jugador contra el original, igualando el contador de fotogramas del juego (`<0E/<0F`, que usa como azar y depende de lo que tarde la carga): idéntico, salvo 1-3 vueltas de 4.000 en que un enemigo o una columna se carga un fotograma antes.
- P2 solo contra P1 original en las 10 áreas: idéntico (jugador, cámara, enemigos, balas, puntos, muertes). Alguna semilla acaba con una diferencia tardía, del momento en que se carga un enemigo.
- Funciones (`fun.lua`, 19 comprobaciones y 8 más por cada forma de continuar): entrar a mitad, crédito, morir, volver, caer los dos, firmas, continuar con cada START.
- Dos robots por las 10 áreas; jefe final, final y vuelta al título, 4 veces. Demo idéntica a la original.
- 36 partidas largas a dos (16.000 vueltas cada una) sin cuelgues ni reinicios.
- Fotogramas perdidos a dos: 0-1 %; en lo más cargado del área 6, 5-7 % (con un jugador y el código original, 19 %).

## Límites y pendiente
- Sin jugar por una persona, ni probado en el MAME del usuario (0.287).
- Ningún robot ha llegado a la salida de las áreas 4, 7 y 8 (con un jugador tampoco); la 2 y la 10, solo empezando a mitad. La salida es la misma rutina en todas.
- La cara de P2 sale oscura: es la mejor paleta que hay en la PROM (la 18). Con una PROM propia se podría elegir.
