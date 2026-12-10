#!/usr/bin/env python3
"""tools/v90_panel_rows.py <dump.txt> [dump2.txt ...]

Le um qdump da fila de objetos (mesmo formato do tools/v89_hud_print.py) e
despe, crua, a lista de registros das tres linhas do painel (y = 0x40/0x4c/0x58)
na faixa x = 0x50..0x1c0, com o codigo de azulejo e a caneta.  Serve para
contabilizar QUAL indice da tabela gh_v87_dec foi lido quando um numero sai
lixo: os pares (0x00,0xff) sao os bytes que vem logo depois da tabela
(gh_v87_ldst), entao index >= 512 = valor fora do byte lido.
"""
import sys

ROWS = (0x40, 0x4c, 0x58)


def rows(path):
    bank = None
    for line in open(path):
        line = line.strip()
        if not line:
            continue
        if line.startswith('#'):
            bank = line.split()[-1]
            continue
        f = line.split()
        if len(f) == 5:
            yield bank, f


def main():
    for p in sys.argv[1:]:
        print('===== %s =====' % p)
        seen = {}
        for bank, (i, x, y, c, a) in rows(p):
            X = int(x, 16) & 0x1ff
            Y = int(y, 16) & 0xfff
            C = int(c, 16)
            A = int(a, 16) & 0xff
            if Y not in ROWS or not (0x50 <= X <= 0x1c0):
                continue
            seen.setdefault(Y, []).append((X, C, A, bank, i))
        for Y in ROWS:
            if Y not in seen:
                continue
            print(' y=%04x' % Y)
            for (X, C, A, bank, i) in sorted(seen[Y]):
                print('   rec %-4s %s x=%03x code=%04x pen=%02x' % (i, bank, X, C, A))
    return 0


sys.exit(main())
