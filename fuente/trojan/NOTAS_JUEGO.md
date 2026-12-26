# Trojan (Capcom, 1986) a 2 jugadores simultáneos: notas

Set `trojan` (US set 1). MAME sin modificar. Cambian `tb_04.10n`, `tb_06.13n` y `tb_05.12n`. En `roms/trojan` van además `t4.10n` y `t6.13n`:
son copias de las dos primeras con el nombre que usaba MAME 0.264.

## Máquina
- Z80 a 3 MHz **sin cifrar**; la RAM puede ejecutar código. 54.144 ciclos por fotograma (6 MHz / 384 / 282 = 55,4 Hz) en MAME 0.289; **en 0.264, 60 Hz y 50.000**.
- NMI en la línea 248 (bit 3 de F80E); toda la lógica va dentro. El bucle principal (0491) solo consume tareas (`A000`).
- ROM fija 0000-7FFF; bancos en 8000-BFFF, bits 1-2 de F80E (copia en `C03B`): 0 y 1 = `tb_06`, 2 y 3 = `tb_05`.
  0 código, textos y marcador; 1 tablas de enemigos; 2 mapas; 3 muñeco, colisión con el mapa y récords.
- Sprites `DE00-DF7F` (96): efectos DE00, proyectiles DE0C, jugador DE24 (10), enemigos DE4C (4 x 10), objetos DEEC en adelante, escudo que vuela DF68 (6).
- Paleta en RAM (sprites F280/F680), escrita una vez al arrancar.

## Direcciones
- Estado `C000/C001`: 3/1 elegir zona, 3/3 READY, 3/4 jugando, 3/5 fin de partida, 3/6-7 récord. `C002` contador, `C019` turno, `C01A` a dos, `C030` créditos.
- Mandos: `C003` START/monedas, `C004` P1, `C005` P2; historial de cada botón en `C008-C00D`.
- Jugador `C500`: +0 estado (FF vivo, 0 nada), +3 x, +6 y, +8/+10 velocidad, +14 salto, +19 sentido y paleta, +24 postura, +25 suelo, +32 escudo en vuelo, +45/46 bloqueado.
- `C078` golpes (8 = muerto), `C0BC-C0C4` cajas (escudo, espada, cuerpo), `C0D1` FF = sin armas, `C0FD` piso, `C0C8` golpes al jefe, `C0ED` hay jefe, `C0C5` zona cerrada, `C0E4` fase acabada.
- `CDA0` vidas, `CDA7/8` vida extra, `CDAC` fase (0-11), `CDB3` vuelta. Puntos `CE91` (P1), `CE94` (P2), récord `CE97`.
- Cámara: `C067` avance pedido (8.8), `C070/C072` píxeles movidos, `C180/C181` x, `C185/C186` y, `C19C` fase vertical.
- Enemigos `C600` (4 x 64; +26 tipo, +24 sentido, +21 estado); proyectiles `C280` (6 x 32); objetos `C730` (10 x 48) y `CB00` (15 x 32); jefe `CCE0`.
- Rutinas: 0DA4 jugando, 2185 jugador, 2B30 enemigos, 1DB2 y 6D18 objetos, 12A4 colisiones (4 fases, una por fotograma), 69B4 cámara, 28BF mapa, 2729 dibujo, 3ACE crear enemigos, 0048 encolar tarea, 7C27/7CAB fin de fase.

## El hack (`fuente/hack/trojan2p.asm`)
- 43 parches. El código se ejecuta en RAM: `D800-DCFF` (ganchos, copiado al arrancar), `D140-D77B` y `CEA0-CF57` (motor, copiado al empezar partida: la demo pisa D000-D7FF).
  Lo que se usa poco va en huecos del banco 0. Las imágenes del motor, en huecos del banco 3. Quedan 105 bytes de ROM y 102 + 13 de RAM.
- **Contexto simétrico:** el jugador cargado (`CUR`) está en sus direcciones de siempre; el otro, en `SH0`/`SH1` (60 bytes). Dos cambios por fotograma: jugador A, jugador B, pasada de B, pasada de A.
- **Pasada:** cada enemigo la recibe solo en la de su objetivo (byte +63; al morir guarda quién lo mató). Las colisiones, en las dos. Los objetos, enteros en una.
- **Puntos:** bit 7 del parámetro de la tarea 5.
- **Cámara:** el jugador siempre se mueve y luego se restan los píxeles de la cámara a los dos. Si va uno solo, el camino del original.
- **Sprites de P2:** en el hueco de un enemigo libre; si no hay, búfer `PB` y copia a sprites ocultos. Paleta 7, o la 3 en las fases 11 y 12.
- **Pantalla de continuar a dos** (`CTX`, desde `0EF8`): se repinta cada 8 fotogramas según los créditos (`C030`). Sin créditos, INSERT COIN; con ellos, PUSH 1P OR 2P START. Debajo, CREDIT nn.
  En los dos lados, GAME OVER, que alterna con 1P START / 2P START si hay créditos. A un jugador queda como el original: pone siempre PUSH START y no borra INSERT COIN al meter la moneda.
- **Más rápidas que las del original (solo a dos, mismo resultado, comprobado con `unit.py`):** dibujo del muñeco, enemigos, colisión con el mapa y borrado de fichas.

## Trampas de este juego
- `7FDF` y `7FEF` (relleno FF) se leen como mapa: columna anterior al principio de la fase.
- `AEA2-AEA7` (relleno FF) son el terminador del último texto.
- `3F1B` se llama en el arranque antes de lo que parece (00E4).
- Poner `C0E4`=1 entre dos fotogramas se salta `7C27` y escribe basura: el truco usa `DDF7`.

## Pruebas (`fuente/`: `bash montar.sh`, `bash probar.sh`)
- Uno solo: 5 partidas de 25.000 fotogramas con RAM, vídeo y sprites idénticos al original.
- P2 solo contra P1 original: 18 partidas en las 6 zonas (unas 94.000 vueltas); iguales, salvo una fracción de píxel de un enemigo en la zona 2.
- `cont.py`: pantalla de continuar, 9 comprobaciones (los dos órdenes de caída, moneda durante la cuenta, seguir con cada START, cuenta agotada).
- 32 comprobaciones de funciones; 24 partidas de robots de 22.000 fotogramas por las 12 fases, el final y la segunda vuelta, sin escrituras fuera de sitio.
- Jefes de las fases 1 a 4 vencidos por robots a dos con la energía rellenada. Los demás, solo vistos.
- MAME 0.264 real: partida a dos. Jugado por encima por el usuario en GroovyMAME 0.287 de Windows. En 0.289 no se ha probado.

## Pendiente
- P2 en la presentación, el mapa entre fases y el final. Jugar entera la segunda mitad con dos personas. Paquete HBMAME, si se pide.
