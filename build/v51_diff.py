#!/usr/bin/env python3
"""V51: compara cada PNG do mapa com o de referencia e diz ONDE a tela mudou.

Uso: python3 tools/v51_diff.py <prefixo>   (ex.: reversal_impl/qa/v37/v51map)
Imprime por arquivo: caixa de diferenca (x0,y0,x1,y1), n pixels mudados,
e o formato da mudanca (faixa horizontal => SC3 32px; colunas => SC2 16px;
coluna fina => SC1 8px).
"""
import sys, glob, os
from PIL import Image

pref = sys.argv[1]
ref_path = pref + '_ref.png'
if not os.path.exists(ref_path):
    print('sem referencia', ref_path); sys.exit(1)
ref = Image.open(ref_path).convert('RGB')
W, H = ref.size
rp = ref.load()

def diff(path):
    im = Image.open(path).convert('RGB')
    if im.size != ref.size:
        return None
    p = im.load()
    x0, y0, x1, y1 = W, H, -1, -1
    n = 0
    for y in range(H):
        for x in range(W):
            a = p[x, y]; b = rp[x, y]
            if abs(a[0]-b[0]) + abs(a[1]-b[1]) + abs(a[2]-b[2]) > 24:
                n += 1
                if x < x0: x0 = x
                if x > x1: x1 = x
                if y < y0: y0 = y
                if y > y1: y1 = y
    return n, x0, y0, x1, y1

for path in sorted(glob.glob(pref + '_[0-9][0-9][0-9].png')):
    r = diff(path)
    if r is None:
        print(os.path.basename(path), 'tamanho diferente'); continue
    n, x0, y0, x1, y1 = r
    if n == 0:
        print('%s  nada' % os.path.basename(path))
    else:
        w, h = x1-x0+1, y1-y0+1
        print('%s  px=%6d  caixa=(%3d,%3d)-(%3d,%3d) %dx%d' %
              (os.path.basename(path), n, x0, y0, x1, y1, w, h))
