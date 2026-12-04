#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""v47_font.py -- mede a fonte do jogo (codigos 0x8000|ASCII) para o atlas V47.

Para cada glifo: bounding box da tinta (caneta != 15), canetas usadas e um
histograma por coluna.  Serve para duas decisoes:
  1) a tinta cabe em 8 colunas?  (digrafo: duas letras num azulejo de 16 px)
  2) qual deslocamento em x/y cada metade precisa para reproduzir o layout
     atual (pitch de 8 px, azulejo de 16 px) sem mover um pixel.
Uso: python3 tools/v47_font.py "G.STRAIGHT" 
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import gfx_bake as gb

BASE = 0x8000


def glyphs(dec, text):
    codes = [BASE | ord(c) for c in text if c != ' ']
    return text, gb.decode_tiles(dec, codes[0], codes[-1]) if False else None


def main():
    text = sys.argv[1] if len(sys.argv) > 1 else 'GSTRAIUPDHFBCSX'
    dec = gb.load_decoded()
    print('texto: %r' % text)
    print(' ch  code    bbox(x0..x1,y0..y1)  canetas   col->n tinta')
    allcols = np.zeros(16, dtype=int)
    for ch in text:
        c = BASE | ord(ch)
        t = gb.decode_tiles(dec, c, c)[0]
        ink = t != 15
        if not ink.any():
            print(' %r  0x%04x  VAZIO' % (ch, c))
            continue
        xs = np.where(ink.any(0))[0]
        ys = np.where(ink.any(1))[0]
        pens = sorted(set(int(p) for p in t[ink]))
        allcols += ink.any(0).astype(int)
        print(' %r  0x%04x  x %2d..%-2d y %2d..%-2d  w=%2d h=%2d  %s'
              % (ch, c, xs[0], xs[-1], ys[0], ys[-1], len(xs), len(ys), pens))
    print('colunas usadas (uniao):', ''.join('#' if v else '.' for v in allcols))
    print('largura maxima de um glifo:', max(int((gb.decode_tiles(dec, BASE | ord(c), BASE | ord(c))[0] != 15).any(0).sum()) for c in set(text) if c != ' '))


if __name__ == '__main__':
    main()
