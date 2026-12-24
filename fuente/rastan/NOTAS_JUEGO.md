# Rastan (Taito, 1987) a 2 jugadores simultáneos: notas

Direcciones de ROM en hexadecimal; las variables son desplazamientos sobre **A5 = `$10C000`** (el código mezcla `$10BE(a5)` con `$10D0BE` absoluto: es lo mismo).

## Ficha
- Set `rastan` (World rev. 1), driver `src/mame/taito/rastan.cpp`. El ZIP trae los clones en subcarpetas.
- **68000 a 8 MHz**, sin cifrar, 133.333 ciclos por fotograma, 60 Hz. **Toda la lógica va en la IRQ 5** (`3A008`); el bucle principal (`3B07E`) no hace nada.
- ROM `00000-5FFFF`, sin bancos ni suma de comprobación. RAM `$10C000-$10FFFF`. Pila desde `1E00` hacia abajo.
- Sonido por orden (`3E0001/3`), cola de 6 en `292`; `3A0EC` encola, `3A116` vacía la cola y pone una. Órdenes: 25 calla todo, 1A-1D música, 29 y D muerte.
- Sprites `$D00000` (256 x 8 bytes: atributo, y, código, x; **el índice bajo se pinta delante**; y=$180 = escondido). Banco de paleta en `14(a5)` y `$380000`: $60 en las fases, $80 en los jefes.
- Paleta en RAM `$200000` (xBGR555); sprites en `$200600` (banco $30) y `$200800` (banco $40).
- Mapa de choques: `$10DE00` (64x64 palabras, byte bajo = tipo): 1 sólido, 2 cuerda, 3 suelo que arrastra, 4/7 daño, 6 agua, 8 muerte, 7E salida.
- Original: alternos (`28`, `2A`), vidas + energía + continue.

## Máquina de estados
`0(a5)`: 0 título/demo, 1 con crédito, 2 partida, 3 TILT. Dentro de partida `2(a5)`/`4(a5)`:
- 2 = cargar tramo (`3A5D2`: pasos 0-8). **3 = jugar** (4: 0 jugando, 1 jefe muerto, 2 escena entre rondas). 4 = vida perdida (`3A1AC`: 0-1 restar vida, 8 continue, 9 firmar récord).
- `46`: por qué se entra en el tramo: 0 vida nueva, 1 tramo siguiente, 2 ronda siguiente (+$C00 de energía).
- `34` = 0 en la demo. `118` ronda. `13E` sala; `1242` índice con el que se carga (`(ronda-1)*$17 + 0/$10/$16`).

## RAM
| Dir. | Qué es |
|---|---|
| `100-13F` | bloque de jugador: 100 vidas, 102 vidas en pantalla, 11C-11E puntos BCD, 132 próxima vida extra, 13A energía (máx. $3000) |
| `2C8` 9 enemigos, `508` 9 objetos, `748` 11 sueltos | $40 bytes: +0 vivo, +5 estado, +16 x, +1A y, +3A vida, +3C daño recibido, +3D "ya golpeado", +3E tipo. Jefe en `708` (ronda 6: `648-6C8`) |
| `10BE/10C0` | x, y del jugador en pantalla |
| `10E8` | estado: 0 quieto, 1 anda, 2 salta, 3 cae, 4 cuerda, 5 agachado, 6 soga, 7 salida, 8 muerto, $10 jefe vencido |
| `10AE/10B0` | desplazamiento de cámara; `10B8/10BA` avance dentro de la sala; `10A8` tipo de sala |
| `1262-1270` | lo que se va a mover (arriba, abajo, derecha, izquierda); máximo 4 px por vuelta, el resto se guarda |
| `10D0` | petición de cámara (bits 0-3) y bloqueos (4-7) |
| `12A8`, `12C8`, `242` | golpes recibidos, objetos cogidos, plataforma en la que va |
| `12FA` arma, `1388` protección, `140C/140E/1410` objetos | por jugador |
| `11B2-1229` | sprites del jugador (arma 4, tronco 4, piernas 4, bolas de fuego 3) |

