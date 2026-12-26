# Green Beret (Konami, 1985) a 2 jugadores simultáneos: notas

Set `gberet` (World, GX577), hecho con el prompt v8. MAME sin modificar; mismos nombres y tamaños de ROM.
Cambian las tres del programa: `577l03.10c`, `577l02.8c` y `577l01.7c`.

## Uso
- `GREEN_BERET_2P/JUGAR_GREEN_BERET_2P.bat`: arrastra `mame.exe` una vez; luego basta con abrirlo.
- `GREEN_BERET_2P/PROBAR_CON_TRUCOS.bat`: igual, con trucos (Tab > Cheat Options).
- START2 con 2 créditos empieza a dos. START2 con 1 crédito entra a mitad de una partida de uno. Quien agota las vidas vuelve con su START y un crédito.

## Reglas a dos
- P2 va de blanco (paleta 13). Vidas de P2 en el centro, de blanco; su munición especial, abajo a la derecha.
- El que muere pierde una vida y a los 2,3 s cae junto al compañero, en su mismo piso, con 3 s de inmunidad (parpadeo). Pierde el arma especial.
- Si caen los dos (o se acaba el tiempo): -1 vida cada uno y se repite el tramo, como en el original.
- Puntos, vida extra, armas y disparos de cada uno. Sin fuego amigo. Los enemigos van a por el de su piso y, si no, el más cercano.
- Cámara: umbral original (x=60h) con el que va delante, sin dejar fuera al otro. El de delante puede llegar hasta el borde derecho.
  Si el otro lo frena 1,5 s estando él cerca del borde, el rezagado se reúne con él sin perder vida ni arma.
- La música y el sonido de muerte solo suenan cuando no queda nadie en pie.
- P2 sale en el salto de la valla (entre fases) y en el rescate final. Los dos firman récord, cada uno con su mando (rótulo PLAYER 1 / PLAYER 2).

## Diferencias con el original a un jugador
- Sin la comprobación de RAM/ROM del arranque (su ROM es la del hack): arranca directo.
- START2 durante la partida, con crédito, mete a P2. Todo lo demás, idéntico (ver Pruebas).
- El modo alterno se sustituye por el simultáneo.

## Límites conocidos
- Con la pantalla muy llena puede perder algún fotograma: media 99-100 % de velocidad, peor segundo 77 % (original a uno: 100 %).
- El último en caer no lleva GAME OVER en su lado: sale enseguida el del centro, que es el del original.
- El juego original no permite saltar la escena entre fases; se deja igual.

## Máquina
Z80 a 3,072 MHz sin cifrar, 50.688 ciclos por fotograma. K005849: IRQ de juego (FIRQ, bit 2 de E044) **un fotograma sí y otro no**: la lógica va a
30 vueltas/s con 101.376 ciclos. NMI 8 veces por fotograma (sonido y monedas). El bucle principal (0189) atiende la cola de textos y dibuja las columnas del fondo.
Color en PROM. Sprites: 48 por fotograma, lista dinámica (`DB0B` puntero, `D80C` libres), doble búfer D000/D100.

## Direcciones
- Estado `DB10` (1 presentación, 2 título, 3 juego); subestado `DB12` (2 preparar, 3 entrar, 4 jugando, 6 fin de fase, 7 muerte, 8 récord, 10 final); paso `DB14`.
- `DB1A` jugador en turno, `DB1C` partida a dos, `DB1D` contador, `DB1E` en partida, `DB1F` créditos, `DB20` START/monedas.
- `DBB0` vidas, `DBB1` fase (0-3, luego 8-11...), `DBB2` próxima vida extra, `DBB4` punto de control, `DBCB` tiempo, `DBCF` dificultad, `DBC7` fase terminada, `DBFF` combate final.
- `DA00-DA1F` copia de P2 de `DBB0-DBCF`. Puntos `DB00`, `DB03`, récord `DB06`. Mando `DBE0/DBE1`. `DBE4` bit 7 = muriendo. `DBA2` avance.
- Objetos de 40 bytes: jugador `D200`, disparos `D240` (3), cuchillo `D2B8`, chispazo `D2E0`, fogonazo `D2F8`, armas caídas `D350`, enemigos `DC28` y `DD90`.
  +0 activo y página, +1 tipo/arma, +2 estado, +3/4 X, +5/6 altura, +7/8 gráfico, +10 tamaño, +11 color y volteo, +23 piso, +24 orden, +26 postura, +27 disparo, +41 munición.
