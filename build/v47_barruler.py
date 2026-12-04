#!/usr/bin/env python3
"""V47 - REGUA DAS BARRAS DE STUN ASSADAS (cena real, casa por VALOR do medidor).

As duas varreduras (chip novo e controle) sao tiradas com o MESMO roteiro de
golpes, mas os valores aparecem em quadros diferentes -- entao o pareamento e por
`med=<valor>` no nome do arquivo, nao por indice.

Para cada valor comum, recorta a faixa das duas barras (x 264..374, y 42..72) e
compara:

  * o HISTOGRAMA de cores: o cheio tem de usar as MESMAS canetas da rampa
    (verde/amarelo/laranja/vermelho) na MESMA quantidade, porque a V47 troca 12
    pastilhas por 1 faixa de azulejos + 1 rabo;
  * o PADRAO por coluna: em cada x, a cor dominante da linha do medidor.  A
    posição das bolinhas e o que mais importa (k = valor*12/limite, passo de
    8 px) -- se a faixa assada errasse o inicio ou o passo, isso divergiria.

Uso: python3 tools/v47_barruler.py <pasta_nova> <pasta_controle>
"""
import re
import sys
from collections import Counter
from pathlib import Path

import numpy as np
from PIL import Image

BASE = Path('/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/')
X0, X1, Y0, Y1 = 264, 374, 42, 72
# cores da rampa medida na V30 (canetas 4,6,10,12) -- aceita vizinhos de 1 nivel
RAMPA = [(0, 255, 0), (255, 255, 0), (255, 128, 0), (255, 0, 0),
         (0, 200, 0), (200, 200, 0), (255, 160, 60), (200, 0, 0)]


def shots(pasta):
    d = Path(pasta) if Path(pasta).is_absolute() else BASE / pasta
    out = {}
    for f in sorted(d.glob('b*-m*.png')):
        m = re.search(r'-m(\d+)\.png$', f.name)
        if m:
            out.setdefault(int(m.group(1)), f)      # primeiro quadro com aquele valor
    return out


def banda(f):
    a = np.asarray(Image.open(f).convert('RGB'))
    return a[Y0:Y1, X0:X1]


def eh_rampa(px):
    return any(abs(int(px[0]) - r) + abs(int(px[1]) - g) + abs(int(px[2]) - b) <= 40
               for r, g, b in RAMPA)


def assinatura(b):
    """(quantos px de rampa por cor, padrao por coluna)."""
    cores, colunas = Counter(), []
    for x in range(b.shape[1]):
        col = b[:, x]
        achou = None
        for px in col:
            if eh_rampa(px):
                achou = tuple(int(v) // 32 * 32 for v in px)
                break
        colunas.append(achou)
        for y in range(b.shape[0]):
            px = b[y, x]
            if eh_rampa(px):
                cores[tuple(int(v) // 32 * 32 for v in px)] += 1
    return cores, colunas


def main(novo, ctrl):
    A, B = shots(novo), shots(ctrl)
    comuns = sorted(set(A) & set(B))
    print('%s: %d valores | %s: %d valores | comuns: %d' %
          (novo, len(A), ctrl, len(B), len(comuns)))
    if not comuns:
        print('SEM VALORES COMUNS -- rode a varredura de novo')
        return
    ruins = 0
    for med in comuns:
        ca, pa = assinatura(banda(A[med]))
        cb, pb = assinatura(banda(B[med]))
        nx, nb = sum(ca.values()), sum(cb.values())
        mesmo_hist = (ca == cb)
        # comparamos o padrao por coluna onde AMBOS tem rampa; onde um dos dois e
        # fundo (None) o pixel pode ser o vazado do xadrez deixando o palco passar.
        par = [(i, a, b) for i, (a, b) in enumerate(zip(pa, pb)) if a and b]
        dif_col = [(i, a, b) for i, a, b in par if a != b]
        ok = mesmo_hist and not dif_col
        if not ok:
            ruins += 1
        print('  med=%2d  rampa: novo=%3d ctl=%3d  hist=%s  colunas_pareadas=%d differ=%d  %s'
              % (med, nx, nb, 'IGUAL' if mesmo_hist else 'DIFERENTE', len(par), len(dif_col),
                 'OK' if ok else 'X'))
        if dif_col[:3]:
            print('        exemplos:', dif_col[:3])
    print('RESULTADO: %d de %d valores com diferenca (novo=%s vs controle=%s)'
          % (ruins, len(comuns), novo, ctrl))


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
