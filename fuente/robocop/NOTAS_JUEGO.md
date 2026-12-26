# RoboCop (Data East, 1988) a 2 jugadores simultáneos: notas

**Set:** `robocop` (World, rev. 4). Programa: `ep05-4.11c` (par) + `ep01-4.11b` (impar) en `$00000`, `ep04-3` + `ep00-3` en `$20000`.
**Estado (26-12-2026):** completo. Robots por las 7 fases, final y récords; el usuario lo ha jugado por encima y solo encontró el jefe de la fase 1 recoloreado (corregido el 21-12 con la paleta por fotograma). Los jefes de las fases 2, 3, 4, 6 y 7 y la grúa no los han vencido los robots.
**Cómo seguir:** `prompt/PROMPT_ROBOCOP_2J.md`. Montar: `python3 trabajo/build.py` (lee `robocop.zip` y escribe `roms/robocop.zip`).

## Cómo se comporta
- START1 = uno solo. START2 = los dos (2 créditos). En partida, el START del que falta le mete por 1 crédito, junto al compañero y con 80 vueltas (2,8 s) de inmunidad.
- J2 es dorado. Marcador, energía, arma, munición y puntos de cada uno; J1 a la izquierda y J2 a la derecha.
- Muere uno: el otro sigue, sin tocar música ni fase. Si muere J1, J2 pasa al contexto principal (relevo). GAME OVER solo cuando caen los dos; cada uno firma su récord; en CONTINUE vale el START de cualquiera.
- Textos e intermedios: los salta el botón de cualquiera. A dos pone READY?, sin PLAYER 1.
- Bonus de tiro: dos miras; aciertos en común y premio de energía y puntos para los dos.
- Cámara al punto medio; nadie sale por los lados. Quien queda fuera por arriba o por abajo 1,6 s se reúne con el otro (manda el que va en ascensor).
- A un jugador, RAM y textos idénticos al original (6.133 vueltas comparadas). Única diferencia: si quedan créditos, parpadea PUSH START en el hueco de J2.

## Ficha
- 68000 a 10 MHz + HuC6280 (protección) + 6502 de sonido. El bucle principal espera **2 VBLANK**: unas 28,7 vueltas/s y margen de CPU de sobra.
- El HuC6280 dicta el orden de las rutinas de cada vuelta con índices a la tabla `$3F38`: 6,3,15,27,9,26,7,13,8,16,25,23,19,24,5,20,1,2. **Cambiar punteros de esa tabla es el gancho ideal.** El 19 (`$10E58`) es un `rts` libre. También comprueba las balas enemigas contra el jugador (`$5FAE` envía, `$73A2` recoge); para B se replica en 68000 con las mismas tablas (dirección 6280 X = ROM X+`$B570`).
- ROM libre: `$3C400–$3FFFF` (usados 5.862 bytes) y `$1E600–$1FFFF` (franjas 00/FF, por confirmar). RAM libre: `$242800–$2437FF`; el hack usa `$243000–$24367F`.
- Paleta en RAM; paletas de sprite `$310200` (GGRR) y `$314200` (BB). La de J2 se elige en cada fotograma entre las que no usa ningún otro sprite (`h_spr`), se guarda la original y se devuelve al soltarla (`h_vbl`). En el bonus, siempre la 2. La 1 es del ED-209 (jefe de la fase 1 y fase 5) y de las prensas de la fase 4.

## Mapa
| Dirección | Qué es |
|---|---|
| `FF8000` | bit 0 jugador en turno, 1 en partida, 2 modo alterno (ya no se usa), 4 bonus |
| `FF8DC4` / `FF8DD0–D4` | créditos (BCD) / mando |
| `FF8F78,7A` / `FF8F7C,7E` | desplazamiento pedido / cámara X,Y |
| `FF8FA9` | choques de cámara |
| `FF8FB6` | tiempo |
| `FF8FC6`, `FF8FC8+` | enemigos: número y 30 huecos de `$48` |
| `FF983A`, `FF983C+` | balas enemigas, `$28` cada una |
| `FFB214` | puntos (BCD) |
| `FFB218` / `FFB21D` | fase / índice de recorrido (fases 1, 2, bonus, 4, 3, bonus, 5, 6, 7) |
| `FFB234` / `FFB235` | muerte / progreso de fin de fase (7 = salir) |
| `FFB236–FFB285` | jugador: +2 X, +6 Y, +A estado, +C energía, +D máxima, +11 arma, +12 munición |
| `FFB286–FFB325` | 10 disparos del jugador |
| `FFB3C6–CA` | banderas del jugador (agarrado, empujado, enfundar) |
| `FFB3D6+` | objetos, `$16` cada uno |
| `FFB54F` | inmunidad |
| `FFB57A`, `FFB586`, `FFB592` | cajas: cuerpo, golpe, enemigo |
| `FFB5A0+` | plataformas, 14 bytes; bit 4 = alguien encima |

Estados: 0 normal, 1 salto, 2 aturdido, 3 agarrado, 4 golpeado, 5 fin de fase, 6 muerto.
Rutinas: `$17B50` jugador, `$18A2` mando, `$18772` cámara, `$473C` enemigos, `$4A40`/`$54F2`/`$560E` colisiones, `$19E3E` objetos, `$19344` plataformas, `$1816` lista de sprites, `$1D40` puntos, `$12B2E` bonus.

## Límites conocidos
- Al volver a entrar, el jugador conserva sus puntos.
- El límite de sprites (252) es el del original.
- El aviso de CRC de MAME es inevitable sin tocar su código.
- La grúa y los jefes de las fases 2, 3, 4, 6 y 7 no los ha vencido el robot de prueba: son lo primero que hay que mirar jugando.
