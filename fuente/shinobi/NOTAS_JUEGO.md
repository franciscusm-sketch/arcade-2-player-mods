# Shinobi (System 16A, set `shinobi`) — notas del juego

Datos concretos del juego para seguir trabajando sin volver a investigar. El método general está en el prompt
global; cómo seguir con este juego, en `prompt/PROMPT_SHINOBI_2J.md`.

## Máquina
- 68000 a 10 MHz, sin protección. Programa de 256 KB entrelazado: `epr-12010.43` (par) + `epr-12008.26` (impar)
  en $00000, `epr-12011.42` + `epr-12009.25` en $20000. `trabajo/herramientas/rom_tool.py` extrae y reparte.
- Mapa: ROM $000000-$03FFFF · texto $410000 · sprites $440000 · paleta $840000 (sprites desde $840800, 32 bytes
  cada una) · entradas $C41003 (P1) y $C41007 (P2), $C41001 monedas/START · RAM $FFC000-$FFFFFF.
- IRQ4 (VBLANK) en $286C. Gancho del hack en $2870 (`irq_colores`), tras el `movem` del original.
- Vectores de error 2/3/4 → $408 (`bra $40C` / `rte`): un error de dirección deja la máquina colgada o vuelve a la
  demo en MAME. El emulador mínimo lo emula (`M68K_EMULATE_ADDRESS_ERROR`) y para si el PC pasa por $408.
- Zona libre del programa: $39098-$3FBFF ($FF). El hack empieza en $39100.

## Objetos ($C000 + n·$60, 62 huecos)
| Huecos | En partida | En el bonus |
|---|---|---|
| 0, 1 | jugador (cuerpo y compañero) | jugador |
| 2 | — | **controlador del bonus**: contadores en $C109, $C110 (shurikens en vuelo), $C111 |
| 2–5 | armas de P1 | — |
| 3–7 | — | shurikens del original (5) |
| 6–9 | armas de P2 (hack) | — |
| 3–9 | — | a dos: shurikens de los dos (7, máximo 4 cada uno) |
| 6–20 | magia; 21 = destello (sprite 61) | — |
| 10–29 | — | **ninjas y abanicos del PERFECT** (se crean desde $CAE0 hacia abajo) |
| 22+ | enemigos | — |
| 30–36 | — | letras del PERFECT ($CB40) |

Campos: +0 banderas (bit 7 activo, bit 2 golpeado) · +2 rutina · +8 sprite · +$0C X · +$10 Y · +$1A velocidad en el
aire · +$20/$21 animación · +$28/$2A X/Y anteriores · +$2C bit 4 en el suelo · +$2E/$2F piso · +$36-$3D caja de
golpe · +$5D estado (0 normal, 7 puñetazo, 9-C cuerpo a cuerpo, $0D-$0F magia, $10 muriendo, $15 retroceso) ·
+$5F inmunidad (enemigos) · +$BD magia activa.

## Variables
- Bloque del jugador $D740 (P2 en $E8C0, mismo orden): $D750 vidas, $D752/3 mando (actual/anterior), $D758 energía,
  $D778 magias, $D77C arma, $D780 misión, $D781 fase (5 = bonus), $D763 fase siguiente, $D788 banderas (bit 5 jefe
  muerto), $D790-$D797 caja del cuerpo a cuerpo, $D798 enemigos al alcance, $D79A tiempo (BCD).
  Desplazamientos que se intercambian: `tabla_globales` en `hack2j.s`.
- $F026: b0 demo, b1 lado del marcador, **b2 partida empezada con START2**, b3 vida perdida, b4 salida, b5 fase
  terminada. $F080 cámara X, $F084/$F128/$F12C cámara vertical, $F088 ancho de la fase, $F08E «ha usado shuriken».
- Tabla de sprites $F810 + n·16 (paleta en +8). Listas de sprites $EF00 (4 × 64).
- Bonus: $D766 tiempo (a $4B0 termina), $D768 aciertos / $FF = sin ninjas vivos, $D769 abanicos llegados (7 → $FF =
  PERFECT completo). Si un abanico desaparece, $D769 se queda en 6 y el juego espera para siempre.

## Fases
Puerta: nibble alto de $20. Rutas: M1 0→3→4 (jefe) · M2 0→1→3→4 · M3 0→2→3→4 · M4 0→1→2→4 · M5 0→1→2→4.
Jefe → bonus ($D763 = 5) → misión siguiente. Salto seguro en pruebas: $D763 = siguiente y $F026 |= $20.
Suelos: tabla $20140 [(misión·8+fase)·4] → puntero; palabra con el número de pisos; 10 bytes por piso; en (4,piso) la
lista de tramos de 6 bytes (x, y, …). Rutina $1643E.

## Rutinas del original útiles
$1200 lee el mando al bloque del jugador (gancho en $120E) · $174E espera entre fases y ficha de la misión (gancho)
· $12318 bucle del bonus · $12768 lanzar shuriken del bonus · $12E44 choque ninja/shuriken · $12F40 fin de shuriken
· $129B8 abanico del PERFECT · $12A2C crea una letra · $12436 PERFECT completo · $31DE premio de tiempo · $339E
premios de fin de fase · $565A cámara · $B258 enemigos al alcance del cuerpo a cuerpo · $B290 esquivar armas.

## RAM del hack ($FFE504-$FFEC1F, nunca escrita por el original)
P2OBJ $E800 · P2G $E8C0 · p2_activo $E920 · en_p2 $E921 · roles $E928 · cam_lo/hi/ok $E92A-$E92E · p2_bonus $E934
· propietario $EA00 · cachés de paleta $EA40-$EC00 · lanzados $EC02 (**par**: en $EC01 un `clr.w` colgaba la
máquina) · inm_jug/inm_p2 $EC04/5 · copias_t $EC06. Lista completa al principio de `hack2j.s`.

## Montar y probar
- `trabajo\hack2j\ensamblar.bat` (o `python3 asm68k.py hack2j.s hack2j.srec hack2j.lst && python3 aplicar_parche.py`)
  → `trabajo\programa_modificado.bin`; `python3 trabajo\herramientas\rom_tool.py construir` → `trabajo\salida\`.
- `emulador\probar_hack.bat`: todas las pruebas. Estados de cada fase en `emulador\estados\`.
- En el repositorio, `fuente/shinobi/build.py shinobi.zip` monta lo mismo con el zip de MAME.
