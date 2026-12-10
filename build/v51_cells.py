#!/usr/bin/env python3
"""V51: localiza as tilemaps vivas na gfxram olhando as celulas.

Regra: 4 bytes por celula [code, attr].  Mapa 64x64 = 16 KB.  O que esta fora da
tela nunca e escrito, entao um mapa de 32x32 px (visivel 12x8 celulas) tem ~96
celulas ativas; o de 16x16 (visivel 24x14) ~336; o de 8x8 (visivel 48x28) ~1344.
Comparar d0 com d1 (depois de andar) mostra o que a camera mexeu.
"""
import struct, sys

OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
tag = sys.argv[1] if len(sys.argv) > 1 else 'v51dmp'

def load(n):
    with open(OUT + '%s_%s.bin' % (tag, n), 'rb') as f:
        return struct.unpack('>%dH' % 98304, f.read(196608))

d0, d1, d3 = load('d0'), load('d1'), load('d3')

print('base      ativa  codigos  attrs      mudaram  amostra (col,row)->code')
for base in range(0x0000, 0x2e000, 0x1000):
    w0 = base // 2
    s = d0[w0:w0 + 4096]           # 8 KB desta janela
    cells = [(s[i], s[i + 1]) for i in range(0, len(s) - 1, 2)]
    act = sum(1 for c, a in cells if c or a)
    if act < 40:
        continue
    codes = len(set(c for c, a in cells))
    attrs = sorted(set(a for c, a in cells))[:4]
    chg = sum(1 for i in range(len(cells))
              if d0[w0 + i * 2] != d1[w0 + i * 2] or d0[w0 + i * 2 + 1] != d1[w0 + i * 2 + 1])
    print('0x%05x  %5d  %7d  %s  %7d   %s' % (
        base, act, codes, [hex(a) for a in attrs], chg,
        [(i // 2 % 8, i // 2 // 8, hex(cells[i][0])) for i in range(0, 8)][2:]))

# desenho: para cada base com mudanca, imprimir uma grade de quais celulas
# mudaram entre d0 e d1 (assume layout SC2: idx = row + col*16, 4 B/celula)
print('\n== grade de mudancas (layout SC2: col*16 + row, 64x64) ==')
for base in (0x2000, 0x4000, 0x6000, 0x8000, 0xa000, 0xc000, 0x10000, 0x20000, 0x24000):
    w0 = base // 2
    linhas = []
    for row in range(0, 16):
        ln = ''
        for col in range(0, 16):
            idx = row + col * 16
            i = idx * 2
            if w0 + i + 1 >= 98304:
                ln += '?'; continue
            same = (d0[w0 + i] == d1[w0 + i]) and (d0[w0 + i + 1] == d1[w0 + i + 1])
            ln += '.' if same else '#'
        linhas.append(ln)
    nz = sum(l.count('#') for l in linhas)
    if nz:
        print('base 0x%05x  mudaram=%d' % (base, nz))
        for l in linhas:
            print('   ' + l)

print('\n== grade de celulas ativas na SC2 candidata (d0, layout 16x16) ==')
for base in (0x2000, 0x4000, 0x8000, 0x10000, 0x20000):
    w0 = base // 2
    print('base 0x%05x' % base)
    for row in range(0, 8):
        ln = ''
        for col in range(0, 26):
            i = (row + col * 16) * 2
            c, a = d0[w0 + i], d0[w0 + i + 1]
            ln += '..' if (c == 0 and a == 0) else '%02x' % (c & 0xff)
        print('   ' + ln)
