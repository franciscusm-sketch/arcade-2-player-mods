#!/usr/bin/env python3
"""Empaqueta el binario del port como .tap (cargador BASIC + CODE) y .sna (48K).

Uso: python make_tap.py binario.bin salida_sin_extension [--org 24576] [--name GNG]
"""
import argparse
import struct


def tap_block(flag, data):
    body = bytes([flag]) + data
    x = 0
    for b in body:
        x ^= b
    body += bytes([x])
    return struct.pack("<H", len(body)) + body


def header(typ, name, length, p1, p2):
    n = name.encode("ascii")[:10].ljust(10)
    return bytes([typ]) + n + struct.pack("<HHH", length, p1, p2)


def basic_num(v):
    # número en formato BASIC: dígitos ASCII + 0x0E + 5 bytes (entero pequeño)
    return str(v).encode() + bytes([0x0E, 0, 0, v & 0xFF, (v >> 8) & 0xFF, 0])


def basic_loader(org):
    # 10 CLEAR VAL "org-1": LOAD "" CODE : RANDOMIZE USR VAL "org"
    line = (bytes([0xFD]) + b'\xb0"%d"' % (org - 1) + b":" +
            bytes([0xEF]) + b'""' + bytes([0xAF]) + b":" +
            bytes([0xF9, 0xC0]) + b'\xb0"%d"' % org + b"\r")
    return struct.pack(">H", 10) + struct.pack("<H", len(line)) + line


def make_tap(code, org, name):
    bas = basic_loader(org)
    out = tap_block(0x00, header(0, name, len(bas), 10, len(bas)))
    out += tap_block(0xFF, bas)
    out += tap_block(0x00, header(3, name, len(code), org, 32768))
    out += tap_block(0xFF, code)
    return out


def make_sna(code, org, rom=None):
    """Snapshot 48K: arranca directamente en org (PC en la pila)."""
    ram = bytearray(49152)
    ram[org - 0x4000:org - 0x4000 + len(code)] = code
    # atributos de pantalla en blanco sobre negro
    for i in range(768):
        ram[0x1800 + i] = 0x07
    sp = 0xFDF0
    # PC en la pila
    ram[sp - 2 - 0x4000] = org & 0xFF
    ram[sp - 1 - 0x4000] = org >> 8
    sp -= 2
    hdr = bytearray(27)
    hdr[0] = 0x3F                     # I
    struct.pack_into("<H", hdr, 23, sp)
    hdr[25] = 1                       # IM 1 (el juego pone IM 2)
    hdr[26] = 0                       # borde
    hdr[19] = 0                       # IFF2 = 0 (DI)
    return bytes(hdr) + bytes(ram)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("bin")
    ap.add_argument("out")
    ap.add_argument("--org", type=int, default=24576)
    ap.add_argument("--name", default="GNG")
    a = ap.parse_args()
    code = open(a.bin, "rb").read()
    open(a.out + ".tap", "wb").write(make_tap(code, a.org, a.name))
    open(a.out + ".sna", "wb").write(make_sna(code, a.org))
    print("TAP y SNA generados:", a.out + ".tap", a.out + ".sna", "(%d bytes de código)" % len(code))


if __name__ == "__main__":
    main()
