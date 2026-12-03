#!/usr/bin/env python3
# V46: confere pixel a pixel se o traco ASSADO cai na borda da caixa real.
#
# Entrada: reversal_impl/qa/v37/<TAG>.csv + as fotos <TAG>/p###.png (mesmo cinto
# mame_v46_prec.lua, que calcula os retangulos com a formula do .inc).
#
# Metodo (independente do motor velho, entao vale para qualquer versao):
#  1. para cada slot de cor, descobre a cor real pela MODA das amostras tiradas na
#     borda superior dos proprios retangulos - sem depender de decifrar paleta;
#  2. cobertura = fração dos pixels da borda (T, B, L, R) com aquela cor;
#  3. vazamento = fração dos pixels logo FORA da caixa (T-1, B+1, L-1, R+1) com a
#     mesma cor, descontando o que pertence a outra caixa do mesmo quadro;
#  4. deslocamento: refaz a cobertura com a janela corrida em dx,dy de -2..+2 para
#     mostrar se existe um empurrao sistematico de 1 px.
#
# Uso: python3 tools/v46_prec.py p46
import os
import sys
import numpy as np
from PIL import Image

BASE = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
TAG = sys.argv[1] if len(sys.argv) > 1 else 'p46'
csv = BASE + TAG + '.csv'
cam = BASE + TAG

NOME = {'0': 'HIT(vermelha)', '1': 'VULNERO(azul)', '2': 'EMPURRAO(verde)',
        '3': 'AGARRA-CHAO(branca)', '4': 'AGARRA-AR(preta)', '5': 'ALCANCE(amarela)'}

rects = {}
for ln in open(csv):
    p = ln.strip().split(',')
    if len(p) != 8:
        continue
    shot, pl, nm, slot, L, R, T, B = p
    rects.setdefault(int(shot), []).append(
        (pl, nm, int(slot), int(L), int(R), int(T), int(B)))
shots = sorted(rects)
print(f'{len(shots)} quadros, {sum(len(v) for v in rects.values())} retangulos')


def img(k):
    a = np.asarray(Image.open(f'{cam}/p{k:03d}.png').convert('RGB'), dtype=np.int16)
    return a


def bordas(L, R, T, B, dx=0, dy=0):
    """lista (y,x) dos pixels das 4 bordas do retangulo, cortados na tela"""
    L, R, T, B = L + dx, R + dx, T + dy, B + dy
    pts = []
    for x in range(max(L, 0), min(R, 383) + 1):
        pts += [(T, x), (B, x)]
    for y in range(max(T, 0), min(B, 223) + 1):
        pts += [(y, L), (y, R)]
    return [(y, x) for (y, x) in pts if 0 <= y <= 223 and 0 <= x <= 383]


def fora(L, R, T, B):
    pts = []
    for x in range(max(L - 1, 0), min(R + 1, 383) + 1):
        pts += [(T - 1, x), (B + 1, x)]
    for y in range(max(T - 1, 0), min(B + 1, 223) + 1):
        pts += [(y, L - 1), (y, R + 1)]
    return [(y, x) for (y, x) in pts if 0 <= y <= 223 and 0 <= x <= 383]


# 1) cor de cada slot = moda das amostras da borda de cima
from collections import Counter
amos = {}
for k in shots:
    A = img(k)
    for (pl, nm, slot, L, R, T, B) in rects[k]:
        xs = range(max(L, 0), min(R, 383) + 1)
        if len(list(xs)) < 3:
            continue
        for x in range(max(L + 1, 0), min(R - 1, 383) + 1):
            amos.setdefault(slot, Counter())[tuple(A[min(T, 223), x])] += 1
cores = {}
for slot, c in amos.items():
    col, n = c.most_common(1)[0]
    tot = sum(c.values())
    cores[slot] = col
    print(f'slot {slot} {NOME[str(slot)]:18s} cor {col}  ({n}/{tot} das amostras)')


def match(a, col, tol=10):
    return abs(int(a[0]) - col[0]) <= tol and abs(int(a[1]) - col[1]) <= tol and \
        abs(int(a[2]) - col[2]) <= tol


resumo = {s: {'cov': [], 'fora': [], 'miss': 0, 'quadros': 0} for s in cores}
melhor_dp = Counter()
for k in shots:
    A = img(k)
    # pixels que pertencem a alguma borda de algum retangulo (qualquer slot)
    uni = set()
    for (_, _, _, L, R, T, B) in rects[k]:
        uni.update(bordas(L, R, T, B))
    for (pl, nm, slot, L, R, T, B) in rects[k]:
        col = cores[slot]
        pts = bordas(L, R, T, B)
        if len(pts) < 6:
            continue
        hit = sum(1 for (y, x) in pts if match(A[y, x], col))
        cov = hit / len(pts)
        fo = [p for p in fora(L, R, T, B) if p not in uni]
        vaza = sum(1 for (y, x) in fo if match(A[y, x], col)) / max(len(fo), 1)
        r = resumo[slot]
        r['cov'].append(cov)
        r['fora'].append(vaza)
        r['quadros'] += 1
        if cov < 0.35:
            r['miss'] += 1
        if cov < 0.9:  # procura deslocamento sistematico
            best = max(((sum(1 for (y, x) in bordas(L, R, T, B, dx, dy)
                           if match(A[y, x], col)) / len(pts), dx, dy)
                        for dy in (-2, -1, 0, 1, 2) for dx in (-2, -1, 0, 1, 2)))
            if best[0] > cov + 0.3:
                melhor_dp[(best[1], best[2])] += 1

print('\n=== PRECISAO (motor assado) ===')
for slot in sorted(resumo):
    r = resumo[slot]
    if not r['cov']:
        continue
    cov = np.array(r['cov'])
    print(f'{NOME[str(slot)]:18s} retangulos={r["quadros"]:3d}  '
          f'cobertura media={cov.mean()*100:5.1f}%  min={cov.min()*100:5.1f}%  '
          f'<90%: {int((cov < 0.9).sum())}  <35%(faltou): {r["miss"]}  '
          f'vazamento medio={np.array(r["fora"]).mean()*100:4.1f}%')
if melhor_dp:
    print('deslocamentos que melhoram muito a borda (dx,dy):', dict(melhor_dp))
else:
    print('nenhum deslocamento sistematico: a borda ja esta no lugar')
