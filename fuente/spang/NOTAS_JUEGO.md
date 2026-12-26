# Super Pang a 3 jugadores: notas técnicas

Set `spang` (World 900914). Hack: set nuevo `spang3p`. Fecha: 26-12-2026.

## Ficha

- **No es CPS-1.** Es una placa de Mitchell para Capcom (`src/mame/capcom/mitchell.cpp`): Z80 a 8 MHz **cifrado con Kabuki**, YM2413 + OKI, EEPROM 93C46, 57,42 Hz (unos 139.300 ciclos por fotograma), 2 interrupciones por fotograma.
- Kabuki: claves `45670123 / 45670123`, dirección `5852`, xor `43`. El mismo byte se descifra distinto si se lee como instrucción (M1) o como dato.
- Bancos de 16 KB en 8000–BFFF (puerto 2). RAM E000–FFFF, ejecutable y con pila de NVRAM. Paleta C000–C7FF, color de fichas C800–CFFF, fichas y sprites D000–DFFF (el puerto 7 elige cuál).
- Tareas cooperativas. La 4 (03A2) lleva continuar, firmas y ahora los marcadores. Cola de textos y puntos E100–E13F: 32 entradas; si se llena, el juego se para en 10FA.
- MAME 0.289 pide además `ym2413.zip` (instrumentos del chip de sonido).

## RAM

| Dirección | Qué es |
|---|---|
| E200 / E280 / **E300** | fichas de P1, P2 y **P3** (hueco libre en el original) |
| +00 estado (1 normal, 3–4 inmune) · +0A x · +0D y · +11 número de jugador 0/1/2 · +22/+24 inmunidad · +40..43 puntos BCD · +44..47 mejor marcador · +57 arma (bits 1–2) · +58 globos · +60 vidas · +61/+62 estado de continuar y firmar · +70 cuenta atrás | |
| E080 / E081 | estado general: 6 preparar, 8 jugar en Tour, 0C resultado, 0E todos fuera, 10 fin, 12 cambio de fase, 14–20 Panic |
| E08C | jugadores en partida (bits 0 y 1) · E099 fase (0–39) · E09A modo (0 Tour, 2 Panic) · E09D nadie puede entrar |
| E0A0 | globos que quedan · E1C0–E1C2 tiempo · FCE2 créditos · FCEF precio · FCEC partida gratis |
| E9FF | 0 jugando; distinto de 0 en demo y mapa |
| EE00–EF5F | puntas y balas de P3 · EF60–EFB7 variables de P3 · F008–F047 paletas guardadas · E6C0–E6F2 tramos de sprites de P3 |
| E940–E9DB | panel que se compone antes de copiarlo a pantalla y letras de las firmas |

El dueño de arpones, globos y puntos va multiplicado por 2: 0, 2 y **4**. El original usaba 4 en los enemigos como «sin dueño»: ahora es 6.

## Mando de P3

Puerto nuevo `09`, activo a 0: bit 0 COIN3, bit 1 siempre 1 (dice que el puerto existe), 2 START3, 3 botón, 4 derecha, 5 izquierda, 6 abajo, 7 arriba. Si se lee 0, no hay tercer mando y el juego sigue valiendo a dos.

## Cómo está hecho

- Todo el código nuevo está en huecos de la ROM fija (447C–480B y 4A0C–57AF; quedan unos 8 KB). 196 parches, cada uno con el código original que sustituye: si no coincide, no monta.
- P3 usa el código del jugador del original, que ya trabaja con IX. Los ganchos arreglan los sitios donde decide «si no es P1, es P2».
- **Color de P3:** los sprites salen con la paleta de P1 y al acabar el fotograma se cambian a una paleta libre teñida de verde. Las dos paletas se eligen en cada fotograma entre 5, 8, 11, 7 y 9, y se devuelven intactas.
- **Marcadores (`HUD3`):** tres paneles de 11 columnas a la izquierda y el tiempo o el nivel 17 columnas más a la derecha. Un panel por fotograma. Se componen en RAM y se copian enteros. Los dibujos viejos de P1 y P2 están anulados uno a uno.
  La paleta de fichas `$3E`, que nadie usa, lleva las caras verdes.
- Solo se dibujan si en pantalla está «WORLD» o la barra de nivel: así no pisan mapas ni finales.
- **Salida de P3:** tabla en 7600, probada fase a fase. En 12, 18, 39 y 40 sale encima de un compañero porque la plataforma es muy pequeña.

## Reglas

| | Tour | Panic |
|---|---|---|
| Entrar | START3, solo o a mitad | igual |
| Si caes con vidas | esperas a la fase siguiente o a que caigan todos | vuelves mientras quede alguien en pie |
| Sin vidas | continuar, 1 crédito | fuera, como en el original |
| Premio de fase | para quien reviente más globos; si P3 empata, para los dos | – |
| Pedir globos | – | abajo, también P3 |

Créditos comunes. P3 firma en los récords. Los enemigos van a por el más cercano de los tres.
Excepción a «igual que el original»: los marcadores nuevos y el texto del título.

## Pruebas (26-12-2026)

| Prueba | Resultado |
|---|---|
| `reg.py`: 1 y 2 jugadores contra el original, 40 fases y Panic | misma partida (RAM, mapa, sprites), sin contar los marcadores y un búfer que ya no se usa |
| `solo3.py`: P3 solo contra P1 solo en el original | iguales hasta perder la partida; después cambia el ritmo de la cuenta de continuar |
| `stress.py`: tres robots, 88 partidas de 6000 fotogramas | sin cuelgues, sin escrituras en ROM, 0,1 % de fotogramas de lógica perdidos |
| `color.py`: paletas de P3 en las 40 fases | ningún sprite ajeno teñido, ninguna paleta mal devuelta |
| `hudv.py`, `hudv2.py`, `hudv3.py` | capturas de marcadores: vidas, armas, continuar, firmas, resultados, Panic |
| MAME 0.289 real (compilado en Linux) | los dos modos a tres y los 13 trucos cargan; activados a la vez hacen lo que dicen |
| Los `.bat` | con Wine y un MAME ficticio, también en carpetas con espacios, `&` y paréntesis |

| El `mamehacks.exe` compilado en el PC del usuario (26-12-2026, 17:01) | lleva el set y los CRC buenos; con Wine arranca y juega el paquete de la web |
| MAME normal, set `spang` con la ROM modificada | se juega a dos (`PORT3` = 0) |

**Sin probar:** una partida larga con tres personas.

Los avisos `FUERA` de `stress.py` con x = 0 son normales: P3 acaba de entrar y aún no está colocado.
Forzar el escudo en Panic cuelga también el original: no es del hack.

## Montar

`preparar.sh`, las pruebas y el listado están solo en la carpeta del juego: no se publican.

```
bash fuente/preparar.sh spang.zip                      # deja todo en /root/w y monta
python3 fuente/build.py <roms de spang> <salida>       # solo montar
python3 fuente/publicar_crc.py <salida> <spang3p.py> <spang3p.zip>   # CRC nuevos en el parche de MAME y ZIP
```

Para publicar el fuente: `python3 fuente/publicar_fuente.py <roms> <salida.asm>` cambia el código original de cada parche por su huella. `build.py` admite las dos formas.

Si cambia la ROM: copia `spang3p.py` a `D:\CLAUDE\MAME\parches` y vuelve a ejecutar `compilar_mame.bat`; sin eso MAME avisa del CRC, pero arranca.
