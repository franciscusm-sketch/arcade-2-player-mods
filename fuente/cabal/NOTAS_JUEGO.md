# Cabal a 3 jugadores: notas del juego y del hack

Estado (26-12-2026): jugable de principio a fin con 1, 2 o 3 jugadores. El usuario lo ha probado por encima: va bastante bien, puede quedar algún fallo. Sin paquete HBMAME. La ROM no ha cambiado desde el 23-12-2026.

## Cómo se usa
1. Una vez: `MAME\compilar_mame.bat`. Aplica los parches y crea `MAME\SRC\mamehacks.exe`, que sirve para Golden Axe y Cabal.
2. `jugar_cabal3p.bat`, o `probar_con_trucos.bat` (menú Tab, Cheat).

Teclas de P3 por defecto en MAME: I K J L, Ctrl derecho, Mayús derecha, Intro; 3 = START3; 7 = COIN3. Se cambian en Tab, Input.
- START1 = P1. START2 = P1 y P2 (2 créditos). START3 = P3 solo (1 crédito) o entra en cualquier momento, también durante el mapa.
- Los créditos son comunes.

## Cambios que también se ven sin P3
- Aviso de START o INSERT COIN de P3 arriba en el centro.
- Título: "PRESS 1P 2P 3P BUTTON". Paleta 4 de sprites (el juego no la usaba).

## Límites conocidos
- Dificultad con 3: la que el original usa con 2. Más enemigos o barra más larga están en las tablas de 2136, 3170 y 1B44.
- P3 firma el récord después de P1 y P2, en el panel "PLAYER 1", con su mando y el rótulo "PLAYER 3".
- COIN3 no hace sonido (no pasa por el Z80).
- Izquierda y derecha a la vez cuelgan el juego, igual que el original. MAME lo filtra si no se activa `joystick_contradictory`.
- En MAME normal, dentro del set `cabal`, la ROM funciona con P1 y P2; P3 necesita el puerto nuevo.

## Máquina
68000 a 10 MHz + Z80 (sonido y monedas), IRQ1 en VBLANK. **Toda la lógica corre en la IRQ** ($50A); el bucle principal solo suma $4003E (azar).
Mapa: ROM 0-3FFFF; RAM 40000-4FFFF; sprites 43800-43FFF; texto 60000; fondo 80000; DIP A0000; mandos A0008; botones A0010; **P3 A000C (nuevo)**; paleta E0000; sonido E8000.
Puerto P3, activo bajo: 0 arriba, 1 abajo, 2 izquierda, 3 derecha, 4-6 botones, 7 START3, 8 COIN3, 9-15 a 1 (si leen 0, no hay puerto).

## RAM
| Qué | P1 | P2 | P3 |
|---|---|---|---|
| Cuerpo ($34 bytes) | 40086 | 400BA | 44100 |
| Mira | 400EE | 40122 | 44134 |
| 3 disparos | 40156 | 401F2 | 44168 |
| 3 granadas | 4028E | 4032A | 44204 |
| Muerto / inmune | 41656 / 41658 | 41657 / 41659 | 442A1 / 442A2 |
| Vidas / granadas | 4005E / 40052 | 4005F / 40053 | 442A3 / 442A4 |
| Puntos / próxima vida | 40054 / 40060 | 40058 / 40064 | 442A8 / 442AC |
| Fase alcanzada | 421D2 | 421D4 | 442B8 |

P3 activo: 442A0. RAM del hack: 44100-442DF. El juego no usa nada de 44000 en adelante.
- 40042: bit 0 P1, bit 1 P2, bit 2 dos o más jugadores, bit 7 en partida.
- 40040 fase (0-13h; FFFF antes de la primera). 40049 paso de fin de fase. 4003A puntero de estado. 40028 créditos (BCD). 4004C cuenta de CONTINUE.
- Otros objetos: premios 403C6 (4), balas enemigas 40496 (20), escenario 408A6 (6), enemigos 409DE (60). Lista de dibujo 4203C.
- Objeto: +0 estado (bit7 activo, bit6 golpeado, bit5 intocable, bits 0-1 autor), +2 X, +6 Y, +1A color, +1C dibujo, +20 animación, +22 tipo, +26 vida, +30 puntos.

## Estados (4003A)
4068 título/demo · 1108 inicio · 1F74 mapa y carga · 1122 juego · 35F8/36DC fase superada · 46CC final · 4FDE game over · 497A/4AC6 récord.

## Cómo está hecho
- **Las rutinas de P2 se clonan solas**: `build.py` copia 5DA8-6A39 y 6D52-704D a la ROM libre y cambia las direcciones de P2 por las de P3 (`refs_p2.txt`).
- **27 ganchos** en `build.py`, tabla `H`; cada uno comprueba los bytes originales. Código en `cabal3p.s`.
- Autor del golpe: 1 = P1, 2 = P2, 3 = P3. El original solo tenía tabla para 1 y 2.
- Enemigos: todos eligen objetivo en 8128, así que basta un gancho.
- Colores de P3: cuerpo paleta 4 (amarillo), mira paleta 12.
- ROM libre: 2D770-3FFEF. Usado 2D800-2FFA0. No tocar 3FFF0 (lo lee la demo).

## Montar
`python build.py ..\cabal.zip ..\roms\cabal3p.zip --bin cabal3p_nuevo.bin` (sin ensamblador). Si cambias `cabal3p.s` hace falta GNU as para m68k (`m68k-linux-gnu-as`) y quitar `--bin`.
Después, `analisis/publicar_crc.py` pone los CRC nuevos en `MAME\parches\cabal3p.py`.

## Probado (MAME 0.289 compilado en Linux, con robots)
- Regresión contra la ROM original a 1 y 2 jugadores, RAM, sprites y texto idénticos; a 2, las 20 fases, final y récords.
- P1+P2+P3 y P3 solo: las 20 fases y el final, 100 % de velocidad. P1+P3: 6 fases.
- Relevos, CONTINUE con START3, firma de los tres.
- En las pruebas largas las fases normales se acortan (40049=1); los jefes se matan de verdad.
- **En el PC del usuario (24-12-2026):** `mamehacks.exe` compilado con `compilar_mame.bat`; Cabal abierto con él desde el lanzador; los 12 trucos cargan.
- **Sin comprobar:** partida larga con tres personas, y cada truco uno a uno.
