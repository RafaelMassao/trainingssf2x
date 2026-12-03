#!/usr/bin/env python3
"""Confere, pixel a pixel, a cor dos tracos desenhados pela V37.

Uso: python3 cor_v37.py TAG BASE_OF IMG:rect,rect ...
  TAG        prefixo dos PNGs (ex. v37f)
  BASE_OF    PNG sem caixas (ex. off)
  ITEM       <png>-<nome> [L R T B]  -> retangulos esperados naquele PNG

Mede: para cada borda, quantos pixels da borda tem a cor esperada (branco ou
vermelho) e quais as cores mais comuns dos pixels que MUDARAM em relacao ao
baseline.
"""
import sys, collections
from PIL import Image

OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
BRANCO = (255, 255, 255)
VERMELHO = (255, 34, 68)


def load(tag, nm):
    im = Image.open(OUT + f'{tag}-{nm}.png').convert('RGB')
    return im, im.load(), im.size


def bordas(L, R, T, B):
    pts = []
    for x in range(L, R + 1):
        pts += [(x, T), (x, B)]
    for y in range(T, B + 1):
        pts += [(L, y), (R, y)]
    return pts


def main():
    tag = sys.argv[1]
    base_nm = sys.argv[2]
    bib, bp, size = load(tag, base_nm)
    print(f'baseline {tag}-{base_nm}.png tamanho={size}')
    grupos = []
    for tok in sys.argv[3:]:
        if ',' in tok:
            grupos[-1][1].append(tuple(int(v) for v in tok.split(',')))
        else:
            grupos.append([tok, []])
    for nm, rects in grupos:
        if not rects:
            continue
        im, px, sz = load(tag, nm)
        # diferenca bruta contra o baseline
        dif = collections.Counter()
        for y in range(sz[1]):
            for x in range(sz[0]):
                a, b = px[x, y], bp[x, y]
                if a != b:
                    dif[a] += 1          # cor NOVA (na foto analisada)
        print(f'\n== {tag}-{nm}.png pixels diferentes do baseline: {sum(dif.values())}')
        for c, n in dif.most_common(6):
            print(f'   cor nova {c} x{n}')
        for (L, R, T, B) in rects:
            pts = bordas(L, R, T, B)
            hist = collections.Counter(px[x, y] for (x, y) in pts)
            branco = sum(n for c, n in hist.items() if min(c) >= 200)
            verm = sum(n for c, n in hist.items() if c[0] >= 200 and c[1] < 90 and c[2] < 110)
            print(f'   retangulo L{L} R{R} T{T} B{B}: {len(pts)} amostras, '
                  f'branco={branco} vermelho={verm} topo={hist.most_common(3)}')
            # continuidade: quantas posicoes da borda tem ALGO desenhado (diferente do baseline)
            ok_h = sum(1 for x in range(L, R + 1) if px[x, T] != bp[x, T] or px[x, B] != bp[x, B])
            ok_v = sum(1 for y in range(T, B + 1) if px[L, y] != bp[L, y] or px[R, y] != bp[R, y])
            print(f'      borda horizontal alterada {ok_h}/{2*(R-L+1)}  vertical {ok_v}/{2*(B-T+1)}')


main()
