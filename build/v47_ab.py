#!/usr/bin/env python3
"""V47 - PROVA A/B PIXEL A PIXEL DO PAINEL ASSADO.

Nao basta "nao flicka": o painel da V47 tem de sair IGUAL ao caminho vivo (V44),
quadro a quadro.  Este cinto pega duas pastas de snapshots tirados pelo MESMO
cinto (mame_v40_flick.lua, HUD ligado, lutadores parados) -- uma com o chip novo
e outra com o controle -- e compara:

  * a FAIXA DO PAINEL (x 20..330, y 38..92): aqui a diferenca tem de ser zero;
  * o resto do quadro: serve para explicar qualquer diferenca que aparecer
    (os bonecos se mexem e um atraso de 1 quadro entre as duas corridas muda o
    palco, nao o nosso desenho).

Uso: python3 tools/v47_ab.py <pasta_nova> <pasta_controle>
Saida: linhas por quadro com px_diferentes (faixa / quadro inteiro) e, no final,
o pior quadro salvo em <pasta_nova>/ab-diff.png (faixa ampliada x3, com o mapa
da diferenca embaixo).
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

X0, X1, Y0, Y1 = 20, 330, 38, 92        # faixa do painel (medida em p84-hud.png)

BASE = Path('/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/')


def quadros(p):
    return sorted(Path(p).glob('*.png')) or sorted(Path(BASE, p).glob('*.png'))


def carrega(f):
    a = np.asarray(Image.open(f).convert('RGB'), dtype=np.int16)
    return a


def main(a_dir, b_dir):
    A, B = quadros(a_dir), quadros(b_dir)
    n = min(len(A), len(B))
    print('A=%s(%d)  B=%s(%d)  pareando %d quadros' % (a_dir, len(A), b_dir, len(B), n))
    pior, pior_px, worst = -1, -1, None
    ruins = 0
    for i in range(n):
        x, y = carrega(A[i]), carrega(B[i])
        if x.shape != y.shape:
            y = np.asarray(Image.fromarray(y.astype('uint8')).resize(
                (x.shape[1], x.shape[0]), Image.NEAREST), dtype=np.int16)
        dif = (np.abs(x - y).sum(axis=2) > 24)
        banda = dif[Y0:Y1, X0:X1].sum()
        tudo = dif.sum()
        if banda:
            ruins += 1
        if banda > pior_px:
            pior, pior_px, worst = i, banda, (x, y, dif)
        if banda or i in (0, n - 1):
            print('  q%03d  banda=%4d  quadro=%5d   (%s vs %s)' % (i, banda, tudo,
                  Path(A[i]).name, Path(B[i]).name))
    print('RESULTADO: %d de %d quadros com diferenca na faixa do painel; '
          'pior = %d px (quadro %d)' % (ruins, n, pior_px, pior))
    if worst is not None and ruins:
        x, y, dif = worst
        out = Path(a_dir) if Path(a_dir).is_dir() else Path(BASE, a_dir)
        zoom = 3
        banda = np.concatenate([x[Y0:Y1, X0:X1], y[Y0:Y1, X0:X1]], axis=0)
        mask = np.concatenate([dif[Y0:Y1, X0:X1]] * 2, axis=0).astype('uint8') * 255
        w, h = X1 - X0, Y1 - Y0
        arr = np.asarray(Image.fromarray(banda.astype('uint8')).resize(
            (w * zoom, h * 2 * zoom), Image.NEAREST)).copy()
        m2 = np.asarray(Image.fromarray(mask).resize(
            (w * zoom, h * 2 * zoom), Image.NEAREST)) > 0
        arr[m2] = (255, 0, 255)
        Image.fromarray(arr).save(out / 'ab-diff.png')
        print('imagem do pior quadro: %s' % (out / 'ab-diff.png'))


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
