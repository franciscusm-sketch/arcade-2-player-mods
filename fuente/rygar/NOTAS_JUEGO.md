# Rygar a 2 jugadores — notas técnicas (24-12-2026)

## Ficha
- Set `rygar` (US set 1), driver `tecmo/tecmo.cpp`. Z80 a 6 MHz, 59,18 Hz: 101.376 ciclos por fotograma. Sonido en otro Z80 (sin tocar).
- 0000-BFFF fija (`5.5p` + `cpu_5m.bin`). F000-F7FF ventana de 2 KB sobre `cpu_5j.bin`: banco = (F808) >> 3.
- RAM C000-CFFF; textos D000/D400; fg D800; bg DC00; sprites E000 (8 bytes); paleta E800 (xBRG 444).
- F800.. mandos por nibbles. JOY2 lleva izquierda y derecha cambiadas. El arranque no exige sumas.
- Solo cambian `5.5p`, `cpu_5m.bin` y `cpu_5j.bin`.

## Cómo funciona el original
- Bucle 2851: estado (2875), jugador (3A67), escudo contra enemigos (06B1), cuerpo contra enemigos y objetos (4150), cuerda (3671), tiempo (4A3E), enemigos (6500) y espera del fotograma (0F67).
- (C030) apunta a la ficha: C09E P1, C18E P2. +0 estado (0 iniciada, 1 es P2, 5 tiempo agotado, 6 fin de ronda, 7 muerto), +2 vidas, +0A rechazos, +0B/0C tiempo, +11..14 puntos.
- (C032) apunta al cuerpo, siempre C0CE: +0 estado **del mundo** (1 y 3 tope izquierdo, 4 tope derecho, 6 y 7 cuerda, 2 final), +1..27 personal, +20 armas, +28..2F **del mundo**.
- C0FE y C12E: capas del mapa. C15E: generador de enemigos. C07E-C095: escudo. C458-C461: invencibilidad temporal.
- Enemigos: C6A6 (15 de 20h), C886 (4, van juntos), C586 (6 de 30h). Plataformas C906.
- El jugador va clavado en x=60h y se mueve el mapa. Muchos enemigos compensan el avance con 1,5 px fijos si C028 bit 1.
- 45D8: golpe mortal. 3CFA: foso. 4CE8: sala de premios. 24D6: continuar. 5CE5: firma. 2C1D: final.
- El azar sale del registro R.

## El hack (`fuente/hack/rygar2p.asm`)
- **Principal y sombra.** El principal está en C0CE; el otro, guardado en C1F0 (cuerpo 39 bytes, escudo 24, invencibilidad 10). `SWAP` los cambia. `MAINB`/`SHBK` dicen de quién es cada ficha.
- **SHST:** 0 fuera, 1 jugando, 2 cayendo muerto, 3 esperando. Si muere el principal con el otro en pie, `RELEVO` los intercambia.
- **Con uno solo** corre el bucle original (`ORIG`), salvo que esté descentrado: entonces cámara propia hasta volver a 60h.
- **DUAL:** paso del principal, cambio, paso de la sombra, cámara, enemigos que van a por la sombra, cambio, tiempo, resto de enemigos y generador. Solo dos cambios por vuelta.
- **CAMARA** (CAM1 decide, CAM2 arrastra): sigue a quien empuja pasado 60h; no deja a nadie fuera; a los 45 fotogramas de freno, reúne. Velocidad siempre 1,5 px: no cambiarla.
- **UNIT** (cuerdas): la sombra copia al principal 28h px más arriba; mandos sumados.
- **SCRIPT / JUNTA:** toda escena bloqueante pasa por 0F67; allí la sombra se dibuja copiando al principal. Al volver al juego se coloca a su lado.
- **Interrupción:** `INH` lee los dos mandos, `SCH` pinta los dos marcadores, `IRQS` copia los sprites preparados por `DBUPD` (DB1, DB2).
- Sprites de P2: E140-E15D, estela E0D0-E0DF, invencibilidad E1D0. Paleta 6 (en la ronda 27, la 15) y paleta 15 de textos.

## Memoria usada
- RAM: C490-C4A5, C1EF-C27D, C340-C362 y CB80-CF7F (código residente; era el fondo del otro jugador en turnos alternos).
- ROM fija: huecos FF y código del modo alterno (listas FREE y DEAD de `build.py`).
- Banco 0Bh: código poco frecuente que se ejecuta en F000-F7FF (`FAR`). C97F dice a la interrupción qué banco reponer. Desde ahí no se puede llamar a nada que cambie de banco.
- Banco 0Ch, 6000-62FF y 6464-6563: imagen del residente.

## Probado
- En el emulador propio: un jugador idéntico al original (20.000 fotogramas por tramo, 11 tramos); P2 solo idéntico a P1 (12.000 fotogramas, 10 rondas); 36 comprobaciones de funciones; robots a dos en las 27 rondas con varias semillas; jefe final y final completo.
- En MAME 0.264 (Linux): partida a dos, sonido y todos los trucos. No está probado en el MAME de Windows del usuario ni jugado por personas.
- El efecto 08 (muerte) corta la música: para una muerte suelta se usa el 11h.

## Pendiente
- Que lo juegue el usuario. Rondas 6 y 25: algún segundo al 80-90 %.
- Con los dos invencibles, la cuenta atrás comparte sitio.
