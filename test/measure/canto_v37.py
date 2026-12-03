#!/usr/bin/env python3
"""Teste de CANTO lendo a fila de objetos (sem PNG, sem previsao).

A foto atrasa um quadro em relacao a RAM, entao medir pixel de caixa em movimento
da falso positivo.  Aqui a prova e geometrica e sai da propria fila:

  * cada azulejo H (0xF273) pinta 16 colunas [x, x+15] na linha y;
  * cada azulejo V (0xF2A8) pinta 16 linhas [y, y+15] na coluna x.

Um retangulo FECHADO exige que a cadeia horizontal comeca e termina na coluna
vertical, e que a cadeia vertical comeca e termina na linha horizontal:
  minx(H da linha)   == coluna V a esquerda
  maxx(H da linha)+15 == coluna V a direita
  miny(V da coluna)   == linha H de cima
  maxy(V da coluna)+15 == linha H de baixo
Qualquer diferenca e o "linha passando do retangulo" que o usuario viu.

Uso: python3 canto_v37.py TAG [TAG ...]
"""
import re
import sys

OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
NOS = {0x0015: 'EMP', 0x0000: 'HIT'}


def blocos(tag):
    txt = open(OUT + tag + '.log').read().splitlines()
    cur, out = None, []
    for ln in txt:
        m = re.match(r'V37 ([a-z0-9\-]+): ', ln)
        if m:
            cur = {'nome': m.group(1), 'H': {}, 'V': {}}
            out.append(cur)
            continue
        if cur is None:
            continue
        if ln.strip().startswith('SHOT'):
            cur = None
            continue
        m = re.match(r'\s*TILES a=([0-9A-Fa-f]{4}) (H|V)\[(\d+)\]: (.*)', ln)
        if m:
            at, tp, n, rest = int(m.group(1), 16), m.group(2), int(m.group(3)), m.group(4)
            if at not in NOS or n == 0:
                continue
            for tok in rest.split():
                x, y = tok.split(',')
                cur[tp].setdefault(at, []).append((int(x), int(y)))
    return out


def analysis(tag):
    print(f'\n===== {tag}')
    pior = {'H_sem_canto': 0, 'V_sem_canto': 0, 'px_fora': 0}
    for bl in blocos(tag):
        if not bl['H'] and not bl['V']:
            continue
        linhas = []
        for at in NOS:
            hs, vs = bl['H'].get(at, []), bl['V'].get(at, [])
            if not hs and not vs:
                continue
            porY, porX = {}, {}
            for (x, y) in hs:
                porY.setdefault(y, []).append(x)
            for (x, y) in vs:
                porX.setdefault(x, []).append(y)
            for y, xs in sorted(porY.items()):
                lo, hi = min(xs), max(xs) + 15
                col_esq = hi - (hi - lo)  # apenas para clareza
                ok_esq = lo in porX
                ok_dir = hi in porX
                d = 0
                if not ok_esq:
                    d = min(((lo - c) for c in porX), default=999)
                if not ok_dir:
                    d = min(((hi - c) for c in porX), default=999) or d
                linhas.append(f'{NOS[at]} H y={y} x={lo}..{hi} '
                              f'cantoE={"OK" if ok_esq else f"FU({d})"} '
                              f'cantoD={"OK" if ok_dir else "ABERTO"} n={len(xs)}')
                if not (ok_esq and ok_dir):
                    pior['H_sem_canto'] += 1
                    pior['px_fora'] += abs(d) if d != 999 else 0
            for x, ys in sorted(porX.items()):
                lo, hi = min(ys), max(ys) + 15
                ok_c = lo in porY
                ok_b = hi in porY
                d = 0
                if not ok_c:
                    d = min(((lo - r) for r in porY), default=999)
                if not ok_b:
                    d = min(((hi - r) for r in porY), default=999) or d
                linhas.append(f'{NOS[at]} V x={x} y={lo}..{hi} '
                              f'cantoC={"OK" if ok_c else "ABERTO"} '
                              f'cantoB={"OK" if ok_b else f"FU({d})"} n={len(ys)}')
                if not (ok_c and ok_b):
                    pior['V_sem_canto'] += 1
                    pior['px_fora'] += abs(d) if d != 999 else 0
        print(f'  [{bl["nome"]}]')
        for l in linhas:
            print('     ' + l)
    print('  RESUMO: lados H sem canto=' + str(pior['H_sem_canto']) +
          '  lados V sem canto=' + str(pior['V_sem_canto']) +
          '  px de sobra=' + str(pior['px_fora']))
    return pior


if __name__ == '__main__':
    tot = {'H_sem_canto': 0, 'V_sem_canto': 0, 'px_fora': 0}
    for t in sys.argv[1:]:
        for k, v in analysis(t).items():
            tot[k] += v
    print('\n##### SOMA: lados H sem canto=' + str(tot['H_sem_canto']) +
          '  lados V sem canto=' + str(tot['V_sem_canto']) +
          '  px de sobra=' + str(tot['px_fora']))
