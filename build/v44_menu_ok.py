#!/usr/bin/env python3
"""Integridade do MENU DE TREINO quadro a quadro (regua proprio, sem depender do palco).

Ideia: a moldura e o texto do menu sao SOLIDOS, entao da para contar, em cada quadro,
quantos pixels dessas regioes estao como deveriam.  Se o numero oscila entre dois
valores a cada quadro, o menu esta piscando (e a diferenca diz QUANTOS registros se
perderam).  Movimento do palco nao contamina porque so olhamos canetas solidas.

Geometria da V34 (documentada em tools/v21_hud_stun.inc, bloco gh_v34_menu_bg_v34):
  caixa: obj x 0x70..0x190 => screen x 48..335 ; obj y 0x40 + 16*i => screen y 48..
  moldura: topo screen y 47, rodape screen y 48+16N (N=5 TREINO, 4 DUMMY/MISC),
           laterais em screen x 47 e x 336
  texto: cabecalho das abas em screen y 54..63; linhas de itens comecam em y ~70

Uso: python3 tools/v44_menu_ok.py <pasta> [N=5]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

BASE = Path('/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37')
ESCURO = 24
CLARO = 150


def carrega(pasta, prefixo='m'):
    fs = sorted(pasta.glob(f'{prefixo}*.png'))
    if len(fs) < 6:
        raise SystemExit(f'{pasta}: snapshots insuficientes')
    return np.stack([np.asarray(Image.open(f).convert('RGB'), dtype=np.int16) for f in fs])


def conta(A, y0, y1, x0, x1, escuro=True):
    lum = A[:, y0:y1, x0:x1, :].mean(axis=3)
    return ((lum < ESCURO) if escuro else (lum > CLARO)).astype(np.int32).sum(axis=(1, 2))


def estatistica(nome, v):
    u = np.unique(v)
    if len(u) == 1:
        print(f'  {nome:<22} estavel: {int(v[0])} px em {len(v)}/{len(v)} quadros')
        return 0
    seq = ' '.join(str(int(x)) for x in v[:20])
    med = int(np.median(v))
    ruins = int((np.abs(v - med) > max(4, 0.10 * med)).sum())
    print(f'  {nome:<22} min={int(v.min())} max={int(v.max())} mediana={med} '
          f'valores={len(u)} quadros_fora={ruins}/{len(v)}')
    print(f'      20 primeiros: {seq}')
    return ruins


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    pasta = Path(argv[1])
    if not pasta.is_dir():
        pasta = BASE / argv[1]
    N = int(argv[2]) if len(argv) > 2 else 5
    A = carrega(pasta)
    rodape = 48 + 16 * N
    print(f'{pasta.name}: {A.shape[0]} fotos, N={N} (rodape em screen y {rodape})')
    r = 0
    r += estatistica('moldura topo', conta(A, 46, 49, 48, 336))
    r += estatistica('moldura rodape', conta(A, rodape - 1, rodape + 2, 48, 336))
    r += estatistica('moldura esquerda', conta(A, 48, rodape, 46, 49))
    r += estatistica('moldura direita', conta(A, 48, rodape, 335, 338))
    r += estatistica('cabecalho das abas', conta(A, 52, 64, 60, 320, escuro=False))
    r += estatistica('linhas de itens', conta(A, 66, rodape - 4, 60, 320, escuro=False))
    r += estatistica('valores SIM/Nao', conta(A, 66, rodape - 4, 250, 330, escuro=False))
    print('  veredito:', 'MENU ESTAVEL' if r == 0 else f'MENU INSTAVEL ({r} contagens oscilando)')
    return 0


if __name__ == '__main__':
    raise SystemExit(main(sys.argv))
