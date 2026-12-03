#!/usr/bin/env python3
"""Atualiza tools/build_training_avalaunch_v11_catalog.py para a V18:

  * monta tambem tools/ghost_v18.inc;
  * gate do ghost nos tres gates de manche que a ROM4/Avalaunch ja chamam no
    payload (IN0 em 0x0E9972, IN1 em 0x0E9986) + linha do LOOP no menu + teto de
    8 linhas + aviso GRAVANDO/TOCANDO dentro do HUD;
  * patcheia a ROM4 (sfxjd.04a): as 6 bytes de 0x0E9962 (move.w 0x00804020,%d3)
    viram jmp para gh_v18_gate_in2_v18, o gate que grava/reproduz o HK do P2;
  * passa a escrever o chip 04a novo e a incluir os tres no romset.

Cada ancora precisa existir exatamente uma vez.
"""
from pathlib import Path

P = Path('/home/ubuntu/work/ssf2x_analysis/tools/build_training_avalaunch_v11_catalog.py')
s = P.read_text()

def rep(tag, old, new):
    global s
    n = s.count(old)
    assert n == 1, ('ancora', tag, n)
    s = new

def sub(tag, old, new):
    global s
    n = s.count(old)
    assert n == 1, ('ancora', tag, n)
    s = s.replace(old, new, 1)

# --- include do modulo do ghost na montagem ---------------------------------
sub('gh-path',
    "CAT = ROOT / 'tools/rev_catalog_v11.inc'\n",
    "CAT = ROOT / 'tools/rev_catalog_v11.inc'\nGH = ROOT / 'tools/ghost_v18.inc'\n")
sub('gh-asm',
    "asm.write_text(s + '\\n' + INC.read_text() + '\\n' + CAT.read_text())\n",
    "asm.write_text(s + '\\n' + INC.read_text() + '\\n' + CAT.read_text() + '\\n' + GH.read_text())\n")

# --- constantes do gate de IN2 na ROM4 --------------------------------------
sub('in2-const',
    "HOOK_SITE = 0x782A0\nHOOK_ORIG = bytes.fromhex('70001d400169')\n",
    "HOOK_SITE = 0x782A0\nHOOK_ORIG = bytes.fromhex('70001d400169')\n"
    "# V18: primeira leitura de manche do frame (IN2 -> HK do P2). 6 bytes exatos.\n"
    "IN2_SITE = 0xE9962\nIN2_ORIG = bytes.fromhex('363900804020')\n")

# --- patches de fonte (10..14) ----------------------------------------------
new_patches = '''s = sub_once(s, nav_old, nav_new, 'menu-nowrap')
# 10) V18: gate do ghost na leitura do IN0 (ja passa por rev_p2_input_v13).
s = sub_once(s,
             '        move.w  0x00804000,%d0\\n        jsr     rev_p2_input_v13:l\\n',
             '        move.w  0x00804000,%d0\\n        jsr     rev_p2_input_v13:l\\n'
             '        jsr     gh_v18_gate_in0_v18:l\\n', 'ghost-in0')
# 11) V18: gate do ghost na leitura do IN1 (LK/MK do P2).
s = sub_once(s,
             '.read_core_in1:\\n        move.w  0x00804010,%d0\\n        jmp     0x000e998c\\n',
             '.read_core_in1:\\n        move.w  0x00804010,%d0\\n'
             '        jsr     gh_v18_gate_in1_v18:l\\n        jmp     0x000e998c\\n', 'ghost-in1')
# 12) V18: aba DUMMY passa a ter 8 linhas (LOOP).
s = sub_once(s,
             '        moveq   #6,%d1\\n        cmpi.b  #1,MENU_TAB\\n        beq.s   .row_limit_ready\\n',
             '        moveq   #7,%d1        /*V18: aba DUMMY ganhou a linha LOOP*/\\n'
             '        cmpi.b  #1,MENU_TAB\\n        beq.s   .row_limit_ready\\n', 'menu-8rows')
# 13) V18: linha 6 virou LOOP nos dois modos; a FORCA do sorteio passou para 7.
s = sub_once(s,
             '        cmpi.b  #6,MENU_SEL\\n        beq.w   rev_cycle_fmode_v15\\n',
             '        cmpi.b  #6,MENU_SEL\\n        beq.w   gh_v18_cycle_loop_v18:l\\n'
             '        cmpi.b  #7,MENU_SEL\\n        beq.w   rev_cycle_fmode_v15:l\\n', 'cycle-loop')
# 14) V18: aviso GRAVANDO/TOCANDO desenhado pelo proprio HUD.  Os 81 registros
#     reservados nao comportam as 53 etiquetas + o aviso, entao o banner devolve
#     GH_BANNER=1 (0xFF3005) e o HUD pula as etiquetas enquanto o ghost roda.
s = sub_once(s,
             '        lea     fast_hud_labels_v7,%a0\\n        .rept   FAST_HUD_LABEL_COUNT_V7\\n',
             '        jsr     gh_v18_banner_v18:l\\n'
             '        tst.b   0x00ff3005          /*GH_BANNER*/\\n'
             '        bne.s   .gh_v18_skip_labels\\n'
             '        lea     fast_hud_labels_v7,%a0\\n        .rept   FAST_HUD_LABEL_COUNT_V7\\n',
             'hud-banner')
s = sub_once(s,
             '        .endr\\n        move.w  #0x00e0,%d0\\n        move.w  #0x0040,%d1\\n'
             '        lea     0x00ce(%a2),%a0\\n',
             '        .endr\\n.gh_v18_skip_labels:\\n        move.w  #0x00e0,%d0\\n'
             '        move.w  #0x0040,%d1\\n        lea     0x00ce(%a2),%a0\\n', 'hud-banner-end')
'''
sub('patches', "s = sub_once(s, nav_old, nav_new, 'menu-nowrap')\n", new_patches)

