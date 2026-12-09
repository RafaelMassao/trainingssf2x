#!/usr/bin/env python3
"""V90: gera tools/v90_hud_chars.inc -- as tabelas do painel do HUD PARA OS 16
PERSONAGENS (docs/V90_HUD_TODOS_PERSONAGENS.md).

De onde vem o conteudo
  * NOME e ID do especial saem de `reversal_base/CATALOGO_REVERSAL.json` (o
    catalogo do modo de treino de referencia, o mesmo que gera
    `tools/rev_catalog_v11.inc`).  O `native_id` do catalogo e exatamente o
    byte que o motor escreve em ATOR+0x16A ("familia do especial armado no
    canal") e `native_strength` e o byte de ATOR+0x16B (0/2/4 = fraco/medio/
    forte).  Entao: ROTULO por personagem, VALOR lido do ator -- sem RE por
    lutador e sem digito inventado.
  * Boxer (id 10) mantem a flag 2 na linha de offsets: usa os seis digrafos
    assados da grafica (`fast_hud_labels_v7`) e os seis campos de carga de
    sempre, entao o painel dele sai byte a byte igual ao golden da V89.
  * Slot 5 de todo nao-Boxer e "SUPER" = numero direto no medidor do ator
    (ATOR+0x20A, que ja e a quarta fonte da chave).

Tabelas geradas (17 linhas: ids 0..15 + linha 16 = reserva para id invalido):
  gh_v87_off  17 x 16 B : 6 words = FONTES DA CHAVE (bytes do ator),
                          word 6 = flags (bit 1 = digrafos assados), word 7 = 0
  gh_v87_lut  17 x 64 B : 6 rotulos de 8 caracteres + 16 B de folga
  gh_v90_fam  17 x  8 B : por slot, 0x00..0x7f = familia do especial,
                          0xfe = numero direto no ator (leva gh_v87_off),
                          0xff = slot vazio (sem rotulo, sem numero)
  gh_v90_lab  17 x  8 B : 1 = o numero do slot he a forca da familia (regua
                          +0x16A), 0 = numero direto / vazio

Uso: python3 tools/v90_hud_chars.py
"""
import json
import pathlib

ROOT = pathlib.Path('/home/ubuntu/work/ssf2x_analysis')
SRC = ROOT / 'reversal_base/CATALOGO_REVERSAL.json'
OUT = ROOT / 'tools/v90_hud_chars.inc'

LN = 8           # caracteres por rotulo (GH_V87_LN)
NFAM = 0xfe      # numero direto no ator
NVAZIO = 0xff    # slot sem uso

NOME = {0: 'RYU', 1: 'EHONDA', 2: 'BLANKA', 3: 'GUILE', 4: 'KEN', 5: 'CHUNLI',
        6: 'ZANGIEF', 7: 'DHALSIM', 8: 'DICTATOR', 9: 'SAGAT', 10: 'BOXER',
        11: 'CLAW', 12: 'CAMMY', 13: 'THAWK', 14: 'FEILONG', 15: 'DEEJAY'}

# cinco slots de especial por personagem; o sexto he SUPER (gerado).
# (rotulo no video, familia do catalogo)  -- '' + None = slot vazio
PAINEL = {
 0: [('HADOKEN', 0x00), ('SHORYU', 0x04), ('TATSUMAK', 0x02),
     ('REDHADOU', 0x06), ('SHINKHAD', 0x08)],
 1: [('FLYHEADB', 0x00), ('BUTTDROP', 0x04), ('DBLHEADB', 0x06),
     ('HANDS', 0x02), ('OICHTHRO', 0x08)],
 2: [('ROLLING', 0x00), ('VERTROLL', 0x04), ('ELECTRIC', 0x02),
     ('RAINBOWR', 0x06), ('SHAVEROL', 0x08)],
 3: [('SONICBOO', 0x00), ('FLASHKIC', 0x02), ('DBLSOMER', 0x04),
     ('', None), ('', None)],
 4: [('HADOKEN', 0x00), ('SHORYU', 0x04), ('TATSUMAK', 0x02),
     ('CRAZYKCK', 0x08), ('', None)],
 5: [('SPINNING', 0x00), ('HYAKURET', 0x02), ('KIKOUKEN', 0x04),
     ('UPKICKS', 0x06), ('SENRETSU', 0x08)],
 6: [('SPINPILE', 0x02), ('BEARGRAB', 0x04), ('LARIAT', 0x00),
     ('FINALATM', 0x08), ('BANISHFL', 0x0a)],
 7: [('YOGAFIRE', 0x00), ('YOGAFLAM', 0x02), ('YGATELEP', 0x04),
     ('YOGABLST', 0x08), ('', None)],
 8: [('PSYCHOCR', 0x00), ('SCISSORK', 0x02), ('HEADSTMP', 0x04),
     ('DEVILREV', 0x06), ('KNEEPRES', 0x08)],
 9: [('TIGERSHT', 0x00), ('TIGERUPP', 0x02), ('TIGERLOW', 0x04),
     ('TIGERKNE', 0x06), ('', None)],
10: [('G.STRAIG', 0x00), ('G.UPPER', 0x02), ('HEADBUTT', 0x06),
     ('STRAIGHT', 0x00), ('UPPERDAS', 0x02)],
11: [('CRYSTFLS', 0x00), ('WALLDIVK', 0x02), ('BACKFLIP', 0x04),
     ('FLIPKICK', 0x0c), ('IZUNAROL', 0x0a)],
12: [('CANNONSP', 0x00), ('SPIRALAR', 0x02), ('SPINKNUK', 0x04),
     ('SPINDRIV', 0x06), ('HOOLIGAN', 0x08)],
13: [('TOMAHOAK', 0x00), ('MEXTYPHO', 0x04), ('DBLTYPHO', 0x06),
     ('', None), ('', None)],
14: [('REKKA', 0x00), ('FLAMEKIC', 0x02), ('REKKASIN', 0x04),
     ('CHICKWNG', 0x06), ('', None)],
15: [('SOBATKIC', 0x00), ('MACHGUNN', 0x02), ('AIRSLASH', 0x04),
     ('JACKKNIF', 0x06), ('SOBATCAR', 0x08)],
}

