#!/usr/bin/env python3
"""Ajusta aggregate_v18i.py para a cadencia V18j (PLIM-PLIM grava, re-borda de
2 frames e descartada, par espacado tambem grava)."""
from pathlib import Path

P = Path('/home/ubuntu/work/ssf2x_analysis/reversal_impl/aggregate_v18i.py')
s = P.read_text()

OLD_TAP = """        # toque que vem < 15 frames depois do anterior e o rebote que a ROM
        # DEVE descartar (GH_DBNC=12); nao e ficha perdida.
        if prev is not None and t - prev < 15:"""
NEW_TAP = """        # V18j: toque que vem <= 3 frames depois do anterior e re-borda de
        # contato (GH_DBNC=3), que a ROM DEVE descartar; nao e ficha perdida.
        # A partir de 4 frames ja e um PLIM-PLIM de verdade, e conta.
        if prev is not None and t - prev <= 3:"""

OLD_S5 = """    bounce, undo = None, None
    if name == 'S5':
        # o par de flancos do teste de rebote e o unico par de toques com menos
        # de 20 frames entre eles (pares de gravacao tem 30).
        edges = None
        ts = sorted(taps)
        for i in range(1, len(ts)):
            if ts[i] - ts[i - 1] < 20:
                edges = (ts[i - 1], ts[i])
                break
        if edges:
            a = edges[0]
            opened = [r for r in rec if a - 5 < r['f0'] < a + 140]
            played = [r for r in ply if a - 5 < r['f0'] < a + 140]
            bounce = (len(opened) == 0 and len(played) == 1)
            print('    REBOTE: flancos em f=%d/%d (gap=%d) abriu_gravacao=%d tocou=%d '
                  '-> %s' % (edges[0], edges[1], edges[1] - edges[0], len(opened),
                             len(played), bounce))
        else:
            print('    REBOTE: par de flancos nao encontrado na lista de toques')
            bounce = False"""

NEW_S5 = '''    bounce, undo, rapido, lento = None, None, None, None
    if name == 'S5':
        ts = sorted(taps)
        pares = [(ts[i - 1], ts[i]) for i in range(1, len(ts))]

        def abre_rec(a, lo, hi):
            # gravacoes que abriram entre a+lo e a+hi
            return [r for r in rec if a + lo < r['f0'] < a + hi]

        edge = next(((x, y) for x, y in pares if y - x <= 3), None)
        if edge:
            a = edge[0]
            opened = abre_rec(a, -5, 140)
            played = [r for r in ply if a - 5 < r['f0'] < a + 140]
            bounce = (len(opened) == 0 and len(played) == 1)
            print('    REBOTE (re-borda de %d frames): abriu_gravacao=%d tocou=%d -> %s'
                  % (edge[1] - edge[0], len(opened), len(played), bounce))
        else:
            print('    REBOTE: re-borda nao encontrada na lista de toques')
            bounce = False
        par = next(((x, y) for x, y in pares if 6 <= y - x <= 12), None)
        if par:
            opened = abre_rec(par[0], 4, 40)
            rapido = len(opened) == 1
            print('    PLIM-PLIM (par de %d frames): abriu_gravacao=%d -> %s'
                  % (par[1] - par[0], len(opened), rapido))
        else:
            print('    PLIM-PLIM: par rapido nao encontrado')
            rapido = False
        spa = next(((x, y) for x, y in pares if 35 <= y - x <= 60), None)
        if spa:
            opened = abre_rec(spa[0], 4, 80)
            lento = len(opened) == 1
            print('    ESPACADO (par de %d frames): abriu_gravacao=%d -> %s'
                  % (spa[1] - spa[0], len(opened), lento))
        else:
            print('    ESPACADO: par lento nao encontrado')
            lento = False'''

OLD_UNDO = """        # gravacao abortada: entre o que o anti-rebote deixa passar (~23) e
        # GH_MINREC (45); 60 da folga para o quadro de latencia.
        short = [r for r in rec if 20 < r['f1'] - r['f0'] + 1 < 60]"""
NEW_UNDO = """        # gravacao abortada: menor que GH_MINREC (45) e maior que o piso do
        # anti-rebote; com o par rapido isso da ~37 frames.
        short = [r for r in rec if 5 < r['f1'] - r['f0'] + 1 < 45]"""

OLD_RET = """    return dict(rec=rec, ply=ply, lens=lens, self_ends=self_ends, stops=stops,
                wraps=wraps, err=err, lost=lost, bounce=bounce, undo=undo)"""
NEW_RET = """    return dict(rec=rec, ply=ply, lens=lens, self_ends=self_ends, stops=stops,
                wraps=wraps, err=err, lost=lost, bounce=bounce, undo=undo,
                rapido=rapido, lento=lento)"""

OLD_SUM = """    bounce = any(r['bounce'] for r in nl if r['bounce'] is not None)
    undo = any(r['undo'] for r in nl if r['undo'] is not None)"""
NEW_SUM = """    bounce = any(r.get('bounce') for r in nl if r.get('bounce') is not None)
    undo = any(r.get('undo') for r in nl if r.get('undo') is not None)
    rapido = any(r.get('rapido') for r in nl)
    lento = any(r.get('lento') for r in nl)"""

OLD_OK = "          and perdidos == 0 and errs == 0 and bounce and undo"
NEW_OK = "          and perdidos == 0 and errs == 0 and bounce and undo and rapido and lento"

OLD_PRT = "    print('  REBOTE=%s  DESFAZER=%s' % (bounce, undo))"
NEW_PRT = """    print('  REBOTE=%s  DESFAZER=%s' % (bounce, undo))
    print('  V18J CADENCIA VEREDITO=%s (PLIM-PLIM de 8 frames grava=%s; par espacado de '
          '45 frames grava=%s; re-borda de 2 frames descartada=%s)'
          % (bool(rapido and lento and bounce), rapido, lento, bounce))"""

for a, b in [(OLD_TAP, NEW_TAP), (OLD_S5, NEW_S5), (OLD_UNDO, NEW_UNDO), (OLD_RET, NEW_RET),
             (OLD_SUM, NEW_SUM), (OLD_OK, NEW_OK), (OLD_PRT, NEW_PRT)]:
    assert s.count(a) == 1, ('ancora', a[:56], s.count(a))
    s = s.replace(a, b)

P.write_text(s)
import ast
ast.parse(s)
print('agregador V18j aplicado e com sintaxe OK')
