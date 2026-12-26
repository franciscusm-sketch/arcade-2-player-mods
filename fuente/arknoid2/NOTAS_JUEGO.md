# Arkanoid II (World, arknoid2) a 2 jugadores — notas técnicas

## Ficha
- Set `arknoid2`, driver `taito/tnzs.cpp`. Solo se toca `b08__05.11c` (64 KB, Z80 principal). Original CRC 136edf9d.
- Dos Z80 a 6 MHz, 60 Hz: **100.000 ciclos por fotograma**, los dos con IM1 en el VBLANK. RAM compartida E000–EFFF. El i8742 (monedas) lo simula MAME.
- Principal: 0000–7FFF fija; 8000–BFFF por F600 bits 0–2 (0 y 1 = RAM, 2 = ROM 8000, 3 = ROM C000), bit 4 = reset del secundario. **En juego siempre está el banco 2.** C000/D000 dibujo y color de sprites, F000–F2FF posición, F300–F303 control.
- Secundario (`b08__13.3e`): lee diales y botones, mueve los enemigos, sonido, monedas y START.
- **512 sprites** (el 0, encima de todos). Color en PROM: 32 paletas de 16. Pantalla girada: la x de pantalla es E8 menos F0xx; los valores mayores están **a la izquierda**.
- **ROM libre: A000–BFFF** (8 KB de FF en el banco 2). Quedan 4.332 bytes. También C000–FFFF (banco 3) y A000–FFFF del secundario.
- Arranque: la suma de 0000–9FFE tiene que dar 0. La compensa el byte 7CBC (código muerto).

## Tareas (7, cooperativas, dentro de la IRQ)
`rst 08` mata, `rst 10` despierta, `rst 18` espera A fotogramas, `rst 20` cede, `rst 30` arranca. Tabla en 0147.
0 = 4924 flujo general · 4 = 5526 partida · 5 = 7DA0 jefes · 6 = 44B6 demo.
**Cada tarea solo tiene 32 bytes de pila y la original ya se pasa.** Por eso la partida a dos usa pila propia (EE49–EEBF) y la tarea de los jefes también (hasta EBD3).
Bucle de partida: 5680–5715.

## Variables
| Dirección | Qué es |
|---|---|
| E005 | bit 0 dos jugadores (alterno), bit 1 turno de P2 (decide los puntos), bit 2 jugando |
| E006 demo · E007 vidas · E008 ronda × 2 (el bit 0, camino izquierdo o derecho) · E00C / E011 bloques guardados · E016 puntero al mapa |
| E393 ladrillos · E39A fin de vida · E39D puerta · E399 créditos · E72A pedir que se gaste un crédito · E72B vidas por crédito |
| E39F / E3A3 / E3A7 | puntos P1, P2 y récord (4 bytes) |
| **E3AD, 32 × 13** | bolas: +2 velocidad, +3 dirección, +6 bit 7 recién tocada, +7 altura (menos de 8 = perdida), +8 horizontal, +B tiempo pegada |
| E5CB–CE | bolas vivas (un bit por bola) · E5F5 cuántas · E5F3/F4 multiplicar · E5F6/F7 siempre 3 · E731 bola que rompe todo |
| E5CF, E5D0, E5EF | estado del Vaus: actual, anterior y pedido (1 láser, 2 ancho, 3 doble, 6 atrapa, 7 ilusión, 8 pequeño) |
| E5D6, 4 × 4 | cápsulas; el hueco i usa E6F7+4−i (horizontal) y E6FB+4−i (altura) |
| E5E6 | distinto de 0 = suelo que devuelve las bolas · E54F enemigos (4 bytes) · EBF8 vida del jefe |
| E700–E70D / E70E–E71B | sprites del Vaus: horizontal y altura (huecos 1D–2A). E702 un borde, E703 el otro, E704 centro |
| E72C / E72E | diales en bruto de P1 y P2 · E7E7 botones en bruto |

## Diseño a dos
- **Un solo bucle y un solo montón de bolas.** Por vuelta: Vaus, animación y láser de P1; cambio de contexto; lo mismo de P2; vuelta a P1; y después, una vez, ladrillos móviles, bolas y cápsulas.
- Contexto de 92 bytes (`SAVEV/LOADV` 50 de variables, `SAVEH/LOADH` 42 de sprites). CT1 EA50, CT2 EAB0. `LIV` = cuál está cargado; fuera de su pasada, siempre P1.
- `OWN` (EB10, 32 bytes): dueño de cada bola. `VTEST` prueba los dos Vaus y, si toca, cambia dueño y color. `WHO` = a quién van los puntos.
- **Regla de las vidas:** `LOST` apunta el dueño de cada bola perdida (`LASTC`); `LOSE` quita la vida al otro. `HITP` = alcanzado por el jefe, que manda sobre lo anterior.
- **Colores alternos:** `SPP` quién lo provocó y `SPC` turno; `SPL`/`ALTC` al multiplicar, `NEWB` en el modo de 3 bolas. `SAV1` guarda la segunda bola para que las del otro salgan de ella.
- Las cápsulas D y N solo salían con **una** bola en juego. A dos, con una por jugador (`NBOL`).
- P2 se dibuja en huecos libres: Vaus 180–18D, disparos 18E–193, vidas 194–198, rótulos 199–1AE, escenas 1B0. Los escribe `VIRQ` en la interrupción.
- `MIR`: en la aparición y la explosión, los sprites de P2 son copia de los de P1 desplazada. Así las animaciones con esperas salen a la vez para los dos.
- Color: Vaus de P2, paleta 1; bolas 17 y 18; las que rompen todo, 6 y 1.
- Jefes: `BUCLE` llama a la rutina de choque con cada bola puesta en el sitio de la 0. `ST5` les da pila.
- RAM del hack: EA50–EBD3 y EE49–EEBF.

## Probado
- Un jugador, 3 semillas × 60.000 fotogramas y las 34 rondas, con CPU acelerada: **ni un byte distinto**. A velocidad real solo se separan en momentos en que la original ya pierde fotogramas (32 bolas).
- P2 solo contra P1 original: 12 partidas; 11 iguales. En la ronda 28, un fotograma de diferencia al preparar la ronda siguiente.
- 43 pruebas de función, más jefes, firmas, continuar, final y entrada a mitad.
- Estrés: 12 partidas de 40.000 fotogramas, unas 380 muertes, todas con la regla de las vidas correcta; entradas y salidas de los dos.
- MAME 0.264 real: partida a dos, ronda 1 completa y paso a la 2; trucos activados desde el menú (vidas, suelo, ronda inicial, soltar la D, ir al jefe).
- Velocidad a dos: 100 % hasta 8 bolas; con 20, 50 % (original 80 %); con 32, 50 % (original 50 %).

## Pendiente
- El usuario lo ha probado por encima (26-12-2026), en su GroovyMAME 0.287: bien en general, puede quedar algún fallo pequeño. Ninguno concreto apuntado. Sin paquete HBMAME. Mueble de cocktail sin probar.
