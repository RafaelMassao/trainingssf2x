#!/usr/bin/env python3
"""Gera tools/rev_catalog_v11.inc: catalogo de especiais por personagem, a partir de
reversal_base/CATALOGO_REVERSAL.json (derivado do catalogo do modo treino de referencia).

Semantica do canal nativo (medida no Ken): +0x16A = ID da familia do especial e
+0x16B = forca (0/2/4 = fraco/medio/forte). Entao cada candidata e uma familia
(id) com o conjunto de forcas que ela aceita (bitmask nos bit 0,2,4).
"""
import json, pathlib, re

ROOT = pathlib.Path('/home/ubuntu/work/ssf2x_analysis')
SRC = ROOT / 'reversal_base/CATALOGO_REVERSAL.json'
OUT = ROOT / 'tools/rev_catalog_v11.inc'
MAX_CAND = 8          # candidatas por personagem (limite de espaco/layout)

chars = json.load(open(SRC))['characters']
by_id = {}
for key, v in chars.items():
    cid = v['character_id']
    fams = {}
    for ver in v['versions'].values():
        for a in ver.get('actions', []):
            if a.get('kind') != 'SPECIAL':
                continue
            nid, ns = a.get('native_id'), a.get('native_strength')
            if nid is None or ns is None:
                continue
            fam = a.get('move_family') or a['name']
            e = fams.setdefault(nid, {'name': fam, 'strs': set(), 'charge': False,
                                      'backend': a.get('backend'), 'key': key})
            e['strs'].add(int(ns))
            e['charge'] = e['charge'] or bool(a.get('charge_move'))
    by_id[cid] = fams

def sanitize(name):
    s = re.sub(r'[^A-Z0-9 ]+', '', name.upper())
    s = re.sub(r'\s+', ' ', s).strip()
    return s[:8].ljust(8)

def asm_bytes(s):
    return ', '.join(str(ord(c)) for c in s)

lines = []
lines.append('/* Gerado por tools/gen_rev_catalog_v11.py a partir de CATALOGO_REVERSAL.json.')
lines.append(' * NAO editar a mao. 16 personagens x ate %d candidatas.' % MAX_CAND)
lines.append(' * Candidata: id(byte) forca_padrao(byte) mascara_forca(byte) nome[8] tipo[1] = 12 bytes.')
lines.append(' * tipo: 0 = especial pelo canal nativo (+0x169/16A/16B),')
lines.append(' *       1 = agarrao normal, executado por injecao de input do P2 (canal B).')
lines.append(' * REV_CAT_STEP esta definido em rev_engine_v11.inc. */')
lines.append('')

index, counts, defaults, entries = [], [], [], []
offset = 0
report = []
for cid in range(16):
    fams = by_id.get(cid, {})
    # ordem: primeiro familias sem carga, depois as de carga; dentro, por id
    ordered = sorted(fams.items(), key=lambda kv: (kv[1]['charge'], kv[0]))
    ordered = ordered[:MAX_CAND]
    strs_sorted = []
    for nid, e in ordered:
        ss = sorted(e['strs'])
        mid = 2 if 2 in ss else ss[0]
        mask = 0
        for s in ss:
            mask |= (1 << s)
        strs_sorted.append((nid, mid, mask, e))
    # padrao do modo FIXO: o ultimo golpe nao-carga que tem 3 forcas
    # (para Ken/Ryu cai em Shoryuken, como na referencia); senao o primeiro nao-carga.
    def is_superish(e):
        n = (e['name'] or '').upper()
        return n.startswith('RED ') or 'SHINKU' in n or 'SUPER' in n or 'ULTRA' in n
    # padrao do modo FIXO: id confirmado na matriz do MAME (qa/v11/matrix). Quando
    # aquele id nao estiver na lista, cai na heuristica (ultimo nao-carga de 3 forcas).
    VERIFIED = {0: 4, 1: 2, 2: 2, 3: 2, 4: 4, 5: 6, 6: 2, 7: 2, 8: 2, 9: 2,
                11: 0, 12: 2, 13: 0, 14: 0, 15: 0}
    dflt = 0
    for i, (nid, mid, mask, e) in enumerate(strs_sorted):
        if not e['charge'] and not is_superish(e):
            dflt = i
    for i, (nid, mid, mask, e) in enumerate(strs_sorted):
        if not e['charge'] and not is_superish(e) and bin(mask).count('1') >= 2:
            dflt = i
    for i, (nid, mid, mask, e) in enumerate(strs_sorted):
        if nid == VERIFIED.get(cid):
            dflt = i
            break
    # agarrao normal: nao tem id nativo (a referencia usa borda de input), entao entra
    # como candidata extra com tipo 1. Aceita medio e forte, como no jogo.
    strs_sorted.append((-1, 2, 0x14, {'name': 'AGARRAO', 'key': 'throw', 'charge': True,
                                      'backend': 'INPUT_INJECT'}))
    index.append(offset)
    counts.append(len(strs_sorted))
    defaults.append(dflt if strs_sorted else 0)
    for nid, mid, mask, e in strs_sorted:
        kind = 1 if e['backend'] == 'INPUT_INJECT' else 0
        nm = sanitize(e['name'])
        entries.append('        .byte %3d, %d, 0x%02x, %s, %d   /* %s */' %
                       (nid, mid, mask, asm_bytes(nm), kind, e['key']))
    offset += 12 * len(strs_sorted)
    report.append((cid, ordered and [e['key'] for _, e in ordered] or [],
                   counts[-1], defaults[-1]))

lines.append('        .align 2')
lines.append('rev_cat_count_v11:                   /* 0 = sem especial conhecido (nao arma) */')
for cid in range(16):
    lines.append('        .byte %d' % counts[cid])
lines.append('        .align 2')
lines.append('rev_cat_defer_v11:                   /* candidata padrao do modo FIXO (prefere nao-carga) */')
for cid in range(16):
    lines.append('        .byte %d' % defaults[cid])
lines.append('        .align 2')
lines.append('rev_cat_index_v11:                   /* desloc em bytes ate a lista do personagem */')
for cid in range(16):
    lines.append('        .word %d' % index[cid])
lines.append('        .align 2')
lines.append('rev_cat_entries_v11:')
lines.extend(entries)
lines.append('')
OUT.write_text('\n'.join(lines) + '\n')
print('candidatas: %d linhas de dados, %d bytes' % (len(entries), 12 * len(entries)))
for cid, keys, n, d in report:
    print('  id=%2d n=%d def=%d  %s' % (cid, n, d, ', '.join(k.split(':')[-1].split('@')[0] for k in keys)))
