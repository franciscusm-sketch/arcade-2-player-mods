# Black Tiger 2P: notas técnicas

Fuente: `fuente/hack/bt2p.asm`. Se monta con `fuente/montar.sh`. Listado del original: `fuente/bt.lst.gz`.

## Ficha
- Set `blktiger` (US), driver `capcom/blktiger.cpp`. Z80 a 6 MHz sin cifrar, 100.608 ciclos por fotograma, IRQ en VBLANK (IM 1).
- ROM fija 0000-7FFF (`bdu-01a`) y 16 bancos de 16K en 8000-BFFF (puerto 1; copia en `E0E3`; `034B` cambia de banco).
- 8751: solo responde una tabla de 16 bytes. Sumas de protección en 0AB4, 0B4E y 5CF7 (0x21 bytes cada una): **no parchear ahí**.
- Núcleo de tareas cooperativo (0116/0300 ceden). La tarea 0 es la partida: bucle `1B49` (apariciones) → `1E17` (jugador, banco 7 `8000`) → `A0B9` (cuchillos) → `2ECE` (objetos).
- **Si la tarea 0 no cede nunca, las demás (textos, puntos, tiempo) no corren.** Por eso el hack cede uno de cada 8 fotogramas cuando va cargado.
- Tras `call 0300` el banco puede haber cambiado: dormir solo desde ROM fija.

## Variables originales
`F400-F4FF` jugador (F402/F404 posición en pantalla, F40E vitalidad, F412 salto, F418 cayendo, F419 poste, F424 inmunidad, F440 látigo) ·
`F3A0` vidas, `F3A1` fase, `F3A2-A6` zenny en pantalla, `F3A7` zenny, `F3AA` llaves, `F3AC` arma, `F3AD` armadura, `F3AF` pociones, `F3B1/B2` tiempo, `F3B6` vitalidad máxima ·
`E030/E032` cámara (byte alto primero) · `E900` jugador del turno · `E905` inmune · `E908` atrapado · `E90D` modo de jefe · `E90E` fin de fase · `E02F` jefe muerto · `E1E8/E1F0` puntos.
Objetos: `F520` (33 × 32 bytes), `F940` (15 × 48), jefes `FB60` (modo 2) y `FAA0` (modo 3). Cuchillos `FCA0` (9 × 32).

## Diseño
- **Contexto simétrico:** `SETCTX(n)`; 148 bytes por jugador en `F0A0` y `F134` (almacén de P2 del modo alterno).
- **Cámara virtual por jugador:** el original mueve el scroll, no al jugador. Cada uno guarda su scroll (`VC`) y su código corre sin cambios; la cámara real es el punto medio. Mientras tanto la IRQ usa la copia `RCS`.
- **Enemigos:** se mueven una vez, apuntando al más cercano (`TGT`), y luego se miran los choques de cada jugador (`PASB`) con el banco del objeto puesto.
- **Autor de los puntos:** `AUT` (`EA70`), un byte por objeto; en la cola de tareas, bit 7 del parámetro.
- **Sprites de P2:** `FF9C-FFC3`; con jefe en modo 2, `FF5C`; en modo 3, `FF1C`. Escudo `FFC8`, chispa `FFCC`, cuchillos `FE88`.
- **Paleta de P2:** la 7; con jefe en modos 2 y 3, la 5. Se guarda la original y se devuelve (`SETPAL`).
- RAM del hack: `F0A0-F39F`, `E600-E71F`, `EA70-EA9F`. ROM libre: 117 bytes fijos y 288 en el banco 7.

## Fallos encontrados por el camino
- Sprites `FF9C-FFC3` y paleta 7 parecían libres en las 8 fases: los usan los jefes grandes. Los robots mataron a los 8 jefes sin avisar de que se dibujaban a medias; se vio en las capturas (`paletas.py`).
- Plantillas de objetos copiadas con el banco equivocado (en los choques hay que poner el del objeto).
- Valor absoluto con el acarreo en vez del signo: el límite de separación no funcionaba con coordenadas negativas.
- Fallo del original en `0:B4C9` (cambia el guion de un hueco ya reutilizado): protegido solo a dos.

## Pruebas (`fuente/t`)
`reg.py` un jugador contra la original · `funciones.py`, `func2.py` reglas · `zonas.py` robots por zona · `jefes.py` · `paletas.py` · `trucos.py` · `cam.py` · `ritmo.py`, `carga.py` velocidad · `mame_real.lua`.

## Pendiente
El usuario lo ha probado por encima en su GroovyMAME 0.287 (26-12-2026): bien, a falta de pulir fallos que aún no ha concretado.
Paquete HBMAME, solo si lo pide. Cómo seguir, decisiones y dónde mirar según el fallo: `prompt/PROMPT_BLACK_TIGER_2J.md`.