## Rutinas
`41F0E` vuelta de juego · `5100A` jugador completo · `5132A` máquina de estados · `53850/538EA/53956/539C2` mover arriba/abajo/dcha/izda · `55650` cámara · `55AD6` fondo lejano · `40B66`/`420E6` enemigos y objetos (uno a uno en `40B80`/`42102`) · `449B4` golpes · `450D8` guion de la ronda · `49FA6` aparición de enemigos · `5053A`/`5049A` estado inicial · `501E2` cargar sala · `3B726` sumar puntos · `5A098` barra de energía · `5988C` destello al recibir golpe · `41F5E` volcar sprites del jugador.

## Cómo está hecho
- **Contexto simétrico** (`setctx`): 408 bytes por jugador en `B1` (`3E00`) y `B2` (`1A00`). La lista está en `CTX` de `build.py`, que **genera** el código de guardar y cargar. Orden por vuelta: pasada X, pasada Y, golpes Y, golpes X: solo 2 cambios. X e Y se turnan cada 8 vueltas para que ninguno se lleve siempre el golpe.
- **Uno solo vivo:** corre la rutina original entera con su contexto. Por eso J2 solo es idéntico al J1 original.
- **Los dos vivos:** los cuatro movimientos mueven al jugador sin pedir cámara, y `camera` decide después con los umbrales originales ($50/$A0 y $40/$70), llama a la rutina original y aplica lo movido a los dos. Los topes de pantalla se ponen **después** de la cámara.
- **Enemigos:** gancho en `40B96` y `42118`: antes de cada objeto se cargan x, y, estado del jugador más cercano (`TAG`, se revisa cada 8 vueltas). En la sala del jefe todas las piezas van al mismo (`BTGT`).
- **Bajas:** `KILL` apunta quién dio el último golpe; el collar (mata a todos los iguales) y el jefe final puntúan a ese.
- **Sprites de J2:** 31 huecos fijos (`t_slots`): 9 del rótulo GAME OVER de la demo, 5 que nadie usa y 17 que solo tapaban líneas fuera de pantalla.
- **Paleta de J2:** la $F del banco $30 y la $B del $40: medidas en todas las salas, no las usa nadie.
- **Final:** las figuras son fichas del fondo (`5A4DE`); se dibuja otra 10 columnas a la izquierda con la paleta 7.
- **Rapidez:** se reescribieron cuatro cosas del original con el mismo resultado: montar sprites (`sprA/B`), esconderlos (`hidex`), buscar el objeto n y el barrido de golpes (`nxt`).
- **IRQ:** el original abre las interrupciones justo antes del `rte`; con vueltas de más de un fotograma se anidan y desbordan la pila. Quitado en `3A07A`.

## Huecos
- ROM: `5E2E0-5FF9D` (usados 5.632, libres 1.726). `006BA-00FFF` (2,3 KB, sin usar ni comprobar).
- RAM: `190-1FF` (variables que duran), `1420-15FF` (se borra al repetir tramo), `1A00-1C0F`, `1C20-1DCF`, `3E00-3FEF`. `3FFF` es del sonido.
- `$5FF9E` son interruptores de depuración (nivel, invulnerable): no tocar.

## Pruebas (`fuente/pruebas`; rutas de `/home/claude/r`, cámbialas en `run.py` y `reg.py`)
- `reg.py` un jugador contra el original · `solo2.py` J2 solo contra J1 original · `stress.py` dos robots por todas las salas · `cam.lua` uno activo y otro quieto · `boss.lua`, `boss6.lua`, `fin2.lua` jefes y final · `f1.lua`, `f2*.lua` vidas, récord y continue · `snd.lua` órdenes de sonido · `prof.py` ciclos por rutina.
- `lib.lua`: `start(ronda, sala, dos)` empieza en cualquier sala; **no** uses un `tap` que cambie datos escritos (ensuciaba otras direcciones y colgaba el juego).

## Límites
Ver `LEEME.txt`. Peor carga: ronda 5, salas 68-6A: ahí el original a uno ya usa el 67 % de media.
