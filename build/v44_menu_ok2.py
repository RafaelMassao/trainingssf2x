#!/usr/bin/env python3
"""Regua do MENU DE TREINO com N automatico por quadro.

Motivo da versao 2 (V44): a V1 pedia N fixo na linha de comando.  Em combate o
cinto aperta botoes e a ABA muda (TREINO = 4 linhas => N=5; DUMMY/MISC = 3 linhas
=> N=4), entao o rodape era medido na linha errada e parecia "ausente" em 96 dos
140 quadros -- artefato de medicao, nao do hack.  Aqui o N de cada quadro e
detectado pela propria moldura: escolhe a linha 48+16N com mais pixels escuros.

Regioes solidas (nao dependem do palco):
  topo      y 46..49, x 48..336      (azulejo 0xF273, 18 segmentos)
  rodape    y 48+16N-1 .. +2         (mesmo azulejo)
  esquerda  y 48..48+16N, x 46..49   (0xF2A8)
  direita   y 48..48+16N, x 335..338
  cabecalho y 52..64, x 60..320      (texto claro das tres abas)
  itens     y 66..rodape-4, x 60..320 (texto claro das linhas)

Uso: tools/v44_menu_ok2.py <pasta> [pasta2 ...]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

BASE = Path('/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37')
ESCURO, CLARO = 24, 150


def carrega(pasta):
    fs = sorted(pasta.glob('m*.png'))
    if len(fs) < 6:
        raise SystemExit(f'{pasta}: snapshots insuficientes ({len(fs)})')
    return np.stack([np.asarray(Image.open(f).convert('RGB'), dtype=np.int16) for f in fs])


def escuro(A, y0, y1, x0, x1):
    lum = A[:, y0:y1, x0:x1, :].mean(axis=3)
    return (lum < ESCURO).sum(axis=(1, 2))


def claro(A, y0, y1, x0, x1):
    lum = A[:, y0:y1, x0:x1, :].mean(axis=3)
    return (lum > CLARO).sum(axis=(1, 2))


def escuro1(A, i, y0, y1, x0, x1):
    lum = A[i:i + 1, y0:y1, x0:x1, :].mean(axis=3)
    return int((lum < ESCURO).sum())


def claro1(A, i, y0, y1, x0, x1):
    lum = A[i:i + 1, y0:y1, x0:x1, :].mean(axis=3)
    return int((lum > CLARO).sum())


def analisa(nome, A):
    f = A.shape[0]
    # 1) N por quadro: rodape mais escuro entre as候选 3..6
    cand = {N: escuro(A, 48 + 16 * N - 1, 48 + 16 * N + 2, 48, 336) for N in (3, 4, 5, 6)}
    stack = np.stack([cand[N] for N in (3, 4, 5, 6)])
    Ns = np.array((3, 4, 5, 6))[stack.argmax(axis=0)]
    vals = stack.max(axis=0)
    # 2) regioes com o N de cada quadro
    topo = escuro(A, 46, 49, 48, 336)
    esquerda = np.array([escuro1(A, i, 48, 48 + 16 * Ns[i], 46, 49) for i in range(f)])
    direita = np.array([escuro1(A, i, 48, 48 + 16 * Ns[i], 335, 338) for i in range(f)])
    cab = claro(A, 52, 64, 60, 320)
    itens = np.array([claro1(A, i, 66, 44 + 16 * Ns[i], 60, 320) for i in range(f)])
    rod = np.array([vals[i] for i in range(f)])
    print(f'== {nome}  {f} quadros  N por quadro: '
          f'{dict(zip(*np.unique(Ns, return_counts=True)))}')
    pior = 0
    for rot, v, esperado in (('topo', topo, 437), ('rodape', rod, 430),
                             ('esquerda', esquerda, 90), ('direita', direita, 90),
                             ('cabecalho', cab, 549), ('itens', itens, None)):
        # A mediana e por ABA (N): caixa de 4 linhas e caixa de 3 linhas tem contagens
        # legitimamente diferentes; comparar tudo contra uma mediana unica inventaria
        # flicker onde so existe mudanca de aba.
        ruins = 0
        grupos = []
        for n_aba in np.unique(Ns):
            m = (Ns == n_aba)
            vv = v[m]
            med = np.median(vv)
            lim = max(12, 0.12 * med)
            k = int((np.abs(vv - med) > lim).sum())
            ruins += k
            grupos.append(f'N{int(n_aba)}:{int(med)}px/{k}')
        u = np.unique(v)
        extra = ''
        if esperado and np.median(v) < 0.8 * esperado:
            extra = f'  ATENCAO: abaixo do esperado {esperado}'
        print(f'   {rot:<10} min={int(v.min()):5d} max={int(v.max()):5d} '
              f'valores={len(u):3d} quadros_fora={ruins}/{f}  por-aba[{' '.join(grupos)}]{extra}')
        pior = max(pior, ruins)
    print(f'   veredito: {"MENU ESTAVEL" if pior == 0 else f"OSCILA em {pior}/{f} quadros"}')
    return pior


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    tot = 0
    for a in argv[1:]:
        p = Path(a)
        if not p.is_dir():
            p = BASE / a
        tot += analisa(p.name, carrega(p))
    return 0


if __name__ == '__main__':
    raise SystemExit(main(sys.argv))
