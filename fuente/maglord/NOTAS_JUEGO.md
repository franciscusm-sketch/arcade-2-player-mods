# Magician Lord (Neo Geo, `maglord`, NGM-005) — notas técnicas

ROM modificada: solo `005-pg1.p1` (CRC f6bdf5af, SHA1 7117bb758b517152277ed5087123948c4c5b1c82). Gráficos, sonido y BIOS, los originales.

## 1. Ficha
- 68000 a 12 MHz, 512 KB de programa en un fichero con los bytes de cada palabra cambiados. Motor de Alpha Denshi. `neogeo.zip` tiene que ir en `roms`.
- **Todo va relativo a A6 = $100000.** A5 = objeto en curso, A4 = ficha del jugador. Lógica en el bucle principal, una vuelta por fotograma (60/s). La IRQ de vblank solo cuenta fotogramas ($204, $206).
- La BIOS lleva monedas, créditos y START. Llama a `$128` → `$BB6E` cuando alguien pulsa START con crédito. `$10FDB6/$10FDB7`: estado de cada jugador (0 nunca, 1 jugando, 2 continuar, 3 acabado). `$10FDAF`: 1 título, 2 partida.
- Original: 2 jugadores **alternos**. No hay suma de control de la ROM.

## 2. RAM (desplazamiento desde $100000)
| Dir | Qué |
|---|---|
| `$C04` | estado: 0 empezar vida, 1 jugar, 2 fase hecha, 3 partida nueva, 4 continuar, 5 tarjeta de memoria, 7 final, 8 fin, 9 «how to play», A game over y récords, B jefe final |
| `$C05` | fase 0–7; +8 = sala del jefe |
| `$C1E` | modo de cámara (0 sigue al jugador, 2 sala interior, 5 puerta) · `$CBC` cámara parada |
| `$C12/$C14` | píxeles que se mueve el fondo este fotograma (x128) |
| `$C24–$C5F` | punto de control cargado; `$1200` el de la sala exterior |
| `$CA0/$CA4` | puntos de P1/P2 en BCD · `$C70/$C74` próxima vida |
| `$3820` | bit 0 P1 en partida, bit 1 P2, **bit 7 = manda P2** |
| `$3823–$3828` | estado, en el aire (`$3824`), golpe, **`$3826` escena sin control**, paridad, muerto |
| `$3908–$390B` | mando del jugador cargado (de `$3900` P1 o `$3904` P2) · `$39FC` reloj de fase |
| `$3B00/$3C00` | ficha de P1/P2: +0 vidas, +1 personaje, +4 fuerza, +5 orbes, +6 huecos de disparo, +7 energía, +9 inmunidad ($FF = fija), +F fase guardada, +10 punto de control |
| `$4000` | objetos de 128 bytes. $4000 jugador, **$4080 libre en partida (S)**, $4100–$4980 disparos y efectos, $4A00–$5D80 enemigos y objetos, $5E00–$6780 fondo |
| `$7000`, `$B000` | copia de enemigos al morir (P1 y P2) |
| `$3D00–$3DBF` | **del hack** (nadie lo usaba; medido) |

Objeto: +0 Y (hacia arriba), +2 X, en 1/128 de píxel y en coordenadas de **pantalla**; +4 rutina, +8 dibujo, +$C/+$E velocidad, +$20 paleta forzada, +$21 volteo (bit 7), +$26 zoom, +$28 prioridad (0 = libre),
+$31 quién le ha dado (bit 7 = P2, bit 5 = contacto), +$32 daño acumulado, +$6E/+$70 postura.

## 3. Rutinas
`$C5DE` una vuelta · `$931E` recorre objetos · `$173D2` cámara · `$17740` desplaza objetos · `$D190` jugador · `$D494` choque con enemigos · `$D5FE` muerte · `$DAB4` límites · `$9376` crear objeto (30 bytes de datos detrás del `jsr`) ·
`$2E90A` daño y puntos · `$2E8B4` «quién me toca» (puertas, elevadores, libros) · `$2F0EA` dirección al jugador · `$7796` escribir texto (datos detrás) · `$16AE8` marcador · `$276EC` continuar · `$29650` tabla de récords.

