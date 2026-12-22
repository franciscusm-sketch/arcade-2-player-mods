#!/usr/bin/env python3
"""Genera el desensamblado comentado de Ghosts'n Goblins (CPU principal 6809, set gngb).

Combina trazado recursivo desde los vectores con un mapa de cobertura obtenido
ejecutando el juego en el emulador (coverage.pkl), y separa código y datos.

Salida: gng_main.asm  (ROM fija $6000-$FFFF + banco 3, que contiene código)
        banco 0/1/2/4 se documentan como datos en gng_data.asm

Uso: python make_asm6809.py coverage.pkl salida_dir
"""
import os
import pickle
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import m6809dis as D                      # noqa: E402
from gngmachine import load_regions       # noqa: E402

# ------------------------------------------------------------------ símbolos
HW = {
    0x1E00: ("SPRITERAM", "128 sprites x 4 bytes (code, attr, y, x)"),
    0x2000: ("FGVRAM", "chars 8x8: 32x32 códigos"),
    0x2400: ("FGATTR", "atributos chars"),
    0x2800: ("BGVRAM", "tiles 16x16: 32x32 códigos, por columnas"),
    0x2C00: ("BGATTR", "atributos tiles"),
    0x3000: ("IN_SYSTEM", "b0 start1 b1 start2 b5 service b6 coin1 b7 coin2 (activo a 0)"),
    0x3001: ("IN_P1", "b0 der b1 izq b2 abajo b3 arriba b4 disparo b5 salto (activo a 0)"),
    0x3002: ("IN_P2", "igual que P1 (cocktail)"),
    0x3003: ("DSW1", "monedas, demo sounds, service, flip"),
    0x3004: ("DSW2", "vidas, cabinet, bonus, dificultad"),
    0x3800: ("PAL_RG", "paleta: R en nibble alto, G en nibble bajo"),
    0x3900: ("PAL_B", "paleta: B en nibble alto"),
    0x3A00: ("SOUNDLATCH", "código de sonido para el Z80"),
    0x3B08: ("SCROLLX_LO", ""), 0x3B09: ("SCROLLX_HI", ""),
    0x3B0A: ("SCROLLY_LO", ""), 0x3B0B: ("SCROLLY_HI", ""),
    0x3C00: ("SPRITE_DMA", "escritura: copia 1E00-1FFF al buffer de sprites"),
    0x3D00: ("LATCH_FLIP", "b0: flip pantalla"),
    0x3D01: ("LATCH_SNDRST", "reset de la CPU de sonido"),
    0x3D02: ("COIN_CNT1", ""), 0x3D03: ("COIN_CNT2", ""),
    0x3E00: ("BANKSEL", "0-3: gg5 $10000+n*$2000, 4: gg4 $4000"),
}

RAM = {
    0x0500: ("ARTHUR", "estructura del jugador (objeto 0)"),
    0x0506: ("ARTHUR_X", "X en el mundo (16 bits, píxeles)"),
    0x0508: ("ARTHUR_FLAGS", "b5 = mirando a la izquierda (observado)"),
    0x0509: ("ARTHUR_Y", "Y en el mundo (16 bits, hacia arriba) + fracción en $050B"),
    0x00D9: ("CUR_BANK", "copia del banco seleccionado en $3E00"),
    0x006C: ("MAP_POS", "puntero a la rejilla de chunks (banco 2 $4000+)"),
    0x00FC: ("TMP_BLKSET", "puntero a tabla de bloques del chunk en curso"),
    0x00FE: ("TMP_MAPPTR", ""),
    0x00E8: ("COL_TMP", "colisión: offsets dentro del tile"),
    0x00EC: ("COL_X", "colisión: X mundo a comprobar"),
    0x00EE: ("COL_Y", "colisión: Y mundo a comprobar"),
}

ROUTINES = {
    0x6000: "RESET: arranque, test de RAM/ROM y bucle principal",
    0x65C4: "IRQ (vblank): DMA de sprites, scroll, entradas, sonido",
    0x62B0: "Dibuja los chunks visibles (entrada de nivel)",
    0x6309: "draw_chunk: B=id chunk, X=pos en mundo. Busca tabla de bloques en banco2 $4200+2*id",
    0x633F: "draw_block: lee id de bloque (banco0 ,X+), copia 2x2 tiles (banco1) a BGVRAM ,--U",
    0x6378: "chunk_ptr: X = $4000 + B*64 (definición del chunk en banco 0)",
    0x6381: "chunk_vram: U = dirección BGVRAM de la mitad (16x16 tiles) según bits de <$FF",
    0x8677: "Vuelca la columna de tiles preparada en RAM $0388 (códigos) / $03B8 (atributos) a BGVRAM",
    0x8CA7: "check_floor: X=objeto. Usa tabla de altura de suelo banco4 $42C0 (por código de tile)",
    0x8D1A: "check_wall: usa tabla banco4 $43C0",
    0x8DD2: "world_to_bgvram: (<$EC,<$EE) -> Y = dirección en BGVRAM, A/B = offset dentro del tile",
}