# --- assercoes dos simbolos novos -------------------------------------------
sub('asserts',
    "for name in ('rev_cycle_fmode_v15', 'rev_rng_mod_v14'):\n    assert new.get(name), ('símbolo V14/V15 ausente', name)\n",
    "for name in ('rev_cycle_fmode_v15', 'rev_rng_mod_v14'):\n    assert new.get(name), ('símbolo V14/V15 ausente', name)\n"
    "for name in ('gh_v18_tick_v18', 'gh_v18_gate_in0_v18', 'gh_v18_gate_in1_v18',\n"
    "             'gh_v18_gate_in2_v18', 'gh_v18_cycle_loop_v18', 'gh_v18_banner_v18',\n"
    "             'gh_v18_label_loop_v18', 'gh_v18_value_loop_v18'):\n"
    "    assert new.get(name), ('símbolo V18 ausente', name)\n")

# --- chip ROM4 ---------------------------------------------------------------
rom4 = '''chip10 = D / 'ssf2xjdi_training.10'
chip10.write_bytes(word_swap(bytes(win)))
# V18: ROM4 ganha UM jmp de 6 bytes no handler de input (leitura do IN2), o unico
# gate que faltava para gravar/reproduzir o HK do P2. Endereco do alvo vem do
# link, como no hook da ROM3.
in2_addr = new['gh_v18_gate_in2_v18']
assert 0x380000 <= in2_addr < 0x400000, ('gate IN2 fora da ROM10', hex(in2_addr))
with zipfile.ZipFile(BASE_ROMSET) as src:
    lin4 = word_swap(src.read('sfxjd.04a'))
off4 = IN2_SITE - 0x80000
assert bytes(lin4[off4:off4 + 6]) == IN2_ORIG, ('sitio ROM4 inesperado', bytes(lin4[off4:off4 + 6]).hex())
image4 = bytearray(lin4)
image4[off4:off4 + 6] = bytes.fromhex('4ef9') + in2_addr.to_bytes(4, 'big')
chip4 = D / 'sfxjd.04a'
chip4.write_bytes(word_swap(bytes(image4[0:CHIP_WINDOW])))
'''
sub('chip4',
    "chip10 = D / 'ssf2xjdi_training.10'\nchip10.write_bytes(word_swap(bytes(win)))\n",
    rom4)
sub('romset4',
    "        elif item.filename == 'ssf2xjdi_training.10':\n            data = chip10.read_bytes()\n"
    "            replaced['ssf2xjdi_training.10'] = True\n",
    "        elif item.filename == 'ssf2xjdi_training.10':\n            data = chip10.read_bytes()\n"
    "            replaced['ssf2xjdi_training.10'] = True\n"
    "        elif item.filename == 'sfxjd.04a':\n            data = chip4.read_bytes()\n"
    "            replaced['sfxjd.04a'] = True\n")
sub('romset-assert', "    assert len(replaced) == 2, ('romset base sem os chips esperados', replaced)\n",
    "    assert len(replaced) == 3, ('romset base sem os chips esperados', replaced)\n")

# o bloco que provava que a ROM4 NAO mudou passa a provar que ela mudou do jeito certo
old_block_start = s.index('# chip 04a permanece idêntico ao conjunto de origem')
old_block_end = s.index("manifest = {")
s = s[:old_block_start] + (
    "# ROM4: exatamente 6 bytes diferentes do conjunto de origem\n"
    "with zipfile.ZipFile(BASE_ROMSET) as src:\n"
    "    base4 = word_swap(src.read('sfxjd.04a'))\n"
    "new4 = word_swap(chip4.read_bytes())\n"
    "diff4 = [i for i in range(0, len(base4), 2) if base4[i:i + 2] != new4[i:i + 2]]\n"
    "assert len(diff4) == 6, ('ROM4 mudou alem do gate IN2', len(diff4))\n"
    "assert [off4 + k for k in range(0, 6, 2)] == diff4, ('ROM4 mudou no lugar errado', diff4)\n"
    "crc4 = zlib.crc32(chip4.read_bytes())\n"
) + s[old_block_end:]

P.write_text(s)
print('builder atualizado para a V18')
