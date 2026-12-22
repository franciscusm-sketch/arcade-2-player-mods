#!/usr/bin/env python3
"""Arnés de pruebas: ejecuta el port en el emulador Python de Spectrum.

Uso como módulo:
    zx = boot('zx/build/gng48.bin')
    run(zx, frames, keys={'p'})   ;   zx.screen_rgb().save('x.png')
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from z80emu import Spectrum

ROM = os.path.join(HERE, "48.rom")
if not os.path.exists(ROM):
    ROM = os.path.join(HERE, "..", "..", "tools", "48.rom")   # D:\CLAUDE\ROMS\GNG\tools\48.rom


def boot(binpath, org=0x6000):
    rom = open(ROM, "rb").read()
    zx = Spectrum(rom=rom)
    code = open(binpath, "rb").read()
    zx.cpu.mem[org:org + len(code)] = code
    zx.cpu.pc = org
    zx.cpu.sp = 0xFDF0
    zx.cpu.iff1 = zx.cpu.iff2 = 0
    zx.cpu.im = 1
    return zx


def run(zx, frames, keys=()):
    zx.keys = set(keys)
    for _ in range(frames):
        zx.run_frame()
    zx.keys = set()
