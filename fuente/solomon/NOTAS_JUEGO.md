# Solomon's Key (Tecmo, 1986) a 2 jugadores simultáneos: notas

Set `solomon` (US). MAME sin modificar, mismos nombres y tamaños. Cambian `6.3f`, `7.3h` y `8.3jk` (programa). Gráficos y sonido, intactos.
Versión del **26-12-2026**: `6.3f` be705aaa, `7.3h` da11671c, `8.3jk` 7a6535d3 (la del 24-12: 4728c100, 191e2ae7, 3cf74a89).

## Cambios del 26-12-2026
- La orden de P1 (hechizo, llave...) podía quedar marcada como de P2 si entraba justo al cerrarse una tarea de P2 (`TAG`).
- Se podía crear un bloque encima de la bola de fuego del compañero (`OTHERD`). El original lo impide con la propia: la estrella rebota.
- Los encontró un repaso, no el usuario. Los dos solo pasaban a dos.

## Uso
- `SOLOMON_2P/JUGAR_SOLOMON_2P.bat`: arrastra `mame.exe` una vez; luego basta con abrirlo. `PROBAR_CON_TRUCOS.bat`: igual, con trucos (Tab > Cheat).
- START2 con 2 créditos empieza a dos; START2 con 1 crédito entra a mitad de una partida de uno. Quien agota las vidas vuelve con su START y un crédito.
- P1: cursores, Ctrl (hechizo), Alt (fuego). P2: R/F/D/G y A/S (teclas de MAME por defecto).

## Reglas a dos
- Cada uno tiene sus vidas, puntos, vida extra, hadas, estrella y bolas de fuego. Dana de P2: morado con capa amarilla. Sin fuego amigo.
- La sala, los bloques, la llave y el tiempo son de los dos. Los premios, para quien los toca.
- Al caer uno, el otro sigue; vuelve a su lado con 3 s de inmunidad (parpadeo). Si caen los dos, -1 vida a cada uno y se repite la sala. Tiempo agotado: -1 vida a los dos.
- Cualquiera abre la puerta y cualquiera sale: la sala acaba para los dos y ambos cobran el premio de tiempo.
- No se puede crear un bloque encima del compañero. Si alguien queda medio segundo metido en la piedra, se reúne con el otro sin perder vida.
- Enemigos: persiguen al más cercano. La llave en vuelo para a todos, como en el original.
- Fin de partida: firman los dos (cada uno con su mando) y en *continue* sigue quien pulse su START; el otro puede entrar después.

## Marcador a dos
Abajo, P1 a la izquierda y P2 a la derecha: vidas de reserva, hadas y pergamino de fuego. Para que quepa se quita `ROUND`.

## Límites conocidos
- El modo alterno original se sustituye por el simultáneo.
- En la primera sala (y en otras sin sitio al lado) los dos empiezan en la misma casilla.
- Hay 8 paletas de sprites. P2 usa la 4 o la 1, la que esté libre. Si ese fotograma no lo está ninguna (sala 50), sale en rosa y celeste.
- P2 no aparece en las escenas sin control (estrellas de entrada y salida, final).
- Quien vuelve con otro crédito empieza a 0 puntos y pierde la firma de los anteriores.
- El usuario ha probado por encima la versión del 24-12 en su GroovyMAME 0.287. La del 26-12 solo la han jugado robots (emulador propio y MAME 0.264).

## Máquina
Z80 a 4 MHz (66.667 ciclos/fotograma), sin cifrar ni bancos. ROM 0000-BFFF y F000-FFFF; RAM C000-CFFF. NMI en VBLANK (`E600` la habilita).
`7.3h` va cambiada: su segunda mitad en 4000 y la primera en 8000. De `8.3jk` solo se usa el primer 1000h. `E603` depende del PC (0161 y 4CF0): no mover esas rutinas.
No hay suma de comprobación de ROM.

