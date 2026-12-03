#!/usr/bin/env python3
"""CANTO/FECHAMENTO das seis cores da V38, medido na propria fila (sem PNG).

Fonte: mame_v38_all.lua imprime, por quadro amostrado,
    POOLLST 800:E0A7,005E,H,0011 801:...
  word0 = obj_x | 0xE000  -> x de TELA = (word0 & 0x1ff) - 64
  word1 = obj_y           -> y de TELA = word1 - 1
  letra = H (0xF273, pinta a LINHA y nas colunas [x, x+15])
          V (0xF2A8, pinta a COLUNA x nas linhas  [y, y+15])
  attr  = palavra; attr & 0x1f = pagina da paleta = cor do slot

Um retangulo fechado, por cor, exige que toda cadeia horizontal comece e termine
nas colunas verticais da MESMA cor e que toda cadeia vertical comece e termine
nas linhas horizontais da mesma cor.  Diferenca = canto aberto/linha sobrando.

Uso: python3 canto_v38.py TAG [TAG ...]
"""
import re
import sys

OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
COR = {15: 'VERM', 17: 'AZUL', 18: 'VERD', 19: 'BRAN', 20: 'PRET', 22: 'AMAR'}
ITEM = re.compile(r'(\d{3}):([0-9A-Fa-f]{4}),([0-9A-Fa-f]{4}),([HV]),([0-9A-Fa-f]{4})')


def quadros(tag):
    txt = open(OUT + tag + '.log', 'rb').read().decode('latin-1').split('\n')
    for ln in txt:
        if 'POOLLST' not in ln:
            continue
        ach = list(ITEM.finditer(ln))
        if not ach:
            continue
        por = {}
        for m in ach:
            w0 = int(m.group(2), 16)
            w1 = int(m.group(3), 16)
            attr = int(m.group(5), 16)
            p = attr & 0x1f
            if p not in COR:
                continue
            x = (w0 & 0x1FF) - 64
            y = w1 - 1
            por.setdefault(p, {'H': {}, 'V': {}})
            if m.group(4) == 'H':
                por[p]['H'].setdefault(y, []).append((x, x + 15))
            else:
                por[p]['V'].setdefault(x, []).append((y, y + 15))
        yield por


def trechos(intervalos):
    """corta [x0,x1] contiguos (sobrepoe quando o proximo comeca <= fim+1)"""
    iv = sorted(intervalos)
    out = []
    for a, b in iv:
        if out and a <= out[-1][1] + 1:
            out[-1][1] = max(out[-1][1], b)
        else:
            out.append([a, b])
    return out


def cobre(cadeia, alvo0, alvo1):
    """a uniao das linhas/colunas da cadeia alcanca [alvo0, alvo1] sem buraco?"""
    if not cadeia:
        return False
    cadeia = sorted(cadeia)
    fim = cadeia[0][0]
    if fim > alvo0:
        return False
    for a, b in cadeia:
        if a > fim + 1:
            return False
        fim = max(fim, b)
    return fim >= alvo1


def checa(por, p):
    H = por[p]['H']
    V = por[p]['V']
    rets = 0
    abertos = []
    for y, ivs in H.items():
        for t in trechos(ivs):
            x0, x1 = t
            # cada trecho horizontal e o topo (ou a base) de um retangulo:
            # exige colunas verticais nas duas bordas cobrindo ate o outro lado
            rets += 1
            # acha a linha horizontal pareada (mesmo [x0,x1])
            par = [yy for yy, i2 in H.items() if yy != y and t in trechos(i2)]
            if not par:
                abertos.append('y%d:x%d-%d sem par' % (y, x0, x1))
                continue
            yb = max(par)
            for xc, alvo in ((x0, None), (x1, None)):
                cols = V.get(xc, [])
                if not cobre(cols, min(y, yb), max(y, yb)):
                    abertos.append('col x%d de y%d n cobre y%d..y%d' % (xc, y, min(y, yb), max(y, yb)))
    return rets, abertos


def main():
    tags = sys.argv[1:] or ['v40']
    soma = {}
    for tag in tags:
        tot = {}
        for por in quadros(tag):
            for p in por:
                r, ab = checa(por, p)
                d = tot.setdefault(p, [0, 0, 0])
                d[0] += r
                d[1] += len(ab)
                d[2] += 1 if r else 0
        if not tot:
            print('%s: sem azulejos das seis cores' % tag)
            continue
        print('===== %s' % tag)
        for p in sorted(tot):
            r, ab, fr = tot[p]
            print('  %-4s attr%-2d: %4d lados desenhados, %d cantos/problemas abertos, %d quadros' %
                  (COR[p], p, r, ab, fr))
            if ab:
                print('        ex: %s' % '; '.join(ab[:3]))
            s = soma.setdefault(p, [0, 0])
            s[0] += r
            s[1] += ab
        print()
    print('##### SOMA: ' + '  '.join('%s=%d lad/%d abertos' % (COR[p], v[0], v[1])
                                     for p, v in sorted(soma.items())))


main()
