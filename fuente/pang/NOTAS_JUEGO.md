# Pang a 3 jugadores: notas técnicas

Set `pang` (World, 1989). Hack: set nuevo `pang3p`. Fecha: 26-12-2026.

## Ficha

- Placa de Mitchell (`src/mame/capcom/mitchell.cpp`), la misma que Super Pang: Z80 a 8 MHz cifrado con Kabuki, YM2413 + OKI, EEPROM, 57,42 Hz, 2 interrupciones por fotograma.
- Kabuki: claves `01234567 / 76543210`, dirección `6548`, xor `24`. No son las de Super Pang.
- ROM: 32 KB fijos (`pwe_06`) y 8 bancos de 16 KB (`pwe_07`). **Sitio libre: 4817–77FF de la ROM fija** (12 KB). En bruto no parece vacío: es relleno cifrado que, leído como dato, da FF.
- RAM E000–FFFF. La NVRAM no se guarda (Super Pang sí). Paleta C000, color de fichas C800, fichas y sprites D000 (puerto 7).
- 8 tareas (`FB40`): 1 partida, 2 lo mismo dentro de la partida, 4 entrar/continuar/firmar, 6 monedas, 7 cola de textos y puntos (`E100`–`E13F`, 32 entradas; si se llena, el juego se para en 0AAF).
- **No es el programa de Super Pang con otros datos:** misma casa y mismas ideas, pero direcciones, fichas y estados distintos. No hay modo Panic.

## RAM

| Dirección | Qué es |
|---|---|
| E200 / E280 / **E300** | fichas de P1, P2 y **P3** (hueco libre en el original) |
| +00 estado (1 normal, 3–4 inmune, 0 fuera) · +07 número 0/1/2 · +0A x · +0D y · +21 inmunidad · +28 escudo · +29 arpón doble · +2C pistola · +44 gancho fijo · +30 vidas (BCD) · +32/+33 entrar, continuar y firmar · +35 cuenta atrás · +3C vidas extra ganadas · +3D..3F puntos BCD · +42/+43 muriendo · +60..7F firma | |
| E000 | 0 título · 1 elegir ciudad · 2 preparar · 3 ready · 4 jugar · 5–6 sin globos · 7 premio · 8 siguiente · 0A viaje · 0B final · 0C fin de partida · 0D tiempo agotado · 0E ha caído alguien |
| E00C | quién juega: bits 0, 1 y **2** · E018 ciudad (0–16) · E019 fase (0–49) · E01A tiempo · E01C globos · E00A partida de verdad · E042 final · E048 juego libre · FAA2 créditos |
| E380, E400, EF20 | arpones, balas y chispa de P1 y P2; dueño en +08 |
| **EE20–EEFF** | arpones, balas y chispa de P3 |
| **F840–F8C3, F8E0–F907** | panel del marcador, paleta guardada, mando de P3 y variables |

- **EE00–EE1F no está libre:** con la tabla de globos llena, el original escribe en el hueco siguiente al último.
- `E278` es una marca general («repinta las vidas») que cae dentro de la ficha de P1.

## Mando de P3

Puerto nuevo `09`, el mismo de Super Pang: activo a 0, bit 0 COIN3, bit 1 siempre 1, 2 START3, 3 botón, 4 derecha, 5 izquierda, 6 abajo, 7 arriba. Si se lee 0, no hay tercer mando y la ROM vale a dos.

## Cómo está hecho

- Código nuevo en 4817–5102 (quedan unos 10 KB). 161 parches con el original al lado: si no coincide, no monta.
- P3 usa el código del jugador del original, que ya va con IX. Los ganchos arreglan los «si no es P1, es P2».
- Los puntos de P3 son la orden 9 de la cola, que estaba vacía (`D6` da 6, 7 o 9 según el dueño; la 8 es la de los créditos).
- **Color:** P3 sale con los dibujos de P1 y, nada más ponerlos, sus sprites pasan de la paleta 2 a la **6**, que nadie usa en las 50 fases. Es la de P1 con el azul en verde, recalculada cada fotograma.
- **Marcadores (`HUD3`):** tres paneles de 11 columnas a la izquierda; ciudad, fase y récord 17 columnas más a la derecha. Un panel por fotograma. Paletas de fichas propias `$3B`–`$3E`, que no usa nadie.
  Los textos viejos se filtran por número en la rutina común (`FILT`), y el resto de dibujos de la tarea 4 están anulados. Solo se pintan si en pantalla está «HI:» o si alguien firma en el final.
- **Salida de P3:** tabla `POSTAB`, probada fase a fase con `pos.py` (a la izquierda, a la derecha o en medio). Quieto, nunca muere antes que los otros dos.
- **Fallo dormido del original, corregido:** si alguien terminaba de morir en el mismo fotograma en que se daba la fase por acabada, `E000` pasaba de 14 a 15 y el juego se colgaba (`FIX4`, `FIX5`).

## Reglas

- START1, START2 (los dos) o START3 (P3 solo). El que falta entra con su START y un crédito, también en el mapa. Créditos comunes.
- Como el original: si cae uno se repite la fase y solo él pierde vida. El tiempo agotado quita una a cada uno. El premio de tiempo es para todos los que siguen.
- Ciudad de salida: la elige P1; si no juega, P3. Los mapas los salta cualquiera.
- Los enemigos van a por el más cercano de los tres. P3 firma en los récords, también en el final.
- Excepción a «igual que el original» con uno o dos: marcadores nuevos y «1 TO 3 PLAYERS».

## Pruebas (26-12-2026)

| Prueba | Resultado |
|---|---|
| `reg.py`: 1 y 2 jugadores contra el original, 50 fases, muertes y continuaciones, más de 150.000 fotogramas | RAM, fondo y sprites iguales en cada fotograma, sin contar marcadores |
| `solo3.py`: P3 solo contra P1 solo en el original, con las 4 armas | iguales, incluidos puntos, enemigos y sprites |
| `stress.py 12000`: tres robots, 100 partidas, 1,2 millones de fotogramas | sin cuelgues, sin escrituras en ROM, sin cola llena |
| `carga.py` | pierde lo mismo que el original: 1,45 % a tres, 1,40 % el original a dos |
| `hudv.py`, `hudf.py` | capturas: vidas, armas, continuar, firma, final |
| MAME 0.289 real, compilado en Linux | `pang3p` a tres; `pang` normal con la ROM modificada, a dos; los 12 trucos comprobados desde el menú |

El `mamehacks.exe` compilado en el PC del usuario (26-12-2026, 22:46) lleva el set y los CRC buenos; con Wine arranca y juegan los tres. Publicado en la web ese día (`mamehacks_0289c.zip`).

**Sin probar:** los `.bat` de la carpeta (son los de Super Pang con el nombre cambiado) y una partida con personas.
En `reg.py` a velocidad real (`CPL=544`) salen unas pocas diferencias al cargar una fase: es el momento en que cada tarea termina de dibujar, y luego vuelve a coincidir.

**Límites:** P3 no sale en los dibujos del premio ni en el jeep del final; en el mapa solo hay iconos de P1 y P2. En las plataformas estrechas P3 sale entre los otros dos, algo encimado.

## Montar

```
bash fuente/preparar.sh pang.zip                       # deja todo en /root/w y monta
python3 fuente/build.py <roms de pang> <salida>        # solo montar
python3 fuente/publicar_crc.py <salida> <pang3p.py> <pang3p.zip>
python3 fuente/publicar_fuente.py <roms> <salida.asm>  # fuente sin nada del original
```

Si cambia la ROM: `pang3p.py` a `D:\CLAUDE\MAME\parches` y `compilar_mame.bat`.
