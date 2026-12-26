# Magician Lord

**Alpha Denshi / SNK, 1990** · Neo Geo, set `maglord` · 68000 a 12 MHz · versión del 26-12-2026

Dos magos a la vez, donde antes se jugaba por turnos. El segundo va de rojo, y cada una de sus seis transformaciones tiene también su propio color. Es el primer juego de Neo Geo de esta web.

> **Sin jugar aún.** De momento solo lo han jugado robots, así que puede haber fallos que ninguna prueba ha visto. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

> **Elige dos zip a la vez:** `maglord.zip` y `neogeo.zip` (la BIOS de Neo Geo, la misma para todos sus juegos). El parche no toca la BIOS, pero sin ella no arranca. Si ya la tienes en la carpeta `roms` de tu MAME, basta con `maglord.zip`.

| | |
|---|---|
| ![Castillo, a dos](img/maglord/a_dos_1.png) | ![Fase 3, a dos](img/maglord/a_dos_2.png) |
| ![Palacio, a dos](img/maglord/a_dos_3.png) | ![Uno de los jefes, a dos](img/maglord/jefe.png) |

![Las siete formas de P1 y P2](img/maglord/transformaciones.png)
<p class="pie">El mago y las seis transformaciones: a la izquierda de cada pareja, P1; a la derecha, P2. Los colores de P2 los calcula el montador a partir de los originales.</p>

## Qué cambia en la jugabilidad

| | Original | A dos |
|---|---|---|
| Turnos | alternos | los dos a la vez; con uno, la misma partida que el original |
| Vidas, energía, fuerza, orbes y puntos | de cada uno | de cada uno; los puntos, para quien dispara |
| Si cae uno | se vuelve al último punto de control | reaparece junto al otro en 1 a 3 segundos, con un momento de inmunidad y la fuerza a cero |
| Si caen los dos | — | se vuelve al último punto de control |
| Quedarse sin vidas | turno del otro, o *continue* | el otro sigue; se vuelve con START y un crédito |
| Enemigos | van a por el jugador | van a por el más cercano |
| Puertas, elevadores y libros | los usa el jugador | los usa cualquiera, y el otro va con él |
| Cámara | sigue al jugador | va al punto medio; en vertical manda el de abajo |

La dificultad es la misma, así que a dos es más fácil.

## Cómo se juega

- **START 1** empieza uno; **START 2**, dos (gasta dos créditos).
- El que falta entra cuando quiera con su START y un crédito.
- Si uno frena al otro contra el borde de la pantalla casi un segundo, o se queda fuera por arriba, aparece junto a su compañero.

## Lo interesante

- **Los dos jugaban ya en la primera ROM.** En este juego casi todo son objetos con su propia rutina: jugador, disparos, enemigos. Basta con apuntar de quién es cada uno al crearlo y cargar los datos de su dueño, 14 bytes, antes de moverlo.
- **Quien toca la puerta manda.** El código de puertas, elevadores y libros solo mira a un jugador. En vez de reescribirlo, el que la toca pasa a ser «el jugador» y el código original vale tal cual.
- **Un menú secreto como solar.** La ROM lleva dentro un menú de depuración que en la máquina no puede salir. Sus 4 KB son ahora el código del segundo jugador.
- **El marcador se mueve solo.** Todos los rótulos salen por la misma rutina. Con sumarle un desplazamiento, el marcador de P2 lo escribe el original.
- **El listado no lo contaba todo.** Al desensamblar faltaban unas 9.000 instrucciones de enemigos, y con ellas una veintena de sitios que miraban solo a P1. Aparecieron buscando sus bytes directamente.

## Fallos por el camino

Todos los encontraron los robots, y todos están corregidos.

**La puerta que se tragaba a los magos.** Mientras se cruza una puerta, el juego pone una marca de «escena, sin mandos». Si la cruzaba P2, la marca se guardaba solo en uno de los dos, y al otro lado no volvía el control.

| Antes | Después |
|---|---|
| ![Al otro lado de la puerta no hay nadie](img/maglord/puerta_antes.png) | ![Los dos al otro lado](img/maglord/puerta_despues.png) |

<p class="pie">La misma puerta con los mismos mandos. Para la imagen de la izquierda se ha quitado el arreglo de la versión final: es una sola instrucción.</p>

**El muerto que no terminaba de morir.** A quien se sale de la pantalla se le congela, para que no caiga donde no hay suelo. Si salía justo mientras moría, su muerte no acababa nunca y la partida se quedaba esperando.

**El disparo de más.** Si un jugador dispara y no queda sitio para otro disparo, el juego lo deja pasar. Pero cuatro de los personajes volvían mal de esa rutina y el programa saltaba a cualquier parte. El fallo está en el original, donde no llega a darse; con dos disparando, sí.

**Rescatado del foso.** Juntar a los jugadores cuando uno se queda atrás está bien, salvo si el de abajo está cayendo a un foso: el otro aparecía a su lado, en el aire, y caían los dos.

**El que se quedó en tierra.** Tras vencer al jefe 7, el jugador sale volando detrás de él. Volaba uno y el otro se quedaba mirando.

**La fiesta después del final.** Al terminar el juego, P1 volvía al título y P2 seguía jugando solo.

## Cómo se probó

- **A un jugador, la misma memoria que el original** vuelta a vuelta, con las mismas entradas: 72.000 vueltas en seis partidas, de la fase 1 a la 6. Las fases 7 y 8 no se han comparado.
- **Dos robots,** unas 180.000 vueltas por las 8 fases; las últimas 55.000, con la versión publicada, sin cuelgues.
- Puertas cruzadas por cada jugador, y jefes 1 a 7 vencidos a disparos. Para no alargar la prueba, los jefes empezaban casi sin energía. Con el jefe final se aguantó hasta agotar el tiempo; después, el final completo.
- Entrar a mitad, *GAME OVER* de uno, caída de los dos, continuar con cada START y récord de los dos.
- **Velocidad:** 100 % en las 8 fases.

Todo en MAME 0.264.

## Límites conocidos

- Falta una partida con personas, y escuchar el sonido: las pruebas van en silencio.
- Las fases se han recorrido con robots y volando de puerta en puerta, no jugando cada camino entero.
- Quien reaparece sale encima de su compañero.
- La tarjeta de memoria guarda solo a uno de los dos.

## Código fuente

[`fuente/maglord`]({{REPO}}/tree/main/fuente/maglord): `ml2p.s` (el código nuevo), `ganchos.py` (los parches), `build.py` (el montador), `pruebas/` (los robots) y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/maglord/NOTAS_JUEGO.md).
Se monta con tu propia ROM: `SRCZIP=maglord.zip DSTZIP=salida.zip python3 build.py`. Necesita `binutils-m68k-linux-gnu`.