- **NMI (0066):** sprites y paletas, mandos, jugador, choques, movimiento de los 24 objetos. Lo rápido.
- **Bucle principal (3AF3):** cola de 64 bytes en C000 (escribe `C04E`, lee `C04F`), tareas 00-27h (tabla en 3B11). Cada tarea recibe en la pila su hueco: si lo deja distinto de 0, se repite.
  1-4 hechizo, 5/9 puntos, 7 montar sala, 0A enemigos, 0D/0E/0F fuego, 10/11 cabezazo, 13 muerte, 15/26 tiempo agotado, 16 fin de partida, 18 llave, 19 aparece hada o enemigo, 1C salida, 20 tiempo, 22 objeto recogido, 25 final.
- **Objetos:** `C46E` + 48 x n. 0 estrella, 1 cascotes, 2 bola de fuego, 3-19 enemigos, 20 Dana (`C82E`), 21 puerta, 22 puntos. Campos: 0 estado (bits 7 y 6 activo), 4 tipo, 11-14 vel. y pos. vertical, 18-21 horizontal, 26 casillas que toca, 29/30 postura, 39/40 sprite.
- `C0BD` mapa de 16x14 casillas (37 vacía, bit 7 sólida, 2 puerta abierta). `C243` sala, `C247` casilla de la puerta, `C237` vidas, `C238` hadas, `C239` puntos, `C258-C25D` fuego, `C093` tiempo (BCD), `C045` bits 1-2 jugadores.

## Hack (`fuente/solomon_2p.asm`, montador `build.py`)
- Las rutinas del jugador usan punteros (`PDANA`, `PSTAR`, `PFIRE`...): `ld ix,nn` -> `ld ix,(nn)` ocupa lo mismo, y `ld a,(nn)` -> `call`. La NMI hace una pasada por jugador y deja los punteros como estaban.
- Lo que solo toca el bucle principal (17 bytes) se intercambia con `XSW` (`SETW`). Las tareas de P2 llevan el bit 7 en la cola.
- Objetos de P2 en `CBA0`, `CBD0` y `CC00`; variables en `CB00-CC5F`. Sus sprites, en los huecos E000-E00B, que el juego no usa.
- ROM usada: B160-BFFF y F9A0-FFFF (relleno 00/FF alterno que nadie lee). Libre: ver `build.py`; quedan además 255C-2832 y 1F00-2340.
- Rutinas del original más rápidas, con el mismo resultado: 05B3 (sprites), 0353 (descarta enemigos lejanos), 06A7 (física sin aceleración).

## Pruebas (Linux o WSL: `bash fuente/montar.sh`; luego `python3 fuente/pruebas/...`)
- `reg.py`, `reg_salas.py`: a un jugador, RAM, vídeo y sprites idénticos al original: 5 partidas de 20.000-40.000 fotogramas con fin de partida y 52 salas con salida. La NMI se da tras el mismo número de vueltas del bucle, para quitar el ruido de tiempos.
- `solo2.py`: P2 solo contra P1 en la ROM original. En la mayoría de salas, 900 fotogramas iguales; el resto se separa al morir (un fotograma) o por el orden de tareas.
- `func.py`: una comprobación por función. `estres.py`: robots al azar en las 52 salas con muertes, relevos y salidas. `final.py`: sala 50 y final. `carga.py`: ciclos.
- `carrera.py`: mete la NMI justo al cerrarse una tarea de P2 (la ROM del 24-12 falla 16 de 32; la del 26-12, ninguna). `fuego.py`: hechizo sobre la bola del compañero (8 de 8 mal antes, 0 ahora). Los dos admiten otra ROM: `carrera.py <carpeta> <simbolos.json>`.
- El núcleo Z80 tenía el fallo de `BIT n,(HL)` (escribía en memoria). Corregido el 26-12 y repetidas las pruebas.
- `mreal.lua` y `trucos.lua`: en MAME 0.264. Los `.bat`, con Wine y un MAME ficticio.
- Carga: la NMI pasa de 27.000-47.000 ciclos (original, uno) a 34.000-51.000 (dos). Fotogramas perdidos: menos del 0,1 %.

Lo aprendido y los fallos pendientes: `prompt/PROMPT_SOLOMONS_KEY_2J.md`.
