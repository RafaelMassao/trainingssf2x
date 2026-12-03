#!/usr/bin/env python3
"""PROVA GEOMETRICA DO RETANGULO, direto da lista de azulejos da fila.

Fonte: mame_v37_fila.lua imprime, por quadro amostrado,
    TILES a=XXXX H[n]: x,y ...      azulejo 0xF273 -> pinta a LINHA y, colunas [x, x+15]
    TILES a=XXXX V[n]: x,y ...      azulejo 0xF2A8 -> pinta a COLUNA x, linhas  [y, y+15]
(coordenadas ja de tela; a lista e a verdade do que a CPS-2 desenhou, sem o lag
do PNG).  Cores: 0x0015 = empurrao (branco), 0x0000 = golpe (vermelho),
0x0009 = linha de 1 px do painel/menu (nao e caixa).

O script reconstru cada retangulo desenhado:
  1. agrupa os azulejos H por linha pintada e corta em TRECHOS contiguos
     (dois azulejos estao no mesmo trecho quando se tocam ou se sobrepoe,
     ou seja x_seguinte <= x_anterior + 15 - assim o azulejo de fechamento,
     que comeca em R-15, continua no mesmo trecho, e a linha de outro lutador
     na MESMA linha y vira um trecho separado);
  2. junta os pares de trechos horizontais com o mesmo [x0, x1] -> [T, B];
  3. confere se existem colunas verticais em x0 e em x1 cobrindo [T, B] de ponta
     a ponta (fechamento) e se a primeira/ultima linha vertical sao T e B;
  4. compara LARGURA e ALTURA com a caixa prevista (rx, ry do personagem) - o
     tamanho nao depende da defasagem de leitura da sonda;
  5. mede o deslocamento dx/dy do retangulo desenhado contra o previsto.

Uso: python3 ret_v37.py TAG [TAG ...]
"""
import re
import sys

OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
CLASSE = {0x0015: 'EMP', 0x0000: 'HIT'}


def blocos(tag):
    cur, out = None, []
    for ln in open(OUT + tag + '.log').read().splitlines():
        m = re.match(r'V37 ([a-z0-9\-]+): ', ln)
        if m:
            cur = {'nome': m.group(1), 'rets': [], 'H': [], 'V': []}
            out.append(cur)
            continue
        if cur is None:
            continue
        if ln.strip().startswith('SHOT'):
            cur = None
            continue
        m = re.match(r'\s*(P\d) char=', ln)
        if m:
            jp = m.group(1)
            continue
        m = re.match(r'\s*(EMP|HIT) id=\d+ .*rx=(\d+) ry=(\d+) .*-> '
                     r'L=(-?\d+) R=(-?\d+) T=(-?\d+) B=(-?\d+)', ln)
        if m:
            cur['rets'].append({'p': jp, 'tp': m.group(1), 'rx': int(m.group(2)),
                                'ry': int(m.group(3)), 'L': int(m.group(4)),
                                'R': int(m.group(5)), 'T': int(m.group(6)),
                                'B': int(m.group(7))})
            continue
        m = re.match(r'\s*TILES a=([0-9A-Fa-f]{4}) ([HV])\[(\d+)\]: (.*)$', ln)
        if m:
            at = int(m.group(1), 16)
            if at in CLASSE and int(m.group(3)) > 0:
                par = CLASSE[at]
                for tok in m.group(4).split():
                    x, y = (int(v) for v in tok.split(','))
                    cur['H' if m.group(2) == 'H' else 'V'].append((x, y, par))
    return out


def trechos(itens, eixo):
    """Agrupa e corta em trechos contiguos.
    eixo='linha':  chave = y pintada, trechos em colunas [x0, x1+15]
    eixo='coluna': chave = x pintado, trechos em linhas   [y0, y1+15]
    Dois azulejos seguem no mesmo trecho quando se tocam ou se sobrepoe
    (x_prox <= fim + 15) - e assim o azulejo de fechamento, que comeca em R-15,
    continua no mesmo trecho, enquanto a linha de OUTRO lutador na mesma linha y
    vira um trecho separado."""
    por = {}
    for (x, y, par) in itens:
        k, v = (y, x) if eixo == 'linha' else (x, y)
        por.setdefault((k, par), []).append(v)
    for k in por:
        L = sorted(por[k])
        runs, ini, fim = [], L[0], L[0]
        for v in L[1:]:
            if v > fim + 16:              # azulejos seguem o passo de 16 px
                runs.append((ini, fim + 15))
                ini = v
            fim = max(fim, v)
        runs.append((ini, fim + 15))      # o azulejo pinta [x, x+15]
        por[k] = runs
    return por


def analisar(tag):
    res = {'ret': 0, 'fechado': 0, 'aberto': 0, 'tam_ok': 0, 'tam_err': 0, 'dxmax': 0}
    print(f'\n===== {tag}')
    for bl in blocos(tag):
        if not bl['H']:
            continue
        hrow = trechos(bl['H'], 'linha')                 # y -> [(x0,x1)]
        vcol = trechos(bl['V'], 'coluna')                # x -> [(y0,y1)]
        pares = {}
        for (row, par), runs in hrow.items():
            for (x0, x1) in runs:
                pares.setdefault((par, x0, x1), []).append(row)
        linhas_txt = []
        for (par, x0, x1), rows in sorted(pares.items()):
            if len(rows) < 2:
                continue                                  # linha solteira: nao e retangulo
            T, B = min(rows), max(rows)
            W, Hh = x1 - x0 + 1, B - T + 1
            lad = []
            for alvo in (x0, x1):
                seg = [s for (col, p), v in vcol.items() if p == par and col == alvo for s in v]
                coberto = bool(seg) and min(a for a, b in seg) <= T and max(b for a, b in seg) >= B
                contig = True
                cov = sorted(seg)
                pos = T
                for (a, b) in cov:
                    if a > pos:
                        contig = False
                        break
                    pos = max(pos, b + 1)
                lad.append(coberto and contig)
            fecha = all(lad)
            cand = [r for r in bl['rets'] if r['tp'] == par and (r['R'] - r['L'] + 1) == W
                    and (r['B'] - r['T'] + 1) == Hh]
            ref = min(cand, key=lambda r: abs(r['L'] - x0) + abs(r['T'] - T)) if cand else None
            dx = dy = 0
            if ref:
                dx, dy = x0 - ref['L'], T - ref['T']
            res['ret'] += 1
            if fecha:
                res['fechado'] += 1
            else:
                res['aberto'] += 1
            if ref:
                res['tam_ok'] += 1
            else:
                res['tam_err'] += 1
            res['dxmax'] = max(res['dxmax'], abs(dx), abs(dy))
            linhas_txt.append(f'{par}[{x0},{x1}]x[{T},{B}] {W}x{Hh} '
                              f'{"FECHADO" if fecha else "ABERTO"} '
                              f'tamanho={"EXATO" if ref else "DIFERE"} dx={dx:+d} dy={dy:+d}')
        if linhas_txt:
            print(f'  {bl["nome"]:10s} ' + ' | '.join(linhas_txt))
    print('  TOTAL: ' + '  '.join(f'{k}={v}' for k, v in res.items()))
    return res


if __name__ == '__main__':
    tot = {}
    for t in sys.argv[1:]:
        for k, v in analisar(t).items():
            tot[k] = max(tot.get(k, 0), v) if k == 'dxmax' else tot.get(k, 0) + v
    print('\n##### SOMA GERAL: ' + '  '.join(f'{k}={v}' for k, v in tot.items()))
