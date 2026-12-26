# Slap Fight a 2 jugadores — notas técnicas (26-12-2026)

## Ficha
- Set `slapfigh` (A77, 8606M), clon de `alcon`. Driver `toaplan/slapfght.cpp`. Z80 a 6 MHz, 57,27 Hz: 104.760 ciclos por fotograma. Sin cifrar.
- 0000-7FFF `a77_00.8p`; 8000-BFFF dos bancos de `a77_01.8n` (puerto 8/9; en juego está casi siempre el 0). Color en PROM.
- RAM C000-CFFF, ejecutable. C800-CFFF la comparte con el Z80 de sonido, que lee mandos y monedas (C807 P1, C808 P2, C80B START, C803 créditos, C806 perro guardián).
- Fondo D000/D800, textos F000/F800, sprites E000 (**512**; el original solo usa los 256 primeros). E802 scroll.
- MCU 68705 en E803: servidor de tablas con clave rodante (663E) y dueño del scroll X. Perder la sincronía es irreversible.
- `bootstrap.bin` (lo exige MAME) está dentro de `a77_13.6a`, en 785. Va en `roms`.
- La interrupción solo entra durante la espera de fotograma (0804): no guarda registros, y no hacen falta `di`/`ei`.

## Cómo funciona el original
- Planificador en 14C4: 21 huecos de 4 bytes en C005 (tipo|80, C002, C003, C004). El hueco en curso se copia a C001-C004.
- Tipo 0 puntos y firma (15DC), 1 scroll y mapa (1D5A), **2 jugador (2333)**, 3 mini-nave aliada secreta (35BE), 4 en adelante enemigos (37B9, tabla 3953), 14h flujo (0EF0).
- Jugador: C1BF escudo, C1C0-C4 posición (C1C1 = avance, C1C4 = lateral), C1C5 estado (80 vivo, bit 6 golpeado, bit 0 explota, bit 5 fin, 82/84 transformación), C1C6 tiempo, C1D7/DC/DD arma y alas. Alas C1F3 (3 x 16). Disparos C223 (20 x 16).
- C182-C193 bloque por jugador del modo alterno; pareja en C194. C189 vidas, C18F cursor, C190 armas ya cogidas, C192 puntos pendientes. **C18B área, C18E dificultad y C191 vuelta son de la fase.**
- C1A8: bits 0-5 del jugador (tipo de arma; 5 = las balas no le dan); **bits 6 y 7 de la fase** (scroll parado; nadie dispara).
- Enemigos C3C3 (16 x 32), estrellas C363 (6 x 16), balas C5C3 (32 x 8). Choques en la interrupción (68AA): fotogramas pares jugador, impares disparos.
- C17F flujo: 2 empezando, 4 jugando, **14h jugando con el récord superado**, bit 7 demo.
- **Vigila su propio código:** unos 40 bytes releídos por todas partes (lista `VIG` de `build.py`), cuatro sumas continuas y las de arranque.

## El hack (`fuente/hack/slap2p.asm`)
- **Contexto simétrico alterno:** el cargado está en las variables originales, el otro en `ALTP/ALTT/ALTS` y C194. Pasada, `SWAP`, pasada, y queda cargado el segundo: un cambio por fotograma. Los disparos solo se copian si alguno de los dos está vivo. Cada 64 fotogramas hay un cambio de más, para que ningún ritmo par vea siempre al mismo.
- **`LSW`, cambio ligero** (vidas, arma, puntos pendientes, C1A8, C1AC): cuando la estrella o el enemigo golpeado son del otro. `AUT` guarda el autor; lo apunta `HIT`.
- **`PTS`** (26-12): la rutina común de puntos (064A) suma a quien golpeó a IX. Hace falta porque varios enemigos (3CBC, 46B0, 4868) pagan fotogramas después del golpe, sin el cambio ligero puesto. **`HMIS`:** el misil teledirigido marca el golpe en 3022, fuera de los choques. `MARK` apunta el autor desde cualquier sitio.
- **`IRQC`:** los choques, una vez por jugador, con los punteros `PS`/`PW`.
- **`NEAR`:** quien apunta con 00B8 ve al más cercano.
- **Sprites de P2:** los mismos índices con otra base (`SPB` = E200). Balas a E300 para que queden encima. Paleta 1 -> 11.
- **Filas de estado:** misma rutina con C167 + 1 para P2 (`DROW`, `BROW`, `HROW`).
- `DIE`/`ACTS`: muerte (1 = uno, 2 = los dos). `SPAWN` reaparece, `JOINC` entra a mitad, `OUT` se queda fuera, `SGN` segunda firma, `ASTART` empieza tramo.
- Con un solo jugador (`M2` = 0) corre el código original.

## Memoria usada
- RAM: CA00-CAFF, CC00-CCA3 (las usa la presentación, no la partida), CCA4-CF79 código residente, CF7A-CF8F `AUT`, CFE8-CFFF variables. **No tocar CB00-CBFF** (tabla del logotipo, solo se calcula al arrancar).
- El residente se guarda en el hueco de la ROM de sonido (1C53-1FFF) y lo copia el Z80 de sonido al arrancar.
- ROM fija: modo de servicio y sumas continuas (15AE, 1A92-1CF9, 205E) y relevo del modo alterno (0E9B). Banco 0: B797-B8D2, textos del modo de servicio.

## Probado
- En el emulador propio, al 100 % de las comprobaciones: un jugador idéntico al original (RAM, vídeo y sprites) y P2 solo idéntico a P1, 7 semillas de 44.000 vueltas cada uno (3 más tras el cambio del 26-12); 60 comprobaciones de funciones (`fun.py`); robots a dos por las 40 áreas (`estres.py`).
- En MAME 0.264 (Linux): 9.000 fotogramas a dos al 99,9 % de velocidad, y todos los trucos desde su menú. Los `.bat`, con Wine y un MAME ficticio.
- Repaso del 26-12 (`repaso.py`): disparando solo uno, 3.616 bajas y ninguna al otro (antes, 116); pila a dos no más baja que en el original; entrar a mitad en 24 momentos; quedarse fuera con cada arma sin dejar sprites; firmas con empate, solo uno y ninguno.
- Probado por el usuario en su MAME, por encima, sobre la versión del 25-12. La del 26-12, sin rejugar.

## Límites
- Se pierden el modo de servicio, la prueba de pantalla y el modo alterno.
- El secreto de morir sin puntuar (arsenal completo y salto de área) solo funciona jugando uno solo.
- La mini-nave aliada no se maneja con el segundo mando en partidas a dos.
- Los puntos de los disparos de la mini-nave aliada se reparten entre los dos.
- Mientras un enemigo decide sin apuntar, mira a cada jugador en fotogramas alternos.
