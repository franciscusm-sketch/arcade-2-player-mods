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
| `docs/img/<id>/` | capturas; en los Arkanoid, `a_dos_1.png` y `a_dos_2.png` (224×256). Ábrelas antes de subirlas: tienen que verse los dos jugadores | sí |
| `prompt/` | el global de número más alto y este fichero; los demás, en `prompt/anteriores/` | sí |
| `docs/descargas/mamehacks_<versión>.zip` | el MAME de tres jugadores, ya compilado (Cabal, Golden Axe, Pang y Super Pang). Ahora, `mamehacks_0289c.zip` | solo si cambia; ver «El MAME compilado» |
| `README.md` | portada de GitHub, con su propia tabla de juegos | **sí** |
| `.github/ISSUE_TEMPLATE/fallo.yml` | lista de juegos del formulario de fallos | solo juego nuevo |
| `docs/*.html`, `docs/parches/juegos.json` | páginas y datos del parcheador | no: `tools/web.py` |
| `docs/parches/<id>/*.ips`, `docs/kit/<id>/` | parches, lanzador y trucos | no: `tools/nuevos_juegos.py` |
| `tools/parchear.py` | parcheador de línea de órdenes; la cabecera lista los juegos | solo juego nuevo |
| `tools/hacer_parches.py`, `kits.py` | guiones antiguos con rutas que ya no existen | no los uses |

En los `.md` valen `{{PARCHEADOR}}`, `{{TABLA_JUEGOS}}`, `{{REPO}}` e `{{ISSUE}}`.

**Id de los juegos:** `1942 arkanoid arknoid2 bionicc blktiger cabal commando fshark gberet ghouls gng goldnaxe hharry kicker maglord pang rastan robocop rthunder rtype rygar shinobi slapfigh solomon spang tigeroad trojan`.
`goldnaxe`, `gng`, `robocop`, `commando` y `hharry` no están en `D`: si cambia su ROM, añádelos antes de generar el parche.

**Secciones de una página:** entradilla, aviso de estado, vídeo si lo hay, `{{PARCHEADOR}}`, capturas, *Qué cambia en la jugabilidad*, *Cómo se juega*, *Lo interesante*, *Cómo se probó*, *Límites conocidos*, *Código fuente*. Modelo: `arknoid2.md`.
La plantilla es un mínimo: **lo que cuente el proceso no se quita nunca al reordenar una página** (capturas de fallos antes y después, gráficas de lo medido, anécdotas con su captura).
Si no encaja en una sección, va en una propia; ejemplos: `hharry.md` (gráfica de la cámara, fin de fase antes y después), `gng.md`, `commando.md`.

**Vídeo de YouTube:** el usuario da la dirección. Copia el bloque `<div class="yt">` y su pie de `commando.md` y cambia el identificador en los dos sitios. Desde el entorno de Claude no se puede abrir YouTube: no digas qué se ve en él.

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

## El MAME compilado (solo juegos de tres jugadores)

**Casi nunca hay que tocarlo.** Los juegos a dos usan el MAME normal. Solo Cabal, Golden Axe, Pang y Super Pang necesitan `mamehacks.exe`, porque el MAME normal no lee un tercer mando. El zip se enlaza en sus cuatro páginas; `jugar.md` y el `README.md` llevan a ellas.

**Cuándo hay que subir uno nuevo**

| Qué ha cambiado | ¿MAME nuevo? |
|---|---|
| Un juego a dos, o textos, trucos y lanzadores | no |
| La ROM de Golden Axe | no: usa el set original y MAME ya avisa del CRC |
| La ROM de Cabal, la de Pang o la de Super Pang | **sí, a la vez**: sus CRC van en el driver. El paquete de la web lleva los nombres originales y MAME encuentra la ROM solo por CRC; si no coincide, no arranca («NOT FOUND»). Antes, `publicar_crc.py` y recompilar |
| El driver (mando, puertos, set) o un juego nuevo a tres | sí |

**Cómo**

1. El usuario ejecuta `D:\CLAUDE\MAME\compilar_mame.bat` en su PC. Sale `D:\CLAUDE\MAME\SRC\mamehacks.exe`.
2. Comprueba dentro del `.exe` los nombres de los sets y los CRC nuevos, y que no haya rutas ni datos personales (`strings`). No necesita DLL: con `objdump -p` solo deben salir las de Windows.
3. Haz el zip con `mamehacks.exe`, `LEEME.txt`, `COPYING.txt`, `GPL-2.0.txt` y `mame0289_3jugadores.patch`. Parte del zip publicado y cambia lo que toque (sus páginas y el `LEEME.txt` dicen cuántos juegos lleva). **La licencia y el parche son obligatorios** (GPL): el parche es el `diff -u` de `cabal.cpp`,
   `segas16b.cpp`, `mitchell.cpp` y `mame.lst` contra la versión oficial, y tiene que aplicarse limpio. Nunca metas ROM.
