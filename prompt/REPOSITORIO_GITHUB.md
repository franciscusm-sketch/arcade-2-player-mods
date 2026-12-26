# Repositorio de GitHub: cómo está hecho y cómo actualizarlo

Léelo en vez de explorar el repositorio. Basta para cambiar un juego o añadir otro. Si cambias la estructura, corrige este fichero.
Manda la copia de `D:\CLAUDE\ROMS\prompt global`; la de `prompt/` en el repositorio es para que se vea en público.

- **Repositorio (público, rama `main`):** `franciscusm-sketch/arcade-2-player-mods`
- **Web:** https://franciscusm-sketch.github.io/arcade-2-player-mods/ · sale de `docs/` y tarda 1 o 2 minutos en actualizarse tras subir.

## Dónde está cada cosa

| Ruta | Qué es | ¿Se edita a mano? |
|---|---|---|
| `contenido/juegos/<id>.md` | página de cada juego | **sí** |
| `contenido/inicio.md`, `jugar.md`, `guia.md` | portada, parcheador y «Cómo se hace» | **sí** |
| `contenido/proyectos/` | editor de Ghosts'n Goblins y MSX (otros proyectos) | sí |
| `tools/info.py` | nombre, año, set, CPU, estado, nota y fecha de cada juego: de aquí salen el menú y la tabla de la portada | **sí** |
| `tools/nuevos_juegos.py` | diccionario `D`: zip original, ROM modificada, trucos y ficheros que cambian | solo juego nuevo o rutas |
| `fuente/<id>/` | `NOTAS_JUEGO.md`, código, montador y su ensamblador | **sí**, copiado de la carpeta del juego |
| `docs/img/<id>/` | capturas; en los Arkanoid, `a_dos_1.png` y `a_dos_2.png` (224×256) | sí |
| `prompt/` | el global de número más alto y este fichero; los demás, en `prompt/anteriores/` | sí |
| `README.md` | portada de GitHub, con su propia tabla de juegos | **sí** |
| `.github/ISSUE_TEMPLATE/fallo.yml` | lista de juegos del formulario de fallos | solo juego nuevo |
| `docs/*.html`, `docs/parches/juegos.json` | páginas y datos del parcheador | no: `tools/web.py` |
| `docs/parches/<id>/*.ips`, `docs/kit/<id>/` | parches, lanzador y trucos | no: `tools/nuevos_juegos.py` |
| `tools/parchear.py` | parcheador de línea de órdenes; la cabecera lista los juegos | solo juego nuevo |
| `tools/hacer_parches.py`, `kits.py` | guiones antiguos con rutas que ya no existen | no los uses |

En los `.md` valen `{{PARCHEADOR}}`, `{{TABLA_JUEGOS}}`, `{{REPO}}` e `{{ISSUE}}`.

**Id de los juegos:** `1942 arkanoid arknoid2 bionicc blktiger cabal commando fshark gberet ghouls gng goldnaxe hharry kicker rastan robocop rtype rygar shinobi slapfigh solomon tigeroad trojan`.
`goldnaxe`, `shinobi`, `gng`, `kicker`, `robocop`, `commando` y `hharry` no están en `D`: si cambia su ROM, añádelos antes de generar el parche.

**Secciones de una página:** entradilla, aviso de estado, `{{PARCHEADOR}}`, capturas, *Qué cambia en la jugabilidad*, *Cómo se juega*, *Lo interesante*, *Cómo se probó*, *Límites conocidos*, *Código fuente*. Modelo: `arknoid2.md`.

## Pasos

1. `git clone --depth 1` (unos 75 MB: hay dos vídeos y dos zip). Si ya lo tienes, `git pull --ff-only`.
2. **Solo textos:** edita `contenido/`, la fecha y el estado en `info.py` y, si cambia, el `README.md`.
   **Cambió la ROM:** además, `python tools/nuevos_juegos.py <carpeta ROMS> <id>`. Solo necesita los ficheros de `D[id]`, con sus mismas rutas; no hace falta copiar toda la carpeta. Copia también código y notas a `fuente/<id>/`.
   **Juego nuevo:** además, todo lo marcado como «juego nuevo», su página y sus capturas.
   **Global nuevo:** a `prompt/`, y `git mv` del anterior a `prompt/anteriores/`.
3. `python tools/web.py` (necesita `pip install markdown`). Debe decir `ok`.
4. `git status`: que solo aparezca lo tuyo. Después `git fetch` y comprueba que nadie ha subido nada mientras tanto.
5. Commit directo a `main`, con el juego y la versión del global en el mensaje, y `git push origin HEAD:main`.
6. Para ver la web publicada, WebFetch con `?v=N` al final de la dirección: sin eso puede dar la copia de hace 15 minutos, y `curl` está bloqueado en el entorno de Claude.

**¿Está al día un juego?** Compara `crc_parcheado` en `docs/parches/juegos.json` con el CRC de la ROM de su carpeta, y `fuente/<id>` con su código. No hace falta más.

## Reglas

- **Nunca subas ROM ni nada sacado de ellas:** ni `.lst`, ni volcados, ni `.pkl`, ni `simbolos.json`, ni la carpeta `roms`. Solo IPS y código propio.
  Si el montador necesita algo de la ROM, que lo genere él. Los textos del juego que se reutilicen, tampoco: el montador los copia de la ROM (`@bloque` en `fuente/arknoid2/build.py`).
- **Un juego, una página,** un `fuente/<id>` y un parche, aunque compartan carpeta en `ROMS` (los dos Arkanoid). Enlázalos y di en qué se diferencian.
- **Cada página cuenta qué cambia en la jugabilidad:** quién muere y cuándo, qué se comparte, de quién son premios y puntos. Con reglas propias, tabla «original / a dos» y el porqué.
- **Estado:** «sin jugar aún» si solo lo han jugado robots. Se quita cuando el usuario diga que lo ha probado.
- El código publicado debe montarse solo, con la ROM del que lo baja. Pruébalo desde `fuente/<id>`.
- El parcheador ya resuelve: ROM con dos nombres (`OTROS`), pieza interna de un chip que va dentro del zip (`EXTRA`) y set que vive en el zip del padre (`alt` en `info.py`).

## Pendiente

No se montan solo con lo publicado: 1942, Black Tiger, Commando, Green Beret, Rygar, Slap Fight, Solomon's Key y Trojan (faltan `asm.py` y `z80dis.py`; en Commando, también `libre.json`) y Kicker (`asm6809.py` y `kemu.py`). Lo arregla cada chat al tocar su juego: basta ponerlos junto a `build.py`, y se borra de esta lista.
