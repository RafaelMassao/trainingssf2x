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

V91 (missao 2): a celula de rotulo e knob de montagem (`GH_V91_LN` no
  tools/v87_hud_zero.inc).  Este arquivo gera as DUAS variantes da tabela de
  rotulos, entao o mesmo fonte reproduz a V90 entregue (GH_V91_LN=8, CRC
  6F04A141) e os chips largos (9 ou 10 glifos) sem regenerar nada:

    GH_V91_LN=8  -> gh_v87_lut com a tabela da V90, 6 x 8 + 16 de folga
    GH_V91_LN>=9 -> gh_v87_lut com os nomes inteiros, 6 x LN + folga ate 64

  Passo da linha = 64 bytes nas duas (o `lsl.l #6` de gh_v87_blab nao muda).
  Nomes com mais de LN caracteres sao recusados no assert; o teto de 10 vem da
  geometria (rotulo A em 0x66 + 10*8 = 0xB6, numero A em 0xBE; rotulo B em 0xCE
  + 80 = 0x11E, numero B em 0x124 -- 11 glifos ja encostaria no numero).

Uso: python3 tools/v90_hud_chars.py
"""
import json
import pathlib

ROOT = pathlib.Path('/home/ubuntu/work/ssf2x_analysis')
SRC = ROOT / 'reversal_base/CATALOGO_REVERSAL.json'
OUT = ROOT / 'tools/v90_hud_chars.inc'

ROW = 64         # passo da linha de rotulos (lsl.l #6 em gh_v87_blab)
LN8 = 8          # celula da V90 entregue (6F04A141)
LN9 = 9          # celula larga economica (+6 registros no bloco)
LN10 = 10        # celula larga cheia (teto geometrico: 10 glifos de 8 px)
NFAM = 0xfe      # numero direto no ator
NVAZIO = 0xff    # slot sem uso

NOME = {0: 'RYU', 1: 'EHONDA', 2: 'BLANKA', 3: 'GUILE', 4: 'KEN', 5: 'CHUNLI',
        6: 'ZANGIEF', 7: 'DHALSIM', 8: 'DICTATOR', 9: 'SAGAT', 10: 'BOXER',
        11: 'CLAW', 12: 'CAMMY', 13: 'THAWK', 14: 'FEILONG', 15: 'DEEJAY'}

# cinco slots de especial por personagem; o sexto he SUPER (gerado).
# (rotulo no video, familia do catalogo)  -- '' + None = slot vazio
PAINEL8 = {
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

# V91: nomes inteiros, tirados do `move_family` do catalogo.  Onde o nome real
# nao cabe em 10 glifos ele e abreviado em limite de silaba (SHINKU HAD,
# CANNON SPK, ...); espaco existe e avanca o cursor sem emitir azulejo.
PAINEL10 = {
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

# V91 (LN=9): mesmo conteudo da tabela de 10, sem espaco -- o espaco gastaria
# um glifo inteiro.  SOMERSAULT/SHOREOKEN... cabem; o que nao cabe e abreviado
# em limite de silaba (SPINPILED, SPIRALARR, TIGERLOWK, DEVILREVS).
PAINEL9 = {
 0: [('HADOKEN', 0x00), ('SHORYUKEN', 0x04), ('TATSUMAKI', 0x02),
     ('REDHADOU', 0x06), ('SHINKHADO', 0x08)],
 1: [('FLYHEADBT', 0x00), ('BUTTDROP', 0x04), ('DBLHEADBT', 0x06),
     ('100HANDS', 0x02), ('OICHTHROW', 0x08)],
 2: [('ROLLING', 0x00), ('VERTROLL', 0x04), ('ELECTRIC', 0x02),
     ('RAINBOW', 0x06), ('SHAVEALL', 0x08)],
 3: [('SONICBOOM', 0x00), ('FLASHKICK', 0x02), ('DBL SOMER', 0x04),
     ('', None), ('', None)],
 4: [('HADOKEN', 0x00), ('SHORYUKEN', 0x04), ('HURRICANE', 0x02),
     ('CRAZYKICK', 0x08), ('', None)],
 5: [('BIRDKICK', 0x00), ('HYAKURETS', 0x02), ('KIKOUKEN', 0x04),
     ('UPKICKS', 0x06), ('SENRETSU', 0x08)],
 6: [('SPINPILED', 0x02), ('BEARGRAB', 0x04), ('LARIAT', 0x00),
     ('FINALATOM', 0x08), ('BANISHFL', 0x0a)],
 7: [('YOGAFIRE', 0x00), ('YOGAFLAME', 0x02), ('YOGATELEP', 0x04),
     ('YOGABLAST', 0x08), ('', None)],
 8: [('PSYCRUSH', 0x00), ('SCISSOR', 0x02), ('HEADSTOMP', 0x04),
     ('DEVILREVS', 0x06), ('KNEEPRESS', 0x08)],
 9: [('TIGERSHOT', 0x00), ('TIGERUPP', 0x02), ('TIGERLOWK', 0x04),
     ('TIGERKNEE', 0x06), ('', None)],
10: [('G.STRAIG', 0x00), ('G.UPPER', 0x02), ('HEADBUTT', 0x06),
     ('STRAIGHT', 0x00), ('UPPERDAS', 0x02)],
11: [('CRYSTAL', 0x00), ('WALLDIVE', 0x02), ('BACKFLIP', 0x04),
     ('FLIPKICK', 0x0c), ('IZUNAROLL', 0x0a)],
12: [('CANNONSPK', 0x00), ('SPIRALARR', 0x02), ('SPINKNUCK', 0x04),
     ('SPINDRIVE', 0x06), ('HOOLIGAN', 0x08)],
13: [('TOMAHAWK', 0x00), ('TYPHOON', 0x04), ('DBLTYPHO', 0x06),
     ('', None), ('', None)],
14: [('REKKA', 0x00), ('FLAMEKICK', 0x02), ('REKKASINK', 0x04),
     ('CHICKWING', 0x06), ('', None)],
15: [('SOBATKICK', 0x00), ('MACHGUN', 0x02), ('AIRSLASH', 0x04),
     ('JACKKNIFE', 0x06), ('SOBATCAR', 0x08)],
}

# AlCUNS/`tools/v90_hud_expect.py` usam LN/PAINEL como a variante do chip
# entregue na V91: celula de 9 glifos.
LN = LN9
PAINEL = PAINEL9

# A ordem das seis fontes so importa para a chave (o empacotamento em dois
# longs); ela vai parada em GH_V87_SNAP e o slot 5 do painel nao-Boxer he
# SUPER, que le a SEXTA fonte -- por isso 0x20a fecha a lista.
CHAVE_GENERICA = [0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x5f]
CHAVE_BOXER = [0x0ce, 0x0d6, 0x10e, 0x12b, 0x124, 0x122]


def linha_txt(cid, ln, tab):
    """a linha de 6*ln caracteres do personagem `cid` (identica ao .inc)."""
    txt = ''.join(((r if f is not None else '') + ' ' * ln)[:ln]
                  for r, f in tab.get(cid, tab[0]))
    return (txt + 'SUPER' + ' ' * (6 * ln - len(txt) - 5))[:6 * ln]


def labels(cid, ln=LN9, tab=None):
    """as 6 strings de `ln` caracteres da linha `cid`."""
    tab = tab or {8: PAINEL8, 9: PAINEL9, 10: PAINEL10}[ln]
    txt = linha_txt(cid, ln, tab)
    return [txt[i * ln:(i + 1) * ln] for i in range(6)]


def fams(cid, tab=None):
    tab = tab or PAINEL9
    out = []
    for _, fam in tab.get(cid, tab[0]):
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
for tab, ln in ((PAINEL8, LN8), (PAINEL9, LN9), (PAINEL10, LN10)):
    for cid in range(16):
        for rot, fam in tab[cid]:
            if fam is None:
                continue
            assert fam in cat[cid], (cid, rot, fam, sorted(cat[cid]))
            assert 1 <= len(rot) <= ln, (cid, rot, len(rot))
            assert rot.replace('.', '').replace(' ', '').isalnum(), (cid, rot)
# as familias das duas tabelas tem de ser as mesmas (so o nome muda)
for cid in range(16):
    assert [f for _, f in PAINEL8[cid]] == [f for _, f in PAINEL9[cid]], cid
    assert [f for _, f in PAINEL8[cid]] == [f for _, f in PAINEL10[cid]], cid

# ------------------------------------------------------------------- gera .inc
L = []
A = L.append
A('/* ========================================================================')
A(' * GERADO POR tools/v90_hud_chars.py -- NAO editar a mao.')
A(' * Painel do HUD por personagem (V90/V91).')
A(' *   gh_v87_off  17 x 16 B : 6 words = fontes da chave; word6 bit1 =')
A(' *                          digrafos assados (Boxer); word7 = 0')
A(' *   gh_v87_lut  17 x 64 B : 6 rotulos; a variante segue GH_V91_LN')
A(' *                          (8 = V90 entregue, 9/10 = nomes inteiros V91)')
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
for n, (ln, tab, guard) in enumerate((
        (LN8, PAINEL8, '.if     GH_V91_LN == 8'),
        (LN9, PAINEL9, '.elseif GH_V91_LN == 9'),
        (LN10, PAINEL10, '.else            '))):
    A('        %-25s/* %d glifos por rotulo%s */'
      % (guard, ln, ' (V90 entregue)' if n == 0 else
         ' (V91 economica)' if n == 1 else ' (V91 cheia, teto geometrico)'))
    A('        .align  2')
    A('gh_v87_lut:')
    for cid in range(17):
        txt = linha_txt(cid, ln, tab)
        assert len(txt) == ln * 6, (cid, len(txt))
        A('        .ascii  "%s"' % txt)
        A('        .byte   ' + ','.join('0' for _ in range(ROW - ln * 6)) +
          '   /* %2d %-8s */' % (cid, NOME.get(cid, 'RESERVA')))
    A('        .endif' if ln == LN10 else '')
    A('')
A('        .align  2')
A('gh_v90_fam:')
for cid in range(17):
    slots = PAINEL10.get(cid, PAINEL10[0])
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
    slots = PAINEL10.get(cid, PAINEL10[0])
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
        t8 = ' | '.join(x.strip() or '--' for x in labels(cid, LN8, PAINEL8))
        t9 = ' | '.join(x.strip() or '--' for x in labels(cid, LN9, PAINEL9))
        t10 = ' | '.join(x.strip() or '--' for x in labels(cid, LN10, PAINEL10))
        print('  id %2d %-8s\n     L8 : %s\n     L9 : %s\n     L10: %s'
              % (cid, NOME[cid], t8, t9, t10))
    print('V90_HUD_CHARS OK')
