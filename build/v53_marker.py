#!/usr/bin/env python3
"""
V53i/V53k -- assa QUATRO azulejos-marker na propria EPROM grafica e prova, com
UMA foto, duas coisas de uma vez:

  (a) QUAL formula transforma o codigo do atlas (128 B/tile, 17 bits, usado
      pelo payload nos registros de objeto) no codigo da camada 16x16; e
  (b) ONDE esta a janela visivel da camada 16x16, porque o Lua NAO consegue
      zerar SCROLL2_X/Y (escrever em registrador CPS-A pela 'program' nao
      chega ao handler -- medido em 06/12: as celulas pintadas existiam, mas
      caian fora da janela).

Cada marcador ocupa 14 fileiras de celulas e os marcadores sao separados por
2 fileiras virgens: a janela tem 14 fileiras (224 px / 16), entao no maximo UM
marcador aparece por foto.  O desenho do marcador que aparecer diz a formula;
qual marcador aparece diz o deslocamento vertical da camada.

Marcadores (todos com canetas 1..15, nunca 0 = nunca transparente):
  0x1C100  A  diagonal  x+y          -> banda 0, hipotese "as-is"   (T)
  0x1C108  B  anti-diagonal (15-x)+y -> banda 1, hipotese "& 0xFFFF"
  0x1C110  C  barras verticais x     -> banda 2, hipotese "& 0x3FFF"
  0x1C118  D  barras horizontais y    -> banda 3, hipotese "T // 8"

Entrada: qa_v20_tree/roms_v51gfx/ssf2xjr1d.zip (mantem CPU/ROM10 do atlas)
Saida:   qa_v20_tree/roms_v53gfx/ssf2xjr1d.zip
"""
import binascii
import os
import sys
import zipfile

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
BASE = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import gfx_bake as gb

SRC = os.path.join(BASE, "qa_v20_tree", "roms_v51gfx", "ssf2xjr1d.zip")
DST = os.path.join(BASE, "qa_v20_tree", "roms_v53gfx", "ssf2xjr1d.zip")

MARKS = [0x1C0D8, 0x1C0D9, 0x1C0DA, 0x1C0DB]


def pen_array(kind):
    y, x = np.mgrid[0:16, 0:16]
    if kind == 0:
        return 1 + ((x + y) % 15)                       # diagonal A
    if kind == 1:
        return 1 + (((15 - x) + y) % 15)                # anti-diagonal B
    if kind == 2:
        return 1 + (x % 15)                             # barras verticais C
    return 1 + (y % 15)                                 # barras horizontais D


def main():
    zin = zipfile.ZipFile(SRC)
    data = {n: zin.read(n) for n in gb.NAMES if n in zin.namelist()}
    miss = [n for n in gb.NAMES if n not in data]
    if miss:
        raise SystemExit("faltam arquivos graficos: %s" % miss)
    dec = bytearray(gb.unshuffle_region(gb.region_from_files(data)))

    for i, t in enumerate(MARKS):
        dec[t * 128:(t + 1) * 128] = gb.encode_tile(pen_array(i).astype(np.uint8))
        print("marker %s em 0x%05X" % ("ABCD"[i], t))

    files = gb.files_from_region(gb.shuffle_back(bytes(dec)))
    os.makedirs(os.path.dirname(DST), exist_ok=True)
    with zipfile.ZipFile(DST, "w", zipfile.ZIP_DEFLATED) as zo:
        for it in zin.infolist():
            new = files.get(it.filename)
            blob = new if new is not None else zin.read(it.filename)
            zo.writestr(it.filename, blob)
            tag = "-"
            if new is not None:
                tag = "MUDOU" if new != zin.read(it.filename) else "igual"
            print("   %-24s crc=%08x %s" % (it.filename,
                                            binascii.crc32(blob) & 0xFFFFFFFF, tag))

    # autovalidacao: reabre o zip e confere os quatro marcadores
    zc = zipfile.ZipFile(DST)
    cd = gb.unshuffle_region(gb.region_from_files(
        {n: zc.read(n) for n in gb.NAMES if n in zc.namelist()}))
    for i, t in enumerate(MARKS):
        got = gb.decode_tiles(cd, t, t)[0]
        exp = pen_array(i)
        print("check %s 0x%05X: %s" % ("ABCD"[i], t,
              "OK" if np.array_equal(np.asarray(got, dtype=int), exp) else "DIVERGENTE"))

    print("\nhipoteses por banda:")
    for i, t in enumerate(MARKS):
        h = [t, t & 0xFFFF, t & 0x3FFF, t // 8][i]
        print("  banda %d (%s): code=%04X" % (i, "ABCD"[i], h))
    print("saida:", DST)


if __name__ == "__main__":
    main()
