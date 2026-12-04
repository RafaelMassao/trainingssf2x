#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""v47_proof.py -- prova de que o caminho ASSADO do painel pinta IGUAL ao atual.

Compara, azulejo por azulejo e em canvas de tela, duas maneiras de desenhar:
  * ROTULO: 1 registro por caractere (emit_char / tabela da V7): tile 0x8000|c
    colado em obj x = X + 8k;
  * V47: 1 registro por string: cadeia de digrafos colada em obj x = X + 16j.
  * BARRA: 1 registro por pastilha: bolinha (caneta p) colada em x = X + 4 + 8i;
  * V47: cadeia de pares colada em x = X + 4 + 16j (+ metade esquerda no rabo).
Canoes: caneta 15 = vazado (nao pinta).  Exige diferenca ZERO de pixels.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import gfx_bake as gb
import gfx_atlas as ga

TRANS = 15


def canvas(w, h, fill=0):
    return np.full((h, w), fill, dtype=np.uint8)


def paste(cv, tile, x, base=0):
    """coloca a tinta de `tile` em x (vazado nao cobre); base = valor do vazado."""
    h, w = tile.shape
    for j in range(w):
        xx = x + j
        if xx < 0 or xx >= cv.shape[1]:
            continue
        for i in range(h):
            v = tile[i, j]
            if v != TRANS:
                cv[i, xx] = v


def main():
    dec = gb.load_decoded()
    pool, tiles, meta = ga.build(dec)
    bad = 0

    print('== ROTULOS ==')
    for i, (s, (code, n, x, y)) in enumerate(zip(ga.V47_STR, meta['lab'])):
        W = 16 * (n + 1) + 16
        a = canvas(W, 16)
        b = canvas(W, 16)
        for k, ch in enumerate(s):
            if ch == ' ':
                continue
            t = gb.decode_tiles(dec, ga.FONT_BASE | ord(ch), ga.FONT_BASE | ord(ch))[0]
            paste(a, t, 8 * k)                    # como hoje (1 registro por letra)
        for j in range(n):                        # caminho assado
            paste(b, tiles[code + j], 16 * j)
        d = int((a != b).sum())
        print(' L%d %-11s cadeia 0x%05x n=%d  pixels diferentes: %d' % (i, s, code, n, d))
        bad += d

    print('== BARRAS (12 pastilhas, todas as canetas) ==')
    for base, h1, p in meta['dots']:
        for k in range(0, 13):                    # k pastilhas acesas
            W = 8 * 12 + 32
            a = canvas(W, 16)
            b = canvas(W, 16)
            ball = None
            for off in range(6):                  # azulejo nativo da caneta p
                t = gb.decode_tiles(dec, ga.BALL_BASE + off, ga.BALL_BASE + off)[0]
                if p in set(int(v) for v in t[t != TRANS]):
                    ball = t
                    break
            assert ball is not None, p
            for i in range(k):
                paste(a, ball, 8 * i)                  # como hoje: tile em 8i, tinta em 4..11
            pairs, odd = k // 2, k % 2
            assert pairs <= ga.V47_DOTCHAIN
            for j in range(pairs):
                paste(b, tiles[base + j], 4 + 16 * j)
            if odd:
                paste(b, tiles[h1], 4 + 16 * pairs)
            d = int((a != b).sum())
            if d:
                print('  caneta 0x%02x k=%2d: %d pixels diferentes' % (p, k, d))
                bad += d
    print('== RESULTADO: %s (%d) ==' % ('IDENTICO' if bad == 0 else 'DIFERE', bad))

    # amostra visual dos digrafos
    codes = [c for c, n, x, y in meta['lab']]
    sh = canvas(sum(n for _, n, _, _ in meta['lab']) * 16 + 16, 16 * len(codes) + 16)
    row = 0
    for code, n, x, y in meta['lab']:
        for j in range(n):
            paste(sh, tiles[code + j], 8 + 16 * j, row * 16 + 8)
        row += 1
    from PIL import Image
    pp = [0, 0, 0] * 14 + [40, 30, 20] + [200, 200, 200]
    im = Image.fromarray(sh, 'P')
    im.putpalette(pp)
    out = 'reversal_impl/qa/v37/v47_lab.png'
    im.resize((sh.shape[1] * 3, sh.shape[0] * 3), Image.NEAREST).save(out)
    print('amostra: %s' % out)


if __name__ == '__main__':
    main()
