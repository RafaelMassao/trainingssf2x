#!/usr/bin/env python3
"""Mede FLICKER de uma pasta de snapshots consecutivos (fk_*/sNNN.png).

Regra fechada na V40q (a que diagnosticou a tarja de baixo y72..87): para cada
quadro, compara a FAIXA DO PAINEL com a mediana por pixel da serie inteira e
conta os pixels que mudam.  Um quadro e "piscando" quando passa de 50 pixels
diferentes -- abaixo disso e ruido de compressao/telemetria do jogo.

Uso: python3 tools/v43_flick.py <pasta> [pasta2 ...]
Imprime: quadros ruins / total, indices suspeitos e a diferenca maxima.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

Y0, Y1, X0, X1 = 66, 94, 0, 272   # faixa do painel que o usuario pediu ampliada
LIMITE = 50


def mede(pasta: Path):
    shots = sorted(pasta.glob('s*.png'))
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
        if h > Y1 and w > X1:
            a = a[Y0:Y1, X0:X1, :]
        caixas.append(a)
    stack = np.stack(caixas)
    med = np.median(stack, axis=0)
    difs = []
    for c in caixas:
        d = int(np.count_nonzero(np.abs(c.astype(np.int16) - med.astype(np.int16))
                                 .max(axis=2) > 8))
        difs.append(d)
    ruins = [i for i, d in enumerate(difs) if d > LIMITE]
    return dict(n=len(shots), ruins=ruins, piores=sorted(range(len(difs)),
                                                         key=lambda i: -difs[i])[:6],
                difs=difs, faixa=(Y0, Y1, X0, min(X1, w)), res=(w, h))


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    base = Path('/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37')
    for arg in argv[1:]:
        p = Path(arg)
        if not p.is_dir():
            p = base / arg
        r = mede(p)
        if r is None:
            print(f'{p.name}: snapshots insuficientes')
            continue
        veredito = 'OK (0 flicker)' if not r['ruins'] else f"RUIM ({len(r['ruins'])} quadros)"
        print(f"{p.name}: {veredito}  ruins={len(r['ruins'])}/{r['n']} "
              f"res={r['res']} faixa=y{r['faixa'][0]}..{r['faixa'][1]} "
              f"x{r['faixa'][2]}..{r['faixa'][3]}")
        if r['ruins']:
            print('   indices:', ' '.join(str(i) for i in r['ruins'][:24]))
        print('   piores quadros:', ', '.join(f'{i}:{r["difs"][i]}px' for i in r['piores']))
    return 0


if __name__ == '__main__':
    raise SystemExit(main(sys.argv))
