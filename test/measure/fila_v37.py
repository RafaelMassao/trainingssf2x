#!/usr/bin/env python3
"""Prova SEM LAG do vazamento: confere a FILA DE OBJETOS (RAM) contra as caixas
previstas no MESMO quadro.  O PNG esta sempre um quadro atras da RAM (snapshot
pega o frame ja renderizado), entao medir pixel a pixel de posicao em movimento
da falso positivo; a fila e a fonte de verdade do que a CPS-2 vai desenhar.

Semantica medida dos azulejos (V33/V34/V37):
  0xF273 (linha): obj_y = Y+1  -> pinta a linha de tela Y = obj_y-1;
                  pinta 16 colunas [obj_x-64, obj_x-64+15]
  0xF2A8 (coluna): obj_y = Y+16 -> pinta linhas [obj_y-16, obj_y-16+15];
                  pinta a coluna de tela X = obj_x-64
No log, a Lua imprime x = obj_x-64 e y = obj_y-16, logo:
  H: linha_pintada = y + 15, colunas = [x, x+15]
  V: coluna = x,             linhas  = [y, y+15]

V37c - POR QUE O SEGUNDO TESTE: o gancho desenha com a posicao do lutador NA
HORA DO DESENHO; a sonda le 0xFF87xx no fim do quadro, depois de o motor andar o
passo (caminhada / knockback).  Em quadro de movimento o retangulo sai
transladado do passo do frame (medido: +4, -6, -2 px no Boxer) e a caixa prevista
pela sonda nao e mais a mesma - largura e altura continuam exatas.  Por isso cada
bloco e conferido contra os retangulos DO BLOCO e, se piorar, contra os do BLOCO
ANTERIOR; sobra nos dois e defeito real (o teste de fechamento canto_v37.py nao
depende disso: ele confere o retangulo contra ele mesmo).

Uso: python3 fila_v37.py TAG [TAG ...]
"""
import re
import sys

OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
CHAVES = ['H_fora_dir', 'H_fora_esq', 'H_linha_fantasma',
          'V_fora_baixo', 'V_fora_cima', 'V_coluna_fantasma']
# 0x0015 = empurrao (branco), 0x0000 = golpe (vermelho).  0x0009 e a linha fina
# do painel/HUD/menu (mesmos azulejos, outra funcionalidade) e nao entra na conta.
NOS = (0x0015, 0x0000)


def blocos(tag):
    txt = open(OUT + tag + '.log').read().splitlines()
    cur, out, jp = None, [], '?'
    for ln in txt:
        m = re.match(r'V37 ([a-z0-9\-]+): ', ln)
        if m:
            cur = {'nome': m.group(1), 'rets': [], 'H': [], 'V': [], 'prev': -1}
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
        m = re.match(r'\s*(EMP|HIT) id=\d+ .*-> L=(-?\d+) R=(-?\d+) T=(-?\d+) B=(-?\d+)', ln)
        if m and cur is not None:
            cur['rets'].append((jp, m.group(1), *(int(g) for g in m.groups()[1:])))
            continue
        m = re.match(r'\s*H y=(-?\d+) x=(-?\d+)\.\.(-?\d+) n=(\d+) a=([0-9A-Fa-f]{4})', ln)
        if m and cur is not None:
            cur['H'].append(tuple([int(x) for x in m.groups()[:4]] + [int(m.group(5), 16)]))
            continue
        m = re.match(r'\s*V x=(-?\d+) y=(-?\d+)\.\.(-?\d+) n=(\d+) a=([0-9A-Fa-f]{4})', ln)
        if m and cur is not None:
            cur['V'].append(tuple([int(x) for x in m.groups()[:4]] + [int(m.group(5), 16)]))
    for i, b in enumerate(out):
        b['prev'] = i - 1
    return out


def mede(rets, H, V):
    linhas, cols = {}, {}
    for (j, tp, L, R, T, B) in rets:
        linhas.setdefault(T, []).append((L, R, j + tp))
        linhas.setdefault(B, []).append((L, R, j + tp))
        cols.setdefault(L, []).append((T, B, j + tp))
        cols.setdefault(R, []).append((T, B, j + tp))
    d = {k: 0 for k in CHAVES}
    err = []
    for (y, lo, hi, n, at) in H:
        if at not in NOS:
            continue
        row = y + 15
        if row not in linhas:
            err.append(f'H linha {row} x{lo}..{hi+15} SEM caixa na linha {row}')
            d['H_linha_fantasma'] += n
            continue
        Lmin = min(a for a, _, _ in linhas[row])
        Rmax = max(b for _, b, _ in linhas[row])
        if hi + 15 > Rmax:
            err.append(f'H linha {row}: ultimo azulejo pinta ate {hi+15} > R={Rmax} '
                       f'(sobras {hi+15-Rmax})')
            d['H_fora_dir'] += hi + 15 - Rmax
        if lo < Lmin:
            err.append(f'H linha {row}: primeiro azulejo comeca em {lo} < L={Lmin} '
                       f'(sobras {Lmin-lo})')
            d['H_fora_esq'] += Lmin - lo
    for (x, lo, hi, n, at) in V:
        if at not in NOS:
            continue
        if x not in cols:
            err.append(f'V coluna {x} y{lo}..{hi+15} SEM caixa na coluna {x}')
            d['V_coluna_fantasma'] += n
            continue
        Tmin = min(a for a, _, _ in cols[x])
        Bmax = max(b for _, b, _ in cols[x])
        if hi + 15 > Bmax:
            err.append(f'V coluna {x}: ultimo azulejo desce ate {hi+15} > B={Bmax} '
                       f'(sobras {hi+15-Bmax})')
            d['V_fora_baixo'] += hi + 15 - Bmax
        if lo < Tmin:
            err.append(f'V coluna {x}: primeiro azulejo comeca em {lo} < T={Tmin} '
                       f'(sobras {Tmin-lo})')
            d['V_fora_cima'] += Tmin - lo
    return d, err


def analisar(tag):
    bs = blocos(tag)
    total = {k: 0 for k in CHAVES}
    defasados = 0
    print(f'\n===== {tag}')
    for bl in bs:
        if not bl['H'] and not bl['V']:
            continue
        cur, ec = mede(bl['rets'], bl['H'], bl['V'])
        used = 'quadro atual'
        if bl['prev'] >= 0:
            ant, ea = mede(bs[bl['prev']]['rets'], bl['H'], bl['V'])
            if sum(ant[k] for k in CHAVES if k != 'H_linha_fantasma') < \
               sum(cur[k] for k in CHAVES if k != 'H_linha_fantasma'):
                cur, ec, used = ant, ea, 'QUADRO ANTERIOR'
                defasados += 1
        for k in CHAVES:
            total[k] += cur[k]
        r = ' '.join(f'{j}{tp}[{L},{R}]x[{T},{B}]' for (j, tp, L, R, T, B) in bl['rets'])
        print(f'  {bl["nome"]:10s} {r}')
        if used != 'quadro atual':
            print('      ~ traco bate melhor com a caixa do bloco anterior '
                  '(defasagem de leitura da sonda)')
        for e in ec:
            print(f'      ! {e}')
    print('  TOTAL: ' + '  '.join(f'{k}={v}' for k, v in total.items()) +
          f'  | blocos explicados por bloco anterior: {defasados}')
    return total


if __name__ == '__main__':
    tot = {k: 0 for k in CHAVES}
    for t in sys.argv[1:]:
        for k, v in analisar(t).items():
            tot[k] += v
    print('\n##### SOMA GERAL: ' + '  '.join(f'{k}={v}' for k, v in tot.items()))
