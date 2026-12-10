#!/usr/bin/env python3
"""V51: analisa os despejos da gfxram e aponta as bases das tilemaps.

Assinatura: numa tilemap, mover uma coluna para frente troca N celulas.  O
passo de coluna he 32 bytes no SC3 (32x32 px, idx=row+col*8, 4 B/celula), 64 no
SC2 (16 px, col*16) e 128 no SC1 (8 px, col*32).  Cenario de luta se repete na
horizontal, entao a taxa de igualdade w[i] == w[i+passo] he alta S6 naquele
mapa.  Comparamos tambem dois despejos (antes/depois de andar) para ver o que
rolou com a camera.
"""
import sys, struct
from collections import Counter

OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
tag = sys.argv[1] if len(sys.argv) > 1 else 'v51dmp'

def load(n):
    with open(OUT + '%s_%s.bin' % (tag, n), 'rb') as f:
        return struct.unpack('>%dH' % (98304), f.read(196608))

d0 = load('d0'); d1 = load('d1'); d2 = load('d2'); d3 = load('d3')
print('carregado 4 despejos de 98304 palavras')

# 1) mapa de mudanca por bloco de 0x400 bytes (256 palavras)
print('\n== diferencas por bloco de 1 KB (palavras) ==')
print('bloco      d0-d1  d1-d2  d0-d3   amostra d0')
for b in range(0, 98304, 512):
    a = sum(1 for i in range(b, min(b + 512, 98304)) if d0[i] != d1[i])
    c = sum(1 for i in range(b, min(b + 512, 98304)) if d1[i] != d2[i])
    e = sum(1 for i in range(b, min(b + 512, 98304)) if d0[i] != d3[i])
    if a + c + e:
        print('0x%05x  %5d  %5d  %5d   %04x %04x %04x %04x' %
              (b * 2, a, c, e, d0[b], d0[b + 1], d0[b + 2], d0[b + 3]))

# 2) autocorrelacao por passo (coluna) em cada janela de 16 KB
print('\n== taxa de igualdade w[i]==w[i+passo] (janelas de 0x2000 bytes) ==')
print('base       p32   p64  p128')
for base in range(0x2000, 0x30000, 0x1000):
    w0 = base // 2
    if w0 + 4096 > 98304:
        break
    s = d0[w0:w0 + 4096]
    r = []
    for p in (16, 32, 64):        # palavras: 32 B = 16 w, 64 B = 32 w, 128 B = 64 w
        n = sum(1 for i in range(len(s) - p) if s[i] == s[i + p])
        r.append(round(100.0 * n / (len(s) - p)))
    if max(r) > 35:
        print('0x%05x   %4d  %4d  %4d  <<< candidato' % (base * 2, r[0], r[1], r[2]))

# 3) histograma das palavras de atributo nas regioes candidatas
print('\n== atributos (palavra 1 de cada celula) por base candidata ==')
for base in range(0x2000, 0x30000, 0x800):
    w0 = base // 2
    if w0 + 2048 > 98304:
        break
    s = d0[w0:w0 + 2048]
    cell = s[0::2]
    attr = s[1::2]
    nz = sum(1 for i in range(0, len(s), 2) if s[i] or s[i + 1])
    if nz < 20:
        continue
    ca = Counter(attr).most_common(3)
    print('0x%05x  celulas_naozeradas=%4d  attrs: %s  codes: %s' %
          (base * 2, nz, [(hex(a), n) for a, n in ca],
           [(hex(c), n) for c, n in Counter(cell).most_common(3)]))
