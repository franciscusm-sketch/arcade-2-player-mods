# Trojan

**Capcom, 1986** · set `trojan` (US set 1) · Z80 a 3 MHz con bancos · versión del 26-12-2026

Dos guerreros con espada y escudo en las calles en ruinas. El original es **por turnos**; el parche los pone **a la vez**.

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

| | |
|---|---|
| ![Zona 1 a dos](img/trojan/zona1_a_dos.png) | ![Zona 2 a dos](img/trojan/zona2_a_dos.png) |
| ![Zona 3 a dos](img/trojan/zona3_a_dos.png) | ![Zona 6 a dos](img/trojan/zona6_a_dos.png) |

## Qué cambia en la jugabilidad

| | Original | A dos |
|---|---|---|
| Turnos | uno detrás de otro | los dos a la vez |
| Al caer uno | se repite el tramo | el otro sigue y el caído vuelve a su lado, con unos 3 segundos de inmunidad |
| Al caer los dos | – | se repite el tramo |
| Vidas, energía, puntos y vida extra | de cada uno | de cada uno |
| Créditos | comunes | comunes; la pantalla de continuar dice cuántos quedan |
| Puntos de un enemigo | del que juega | de quien lo mata |
| Premios de fin de fase | del que juega | para los dos |
| Continuar | sigue el que perdió | sigue quien pulse su START; el otro puede entrar después con otro crédito |

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito, y así vuelve también quien agota las vidas.
- Cada uno tiene su barra de energía, sus vidas y sus puntos.
- Si cae uno, el otro sigue y el caído reaparece a su lado. Si caen los dos, se repite el tramo.
- La pantalla avanza con el que va delante. Si el otro se queda fuera o frena el avance, se reúne con él sin perder vida.
- Los premios de fin de fase son para los dos. Cada enemigo va a por uno de los dos, y los dos firman su récord.
- P2 va de rojo y dorado. No hay fuego amigo.

## La pantalla de continuar

El original escribe siempre PUSH START BUTTON, aunque no queden créditos. INSERT COIN solo sale si no hay ninguno, pero no se borra al meter la moneda, y acaban los dos mensajes a la vez. A dos no se sabía quién podía seguir. Ahora sale un solo mensaje, los créditos que quedan y un letrero en cada lado. A un jugador se deja como estaba.

| Antes | Sin créditos | Con un crédito |
|---|---|---|
| ![Los dos mensajes a la vez](img/trojan/continuar_antes.png) | ![Insert coin, credit 00](img/trojan/continuar_sin.png) | ![Push 1P or 2P start, credit 01](img/trojan/continuar_con.png) |

## Lo interesante

- **El código nuevo corre en la RAM:** esta placa lo permite. Se llama desde cualquier banco de ROM y puede cambiar sus propias instrucciones.
- **El objetivo es el autor:** al morir un enemigo, el mismo byte que decía a quién perseguía pasa a decir quién lo mató.
- **P2 ocupa el sitio de un enemigo ausente** en la lista de sprites. Dibujarlo pasó de 5.000 ciclos a 300.
- **Una cámara que clavaba al jugador en el centro:** el original mueve el fondo en vez del muñeco. A dos, cada uno se mueve siempre y luego se resta a los dos lo que haya avanzado la pantalla, también a sus cajas de golpe.
- **Rutinas del original reescritas:** dibujo, enemigos y choques con el mapa son más rápidos a dos. Cada una se comparó con la original con miles de datos al azar, para comprobar que da el mismo resultado.
- **La misma placa a dos velocidades:** en MAME 0.264 va a 60 Hz y en el 0.289, a 55,4. Son un 8 % más de ciclos por fotograma, y a dos se nota.
- **Relleno que no lo era:** 6 bytes `FF` eran el final de un texto y otros 2 se leían como mapa.

## Cómo se probó

- **A un jugador, idéntico al original**, comparando la memoria vuelta a vuelta con las mismas entradas. 5 partidas de 25.000 fotogramas.
- **P2 solo contra el P1 original:** se comporta igual. En 15 de 18 partidas; en las otras 3, solo cambia una fracción de píxel de un enemigo.
- Dos robots por las 12 fases, el final y la segunda vuelta. Partida a dos en MAME 0.264.
- El autor lo ha jugado por encima en GroovyMAME 0.287, en Windows. La pantalla de continuar nueva está probada con guiones, también en MAME 0.264.

## Límites conocidos

- Los robots solo han vencido peleando a los jefes de las fases 1 a 4; al resto de fases se llegó con saltos.
- Las ventanas, los barriles y las trampas atienden a un jugador cada vez: al que ataca y, si no, por turnos muy cortos.
- P2 no sale en la presentación, en el mapa entre fases ni en el final.
- 90–98 % de velocidad de media; con la pantalla llena, el peor segundo baja al 50 %.

## Código fuente

[`fuente/trojan`]({{REPO}}/tree/main/fuente/trojan): `trojan2p.asm`, `build.py`, su ensamblador (`asm.py`, `z80dis.py`) y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/trojan/NOTAS_JUEGO.md).
