#!/usr/bin/env python3
"""V90/V91: gera tools/v90_hud_chars.inc -- as tabelas do painel do HUD PARA OS
16 PERSONAGENS (docs/V90_HUD_TODOS_PERSONAGENS.md, docs/V91_CAIXAS_ZERO.md).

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

V91 (missao 2): a celula de rotulo passou de 8 para 10 glifos (GH_V91_LAB=1) e
  os nomes truncados viraram nomes inteiros, tirados do `move_family` do
  catalogo, com abreviatura so onde o nome real nao cabe em 10.  O passo da
  linha continua 64 bytes (6 x 10 = 60 + 4 de folga), entao o `lsl.l #6` de
  gh_v87_blab nao muda.

Uso: python3 tools/v90_hud_chars.py
"""
import json
import pathlib

ROOT = pathlib.Path('/home/ubuntu/work/ssf2x_analysis')
SRC = ROOT / 'reversal_base/CATALOGO_REVERSAL.json'
OUT = ROOT / 'tools/v90_hud_chars.inc'

LN = 10          # caracteres por rotulo (GH_V87_LN com GH_V91_LAB=1)
NFAM = 0xfe      # numero direto no ator
NVAZIO = 0xff    # slot sem uso

NOME = {0: 'RYU', 1: 'EHONDA', 2: 'BLANKA', 3: 'GUILE', 4: 'KEN', 5: 'CHUNLI',
        6: 'ZANGIEF', 7: 'DHALSIM', 8: 'DICTATOR', 9: 'SAGAT', 10: 'BOXER',
        11: 'CLAW', 12: 'CAMMY', 13: 'THAWK', 14: 'FEILONG', 15: 'DEEJAY'}

# cinco slots de especial por personagem; o sexto he SUPER (gerado).
# (rotulo no video <= LN, familia do catalogo)  -- '' + None = slot vazio
PAINEL = {
 0: [('HADOKEN', 0x00), ('SHORYUKEN', 0x04), ('TATSUMAKI', 0x02),
     ('RED HADOU', 0x06), ('SHINKU HAD', 0x08)],
 1: [('FLY HEADBT', 0x00), ('BUTT DROP', 0x04), ('DBL HEADB', 0x06),
     ('100 HANDS', 0x02), ('OICHO THR', 0x08)],
 2: [('ROLLING', 0x00), ('VERT ROLL', 0x04), ('ELECTRIC', 0x02),
     ('RAINBOW', 0x06), ('SHAVE ROLL', 0x08)],
 3: [('SONIC BOOM', 0x00), ('FLASH KICK', 0x02), ('SOMERSAULT', 0x04),
     ('', None), ('', None)],
 4: [('HADOKEN', 0x00), ('SHORYUKEN', 0x04), ('HURRICANE', 0x02),
     ('CRAZY KICK', 0x08), ('', None)],
 5: [('SPIN BIRD', 0x00), ('HYAKURETSU', 0x02), ('KIKOUKEN', 0x04),
     ('UP KICKS', 0x06), ('SENRETSU', 0x08)],
 6: [('SPIN PILE', 0x02), ('BEAR GRAB', 0x04), ('LARIAT', 0x00),
     ('FINALATOM', 0x08), ('BANISH FL', 0x0a)],
 7: [('YOGA FIRE', 0x00), ('YOGA FLAME', 0x02), ('YOGA TELEP', 0x04),
     ('YOGA BLAST', 0x08), ('', None)],
 8: [('PSYCRUSHER', 0x00), ('SCISSOR', 0x02), ('HEAD STOMP', 0x04),
     ('DEVILS REV', 0x06), ('KNEE PRESS', 0x08)],
 9: [('TIGER SHOT', 0x00), ('TIGERUPPER', 0x02), ('TIGER LOW', 0x04),
     ('TIGER KNEE', 0x06), ('', None)],
10: [('G.STRAIG', 0x00), ('G.UPPER', 0x02), ('HEADBUTT', 0x06),
     ('STRAIGHT', 0x00), ('UPPERDAS', 0x02)],
11: [('CRYSTAL', 0x00), ('WALLDIVEK', 0x02), ('BACKFLIP', 0x04),
     ('FLIP KICK', 0x0c), ('IZUNA ROLL', 0x0a)],
12: [('CANNON SPK', 0x00), ('SPIRALARW', 0x02), ('SPIN KNUCK', 0x04),
     ('SPIN DRIVE', 0x06), ('HOOLIGAN', 0x08)],
13: [('TOMAHAWK', 0x00), ('MEXTYPHOON', 0x04), ('DBLTYPHOON', 0x06),
     ('', None), ('', None)],
14: [('REKKA', 0x00), ('FLAME KICK', 0x02), ('REKKA SINK', 0x04),
     ('CHICK WING', 0x06), ('', None)],
15: [('SOBAT KICK', 0x00), ('MACHINEGUN', 0x02), ('AIRSLASHER', 0x04),
     ('JACK KNIFE', 0x06), ('SOBAT CAR', 0x08)],
}

