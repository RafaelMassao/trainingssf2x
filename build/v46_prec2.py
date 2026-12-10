#!/usr/bin/env python3
# V46 - ONDE o traco foi pintado (medida direta, nao comparacao entre motores).
#
# Para cada retangulo esperado (tabelas do proprio jogo, lidas no MESMO quadro da
# foto por reversal_impl/mame_v46_prec.lua), procura a linha pintada numa janela
# de -4..+4 px em cada borda e devolve o erro.  E a resposta honesta para
# "o desenho sai da borda real para dentro?" e "os cantos fecham?".
#
# Uso: python3 tools/v46_prec2.py p46 [p44 ...]
import sys
import numpy as np
from PIL import Image
from collections import Counter

BASE = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
NOME = {0: 'HIT(vermelha)', 1: 'VULNERO(azul)', 2: 'EMPURRAO(verde)',
        3: 'GRAB-chao(branca)', 4: 'GRAB-ar(preta)', 5: 'ALCANCE(amarela)'}
# cores medidas na placa/emulacao (linhas de paleta pintadas pelo .inc, 0x0BGR)
FIXO = {0: (255, 0, 0), 1: (0, 0, 255), 2: (0, 255, 0), 3: (255, 255, 255),
        4: (17, 17, 17), 5: (255, 255, 0)}
J = 4  # janela de busca


def load(tag):
    rs = {}
    for ln in open(BASE + tag + '.csv'):
        p = ln.strip().split(',')
        if len(p) == 8:
            s, pl, nm, slot, L, R, T, B = p
            rs.setdefault(int(s), []).append((pl, nm, int(slot), int(L), int(R), int(T), int(B)))
    return rs


def frac(A, row_or_col, fixed, lo, hi, col, tol=26):
    """fração dos pontos da linha/coluna 'fixed' (varrendo lo..hi) com a cor dada"""
    n = ok = 0
    for v in range(max(lo, 0), min(hi, 383 if row_or_col == 'r' else 223) + 1):
        y, x = (fixed, v) if row_or_col == 'r' else (v, fixed)
        if not (0 <= y <= 223 and 0 <= x <= 383):
            continue
        n += 1
        p = A[y, x]
        if abs(int(p[0]) - col[0]) <= tol and abs(int(p[1]) - col[1]) <= tol and \
           abs(int(p[2]) - col[2]) <= tol:
            ok += 1
    return (ok / n if n else 0.0), n


for tag in sys.argv[1:] or ['p46']:
    rs = load(tag)
    erros = {s: {'top': Counter(), 'bot': Counter(), 'esq': Counter(), 'dir': Counter(),
                 'n': 0, 'achou': 0, 'cob': []} for s in FIXO}
    for k in sorted(rs):
        A = np.asarray(Image.open(f'{BASE}{tag}/p{k:03d}.png').convert('RGB'), dtype=np.int16)
        for (pl, nm, slot, L, R, T, B) in rs[k]:
            e = erros[slot]
            if R - L < 8 or B - T < 8:      # caixa minúscula: medida não confiável
                continue
            e['n'] += 1
            cor = FIXO[slot]
            # melhor linha para cada borda na janela +-J
            cands = [('top', 'r', T, L + 2, R - 2), ('bot', 'r', B, L + 2, R - 2),
                     ('esq', 'c', L, T + 2, B - 2), ('dir', 'c', R, T + 2, B - 2)]
            achou = True
            for nome, rc, fixed, lo, hi in cands:
                best = (-1, None)
                for d in range(-J, J + 1):
                    pos = fixed + d
                    f, n = frac(A, rc, pos, lo, hi, cor)
                    if f > best[0]:
                        best = (f, d)
                f, d = best
                e[nome][d] += 1
                if f < 0.6:
                    achou = False
            if achou:
                e['achou'] += 1
            f, _ = frac(A, 'r', T, L + 2, R - 2, cor)
            e['cob'].append(f)
    print(f'\n===== {tag} =====')
    for slot in sorted(erros):
        e = erros[slot]
        if not e['n']:
            continue
        def fmt(c):
            tot = sum(c.values())
            bom = c[0]
            return f'{bom}/{tot}' if tot else '-'
        med = np.median(e['cob']) if e['cob'] else 0
        print(f'{NOME[slot]:18s} ret={e["n"]:3d}  4 bordas no lugar exato: '
              f'top={fmt(e["top"])} bot={fmt(e["bot"])} esq={fmt(e["esq"])} dir={fmt(e["dir"])}  '
              f'retangulo inteiro certo={e["achou"]}  cobertura(T) mediana={med*100:.0f}%')
        for nome in ('top', 'bot', 'esq', 'dir'):
            c = erros[slot][nome]
            ruins = {d: n for d, n in c.items() if d != 0}
            if ruins:
                print(f'      {nome}: desvios {dict(sorted(ruins.items()))}')
