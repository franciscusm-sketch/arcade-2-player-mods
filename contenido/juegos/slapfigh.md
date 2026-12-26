# Slap Fight

**Toaplan / Taito, 1986** · set `slapfigh` (A77, clon de `alcon`) · Z80 a 6 MHz · versión del 26-12-2026

Dos naves, la segunda celeste, en el matamarcianos de armas acoplables de Toaplan. El original es **por turnos**; el parche los pone **a la vez**.

> **Jugado por el autor por encima, no a fondo.** Va bastante bien, pero puede quedar algún fallo por pulir. Si encuentras uno, [cuéntalo aquí]({{ISSUE}}).

{{PARCHEADOR}}

| | |
|---|---|
| ![Slap Fight a dos](img/slapfigh/a_dos_1.png) | ![Slap Fight a dos](img/slapfigh/a_dos_2.png) |

## Qué cambia en la jugabilidad

Las reglas son las del original; solo se añade un compañero.

| | Original (por turnos) | A dos |
|---|---|---|
| Al morir | Se corta la música y se repite el tramo | Reapareces **junto al compañero**, con 3 segundos de inmunidad (parpadeas). La partida y la música siguen |
| Al reaparecer | Pierdes las armas | Igual: conservas solo el cursor en SPEED si tenías estrellas |
| Si caen los dos | — | Cada uno pierde una vida y se repite el tramo |
| Estrellas | Mueven tu cursor de armas | Mueven el de **quien la toca** |
| Armas y alas | Tuyas | Cada uno elige las suyas; podéis llevar naves distintas |
| Puntos y vidas extra | Tuyos | De **quien da el golpe** |
| A quién apuntan | A la única nave | **A la más cercana** |
| Fuego amigo | No hay | Tampoco |
| Sin vidas | Fin de tu partida | GAME OVER en tu fila; vuelves con tu START y un crédito, con 0 puntos |
| Mini-nave secreta | Ayuda a quien la saca | Ayuda a los dos y sus puntos se reparten |

- **Las estrellas no se comparten** a propósito: repartirlas es la parte cooperativa. Quien coge todas se queda con todas las armas y deja al otro desnudo.
- Con un solo jugador nada de esto se aplica: es el juego original.

## Cómo se juega

- **START 2** con 2 créditos empieza a dos. El que falta entra a mitad de partida con su START y un crédito.
- P1 es la nave blanca; P2, la celeste, cada uno con su mando.
- Abajo hay dos filas de vidas y armas: la última es de P1 y la de encima, de P2.
- Al final firman los dos, y arriba sale 1UP o 2UP según a quién le toque.

![Las dos firmas](img/slapfigh/firmas.png)
<p class="pie">Primero firma el último en caer y después el otro. Las puntuaciones están puestas a mano para la foto.</p>

## Lo interesante

- **Código escondido en la ROM de sonido:** la principal estaba llena. El procesador de sonido copia el parche a la memoria compartida al arrancar.
- **Un juego que se vigila:** relee unos 40 bytes de su propio código por todas partes y se cuelga si cambian. El montador se niega a tocarlos.
- **La otra mitad de los sprites:** la placa dibuja 512 y el juego usaba 256. P2 usa los demás.

- **Un segundo mando que ya existía:** la mini-nave que aparece al coger 25 estrellas se puede manejar, según el código, con el mando de P2 en los muebles de mesa. Es un ayudante, no un segundo jugador, así que no sirvió de base.

## Fallos por el camino

![Los puntos antes y después](img/slapfigh/puntos_antes_despues.png)
<p class="pie">La misma partida automática antes y después del arreglo. P1 (blanca) <b>no dispara ni una vez</b>, y aun así llevaba 18.250 puntos: eran de los misiles de P2. Ahora tiene 220, los de las estrellas que ha tocado.</p>

- **Puntos al otro (26-12):** los misiles teledirigidos apuntan el golpe por su cuenta, sin pasar por la rutina de choques, y algunos enemigos grandes pagan varios fotogramas después. Los robots y 60 comprobaciones lo daban todo por bueno; salió al hacer que disparara solo uno.
- **Nadie podía entrar tras batir el récord:** el juego marca el récord en el mismo dato que dice «se está jugando», y el parche esperaba un valor exacto.
- **Una prueba que mentía:** las primeras comparaciones con el original decían «idéntico»… con la nave congelada en una explosión. Desde entonces cada prueba imprime también muertes, áreas y puntos.

## Cómo se probó

- **A un jugador y con P2 solo, idéntico al original:** 7 partidas de 44.000 vueltas de cada tipo.
- 60 comprobaciones de funciones y robots a dos por las 40 áreas.
- **De quién es cada baja:** 3.616 enemigos derribados con un solo jugador disparando, y ninguno puntuó al otro.
- En MAME 0.264: 9.000 fotogramas a dos al 99,9 % de velocidad. Después, **probado por el autor** en su MAME (la versión del día 25).

## Límites conocidos

- Se pierden el modo de servicio y el modo por turnos.
- El secreto de morir sin puntuar solo funciona jugando uno solo.
- A dos, la mini-nave aliada no se maneja con el segundo mando.
- MAME pide aparte una pieza interna del microcontrolador (`m68705p5`). El parcheador la saca de tu propio zip.
- El juego está dentro del zip de `alcon`. Si tu romset es *split*, elige `slapfigh.zip` y `alcon.zip`.

## Código fuente

[`fuente/slapfigh`]({{REPO}}/tree/main/fuente/slapfigh): `slap2p.asm`, `build.py` y [`NOTAS_JUEGO.md`]({{REPO}}/blob/main/fuente/slapfigh/NOTAS_JUEGO.md).

Para montarlo basta Python 3: descomprime tu `alcon.zip` en una carpeta y ejecuta `python3 build.py <esa carpeta> <salida>`. Comprueba que la ROM es la A77.
