#!/usr/bin/env python3
"""tools/v89_hud_print.py - le o painel do modo de treino a partir de um despejo
da fila de objetos (qdump do mame_v51_play.lua) e devolve TEXTO.

Prova glifo a glifo, independente de foto: cada registro da faixa do painel vira
o caractere que ele desenha.  Convenioes conferidas na grafica (V45/V46/V58):

  code 0x8020..0x807e  -> ASCII (fonte do jogo, usada pelos rotulos genericos)
  code 0x8000..0x8009  -> digito 0..9
  code 0x800a..0x800f  -> '<branco>' / glifos especiais da fonte numerica
  code 0xc000..0xcfff  -> digrafo ASSADO (folha de rotulos do Boxer): a tabela
                          gh_v87/`fast_hud_labels_v7` nao da nome por azulejo,
                          entao aqui sai o proprio code (`{c06b}`), que e o
                          registro byte a byte igual ao do caminho V83/V86.

Uso: python3 tools/v89_hud_print.py <dump.txt> [banco]
"""
import sys

ROWS = {0x38: 0, 0x40: 1, 0x48: 2, 0x4c: 3, 0x50: 4, 0x58: 5, 0x60: 6, 0x64: 7}


def parse(path):
    bank = None
    out = {}
    for line in open(path):
        line = line.strip()
        if not line:
            continue
        if line.startswith('#'):
            bank = line.split()[-1]
            out.setdefault(bank, [])
            continue
        f = line.split()
        if len(f) == 5:
            out[bank].append(f)
    return out


def glyph(c):
    if 0x8020 <= c <= 0x807e:
        return chr(c & 0xff)
    if 0x8000 <= c <= 0x8009:
        return str(c - 0x8000)
    if 0x800a <= c <= 0x80ff:
        return '<%02x>' % (c - 0x8000)
    if 0xc000 <= c <= 0xcfff:
        return '{%04x}' % c
    return '[%04x]' % c


def main():
    dumps = sys.argv[1:]
    recs = []
    for p in dumps:
        for bank, rs in parse(p).items():
            for (i, x, y, c, col) in rs:
                X = int(x, 16) & 0x1ff
                Y = int(y, 16) & 0xfff
                C = int(c, 16)
                A = int(col, 16) & 0xff
                if Y not in ROWS or A not in (0x02, 0x09) or C < 0x8000:
                    continue
                if not (0x50 <= X <= 0x1c0):
                    continue
                recs.append((X, Y, C))
    if not recs:
        print('(nenhum registro de painel no despejo)')
        return 1
    # colunas (x inicial) agrupadas por proximidade
    xs = sorted(set(X for X, _, _ in recs))
    cols = []
    for X in xs:
        if cols and X - cols[-1][-1] <= 8:
            cols[-1].append(X)
        else:
            cols.append([X])
    grid = {}
    for (X, Y, C) in recs:
        grid.setdefault(Y, {})[X] = glyph(C) + ('*' if Y in grid and X in grid[Y] else '')
    print('linhas do painel (por y), colunas em x; * = dois registros na mesma celula')
    for Y in sorted(ROWS, key=lambda y: ROWS[y]):
        if Y not in grid:
            continue
        cells = '  '.join('%03x:%s' % (x, grid[Y][x]) for x in sorted(grid[Y]))
        print('  y=%04x  %s' % (Y, cells))
    # leitura como colunas de texto
    txt = {}
    for (X, Y, C) in recs:
        txt.setdefault((Y, X), []).append(glyph(C))
    linhas = {}
    for (Y, X), gl in sorted(txt.items()):
        linhas.setdefault(ROWS[Y], []).append('x%03x[%s]' % (X, '|'.join(gl)))
    print('---- painel como sequencia de glifos ----')
    for k in sorted(linhas):
        print(' linha %d: %s' % (k, '  '.join(linhas[k])))
    return 0


sys.exit(main())
