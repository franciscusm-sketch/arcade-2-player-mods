# Arkanoid II

**Taito, 1987** · set `arknoid2` (World) · dos Z80 a 6 MHz · versión del 26-12-2026

Dos naves, la segunda turquesa, y las bolas de los dos en el mismo muro. El original es **por turnos**; el parche los pone **a la vez**.

> **Todavía sin jugar por el autor.** Está probado con robots y comprobaciones automáticas en MAME, no por personas. Si encuentras un fallo, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

| | |
|---|---|
| ![Arkanoid II a dos](img/arknoid2/a_dos_1.png) | ![Arkanoid II a dos](img/arknoid2/a_dos_2.png) |

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito, y así vuelve también quien agota las vidas.
- Una bola toma el color de la última nave que la toca, y sus puntos son para ese color.
- Mientras quede alguna bola no muere nadie: aunque solo queden del otro, puedes tocar una y recuperarte.
- Cuando cae la última, **solo pierde vida quien no es del color de esa bola**.
- Al multiplicarse, las bolas salen en colores alternos. El láser, la nave ancha y demás son solo para quien coge la cápsula.
- P1 juega con el ratón o las flechas y P2 con otro ratón o con D y G. Para continuar: fuego + START.

## Lo interesante

- **Bolas con dueño:** en vez de repetir el juego para cada uno, como en el primero, aquí hay un solo montón de bolas y se apunta de quién es cada una.
- **Una cápsula que no habría salido nunca:** la que multiplica las bolas solo aparecía con una en juego, y a dos siempre hay al menos dos.
- **Animaciones a la vez:** mientras la nave de P1 aparece o explota, la de P2 es una copia desplazada y con otro color.

## Cómo se probó

- **A un jugador, idéntico al original** en las 34 rondas y 180.000 fotogramas.
- **P2 solo contra el P1 original:** 11 de 12 partidas iguales; en la otra, un fotograma de diferencia.
- Robots con unas 380 muertes, los dos jefes, el final y las firmas. En MAME 0.264, partida a dos.

## Límites conocidos

- Con 20 o 32 bolas el juego va a la mitad de velocidad. El original también se frena, algo menos con 20.
- Ya no hay partida por turnos: START 2 es siempre a la vez.

## Código fuente

[`fuente/arknoid2`]({{REPO}}/tree/main/fuente/arknoid2): `ark2_2p.asm`, `build.py` y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/arknoid2/NOTAS_JUEGO.md).
