#!/usr/bin/env python3
"""Casa, quadro a quadro, a régua do menu (pixels) com a presenca do fundo no banco
espelhado (menuEmB do log da sonda) e com PREV.  Uso: tools/v44_corr.py <tag> [N=5]
"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

BASE = Path('/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37')
tag = sys.argv[1]
N = int(sys.argv[2]) if len(sys.argv) > 2 else 5
log = (BASE / f'{tag}.log').read_text()
lin = re.findall(r'm(\d\d\d).*?PREV= *(\d+).*?menuEmB= *(-?\d+)', log)
print(f'{tag}: {len(lin)} linhas de sonda')
imgs = sorted((BASE / tag).glob('m*.png'))
A = np.stack([np.asarray(Image.open(f).convert('RGB'), dtype=np.int16) for f in imgs])


def escuro(y0, y1, x0, x1):
    lum = A[:, y0:y1, x0:x1, :].mean(axis=3)
    return (lum < 24).sum(axis=(1, 2))


rodape = 48 + 16 * N
topo = escuro(46, 49, 48, 336)
rod = escuro(rodape - 1, rodape + 2, 48, 336)
cab = A[:, 52:64, 60:320, :].mean(axis=3)
cab = (cab > 150).sum(axis=(1, 2))
med_t, med_r, med_c = np.median(topo), np.median(rod), np.median(cab)
ruins = []
for k, (i, pv, mb) in enumerate(lin):
    if k >= len(topo):
        break
    ruim = abs(topo[k] - med_t) > 40 or abs(cab[k] - med_c) > 100
    if ruim or int(mb) != 1:
        ruins.append((int(i), int(pv), int(mb), int(topo[k]), int(rod[k]), int(cab[k]), ruim))
print(f'  medianas: topo={med_t:.0f} rodape={med_r:.0f} cabecalho={med_c:.0f}')
print(f'  quadros suspeitos ({len(ruins)}):  idx PREV menuEmB topo rodape cabecalho ruim?')
for r in ruins[:30]:
    print('  m%03d %5d %6d %5d %6d %6d   %s' % (r[0], r[1], r[2], r[3], r[4], r[5], 'SIM' if r[6] else 'nao'))
print('  menuEmB distribuicao:', dict(zip(*np.unique([int(x[2]) for x in lin], return_counts=True))))
print('  PREV distribuicao:', dict(zip(*np.unique([int(x[1]) for x in lin], return_counts=True))))
