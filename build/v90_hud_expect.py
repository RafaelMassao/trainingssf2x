#!/usr/bin/env python3
"""tools/v90_hud_expect.py - golden ESTRUTURAL do painel de um personagem (V90).

Gera o conjunto de registros que o bloco por-cópia DEVE produzir na fila de
objetos, a partir das MESMAS tabelas que entram no chip (tools/v90_hud_chars.inc,
gerado por tools/v90_hud_chars.py).  Assim o gate não depende de foto: confere
glifo a glifo, como o painel_golden.txt faz para o Boxer.

Geometria (tools/v87_hud_zero.inc, gh_v87_lxy / gh_v87_nxy, pitch = 8 px):
  rotulo 0..2 -> x = 0x66 + 8k, y = 0x40 / 0x4c / 0x58
  rotulo 3..5 -> x = 0xce + 8k, y = idem
  numero 0..2 -> x = 0xbe (e 0xc6 se dois dígitos), 3..5 -> x = 0x124 (e 0x12c)

Uso: python3 tools/v90_hud_expect.py <id>            # imprime o golden
     python3 tools/v90_hud_expect.py <id> --dump f    # confere um qdump
Saída do --dump: "VEREDITO: OK" ou a lista de células divergentes.
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import v90_hud_chars as G  # PAINEL, LN, NOME, NFAM, NVAZIO  # noqa: E402

LABX = (0x66, 0x66, 0x66, 0xce, 0xce, 0xce)
Laby = (0x40, 0x4c, 0x58)
NUMX = (0xbe, 0xbe, 0xbe, 0x124, 0x124, 0x124)
ASCII_OK = set(range(0x20, 0x7f))
DIGITOS = set(range(0x30, 0x3a)) | {0x2d}   # '0'..'9' e '-'


def labels(cid):
    """as 6 strings de G.LN caracteres do personagem (como no .inc)."""
    out = ''
    for rot, fam in G.PAINEL.get(cid, G.PAINEL[0]):
        s = rot if fam is not None else ''
        out += (s + ' ' * G.LN)[:G.LN]
    out += 'SUPER' + ' ' * max(0, G.LN - 5)   # V91: celula de G.LN
    return [out[i * G.LN:(i + 1) * G.LN] for i in range(6)]


def fams(cid):
    fs = []
    for rot, fam in G.PAINEL.get(cid, G.PAINEL[0]):
        if cid == 10:
            fs.append(G.NFAM)
        elif fam is None:
            fs.append(G.NVAZIO)
        else:
            fs.append(fam)
    fs.append(G.NFAM)
    return fs


def expected(cid):
    """[(x, y, char)] dos rótulos; espaços não emitem registro."""
    recs = []
    for s, txt in enumerate(labels(cid)):
        y = Laby[s % 3]
        for k, ch in enumerate(txt):
            if ch != ' ':
                recs.append((LABX[s] + 8 * k, y, ch))
    return sorted(recs)


def parse(path):
    bank = None
    out = []
    for line in open(path):
        line = line.strip()
        if not line:
            continue
        if line.startswith('#'):
            bank = line.split()[-1]
            continue
        f = line.split()
        if len(f) == 5:
            out.append(f)
    return out


def expected_nums(cid):
    """celulas onde o bloco poe digitos (x fixo, duas por campo)."""
    out = set()
    for s in range(6):
        x = NUMX[s]
        out.add((x, Laby[s % 3]))
        out.add((x + 8, Laby[s % 3]))
    return out


PENS = (0x02, 0x09, 0x1b, 0x1d)   # V91: fora do Boxer os rotulos saem com a
                                   # caneta da familia (0x1b/0x1d); eram invisiveis
                                   # ao filtro antigo (so 0x02/0x09) -> gate
                                   # reprovava paineIS que estao corretos


def observed(recs):
    """{(x,y): 'A'} de glifos ASCII nas linhas do painel e {(x,y): code} dos
    demais (azulejos digrafos assados, que o painel nativo usa para o chao e
    para os rotulos do Boxer -- nao sao do bloco V87/V90, entao ignorados)."""
    asc, outros = {}, {}
    for (_i, x, y, c, col) in recs:
        X = int(x, 16) & 0x1fff
        Y = int(y, 16) & 0xfff
        C = int(c, 16)
        A = int(col, 16) & 0xff
        if Y not in Laby or A not in PENS:
            continue
        if 0x8020 <= C <= 0x807e:
            asc.setdefault((X, Y), chr(C & 0xff))
        elif 0x8000 <= C <= 0x8009:
            asc.setdefault((X, Y), chr(0x30 + (C & 0xff)))
        elif 0xc000 <= C <= 0xcfff:
            # azulejo digrafo assado: so interessa se cair DENTRO de uma
            # celula de rotulo (ai = rotulo nativo por cima do bloco).
            outros.setdefault((X, Y), '{%04x}' % C)
    return asc, outros


def main():
    cid = int(sys.argv[1]) if len(sys.argv) > 1 else 0   # V91: decimal (12 era 0x12=18)
    if len(sys.argv) > 3 and sys.argv[2] == '--dump':
        asc, outros = observed(parse(sys.argv[3]))
        exp = expected(cid)
        numcells = expected_nums(cid)
        falt, sobra = [], []
        for (x, y, ch) in exp:
            got = asc.get((x, y)) or outros.get((x, y))
            if got != ch:
                falt.append('x%04x y%04x: esperado %r, achado %r'
                            % (x, y, ch, got))
        ok_cells = set((x, y) for (x, y, _) in exp)
        for (x, y), v in sorted(asc.items()):
            if (x, y) in ok_cells:
                continue
            if (x, y) in numcells:            # coluna de numero: digitos ou '-'
                if ord(v) not in DIGITOS:
                    sobra.append('x%04x y%04x: numero com glifo %r (esperado '
                                 'digito ou -)' % (x, y, v))
                continue
            if 0x50 <= x < 0x11e:
                sobra.append('x%04x y%04x: glifo %r fora do lugar' % (x, y, v))
        nums = sorted((x, y, v) for (x, y), v in asc.items() if (x, y) in numcells)
        print('numeros no despejo: %s' % ' '.join('%03x/%02x=%s' % n for n in nums))
        print('personagem %d (%s)' % (cid, G.NOME.get(cid, '?')))
        print('rotulos esperados: %s' % ' | '.join(
            t.strip() or '--' for t in labels(cid)))
        print('famlias por slot : %s' % ' '.join('%02x' % f for f in fams(cid)))
        print('celulas de rotulo no despejo: %d (esperado %d)'
              % (len(asc), len(exp)))
        if falt:
            print('FALTANDO/ERRADAS (%d):' % len(falt))
            for m in falt[:24]:
                print('  ' + m)
        if sobra:
            print('SOBRANDO (%d):' % len(sobra))
            for m in sobra[:24]:
                print('  ' + m)
        if falt or sobra:
            print('VEREDITO: REPROVADO')
            return 1
        print('VEREDITO: OK')
        return 0
    for (x, y, ch) in expected(cid):
        print('%04x %04x %02x' % (x, y, ord(ch)))
    return 0


sys.exit(main())
