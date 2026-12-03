#!/usr/bin/env python3
# Compara um quadro ruim com um bom e responde: deslocou a TELA INTEIRA ou so o MENU?
#
# Metodo: correlacao por forca bruta de (dx,dy) em -12..12, duas janelas:
#   FORA  = faixa do palco que nao toca o menu (x 350..1000, y 40..220)
#   DENTRO= so a area do menu (x 44..340, y 40..135)
# Imprime o melhor deslocamento de cada janela e a soma do erro.
import sys
import numpy as np
from PIL import Image

pasta = sys.argv[1]
ruim = int(sys.argv[2])
bom = int(sys.argv[3]) if len(sys.argv) > 3 else ruim - 1
A = np.asarray(Image.open(f'{pasta}/m{bom:03d}.png').convert('L'), dtype=np.int16)
B = np.asarray(Image.open(f'{pasta}/m{ruim:03d}.png').convert('L'), dtype=np.int16)
print(f'{pasta}  ruim=m{ruim:03d}  bom=m{bom:03d}  {A.shape}')

def melhor(y0, y1, x0, x1):
    a = A[y0:y1, x0:x1]
    best = None
    for dy in range(-12, 13):
        for dx in range(-12, 13):
            b = B[y0+dy:y1+dy, x0+dx:x1+dx]
            if b.shape != a.shape:
                continue
            e = int(np.abs(a - b).mean())
            if best is None or e < best[0]:
                best = (e, dx, dy)
    return best

for nome, (y0, y1, x0, x1) in {'FORA-do-menu': (40, 220, 350, 1000),
                               'MENU': (40, 135, 44, 340),
                               'HUD-esquerda': (40, 135, 0, 44)}.items():
    e, dx, dy = melhor(y0, y1, x0, x1)
    print(f'  {nome:14s} melhor dx={dx:+d} dy={dy:+d}  erro={e}')

# regua local: onde esta a linha clara do cabecalho (soma por linha)
for nome, img in {'bom': A, 'ruim': B}.items():
    faix = img[30:150, 60:320]
    pro = (faix > 140).sum(axis=1)
    topos = [30 + i for i, v in enumerate(pro) if v > 120]
    print(f'  {nome}: linhas com muito claro em x60..320 -> {topos}')