# A ordem das seis fontes so importa para a chave (o empacotamento em dois
# longs); ela vai parada em GH_V87_SNAP e o slot 5 do painel nao-Boxer he
# SUPER, que le a SEXTA fonte -- por isso 0x20a fecha a lista.
CHAVE_GENERICA = [0x16a, 0x16b, 0x169, 0x123, 0x5f, 0x20a]
CHAVE_BOXER = [0x0ce, 0x0d6, 0x10e, 0x12b, 0x124, 0x122]

# ---------------------------------------------------------- confere o catalogo
chars = json.load(open(SRC))['characters']
fams = {}
for key, v in chars.items():
    cid = v['character_id']
    d = {}
    for ver in v['versions'].values():
        for a in ver.get('actions', []):
            if a.get('kind') != 'SPECIAL':
                continue
            nid, ns = a.get('native_id'), a.get('native_strength')
            if nid is None or ns is None:
                continue
            d[nid] = a.get('move_family') or a['name']
    fams[cid] = d
for cid in range(16):
    for rot, fam in PAINEL[cid]:
        if fam is None:
            continue
        assert fam in fams[cid], (cid, rot, fam, sorted(fams[cid]))
        assert 1 <= len(rot) <= LN, (cid, rot)
        assert rot.replace('.', '').replace(' ', '').isalpha(), (cid, rot)

# ------------------------------------------------------------------- gera .inc
L = []
A = L.append
A('/* ========================================================================')
A(' * GERADO POR tools/v90_hud_chars.py -- NAO editar a mao.')
A(' * Painel do HUD por personagem (V90, docs/V90_HUD_TODOS_PERSONAGENS.md).')
A(' *   gh_v87_off : 17 x 16 B  6 words = fontes da chave; word6 bit1 =')
A(' *                            digrafos assados (Boxer); word7 = 0')
A(' *   gh_v87_lut : 17 x 64 B  6 rotulos de 8 caracteres + 16 B de folga')
A(' *   gh_v90_fam : 17 x  8 B  familia do especial por slot, 0xfe = numero')
A(' *                            direto no ator, 0xff = slot vazio')
A(' *   gh_v90_lab : 17 x  8 B  1 = numero he a forca da familia armada')
A(' * 17a linha = reserva (id fora da tabela cai nela, linha 0 de fato).')
A(' * ======================================================================*/')
A('')
A('        .if GH_V90_CHAR          /* V90: tabelas por personagem           */')
A('')
A('        .align  2')
A('gh_v87_off:')
for cid in range(17):
    k = CHAVE_BOXER if cid == 10 else CHAVE_GENERICA
    flag = 2 if cid == 10 else 0
    A('        dc.w    ' + ', '.join('0x%03x' % w for w in k) +
      ', %d, 0             /* %2d %-8s */' % (flag, cid, NOME.get(cid, 'RESERVA')))

A('')
A('        .align  2')
A('gh_v87_lut:')
for cid in range(17):
    slots = PAINEL.get(cid, PAINEL[0])
    txt = ''
    for rot, fam in slots:
        s = rot if fam is not None else ''
        txt += (s + ' ' * LN)[:LN]
    txt += ('SUPER   ' if cid != 10 else 'SUPER   ')[:LN]
    assert len(txt) == 48, (cid, len(txt))
    A('        .ascii  "%s"' % txt)
    A('        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0'
      '   /* %2d %-8s */' % (cid, NOME.get(cid, 'RESERVA')))

A('')
A('        .align  2')
A('gh_v90_fam:')
for cid in range(17):
    slots = PAINEL.get(cid, PAINEL[0])
    fs = []
    for rot, fam in slots:
        if cid == 10:
            fs.append(NFAM)                 # Boxer: seis campos diretos
        elif fam is None:
            fs.append(NVAZIO)
        else:
            fs.append(fam)
    fs.append(NFAM)                         # slot 5 = SUPER (medidor do ator)
    A('        .byte   ' + ', '.join('0x%02x' % f for f in fs) +
      ', 0, 0                         /* %2d %-8s */' % (cid, NOME.get(cid, 'RESERVA')))

A('')
A('        .align  2')
A('gh_v90_lab:')
for cid in range(17):
    slots = PAINEL.get(cid, PAINEL[0])
    ks = [0 if (cid == 10 or fam is None) else 1 for _, fam in slots]
    ks.append(0)                            # SUPER = direto
    A('        .byte   ' + ', '.join(str(k) for k in ks) +
      ', 0, 0                         /* %2d %-8s */' % (cid, NOME.get(cid, 'RESERVA')))

A('')
A('        .endif  /* GH_V90_CHAR */')

OUT.write_text('\n'.join(L) + '\n')

# ------------------------------------------------------------------ relatorio
print('gerado %s (%d B)' % (OUT, OUT.stat().st_size))
for cid in range(16):
    lab = ''
    slots = PAINEL[cid]
    txt = ''.join(((r if f is not None else '') + ' ' * LN)[:LN]
                  for r, f in slots) + 'SUPER   '
    lab = ' | '.join(txt[i * LN:(i + 1) * LN].strip() or '--' for i in range(6))
    print('  id %2d %-8s %s' % (cid, NOME[cid], lab))
print('V90_HUD_CHARS OK')