def main():
    covf = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "analisis", "coverage.pkl")
    outd = sys.argv[2] if len(sys.argv) > 2 else "."
    region = load_regions()[0]
    cov = pickle.load(open(covf, "rb"))

    def space(bank):
        m = bytearray(0x10000)
        m[0x6000:] = region[0x6000:0x10000]
        src = 0x4000 if bank == 4 else 0x10000 + bank * 0x2000
        m[0x4000:0x6000] = region[src:src + 0x2000]
        return m

    for b in (-1, 3):
        mem = space(3 if b == 3 else 0)
        lo, hi = (0x6000, 0x10000) if b == -1 else (0x4000, 0x6000)
        seeds = sorted(a for a, bb in cov if bb == b and lo <= a < hi)
        if b == -1:
            seeds += [0x6000, 0x65C4]
        code = {}
        targets = {}
        calls = set()
        work = list(seeds)
        while work:
            a = work.pop()
            while lo <= a < hi and a not in code:
                txt, ln, tg, cont, ref = D.dis(lambda x: mem[x & 0xFFFF], a)
                if txt.startswith("FCB"):
                    break
                code[a] = (ln, tg, txt)
                for t in tg:
                    if t is None:
                        continue
                    if "JSR" in txt or "BSR" in txt or "LBSR" in txt:
                        calls.add(t)
                    targets[t] = True
                    if lo <= t < hi:
                        work.append(t)
                if not cont:
                    break
                a += ln
        # etiquetas
        D.labels.clear()
        for a, (n, c) in {**HW, **RAM}.items():
            D.labels[a] = n
        for t in targets:
            if lo <= t < hi:
                D.labels[t] = ("sub_%04X" if t in calls else "L%04X") % t
        for a in ROUTINES:
            if lo <= a < hi and a in D.labels and a in code:
                pass
        out = []
        title = "ROM fija $6000-$FFFF (gg4 2ª mitad + gg3)" if b == -1 else "Banco 3 ($3E00=3): gg5 $16000-$17FFF mapeado en $4000-$5FFF"
        out.append("; " + "=" * 74)
        out.append("; Ghosts'n Goblins (Capcom 1985) - CPU principal MC6809 - set gngb")
        out.append("; " + title)
        out.append("; Desensamblado generado por tools/make_asm6809.py (trazado + cobertura)")
        out.append("; " + "=" * 74)
        out.append("")
        if b == -1:
            out.append("; ---- Hardware ----")
            for a, (n, c) in sorted(HW.items()):
                out.append("%-14s EQU   $%04X%s" % (n, a, ("   ; " + c) if c else ""))
            out.append("; ---- RAM identificada ----")
            for a, (n, c) in sorted(RAM.items()):
                out.append("%-14s EQU   $%04X%s" % (n, a, ("   ; " + c) if c else ""))
            out.append("")
        out.append("        ORG   $%04X" % lo)
        a = lo
        ncode = 0
        while a < hi:
            if a in code:
                ln, tg, _ = code[a]
                txt = D.dis(lambda x: mem[x & 0xFFFF], a)[0]
                if a in ROUTINES:
                    out.append("")
                    out.append("; " + "-" * 70)
                    out.append("; " + ROUTINES[a])
                    out.append("; " + "-" * 70)
                lab = D.labels.get(a, "") if a in targets or a in ROUTINES else ""
                if a in ROUTINES and not lab:
                    lab = "sub_%04X" % a
                byts = " ".join("%02X" % mem[a + i] for i in range(ln))
                if lab:
                    out.append("%s:" % lab)
                out.append("        %-26s ; %04X  %s" % (txt, a, byts))
                a += ln
                ncode += ln
            else:
                st = a
                row = []
                while a < hi and a not in code and len(row) < 8:
                    row.append(mem[a])
                    a += 1
                lab = D.labels.get(st, "") if st in targets else ""
                if lab:
                    out.append("%s:" % lab)
                txt = "FCB   " + ",".join("$%02X" % v for v in row)
                asc = "".join(chr(v) if 32 <= v < 127 else "." for v in row)
                out.append("        %-26s ; %04X  %s" % (txt, st, asc))
        name = "gng_main.asm" if b == -1 else "gng_bank3.asm"
        open(os.path.join(outd, name), "w").write("\n".join(out) + "\n")
        print(name, "bytes de código:", ncode, "de", hi - lo)


if __name__ == "__main__":
    main()
