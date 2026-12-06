#!/usr/bin/env python3
"""V51: prova a geometria da camada SC2 escrevendo celulas de HUD num despejo.

Faz o que o PATCH 51 vai fazer na placa, mas off-line:
  1. copia a linha de paleta do painel (linha de objeto 26) para a linha 64+n
     que a camada SC2 usa (get_tile1_info: pen = 16*((attr&0x1f) + 0x40));
  2. escreve celulas [code, attr] no mapa SC2 (base 0x904000, idx=row+col*16 na
     faixa visivel), com code = sprite_code - 0x10000 (gfxrom_bank_mapper, shift 1);
  3. salva um despejo novo, que o renderizador desenha.

Uso: python3 tools/v51_sim.py <dump_in.bin> <dump_out.bin>
"""
import struct, sys

SC2 = 0x4000            # byte offset na gfxram (registrador 0x9040 * 256 & 0x3ffff)
LINHA_SC2 = 0x40        # get_tile1_info soma 0x40 a (attr & 0x1f)
ATTR = LINHA_SC2 - 0x40 + 0x00   # attr = numero da linha (0 => linha 64)
GRP_FRONT = 0x0100      # group = (attr & 0x0180) >> 7 ; 2 = na frente dos objetos


def cel(base, col, row, code, attr):
    idx = (row & 0x0f) + ((col & 0x3f) << 4) + ((row & 0x30) << 6)
    o = (base + idx * 4) // 2
    return o, code, attr


def main():
    src, dst = sys.argv[1], sys.argv[2]
    with open(src, 'rb') as f:
        vr = list(struct.unpack('>%dH' % 98304, f.read(196608)))

    # 1) paleta: linha de objeto 26 (palavra 416) -> linha SC2 64 (palavra 1024)
    for i in range(16):
        vr[1024 + i] = vr[416 + i]

    # 2) tiles do atlas (codigos de sprite; SC2 usa code-0x10000)
    BODY = 0x1C0B5 - 0x10000      # xadrez do underlay
    LAB = 0x1C06B - 0x10000       # etiqueta 'SPECIALS'
    HL = 0x1C0D1 - 0x10000        # linha horizontal
    BLANK = 0x1C122 - 0x10000     # vazio

    # painel: colunas 6..17 (x 96..287), linhas 2..5 (y 32..95)
    des = []
    for col in range(6, 18):
        des.append((col, 2, LAB, ATTR))
    for row in (3, 4, 5):
        for col in range(6, 18):
            des.append((col, row, BODY, ATTR))
    for col in range(6, 18):
        des.append((col, 1, HL, ATTR))

    for col, row, code, attr in des:
        o, c, a = cel(SC2, col, row, code, attr)
        vr[o] = c
        vr[o + 1] = a
    print('escrevi %d celulas' % len(des))

    with open(dst, 'wb') as f:
        f.write(struct.pack('>%dH' % 98304, *vr))
    print('salvo', dst)


main()
