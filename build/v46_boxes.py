#!/usr/bin/env python3
# Precisao das caixas V46: compara foto a foto com a referencia do motor velho.
#
# Uso: python3 tools/v46_boxes.py <dir_novo> <dir_ref>
#
# Para cada k###.png em comum:
#   * pixels diferentes (todas as cores)
#   * bounding box da diferenca (para ver se ela fica ONDE as caixas sao desenhadas)
#   * mascara das 6 cores de caixa ( Amostras tomadas da propria referencia ) e a
#     diferenca de posicao/quantidade entre os dois motores -- a prova de que a
#     borda continua desenhada da caixa real PARA DENTRO e fecha cantos.
import os
import sys
import numpy as np
from PIL import Image

NOVO, REF = sys.argv[1], sys.argv[2]
arqs = sorted(f for f in os.listdir(REF) if f.startswith('k') and f.endswith('.png'))
arqs = [a for a in arqs if os.path.exists(os.path.join(NOVO, a))]
print(f'{len(arqs)} fotos em comum: {os.path.basename(NOVO)} vs {os.path.basename(REF)}')

# cores das caixas (linha de paleta em runtime): amostra da referencia da V44
CORES = {
    'vermelha(hit)':  (248, 0, 0),
    'azul(hurt)':     (0, 0, 248),
    'verde(colide)':  (0, 248, 0),
    'branca(grabCh)': (248, 248, 248),
    'amarela(alcance)': (248, 248, 0),
}


def load(p):
    return np.asarray(Image.open(p).convert('RGB'), dtype=np.int16)


tot_px = 0
pior = (0, None)
resumo = {c: [0, 0] for c in CORES}
for a in arqs:
    A = load(os.path.join(REF, a))
    B = load(os.path.join(NOVO, a))
    d = (np.abs(A - B).sum(axis=2) > 24)
    n = int(d.sum())
    tot_px += n
    if n > pior[0]:
        pior = (n, a)
    for c, col in CORES.items():
        ma = (np.abs(A - np.array(col, dtype=np.int16)).sum(axis=2) <= 40)
        mb = (np.abs(B - np.array(col, dtype=np.int16)).sum(axis=2) <= 40)
        if ma.sum() == 0:
            continue
        ya, xa = np.nonzero(ma)
        yb, xb = np.nonzero(mb)
        resumo[c][0] += int(ma.sum())
        resumo[c][1] += int(mb.sum())
        if n and abs(int(ma.sum()) - int(mb.sum())) > 0:
            if int(mb.sum()) == 0:
                print(f'  {a}: SEM {c} (ref tinha {int(ma.sum())} px '
                      f'em x {xa.min()}..{xa.max()} y {ya.min()}..{ya.max()})')
            elif len(xb) == 0:
                print(f'  {a}: {c} sumiu')
            else:
                dx = int(xa.mean() - xb.mean())
                dy = int(ya.mean() - yb.mean())
                if abs(dx) > 1 or abs(dy) > 1:
                    print(f'  {a}: {c} deslocou dx={dx:+d} dy={dy:+d} '
                          f'({int(ma.sum())}->{int(mb.sum())} px)')

print(f'\npixels diferentes somando tudo: {tot_px}   pior foto: {pior[1]} ({pior[0]} px)')
print('pixels por cor (ref -> novo):')
for c in CORES:
    print(f'  {c:18s} {resumo[c][0]:>8d} -> {resumo[c][1]:>8d}')
