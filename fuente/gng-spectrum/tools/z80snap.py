"""Lector de snapshots .z80 (v1, v2, v3) de ZX Spectrum 48K.

Uso:  python z80snap.py juego.z80 salida.bin   -> vuelca 64K (ROM a ceros) + regs.json
"""
import json, sys


def _decompress(data, end_marker):
    out = bytearray()
    i, n = 0, len(data)
    while i < n:
        if end_marker and data[i:i + 4] == b"\x00\xed\xed\x00":
            break
        if i + 3 < n + 1 and data[i] == 0xED and i + 1 < n and data[i + 1] == 0xED:
            cnt, val = data[i + 2], data[i + 3]
            out += bytes([val]) * cnt
            i += 4
        else:
            out.append(data[i])
            i += 1
    return bytes(out)


def load(path):
    d = open(path, "rb").read()
    h = d[:30]
    w = lambda o: h[o] | h[o + 1] << 8
    b12 = h[12] if h[12] != 255 else 1
    regs = dict(A=h[0], F=h[1], BC=w(2), HL=w(4), PC=w(6), SP=w(8), I=h[10],
                R=(h[11] & 0x7F) | ((b12 & 1) << 7), border=(b12 >> 1) & 7,
                DE=w(13), BC_=w(15), DE_=w(17), HL_=w(19), A_=h[21], F_=h[22],
                IY=w(23), IX=w(25), IFF1=int(h[27] != 0), IFF2=int(h[28] != 0),
                IM=h[29] & 3)
    mem = bytearray(65536)
    if regs["PC"] != 0:  # versión 1
        body = d[30:]
        ram = _decompress(body, True) if b12 & 0x20 else body[:49152]
        mem[0x4000:0x4000 + len(ram)] = ram
        regs["version"] = 1
    else:
        hl = d[30] | d[31] << 8
        regs["PC"] = d[32] | d[33] << 8
        regs["version"] = 2 if hl == 23 else 3
        p = 32 + hl
        pagemap = {8: 0x4000, 4: 0x8000, 5: 0xC000}
        while p < len(d):
            ln = d[p] | d[p + 1] << 8
            page = d[p + 2]
            p += 3
            if ln == 0xFFFF:
                blk, p = d[p:p + 16384], p + 16384
            else:
                blk, p = _decompress(d[p:p + ln], False), p + ln
            if page in pagemap:
                mem[pagemap[page]:pagemap[page] + 16384] = blk[:16384]
    return mem, regs


if __name__ == "__main__":
    mem, regs = load(sys.argv[1])
    open(sys.argv[2], "wb").write(mem)
    json.dump(regs, open(sys.argv[2] + ".regs.json", "w"), indent=1)
    print({k: (hex(v) if isinstance(v, int) else v) for k, v in regs.items()})
