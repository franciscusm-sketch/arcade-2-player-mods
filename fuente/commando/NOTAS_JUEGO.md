# Commando (Capcom, 1985) a 2 jugadores simultáneos: notas

Set `commando` (World). MAME sin modificar; mismos nombres y tamaños de ROM. Cambian `cm04.9m` y `cm03.8m`.

## Uso
- `COMMANDO_2P/JUGAR_COMMANDO_2P.bat`: arrastra `mame.exe` una vez; luego basta con abrirlo.
- `COMMANDO_2P/PROBAR_CON_TRUCOS.bat`: igual, con trucos (Tab > Cheat): vidas, granadas, invencible P1/P2, puerta fácil, saltar de zona, créditos.
- START2 con 2 créditos empieza a dos; START2 con 1 crédito entra a mitad. El que agota sus vidas vuelve con su START y un crédito.

## Reglas a dos
- Inmunidad de 2,5 s al reaparecer (parpadeo), junto al compañero. La música no se corta si el otro sigue en pie.
- Caen los dos: -1 vida cada uno y se repite el tramo, como en el original.
- La pantalla avanza con el que más empuja y no deja atrás al otro. Si alguien frena el avance 1,5 s, se reúne con el compañero.
- Enemigos: apuntan al vivo más cercano. Puntos, granadas, vidas y vida extra de cada uno. Sin fuego amigo.
- Salida de zona y helicóptero final: los dos. Textos: el juego original no permite saltarlos (son automáticos).
- READY y GAME OVER sin PLAYER n; en la entrada de nombres sí se dice de quién es el turno (los dos entran en la tabla).
- Presentación: el jugador verde junto al azul y rótulo PLAYERS. Helicóptero (inicio y tras el fuerte final): saltan los dos, uno por cada lado.
- A dos no se dibujan las medallas de zona: ese sitio es el marcador de P2.

## Límites conocidos
- El modo de prueba oculto (disparo durante el arranque) se ha eliminado: su ROM (3ABA-3FFF) es la del hack.
- El modo alterno original se sustituye por el simultáneo.
- Con la pantalla llena puede ir algo más lento: media 98 % de velocidad con dos robots disparando siempre; peor segundo, 82 %. A uno, 100 %.

## Máquina
Z80 a 3 MHz (50.304 ciclos por fotograma), opcodes cifrados: `op = b&11h | (b&E0h)>>4 | (b&0Eh)<<4`; datos sin cifrar; byte 0 sin cifrar.
La RAM no puede ejecutar código (AS_OPCODES solo cubre 0000-BFFF). IM 0: `rst 10h` en la línea 240; toda la lógica va dentro de la
interrupción y el bucle principal (8000) solo consume tareas. Color de sprites en PROM: 4 paletas (0 = P1, 3 = P2 verde).

## Direcciones
- Estado `E000/E001` (3/4 = jugando). `E002` contador. `E003` START/monedas, `E004` P1, `E005` P2, `E019` jugador, `E01A` partida a 2, `E030` créditos.
- Jugador `E100` (+0 estado FF vivo, 3F muere, 0 nada; +1/+2 dirección; +3 X; +5 avance; +19 quieto; +22 gesto de granada; +26 saliendo; +30 forma).
- Granada `E140`; balas `E200` (6 de P1 + 8 enemigas, 32 bytes); objetos `E500` (8); enemigos `E600` (8); obstáculos `E800` (16 bytes); helicóptero `E160`.
- `EDA0` vidas, `EDA2/3` posición, `EDA5/6` vida extra, `EDA8` granadas, `EDA9` zona. Puntos `EE91` (P1), `EE94` (P2). Récords `EE00`.
- Colas: tareas `ED00-ED3F` (`ED80` escribe, `ED82` lee), sonido `ED40-ED5F`. Avance `E057`, píxeles `E062`, scroll `E05B/C` y `EF00`.
- Rutinas: 07FC jugando, 8939 jugador, 931D disparo, 9100 granada, 8E9A balas, 0F9E enemigos, 272F objetos, 6CE2 dirección hacia el jugador,
  9F09 scroll, 9F8B carga de fondo, 851C puntos, 8906 crear jugador, 086C muerte, 0E05 récords.
- Sprites: `FE04` explosión, `FE30` obstáculos, `FED8` enemigos, `FF38` jugador, `FF44` granada, `FF48` balas. Ninguno siempre libre.

## Hack (`trabajo/hack/commando2p.asm`)
- 52 parches y 2.815 bytes nuevos repartidos en huecos (`libre.json`): modo de prueba, código muerto y entradas de tabla inalcanzables. Quedan 350.
- RAM `EA00-EBFF`: objeto de P2 `EA00`, granada `EA20`, balas `EA40`, variables `EB00` (ver `equ`).
- E100 = jugador *principal*; EA00 = *sombra*. La rutina del jugador (relativa a IX/IY) se llama dos veces. Para disparo, granada y objetos
  hay un intercambio de 10 bytes; en fotogramas impares los objetos y enemigos ven a la sombra. Si el principal agota vidas, relevo permanente.
- Autor de cada baja en +29 (enemigos, objetos) y +15 (obstáculos); los puntos se encolan con el jugador en el bit 7.
- Sprites de P2 en un búfer, copiados cada fotograma a huecos libres y devueltos al empezar el siguiente.
- Salto del helicóptero: el soldado original es `E420` (sprites `FE3C`); el otro es su copia en espejo en `FE04-FE0F` (`HESP`).
- Si la cola de tareas se acumula, la lógica cede un fotograma (`TICK`).

## Pruebas (`trabajo/`, Linux o WSL: `bash montar.sh`, `bash probar.sh`)
- Regresión a uno: 4 partidas de 25.000 fotogramas, RAM, vídeo y sprites idénticos.
- `funciones.py`: 36 comprobaciones. `estres.py`: 150.000 vueltas y 591 muertes sin cuelgues con la ROM final (420.000 más con versiones previas).
- Zonas 1-8 y final recorridas a dos. MAME 0.264 real: partida a dos, relevo y fin de partida. Los `.bat`, con Wine.

## Repaso del 26-12-2026
- Núcleo Z80 del emulador corregido (`BIT n,(HL)` ya no escribe en memoria; igual que en Rygar). Repetidas regresión a uno (4 × 25.000, OK), `funciones.py` (36 OK) y estrés: resultados idénticos a los del núcleo antiguo. La ROM no cambia.
- `funciones.py` avisa de **una escritura en ROM en 9BFE**: es del original. Si se agota el tiempo de la entrada de nombre, salta a 9BF5 sin cargar IY y hace `ld (iy+2),0` con el IY que quedara (en el original, E064, a RAM; a dos, en ese camino, 0000, a ROM). La placa ignora la escritura: inofensivo, no se toca.
- `estres.py 150000 1 2 3` (445.000 vueltas, 1.882 muertes) da 8 avisos de "25 s sin avanzar": el robot al azar no encuentra el paso entre los búnkeres de la zona 6 (avance C050). Guiado al hueco de la derecha avanza, a uno y a dos. No es fallo del juego.
- Publicado en `fuente/commando` del repositorio con `asm.py`, `z80dis.py` y `libre.json`: se monta solo y da el mismo CRC.
