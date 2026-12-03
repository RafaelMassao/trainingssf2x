#!/usr/bin/env python3
"""Separa FLICKER REAL de movimento do cenario numa serie de snapshots.

Motivo: dentro da caixa do menu o fundo e um xadrez 50% transparente, entao o palco
(que rola) aparece atraves dele e qualquer metrica Ingenua de "pixels que mudam" da
140/140.  Aqui a assinatura e por pixel:

  * `p_alt`  = fracao de transicoes i->i+1 em que o pixel mudou;
  * `p_alt2` = fracao de transicoes i->i+2 em que o pixel mudou.

Pixel de FLICKER (conteudo que so existe em metade dos quadros) muda sempre de um
quadro para o outro (p_alt ~ 1) e muda (quase) NUNCA saltando dois (p_alt2 ~ 0).
Pixel de cenario em movimento muda nos dois.  Pixel estavel nao muda em nenhum.

Uso: python3 tools/v44_sig.py <pasta> [prefixo=m] [--top 12]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

BASE = Path('/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37')


def carrega(pasta: Path, prefixo: str):
    fs = sorted(pasta.glob(f'{prefixo}*.png'))
    if len(fs) < 8:
        raise SystemExit(f'{pasta}: snapshots insuficientes ({len(fs)})')
    A = np.stack([np.asarray(Image.open(f).convert('RGB'), dtype=np.int16) for f in fs])
    return fs, A


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    pasta = Path(argv[1])
    if not pasta.is_dir():
        pasta = BASE / argv[1]
    prefixo = argv[2] if len(argv) > 2 and not argv[2].startswith('--') else 'm'
    fs, A = carrega(pasta, prefixo)
    n, h, w, _ = A.shape
    d1 = (np.abs(A[1:] - A[:-1]).max(axis=3) > 8).mean(axis=0)
    d2 = (np.abs(A[2:] - A[:-2]).max(axis=3) > 8).mean(axis=0)
    flick = (d1 > 0.85) & (d2 < 0.15)
    total = int(flick.sum())
    print(f'{pasta.name}: {n} fotos {w}x{h}')
    print(f'  flicker puro (muda todo quadro, igual a cada 2): {total} px')
    ys, xs = np.nonzero(flick)
    if total:
        print(f'  caixa dos pixels de flicker: y {ys.min()}..{ys.max()}  x {xs.min()}..{xs.max()}')
        rows = np.bincount(ys, minlength=h)
        cols = np.bincount(xs, minlength=w)
        top = np.argsort(-rows)[:12]
        print('  linhas com mais flicker:', ', '.join(f'y{int(i)}:{rows[i]}' for i in top if rows[i]))
        topc = np.argsort(-cols)[:16]
        print('  colunas com mais flicker:', ', '.join(f'x{int(i)}:{cols[i]}' for i in topc if cols[i]))
    estavel = int((d1 < 0.02).sum())
    movendo = int(((d1 > 0.5) & (d2 > 0.5)).sum())
    print(f'  pixels estaveis: {estavel}   pixels em movimento real: {movendo}')
    mapa = (np.stack([flick[40:140, 24:360], d1[40:140, 24:360] > 0.85, d2[40:140, 24:360] > 0.5],
                      axis=2).astype(np.uint8) * [255, 90, 0]).sum(axis=2, dtype=np.uint8)
    out = pasta.parent / f'{pasta.name}_assinatura.png'
    Image.fromarray(mapa).resize((336 * 3, 100 * 3), Image.NEAREST).save(out)
    print(f'  mapa (branco=flicker puro, vermelho=muito movimento): {out}')
    return 0


if __name__ == '__main__':
    raise SystemExit(main(sys.argv))