SUPER = 'SUPER     '[:LN]

# A ordem das seis fontes so importa para a chave (o empacotamento em dois
# longs); ela vai parada em GH_V87_SNAP e o slot 5 do painel nao-Boxer he
# SUPER, que le a SEXTA fonte -- por isso 0x20a fecha a lista.
CHAVE_GENERICA = [0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x5f]
CHAVE_BOXER = [0x0ce, 0x0d6, 0x10e, 0x12b, 0x124, 0x122]


def linha_txt(cid):
    """a linha de 6*LN caracteres do personagem `cid` (identica ao .inc)."""
    txt = ''.join(((r if f is not None else '') + ' ' * LN)[:LN]
                  for r, f in PAINEL.get(cid, PAINEL[0]))
    return (txt + SUPER)[:6 * LN]


def labels(cid):
    """as 6 strings de LN caracteres da linha `cid`."""
    txt = linha_txt(cid)
    return [txt[i * LN:(i + 1) * LN] for i in range(6)]


def fams(cid):
    out = []
    for _, fam in PAINEL.get(cid, PAINEL[0]):
        if cid == 10:
            out.append(NFAM)
        elif fam is None:
            out.append(NVAZIO)
        else:
            out.append(fam)
    out.append(NFAM)                    # slot 5 = SUPER (medidor do ator)
    return out

# ---------------------------------------------------------- confere o catalogo
chars = json.load(open(SRC))['characters']
cat = {}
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
    cat[cid] = d
for cid in range(16):
    for rot, fam in PAINEL[cid]:
        if fam is None:
            continue
        assert fam in cat[cid], (cid, rot, fam, sorted(cat[cid]))
        assert 1 <= len(rot) <= LN, (cid, rot)
        assert rot.replace('.', '').replace(' ', '').isalnum(), (cid, rot)

# ------------------------------------------------------------------- gera .inc
L = []
A = L.append
A('/* ========================================================================')
A(' * GERADO POR tools/v90_hud_chars.py -- NAO editar a mao.')
A(' * Painel do HUD por personagem (V90/V91).')
A(' *   gh_v87_off  17 x 16 B : 6 words = fontes da chave; word6 bit1 =')
A(' *                          digrafos assados (Boxer); word7 = 0')
A(' *   gh_v87_lut  17 x 64 B : 6 rotulos de %d caracteres + %d B de folga'
  % (LN, 64 - LN * 6))
A(' *   gh_v90_fam  17 x  8 B : familia do especial por slot, 0xfe = numero')
A(' *                          direto no ator, 0xff = slot vazio')
A(' *   gh_v90_lab  17 x  8 B : 1 = numero he a forca da familia armada')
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
    txt = linha_txt(cid)
    assert len(txt) == LN * 6, (cid, len(txt))
    A('        .ascii  "%s"' % txt)
    A('        .byte   ' + ','.join('0' * 1 for _ in range(64 - LN * 6)) +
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

if __name__ == '__main__':
    OUT.write_text('\n'.join(L) + '\n')
    # ------------------------------------------------------------------ relatorio
    print('gerado %s (%d B)' % (OUT, OUT.stat().st_size))
    for cid in range(16):
        txt = linha_txt(cid)
        lab = ' | '.join(txt[i * LN:(i + 1) * LN].strip() or '--'
                         for i in range(6))
        print('  id %2d %-8s %s' % (cid, NOME[cid], lab))
    print('V90_HUD_CHARS OK')
