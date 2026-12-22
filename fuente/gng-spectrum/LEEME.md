# Ghosts'n Goblins para ZX Spectrum: de tu nivel al .tap

Herramientas para convertir un nivel del [editor](https://franciscusm-sketch.github.io/arcade-2-player-mods/editor-gng/index.html) en un juego de ZX Spectrum 48K. No incluyen nada del juego original: los gráficos se sacan cada vez de **tu** `gng.zip`.

## Qué necesitas

- **Python 3** con `numpy` y `Pillow` (`pip install numpy pillow`).
- **Tu `gng.zip`** (el romset de Ghosts'n Goblins que usa el editor).
- Un **emulador de Spectrum** para jugarlo (Fuse, ZEsarUX, Spectaculator...).

## Pasos (Windows)

1. Descarga esta carpeta (`fuente/gng-spectrum`) y copia dentro tu `gng.zip`.
2. En el editor, diseña o genera un nivel y usa **Archivo → Exportar para Spectrum (.json)**.
3. Arrastra ese `.json` encima de `HACER_SPECTRUM.bat`. Sin `.json`, convierte el nivel 1 original.
4. Carga `zx\build\gng48.tap` (o `gng48.sna`) en el emulador.

En Linux o macOS: `GNG_ZIP=gng.zip python3 tools/build_all.py --solo-zx --project mi_nivel.json`.

**Controles:** O izquierda · P derecha · Q subir · A bajar o agacharse · Espacio saltar · M lanzar.

## Qué hay aquí

- `tools/`: los conversores (`build_zx_level.py`, `build_zx_sprites.py`), un ensamblador Z80 propio (`z80asm.py`), el generador de `.tap` y `.sna`, un emulador de Spectrum para las pruebas (`run_zx.py`, necesita la ROM `48.rom` del Spectrum en `tools/`), y el emulador del arcade con su desensamblador.
- `zx/src/`: el motor del juego en ensamblador Z80.
- `01_arcade_tecnico.md`, `02_port_spectrum.md`, `03_editor_mapas.md`: la documentación completa.

Los niveles generados o muy cambiados son experimentales en el Spectrum: solo funcionan las lápidas, los zombis, el inicio, el punto de control y la meta.