4. A `docs/descargas/`. Quita el anterior con `git rm` y cambia el nombre en los enlaces (`grep -rn mamehacks_ contenido`). Cada subida suma unos 17 MB al historial para siempre: no lo subas sin necesidad. Límite de GitHub: 100 MB por fichero.
5. Las «Releases» no se pueden crear desde el entorno de Claude (error 403); por eso va en `docs/descargas/`.

**Cómo se explica al que lo descarga:** se copia en la carpeta de un MAME normal completo, junto a `mame.exe` y sus subcarpetas, y se arrastra encima del lanzador. No sustituye a `mame.exe`.

Para probarlo aquí sin Windows: Wine con el entorno limpio (`env -i PATH=... HOME=... DISPLAY=... WINEPREFIX=... wine ...`); sin `env -i`, Wine se cae al arrancar.

**Un juego nuevo a tres:** pon `set_mame` y `jug=3` en `info.py`; `nuevos_juegos.py` hace entonces el lanzador que elige el set. Cambia también las páginas de los otros juegos a tres (nombre del zip y lista de juegos) y el `LEEME.txt` del zip.

**Pang, Super Pang y el sonido:** MAME 0.289 pide `ym2413.zip`. En `roms_sonido`, dentro de `docs/kit/pang` y `docs/kit/spang` (lista `SON` de `nuevos_juegos.py`), va una tabla de 144 bytes hecha con el código libre de MAME (ymfm, BSD); no sale de ninguna ROM. El lanzador usa antes la del usuario.

## Reglas

- **Nunca subas ROM ni nada sacado de ellas:** ni `.lst`, ni volcados, ni `.pkl`, ni `simbolos.json`, ni la carpeta `roms`. Solo IPS y código propio.
  Si el montador necesita algo de la ROM, que lo genere él. Los textos del juego que se reutilicen, tampoco: el montador los copia de la ROM (`@bloque` en `fuente/arknoid2/build.py`).
- **Un juego, una página,** un `fuente/<id>` y un parche, aunque compartan carpeta en `ROMS` (los dos Arkanoid). Enlázalos y di en qué se diferencian.
- **Cada página cuenta qué cambia en la jugabilidad:** quién muere y cuándo, qué se comparte, de quién son premios y puntos. Con reglas propias, tabla «original / a dos» y el porqué.
- **Estado:** «sin jugar aún» si solo lo han jugado robots. Se quita cuando el usuario diga que lo ha probado.
- **Fuentes con el código original al lado** (`pang3p.asm`, `spang3p.asm`): se publican con `publicar_fuente.py`, que lo cambia por su huella.
- El código publicado debe montarse solo, con la ROM del que lo baja. Pruébalo desde `fuente/<id>`.
- **Los lanzadores de `docs/kit/` no llevan la ruta por defecto** (`DEFECTO`, la del MAME del usuario): es de su PC. Los de la carpeta de cada juego, sí.
- El parcheador ya resuelve: ROM con dos nombres (`OTROS`), pieza interna de un chip que va dentro del zip (`EXTRA`) y set que vive en el zip del padre (`alt` en `info.py`).
- **Neo Geo** (`maglord`; lista `NEOGEO` de `nuevos_juegos.py`): hace falta la BIOS, `neogeo.zip`, que no se toca. El lanzador la busca en el paquete y en el `roms` del MAME del usuario; quien elige los dos zip en el parcheador la lleva dentro. Dilo en la página, junto a `{{PARCHEADOR}}`.
- **Varias versiones de un juego** (Ghosts'n Goblins: P2 morado o con los colores de P1):
  - **En `juegos.json`:** la entrada del juego lleva `variantes`, una lista de `{nombre, carpeta, bat, ficheros}`. `ficheros` solo trae las ROM que cambian respecto a la versión principal, con `crc_original`, `crc_parcheado` e `ips` (los IPS van en `docs/parches/<id>/<carpeta>/`).
  - **El parcheador:** mete cada versión en su carpeta de ROM dentro del paquete.
  - **El lanzador:** el principal lee la carpeta de `CARPETA_ROMS`. Cada versión lleva en `docs/kit/<id>/` un `.bat` que la cambia y llama al principal; su nombre no puede empezar por `JUGAR_`, porque el principal es el primero que empieza así.
  - **El LEEME:** `web.py` añade una línea por versión.
  - **Cuidado:** `nuevos_juegos.py` no conoce las versiones. Si lo ejecutas para ese juego, vuelve a poner `variantes`.

## Pendiente

No se montan solo con lo publicado: Black Tiger, Rygar y Solomon's Key (faltan `asm.py` y `z80dis.py`). Lo arregla cada chat al tocar su juego: basta ponerlos junto a `build.py`, y se borra de esta lista.
