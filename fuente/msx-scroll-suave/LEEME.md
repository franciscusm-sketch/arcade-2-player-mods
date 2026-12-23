# openMSX con scroll suave

Cambios sobre [openMSX](https://github.com/openMSX/openMSX) (commit `ddfa322`), hechos en diciembre de 2026. Explicación, vídeo y descarga: <https://franciscusm-sketch.github.io/arcade-2-player-mods/msx-scroll-suave.html>

**Licencia: GPL versión 2** (`GPL.txt`), la de openMSX. No es la MIT del resto del repositorio.

| Fichero | Qué es |
|---|---|
| `smooth-scroll-v4.patch` | Todos los cambios. Se aplica con `git apply`. |
| `ScrollSmoother.cc`, `.hh` | Lo principal, ya incluido en el parche (`src/video/`). |
| `smooth_scroll.tcl` | Los comandos `smooth_all`, `smooth_toggle` y `smooth_resync` (`share/scripts/`). |
| `scroll_suave.tcl` | Las teclas y lo que está activo al arrancar. |

El código completo con los cambios puestos está en `docs/descargas/openMSX-scroll-suave-v4-fuente.zip`.

## Compilar

```
git clone https://github.com/openMSX/openMSX.git
cd openMSX
git checkout ddfa322
git apply ../smooth-scroll-v4.patch
```

A partir de ahí se compila como openMSX (ver su manual). Hace falta un compilador con C++23.

El ejecutable de Windows de la web se compiló desde Linux con MinGW-w64 (GCC 13), con zlib 1.3.1, libpng 1.6.50, FreeType 2.13.3, GLEW 2.2.0, Tcl 8.6.16, SDL3 y SDL3_ttf enlazadas de forma estática, y sin el componente Laserdisc:

```
make -f build/main.mk OPENMSX_TARGET_CPU=x86_64 OPENMSX_TARGET_OS=mingw-w64 OPENMSX_FLAVOUR=opt 3RDPARTY_FLAG=true all
```

Las librerías ya compiladas van en `derived/x86_64-mingw-w64-opt-3rd/3rdparty/install`.

## Ajustes nuevos

`smooth_background`, `smooth_tiles` y `smooth_sprites` (sí o no). Se pueden cambiar desde la consola de openMSX (F10) o en su menú de vídeo. Están apagados por defecto; `scroll_suave.tcl` activa los dos primeros.
