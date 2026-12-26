# Arcades clásicos a 2 o 3 jugadores a la vez

**Web: https://franciscusm-sketch.github.io/arcade-2-player-mods/**

Parches para jugar a la vez, en el MAME normal, a recreativas que originalmente eran por turnos. También explica cómo se hicieron, con la IA Claude y un *prompt* que ha ido mejorando con cada juego.

| Juego | Jugadores | Estado |
|---|---|---|
| 1942 (Capcom, 1984) | 2 | Completo |
| Arkanoid (Taito, 1986) | 2 | Completo |
| Arkanoid II (Taito, 1987) | 2 | Completo. Con reglas cooperativas propias |
| Bionic Commando (Capcom, 1987) | 2 | Completo |
| Black Tiger (Capcom, 1987) | 2 | Completo |
| Cabal (TAD, 1988) | 3 | Completo (el 3.º necesita [este MAME](https://franciscusm-sketch.github.io/arcade-2-player-mods/juego-cabal.html#mame-para-tres-jugadores)) |
| Commando (Capcom, 1985) | 2 | Completo |
| Flying Shark (Toaplan, 1987) | 2 | Completo |
| Ghosts'n Goblins (Capcom, 1985) | 2 | Jugable |
| Ghouls'n Ghosts (Capcom, 1988) | 2 | Jugable |
| Golden Axe (Sega, 1989) | 3 | Completo (el 3.º necesita [este MAME](https://franciscusm-sketch.github.io/arcade-2-player-mods/juego-goldnaxe.html#mame-para-tres-jugadores)) |
| Green Beret (Konami, 1985) | 2 | Completo |
| Hammerin' Harry (Irem, 1990) | 2 | Completo |
| Kicker / Shao-lin's Road (Konami, 1985) | 2 | Jugable |
| Magician Lord (Alpha Denshi / SNK, 1990) | 2 | Completo, sin jugar aún |
| Pang (Mitchell, 1989) | 3 | Completo, sin jugar aún (el 3.º necesita [este MAME](https://franciscusm-sketch.github.io/arcade-2-player-mods/juego-pang.html#mame-para-tres-jugadores)) |
| R-Type (Irem, 1987) | 2 | Completo |
| Rastan (Taito, 1987) | 2 | Completo |
| RoboCop (Data East, 1988) | 2 | Completo |
| Rolling Thunder (Namco, 1986) | 2 | Completo, sin jugar aún |
| Rygar (Tecmo, 1986) | 2 | Completo |
| Shinobi (Sega, 1987) | 2 | Completo |
| Slap Fight (Toaplan, 1986) | 2 | Completo |
| Solomon's Key (Tecmo, 1986) | 2 | Completo |
| Super Pang (Mitchell / Capcom, 1990) | 3 | Completo (el 3.º necesita [este MAME](https://franciscusm-sketch.github.io/arcade-2-player-mods/juego-spang.html#mame-para-tres-jugadores)) |
| Tiger Road (Capcom, 1987) | 2 | Completo |
| Trojan (Capcom, 1986) | 2 | Completo |

Los ha probado el autor, varios por encima, menos los que dicen «sin jugar aún»: esos solo los han jugado robots. En casi todos solo cambia que se juega a la vez; en **Arkanoid II** cambian también las reglas: las bolas se comparten y nadie muere mientras quede una.

![Hammerin' Harry a dos](docs/img/hharry/juego_a_dos.png)

## Jugar

1. Ten **MAME** y **tu propia copia del juego** (el `.zip` del romset). Aquí no hay ningún juego, solo parches.
2. Entra en la [página Jugar](https://franciscusm-sketch.github.io/arcade-2-player-mods/jugar.html), elige tu zip y descarga el paquete parcheado. Se hace en tu navegador. Sin navegador: `python tools/parchear.py auto tu_juego.zip`.
3. Descomprímelo y abre el `.bat`.

## Qué hay aquí

- `docs/`: la web, los parches (`docs/parches/<juego>/*.ips`) y los lanzadores (`docs/kit/`).
- `contenido/`: los textos de la web, en Markdown.
- `fuente/<juego>/`: el código de cada parche y sus notas técnicas.
- `prompt/`: el prompt completo para convertir otro juego.
- `docs/descargas/` y `fuente/msx-scroll-suave/`: otro proyecto, un [openMSX con scroll suave](https://franciscusm-sketch.github.io/arcade-2-player-mods/msx-scroll-suave.html) (licencia GPL v2).
- `docs/spectrum-sin-clash/` y `contenido/proyectos/zx/`: otro proyecto, un [emulador de ZX Spectrum sin *color clash*](https://franciscusm-sketch.github.io/arcade-2-player-mods/zx-sin-clash.html). La ROM del Spectrum es © Amstrad plc, que permite distribuirla.
- `tools/`: el parcheador de línea de órdenes y los guiones que generan la web.

## Fallos

Este repositorio es un escaparate: no se aceptan aportaciones de código. Si encuentras un fallo en un juego, **[cuéntalo aquí](https://github.com/franciscusm-sketch/arcade-2-player-mods/issues/new?template=fallo.yml)**.

## Aviso

No se incluye ningún fichero de los juegos originales, que pertenecen a sus autores. Los parches solo contienen las diferencias.
