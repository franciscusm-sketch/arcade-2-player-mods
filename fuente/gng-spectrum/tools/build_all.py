#!/usr/bin/env python3
"""Regenera todo el proyecto desde las ROMs del arcade.

    python tools/build_all.py            (desde la carpeta Proyecto)

  1. assets/            hojas de gráficos del arcade (PNG)
  2. disasm/            desensamblado comentado de la CPU 6809
  3. zx/data/           nivel y sprites convertidos a Spectrum
  4. zx/build/          gng48.bin + .tap + .sna + símbolos
    python tools/build_all.py --project mi_nivel.json   (nivel hecho con el editor)
    python tools/build_all.py --solo-zx [--project ...] (sólo el Spectrum)
Variables de entorno: GNG_ZIP (romset), GNG_ROMDIR (ROMs sueltas modificadas).
"""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
LEVEL = None
ROOT = os.path.join(HERE, "..")


def run(*args):
    print(">>", " ".join(args))
    subprocess.run([sys.executable] + list(args), check=True, cwd=ROOT)


def main():
    import argparse
    ap = argparse.ArgumentParser(description="Regenera assets, desensamblado y el port de Spectrum")
    ap.add_argument("--project", help="proyecto JSON exportado por el editor (editor/gng_editor.html)")
    ap.add_argument("--solo-zx", action="store_true", help="sólo regenerar el Spectrum (más rápido)")
    ap.add_argument("--level", type=int, help="nivel del proyecto para el Spectrum (0-6)")
    args = ap.parse_args()
    global LEVEL
    LEVEL = args.level
    A = os.path.join(HERE, "analisis")
    if args.solo_zx:
        return build_zx(args.project)
    run(os.path.join(HERE, "extract_gfx.py"), "assets", os.path.join(A, "pal_stage1.npy"), os.path.join(A, "sprites_seen.pkl"))
    run("-c", "import sys; sys.path.insert(0, r'%s'); import extract_gfx as e; "
              "e.meta_sheet('assets', r'%s', r'%s')" % (HERE, os.path.join(A, "pal_stage1.npy"), os.path.join(A, "sprites_seen.pkl")))
    run("-c", "import sys; sys.path.insert(0, r'%s'); import numpy as np; from PIL import Image; "
              "from gngmap import world, render_chunk; from gngmachine import load_regions, decode_all; "
              "_, c, t, s = load_regions(); tl = decode_all(c, t, s)[1]; pal = np.load(r'%s'); "
              "Image.fromarray(np.concatenate([render_chunk(x, tl, pal) for x in world()[0:14]], axis=1)).save('assets/nivel1_completo.png')"
        % (HERE, os.path.join(A, "pal_stage1.npy")))
    run(os.path.join(HERE, "extract_world.py"), "assets/mundo_completo.png")
    os.makedirs(os.path.join(ROOT, "disasm"), exist_ok=True)
    run(os.path.join(HERE, "make_asm6809.py"), os.path.join(A, "coverage.pkl"), "disasm")
    build_zx(args.project)


def build_zx(project=None):
    os.makedirs(os.path.join(ROOT, "zx", "data"), exist_ok=True)
    extra = ["--project", os.path.abspath(project)] if project else []
    if project and LEVEL is not None:
        extra += ["--level", str(LEVEL)]
    run(os.path.join(HERE, "build_zx_level.py"), "zx/data", *extra)
    run(os.path.join(HERE, "build_zx_sprites.py"), "zx/data")
    os.makedirs(os.path.join(ROOT, "zx", "build"), exist_ok=True)
    run(os.path.join(HERE, "z80asm.py"), "zx/src/gng48.asm", "zx/build/gng48.bin",
        "--sym", "zx/build/gng48.sym", "--lst", "zx/build/gng48.lst")
    run(os.path.join(HERE, "make_tap.py"), "zx/build/gng48.bin", "zx/build/gng48")
    print("Listo.")


if __name__ == "__main__":
    main()
