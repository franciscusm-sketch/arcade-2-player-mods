# Green Beret

**Konami, 1985** · set `gberet` · Z80 a 3 MHz · versión del 23-12-2026

También conocido como Rush'n Attack. Un segundo soldado, de blanco, con su propio cuchillo.

> **Todavía sin jugar por el autor.** Está probado con robots y comprobaciones automáticas en MAME, no por personas. Si encuentras un fallo, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

| | |
|---|---|
| ![P2 se une a la partida](img/gberet/union_p2.png) | ![P2 con arma especial](img/gberet/arma6_p2.png) |

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito, y así vuelve también quien agota las vidas.
- Vidas, puntos, armas y munición son de cada uno. Sin fuego amigo.
- Si cae uno, a los 2 segundos cae junto al compañero, en su mismo piso, con 3 segundos de inmunidad. Pierde el arma especial.
- Los enemigos van a por el que esté en su piso y, si no, al más cercano.
- Si el de atrás frena al otro 1,5 segundos, se reúne con él. Los dos firman su récord.

## Lo interesante

- **La ROM estaba llena:** 420 bytes libres para 2.100 de código. Salieron de la comprobación del arranque, de un truco oculto de teclado y de **dos rutinas de dibujo reescritas más cortas**.
- **Solo se intercambian 70 bytes:** disparos y cuchillo de cada jugador se eligen con un puntero.
- **Treinta vueltas por segundo:** la lógica corre un fotograma sí y otro no, así que hay el doble de tiempo.
- **Un fallo que solo vio una prueba:** P2 recibía 40 puntos donde P1 recibía 200, por un registro perdido.

## Cómo se probó

- **A un jugador, idéntico al original**, comparando la memoria vuelta a vuelta con las mismas entradas. 98.000 vueltas.
- **P2 solo contra el P1 original:** se comporta igual.
- 40 partidas con robots, juntos y en desacuerdo, en las 8 fases. Partida a dos en MAME 0.264.

## Límites conocidos

- El arranque ya no comprueba la RAM ni la ROM.
- La escena entre fases no se puede saltar (tampoco en el original).
- Media del 99–100 % de velocidad; con la pantalla muy llena, el peor segundo baja al 77 %.

## Código fuente

[`fuente/gberet`]({{REPO}}/tree/main/fuente/gberet): `gberet2p.asm`, `build.py`, `libre.json` y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/gberet/NOTAS_JUEGO.md).
