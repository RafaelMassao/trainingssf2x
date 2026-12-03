#!/usr/bin/env python3
"""Mede FLICKER do MENU DE TREINO numa pasta de snapshots m*.png.

Mesma metodologia do tools/v43_flick.py (mediana por pixel da serie, quadro ruim se
passa do limite), com duas mudancas:

* a faixa default e a CAIXA DO MENU (screen x 44..340, y 44..132) -- nao a faixa do
  painel do Boxer;
* alem do veredito por pasta, imprime um mapa por LINHA (y) e por COLUNA (x) de quantos
  quadros cada posicao mudou: isso diz se o flash e o fundo quadriculado inteiro, so a
  moldura, so o texto ou uma faixa especifica.

Uso:
    python3 tools/v44_mflick.py <pasta> [pasta2 ...]
    MMENU_Y0=44 MMENU_Y1=132 MMENU_X0=44 MMENU_X1=340 MMENU_LIM=50 python3 tools/v44_mflick.py pasta
"""
import os
import sys
from pathlib import Path

import numpy as np
from PIL import Image

Y0 = int(os.getenv('MMENU_Y0', '44'))
Y1 = int(os.getenv('MMENU_Y1', '132'))
X0 = int(os.getenv('MMENU_X0', '44'))
X1 = int(os.getenv('MMENU_X1', '340'))
LIMITE = int(os.getenv('MMENU_LIM', '50'))
BASE = Path('/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37')


def mede(pasta: Path):
    shots = sorted(list(pasta.glob('m*.png')) + list(pasta.glob('s*.png')))
    if len(shots) < 5:
        return None
    pil = Image.open(shots[0])
    w, h = pil.size
    caixas = []
    for s in shots:
        im = Image.open(s).convert('RGB')
        if im.size != (w, h):
            im = im.resize((w, h))
        a = np.asarray(im, dtype=np.uint16)
        a = a[min(Y0, h - 1):min(Y1, h), min(X0, w - 1):min(X1, w), :]
        caixas.append(a)
    stack = np.stack(caixas)
    med = np.median(stack, axis=0)
    difs, mask = [], np.zeros(stack.shape[1:3], dtype=np.int32)
    for c in caixas:
        d = np.abs(c.astype(np.int16) - med.astype(np.int16)).max(axis=2) > 8
        difs.append(int(d.sum()))
        mask += d.astype(np.int32)
    ruins = [i for i, d in enumerate(difs) if d > LIMITE]
    por_linha = (mask > 0).sum(axis=1)      # quantos pixels dessa linha mudaram
    por_col = (mask > 0).sum(axis=0)
    return dict(n=len(shots), ruins=ruins, difs=difs, res=(w, h),
                faixa=(Y0, Y1, X0, X1), pior=max(difs), por_linha=por_linha,
                por_col=por_col, med=med)


def relata(r, nome):
    ver = 'OK (0 flicker)' if not r['ruins'] else f"RUIM ({len(r['ruins'])} quadros)"
    print(f"{nome}: {ver}  ruins={len(r['ruins'])}/{r['n']}  pior={r['pior']}px  "
          f"res={r['res']} faixa=y{r['faixa'][0]}..{r['faixa'][1]} x{r['faixa'][2]}..{r['faixa'][3]}")
    if r['ruins']:
        print('   indices:', ' '.join(str(i) for i in r['ruins'][:28]))
    print('   piores quadros:', ', '.join(f'{i}:{d}px' for i, d in
                                         sorted(enumerate(r['difs']), key=lambda t: -t[1])[:8]))
    lin = r['por_linha']
    quentes = [i for i, v in enumerate(lin) if v > 40]
    if quentes:
        print(f'   linhas que mudam (>40 px): y {Y0 + quentes[0]}..{Y0 + quentes[-1]}  '
              f'(total {len(quentes)} de {len(lin)})')
    col = r['por_col']
    cq = [i for i, v in enumerate(col) if v > 40]
    if cq:
        print(f'   colunas que mudam (>40 px): x {X0 + cq[0]}..{X0 + cq[-1]}  (total {len(cq)})')


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    for arg in argv[1:]:
        p = Path(arg)
        if not p.is_dir():
            p = BASE / arg
        r = mede(p)
        if r is None:
            print(f'{p.name}: snapshots insuficientes')
            continue
        relata(r, p.name)
    return 0


if __name__ == '__main__':
    raise SystemExit(main(sys.argv))