- Rutinas: 10B2 jugando, 14C9 lógica, 4F1B jugador, 50BF cámara, 5733 disparos, 1990 enemigos, 348C apariciones, 47A0 recoger, 4839/4917 choques,
  49D2 cuchillo y disparos, 08A6 sonido, 0886 encolar tarea, 4EC8 crear jugador.

## Hack (`trabajo/hack/gberet2p.asm`)
- 83 parches y 2.161 bytes nuevos en huecos (`libre.json`): autotest, relleno FF, código muerto y dos rutinas de dibujo compactadas. Quedan 60.
- RAM del hack `D400-D5FF` (libre hasta `D7FF`). Contexto simétrico: el código original usa siempre `D200`; `SWAP` cambia 70 bytes con la sombra `D500`.
  Disparos, cuchillo y chispazo no se copian: se eligen con punteros (`SHP`, `KNP`, `SPK`).
- Por vuelta: cámara, P1, SWAP, P2, enemigos, choques de P2, SWAP, choques de P1. En reposo siempre está cargado P1 (`CTX`=0).
- Enemigos: `TG` guarda lo que miran del jugador (página, x, piso, estado, puntero); `EHK` lo elige para cada uno.
- Puntos: la tarea lleva en el bit 7 de quién son. `SCORE` cambia vidas y vida extra durante la suma.

## Pruebas (`trabajo/`, Linux o WSL: `bash montar.sh`, `bash probar.sh`)
- `regresion1p.py`: original y hack con las mismas entradas, 7 partidas de 14.000 vueltas (98.000), RAM, vídeo y sprites. Iguales salvo lo que depende de los
  ciclos: sonido y la columna de fondo en curso.
- `solo2.py`: P2 solo en el hack contra P1 en el original, 8 partidas de 8.000 vueltas en fases y armas distintas: jugador, disparos, enemigos y puntos idénticos.
  Encontró que P2 recibía otra cantidad de puntos (registro C perdido en `XLIV`).
- `funciones.py`: una comprobación por función. `estres.py`: 40 partidas con robots juntos, en desacuerdo, quieto y al azar en las 8 fases. `ritmo.py`: velocidad y perfil.
- MAME 0.264 real: partida a dos con muertes y reenganches (`mame.lua`), y trucos activados desde el menú. Los `.bat`, con Wine.

## Correcciones del 26-12-2026 (tras probarlo el usuario)
- **P2 colgado en lo alto de una escalera al reaparecer** (usuario, 26-12; captura `snap/gberet/0000.png`). `SPAWN` lo pone a 48 px sobre su piso, justo donde acaba la escalera, y la rutina de caída `319D` lo agarraba (`2F26`).
  `NOLAD` (gancho en `31A0`) no deja agarrarse durante las 24 primeras vueltas de inmunidad. **Conserva el acarreo:** la gravedad de `31EF` hace `sbc` sin limpiarlo.
- **P2 congelado en el borde tras saltar la valla** (captura `0001.png`). P1 para en x=F7, fuera de la pantalla, y la copia de P2 quedaba 24 px a la izquierda. `OFS` (`D440`) baja a 0 en los pasos 5 y siguientes del estado 6.
- Núcleo Z80 del emulador corregido (`BIT n,(HL)` escribía en memoria): la batería da lo mismo.
- Pruebas nuevas: `escaleras.py` (229 reapariciones: 8 atascos antes, 0 después) y `repaso.py` (firma en los dos órdenes y con empate, no tocar el mando, partida limpia después, valla).
- Colas de tareas y sonido miradas: llegan a 4 de 40 y 3 de 48 entradas. Meter y sacar usan índices distintos; no hay carrera nueva a dos.

## Pendiente
- Que el usuario rejuegue las dos correcciones. Paquete HBMAME, solo si lo pide.
