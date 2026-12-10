#!/usr/bin/env python3
"""tools/v90b_med_table.py — monta a tabela MED emparelhada da V90b.

Le os logs de `tools/v90b_med_batch.sh` (reversal_impl/qa/v37/v55_<tag>.log) e
imprime, por personagem, as quatro fases com candidato (6F04A141) e controle
V89 (04208527) medidos na mesma janela, mais rec/til/PLOW das fases de caixas
(prova de que as caixas continuam desenhando — ganho por ablação nao vale).
"""
import os
import re
import sys

O = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37'
NOME = {0: 'RYU', 3: 'GUILE', 4: 'KEN', 6: 'ZANGIEF', 10: 'BOXER/M.BISON',
        12: 'CAMMY'}
FASES = ['0000', '1000', '0100', '1100']
RE = re.compile(r'RES (\w{4}) MED=(\d+).*PLOW=(\d+).*?rec=(\d+) til=(\d+)')


def ler(tag):
    p = os.path.join(O, 'v55_%s.log' % tag)
    if not os.path.exists(p):
        return None
    d = {}
    for l in open(p):
        m = RE.search(l)
        if m:
            d[m.group(1)] = (int(m.group(2)), int(m.group(3)),
                             int(m.group(4)), int(m.group(5)))
    return d or None


def main():
    linhas = []
    alvos = []
    for c in (10, 0, 3, 4, 6, 12):
        if c == 10:
            alvos.append(('BOXER rodada1', 'v90b10r1', 'v89x10r1'))
            alvos.append(('BOXER rodada2', 'v90b10r2', 'v89x10r2'))
        else:
            alvos.append((NOME[c] + ' rodada1', 'v90bc%d' % c, 'v89xc%d' % c))
            alvos.append((NOME[c] + ' rodada2', 'v90bc%d' % c + 'r2',
                          'v89xc%d' % c + 'r2'))
    print('%-18s %-16s %s' % ('personagem', 'chip', ' '.join('%7s' % f for f in FASES)))
    for rot, tc, tt in alvos:
        cd, ct = ler(tc), ler(tt)
        for quem, d in (('V90b 6F04A141', cd), ('V89 04208527', ct)):
            if d is None:
                print('%-18s %-16s SEM LOG' % (rot if quem.startswith('V90b') else '', quem))
                continue
            med = ' '.join('%7d' % d[f][0] for f in FASES if f in d)
            extra = ''
            if '0100' in d and '1100' in d:
                extra = ('  | caixas: PLOW=%d/%d rec=%d/%d til=%d/%d'
                         % (d['0100'][1], d['1100'][1], d['0100'][2], d['1100'][2],
                            d['0100'][3], d['1100'][3]))
            print('%-18s %-16s %s%s' % (rot if quem.startswith('V90b') else '',
                                        quem, med, extra))
        if cd and ct:
            ig = all(cd[f][0] == ct[f][0] for f in FASES if f in cd and f in ct)
            print('%-18s %-16s candidato == controle: %s' % ('', '', 'SIM' if ig else 'NAO'))
        linhas.append((rot, cd, ct))
    print()
    print('Exigencia: fase 0000 = 41 e fase 1000 = 41 em TODOS os personagens.')
    falha = []
    for rot, cd, ct in linhas:
        if not cd:
            falha.append(rot + ' (sem log)')
            continue
        for f in ('0000', '1000'):
            if f in cd and cd[f][0] != 41:
                falha.append('%s %s=%d' % (rot, f, cd[f][0]))
    print('RESULTADO:', 'OK' if not falha else 'FALHA ' + '; '.join(falha))
    return 0


sys.exit(main())