## 4. Diseño
- **P** (principal, objeto $4000, contexto cargado) y **S** (objeto $4080). Mando, color, marcador y puntos salen del número de jugador (`$3820` bit 7), nunca del hueco.
- **Contexto: 14 bytes** (`$3823–$3828`, mando, un dibujo). `swapctx` los cambia y da la vuelta al bit 7.
- **Bucle de objetos propio** (`h_loop`): cada objeto tiene dueño (`OWN`), apuntado al crearlo. Lo de un jugador corre con su contexto; lo demás, con el de P y con el jugador más cercano en `TY/TX`. Las lecturas de `$4000/$4002` de los enemigos se han cambiado por `TY/TX` (misma longitud).
- **Quien toca una puerta, libro o elevador pasa a ser P** (`fullswap`), y el código original que solo mira `$4000` vale tal cual. Lo mismo si P muere y S sigue.
- **Cámara:** el punto medio en horizontal (la original ya va a velocidad proporcional). En vertical manda el de abajo. Separación máxima 248 px.
- **Reunión:** quien frena al otro 45 fotogramas, o se queda fuera por arriba 40, aparece junto a él. Nunca mientras el de abajo cae: puede ser un foso.
- **Color de P2:** paleta $E7 (vacía en la ROM), forzada con +$20. Las 7 las calcula el montador de las originales.
- **Marcador:** `$7796` suma `HOF` a la posición, así que los rótulos originales se mueven sin copiarlos.
- **Disparos:** hasta 8 huecos por jugador, de los 18 comunes. `h_shot` sustituye 32 copias de la misma rutina.
- Con un jugador (`SIM = 0`) todos los ganchos siguen el camino original.

## 5. Sitio en la ROM
- `$12FE6–$140A5`: menú de depuración, solo corre con `$DB` en la dirección `$FF`. Código principal; quedan 1.196 bytes.
- `$474FC–$47FFF`: relleno. Color, letreros y marcador; quedan 2.174.
- Sin usar: `$12AA6–$12FE5` (las 32 copias), `$56B14–$56FFF`.

## 6. Comprobado (MAME 0.264 de Linux, robots y guiones)
- **Un jugador:** RAM idéntica a la original en 72.000 vueltas (6 semillas, fases 1 a 6). El contador de fotogramas se iguala en las dos.
- **A dos:** robots en las 8 fases, unas 180.000 vueltas en total; con la última ROM, 55.000 sin cuelgues ni avisos. Puertas, salas y jefes 1 a 7 derrotados con disparos de cada uno; fase 8 y final completos.
- Entrar a mitad, morir, volver, GAME OVER de uno, caer los dos con distintas vidas, continuar con cada START, récord de los dos.
- **Puntos al que dispara:** disparando solo uno, el otro se queda a 0.
- **Velocidad:** 100 % en las 8 fases con dos robots.

## 7. Límites y pendiente
- Sin jugar por una persona. Sin escuchar la música: no se ha comprobado con sonido que una muerte no la corte.
- Las fases se han recorrido volando y con robots, no jugando entero cada camino. Elevadores de la fase 7 y 8: cruzados volando.
- Un hueco (los disparos de 4 personajes) podía saltar a basura si no había sitio; también en la original, pero allí no llega a darse. Protegido en `h_shot`.
- La tarjeta de memoria guarda solo con el jugador que manda.
- El que reaparece sale encima del compañero.
- En las pruebas, «FALLO separados» tras una puerta sale por medir durante el fundido: S aparece al volver la imagen.
- **Izquierda y derecha, o arriba y abajo, a la vez cuelgan también la original** (robots; en MAME el mando lo filtra).
