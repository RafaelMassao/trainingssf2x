#!/usr/bin/env python3
"""Prova VAZAMENTO x CONTINUIDADE dos tracos da V37.

Uso: python3 vaz_v37.py TAG FASE [TAG2 FASE2 ...]

Le os retangulos que a propria replica em Lua previu no log (linhas
"... -> L=.. R=.. T=.. B=.."), e para cada retangulo mede:
  CONTINUO  : quantos pixels da borda tem a cor esperada (branco=p, vermelho=golpe)
  VAZA_DIR  : pixels da cor esperada logo APOIS de R (colunas R+1..R+15) nas
              linhas T e B - era o rabinho do azulejo alinhado em x <= R
  VAZA_BAIXO: pixels da cor esperada logo ABAIXO de B (linhas B+1..B+15) nas
              colunas L e R
  VAZA_ESQ/VAZA_CIMA: o mesmo para o lado oposto (o conserto novo vaza para
              traz, de proposito: a frente da caixa tem de ficar exata)
So conta pixels que MUDARAM em relacao a foto sem caixas (baseline TAG-off),
para nao denunciar arte do cenario/HUD.
"""
import re, sys
from PIL import Image

OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
CORES = {'EMP': (255, 255, 255), 'HIT': (255, 34, 68)}
EPS = 24


def eh(cor, alvo):
    return all(abs(a - b) <= EPS for a, b in zip(cor, alvo))


def parse_log(tag, fase):
    txt = open(OUT + tag + '.log').read()
    i = txt.find('V37 ' + fase + ':')
    if i < 0:
        raise SystemExit(f'fase {fase} nao está no log de {tag}')
    bloco = txt[i:i + 1400].split('SHOT')[0]
    rets, jogador = [], '?'
    for ln in bloco.splitlines():
        m = re.match(r'\s*(P\d) char=(\d+)', ln)
        if m:
            jogador = m.group(1)
        m = re.match(r'\s*(EMP|HIT) id=(\d+).*-> L=(-?\d+) R=(-?\d+) T=(-?\d+) B=(-?\d+)', ln)
        if m:
            rets.append((jogador, m.group(1), int(m.group(3)), int(m.group(4)),
                         int(m.group(5)), int(m.group(6))))
    return rets


def main():
    args = sys.argv[1:]
    for k in range(0, len(args), 2):
        tag, fase = args[k], args[k + 1]
        base = Image.open(OUT + f'{tag}-off.png').convert('RGB')
        im = Image.open(OUT + f'{tag}-{fase}.png').convert('RGB')
        bp, px = base.load(), im.load()
        print(f'\n### {tag}-{fase}.png  (baseline {tag}-off.png)')
        for (j, tipo, L, R, T, B) in parse_log(tag, fase):
            alvo = CORES[tipo]
            borda = 0
            for x in range(L, R + 1):
                for y in (T, B):
                    if eh(px[x, y], alvo):
                        borda += 1
            for y in range(T, B + 1):
                for x in (L, R):
                    if eh(px[x, y], alvo):
                        borda += 1
            total = 2 * (R - L + 1) + 2 * (B - T + 1)
            novos = lambda x, y: px[x, y] != bp[x, y] and eh(px[x, y], alvo)
            vdir = [(x, y) for x in range(R + 1, min(R + 16, 384)) for y in (T, B)
                    if novos(x, y)]
            vbaixo = [(x, y) for x in (L, R) for y in range(B + 1, min(B + 16, 224))
                      if novos(x, y)]
            vesq = [(x, y) for x in range(max(0, L - 15), L) for y in (T, B) if novos(x, y)]
            vcima = [(x, y) for x in (L, R) for y in range(max(0, T - 15), T) if novos(x, y)]
            print(f'  {j} {tipo:3s} L{L} R{R} T{T} B{B}: borda {borda}/{total}'
                  f'  VAZ_DIR={len(vdir)} VAZ_BAIXO={len(vbaixo)}'
                  f'  VAZ_ESQ={len(vesq)} VAZ_CIMA={len(vcima)}')
            if vdir:
                print(f'      dir: {vdir[:8]}')
            if vbaixo:
                print(f'      baixo: {vbaixo[:8]}')
            if vesq:
                print(f'      esq: {vesq[:8]}')
            if vcima:
                print(f'      cima: {vcima[:8]}')


main()
