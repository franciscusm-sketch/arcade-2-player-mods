# Bionic Commando

**Capcom, 1987** · set `bionicc` (Euro) · 68000 a 12 MHz · versión del 26-12-2026

Dos comandos con brazo biónico. El segundo lleva la chaqueta roja, con los gráficos que Capcom ya había dibujado para él.

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

| | |
|---|---|
| ![Bionic Commando a dos](img/bionicc/a_dos_1.png) | ![Bionic Commando a dos](img/bionicc/a_dos_2.png) |

> **Corregido el 26-12-2026** (sin rejugar aún por el autor): si el segundo jugador bajaba en paracaídas sin pulsar nada, el paracaídas se quedaba congelado en pantalla. Si te descargaste la versión anterior, vuelve a aplicar el parche a la ROM original.

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito, y así vuelve también quien agota las vidas.
- Vidas, arma, brazo, puntos y vida extra son de cada uno.
- Quien cae vuelve en **paracaídas**, sin parar la fase, con 3 segundos de inmunidad.
- La cámara sigue a quien empuja. Quien se queda fuera baja en paracaídas junto al otro, sin perder vida ni arma. Los fosos sí matan.
- El premio de fase es para los dos, y en el récord firman los dos a la vez.

## Lo interesante

- **El modo a dos ya estaba en la ROM, a medias.** Capcom dejó una segunda ficha de jugador, su brazo, su color, enemigos que eligen entre los dos y una cámara para dos. Oficialmente el juego es por turnos.
- **Despertarlo:** hubo que dar a P2 mando, balas, vidas y puntos, y enseñárselo a unas 20 rutinas que solo miraban al primero.
- **Dos erratas del original:** en la parte del segundo jugador, que nadie llegó a probar, había dos saltos al revés.

## Cómo se probó

- **A un jugador, idéntico al original**, también en sprites y textos: 66.000 vueltas en las 5 fases.
- **P2 solo contra el P1 original:** idéntico.
- Salida de las 5 fases y final con los dos, con P2 solo y con uno en paracaídas. Robots en todas las fases, en MAME 0.264.
- Bajar en paracaídas sin tocar el mando, cada uno y los dos a la vez: no queda ningún sprite olvidado.

## Límites conocidos

- El tiempo es común: si se agota, los dos pierden una vida.
- El brazo no engancha ni golpea al compañero.
- Desaparece el modo por turnos.
- No se ha revisado el sonido a dos.

## Código fuente

[`fuente/bionicc`]({{REPO}}/tree/main/fuente/bionicc): `bc2p.s`, `build.py` y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/bionicc/NOTAS_JUEGO.md).
