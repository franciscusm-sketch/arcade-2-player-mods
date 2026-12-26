# Jugar

## Lo que necesitas

- **MAME** para Windows. Funciona con cualquier versión reciente (se probó con la 0.264 y posteriores). Para jugar **a tres** en Cabal, Golden Axe, Pang y Super Pang hace falta además [este MAME ya preparado](juego-cabal.html#mame-para-tres-jugadores).
- **El romset original** de cada juego, en `.zip`, con el nombre que usa MAME (por ejemplo `hharry.zip`). Vale tanto un romset *merged* (el padre con sus clones dentro) como *split*.

## Parchear en el navegador

Elige tu `.zip`. El parcheador busca las ROM que hay que cambiar **por su contenido** (CRC), así que da igual cómo se llamen o en qué carpeta del zip estén. Comprueba que son la versión exacta, aplica el parche y te da un paquete listo para jugar. Todo ocurre en tu ordenador: el juego no se sube a ningún sitio.

{{PARCHEADOR}}

El paquete trae:

```
<Juego>_2J/
  JUGAR_<JUEGO>_2J.bat      ábrelo para jugar
  PROBAR_CON_TRUCOS.bat     igual, con trucos (TAB > Cheat dentro del juego)
  roms/<set>.zip            tu romset con las ROM modificadas
  cheat/<set>.xml           trucos: vidas, inmunidad, saltar de fase...
```

Si tu romset es *split* (el clon por un lado y el juego padre por otro), elige **los dos zip** a la vez. Es el caso de Ghosts'n Goblins (`gngb.zip` + `gng.zip`) y Golden Axe (`goldnaxe1d.zip` + `goldnaxe.zip`).

**Magician Lord** es de Neo Geo y necesita además la BIOS, `neogeo.zip`. Elígela junto a `maglord.zip`, o tenla en la carpeta `roms` de tu MAME.

## Controles

| | Jugador 1 | Jugador 2 |
|---|---|---|
| Moneda | 5 | 6 |
| START | 1 | 2 |
| Mover | flechas | R, F, D, G |
| Botones | Ctrl, Alt, Espacio | A, S, Q |

Son las teclas por defecto de MAME. Con dos mandos, MAME los asigna solo.

- **START 1:** empieza uno solo (el juego original, tal cual).
- **START 2 con 2 créditos:** empiezan los dos.
- **START del otro a mitad de partida:** entra junto a su compañero (1 crédito). Sirve también para volver tras quedarse sin vidas.

## Sin navegador (Python)

```
python tools/parchear.py hharry ruta/a/hharry.zip
```

Crea el mismo paquete en la carpeta actual. Necesita Python 3, sin nada más.

## Si algo no va

- **"Este zip no tiene las ROM de ningún juego de la lista":** puede que tu romset sea de otra versión del juego. El parcheador te dice qué fichero no coincide.
- **MAME se queja de que faltan ficheros:** en romsets *split*, añade también el zip del juego padre.
- **¿Un fallo dentro del juego?** [Avísame]({{ISSUE}}).

## ¿Y en una placa de verdad?

Casi todos los parches están pensados para funcionar también en el hardware original. Solo cambian las ROM de programa, sin tocar nada más de la placa. Quien se atreva a grabarlos en EPROM y ponerlos en su placa JAMMA debería poder jugarlos, pero **no se ha probado en ninguna placa real**.

- El parcheador te da las ROM modificadas dentro de `roms/<juego>.zip`, con los mismos nombres y tamaños que las originales. Puedes grabarlas en EPROM nuevas, o borrar y regrabar las tuyas.
- En 1942 cambia también una PROM de color.
- Cabal, Pang y Super Pang a tres necesitarían un circuito para el tercer mando, que la placa no tiene.
- Golden Axe a tres jugadores necesita, además, conectar un tercer mando a la entrada libre de la placa (la misma que usa *Bullet*, otro juego de Sega de esa placa para tres jugadores).
