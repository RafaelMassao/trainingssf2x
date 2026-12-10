#!/usr/bin/env python3
"""V51: pre-render do painel do modo de treino na camada SC2 (16x16).

Escreve um layout de verdade (underlay xadrez, etiquetas, coluna de barras de
stun) num despejo da gfxram e renderiza, para mostrar como ficaria sem tocar
na Object RAM.  Nao substitui o paint em 68000; serve para conferir geometria,
paleta e os tiles antes de gravar EPROM.

Uso: python3 tools/v51_prev.py
"""
import struct, os, sys, subprocess

BASE = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
SC2 = 0x4000
ENV = dict(os.environ, V51_GFX='/home/ubuntu/work/ssf2x_analysis/qa_v20_tree/roms_v45gfx/ssf2xjr1d.zip',
           V51_PALOFF='0x40')


def cel(col, row):
    idx = (row & 0x0f) + ((col & 0x3f) << 4) + ((row & 0x30) << 6)
    return (SC2 + idx * 4) // 2


def main():
    with open(BASE + 'v51dmp_d0.bin', 'rb') as f:
        vr = list(struct.unpack('>%dH' % 98304, f.read(196608)))

    # paleta do painel (linha de objeto 26) -> linhas SC2 64 e 65
    for i in range(16):
        vr[16 * 64 + i] = vr[16 * 26 + i]
        vr[16 * 65 + i] = vr[16 * 27 + i]

    BODY = 0x1C0B5 - 0x10000
    LAB = 0x1C06B - 0x10000
    HL = 0x1C0D1 - 0x10000
    VC = 0x1C120 - 0x10000
    n = 0

    # painel do Boxer: x 8..215 (cols 0..13), y 24..87 (rows 1..5)
    for row in (2, 3, 4):
        for col in range(0, 14):
            o = cel(col, row); vr[o] = BODY; vr[o + 1] = 0; n += 1
    for col in range(0, 14):
        o = cel(col, 1); vr[o] = HL; vr[o + 1] = 0; n += 1
        o = cel(col, 5); vr[o] = HL; vr[o + 1] = 0; n += 1
    # tres linhas de etiquetas + espaco dos numeros
    for row, lab in ((2, LAB), (3, LAB), (4, LAB)):
        for col in (0, 1, 2):
            o = cel(col, row); vr[o] = lab; vr[o + 1] = 0; n += 1

    # barras de stun do P2: x 288..383 (cols 18..23), rows 2..4
    for row in (2, 3, 4):
        for col in range(18, 24):
            o = cel(col, row); vr[o] = BODY; vr[o + 1] = 1; n += 1
    for row in (2, 3):
        for col in range(18, 21 + row):
            o = cel(col, row); vr[o] = VC; vr[o + 1] = 1; n += 1

    print('celulas pintadas: %d' % n)
    with open(BASE + 'v51prev.bin', 'wb') as f:
        f.write(struct.pack('>%dH' % 98304, *vr))
    r = subprocess.run(['python3', '/home/ubuntu/work/ssf2x_analysis/tools/v51_render.py',
                        BASE + 'v51prev.bin', BASE + 'v51r/prev', '4000'],
                       env=ENV, capture_output=True, text=True)
    print(r.stdout.strip()[-200:], r.stderr.strip()[-200:])


main()
