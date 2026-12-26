# R-Type

**Irem, 1987** · set `rtype` (World) · NEC V30 a 8 MHz (placa Irem M72) · versión del 23-12-2026

Dos R-9 contra el imperio Bydo, cada una con su force, sus bits y su rayo. El original es **por turnos**.

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

| | |
|---|---|
| ![Las dos naves](img/rtype/dos_con_force.png) | ![Cada una con su arma](img/rtype/armas.png) |
| ![Fase 2 a dos](img/rtype/fase2.png) | ![Fase superada](img/rtype/fase_superada.png) |

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito, y así vuelve también quien agota las vidas.
- P1 es la nave blanca y azul; P2, la verde y naranja. Velocidad, misiles, bits, force, láser y rayo son de cada una.
- Si cae una, la otra sigue: ni se para la música ni se vuelve atrás. Al segundo y medio reaparece a su lado, sin armas, con 3 segundos de inmunidad.
- Si caen las dos, se vuelve al punto de control.
- Los enemigos apuntan a la más cercana. Cada force solo se engancha a su nave.

## Lo interesante

- **Sin intercambio de contexto:** P2 tiene su propia copia de todo el código del jugador. El montador la genera desde tu ROM y cambia 418 instrucciones.
- **75 sitios** donde un enemigo mira al jugador leen ahora al objetivo más cercano, que solo se calcula cuando alguien pregunta.
- **Una rejilla de 16 × 16 casillas** descarta los choques imposibles.
- **El código nuevo caía detrás del programa de sonido,** que el juego copia entero al arrancar: hubo que limitar esa copia.
- **¿Cuándo han caído las dos?** En el segundo golpe, no al acabar la explosión. Si la primera vuelve mientras la segunda aún explota, la partida sigue con el avance y la música ya parados.
- **Las naves de P2 se dibujan detrás.** Los únicos sprites libres quedan por debajo de los enemigos: se montan ahí y, si queda sitio, se suben delante al cerrar cada fotograma.

## Cómo se probó

- **A un jugador, idéntico al original**, comparando la memoria vuelta a vuelta con las mismas entradas. Desde los 16 puntos de control.
- **P2 solo contra el P1 original:** se comporta igual. En las 8 fases.
- Dos robots por las 8 fases, el final y parte de la segunda vuelta, con los jefes matados de verdad, en MAME 0.264.
- Unas 390 muertes, entrando y saliendo, sin ningún bloqueo.
- Repaso del 26-12-2026 con lo aprendido en los demás juegos: GAME OVER del último en caer, firma del récord en los dos órdenes y una partida entera sin tocar los mandos. Todo bien, así que el parche no cambia.

## Límites conocidos

- Con los dos armados al máximo y disparando sin parar se pierde entre el 0,2 y el 7 % de los fotogramas; en la fase 5, el 12 %.
- Si hay muchos colores en pantalla, la force de P2 puede salir naranja.
- Los puntos de quien vuelve con otro crédito empiezan de cero.

## Código fuente

[`fuente/rtype`]({{REPO}}/tree/main/fuente/rtype): `rt2p.asm`, `build.py`, `paleta.py`, las pruebas y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/rtype/NOTAS_JUEGO.md).

Se monta solo con eso y tu ROM: `python3 build.py rtype.zip salida` (necesita `nasm` y el módulo `capstone` de Python). La primera vez desensambla el juego, porque ese listado sale de la ROM y no se publica.
