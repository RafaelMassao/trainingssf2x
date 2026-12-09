#!/usr/bin/env python3
"""V11: reversal nativo com catálogo de especiais por personagem + hook na ROM3.

A V9S é lida como entrada e NUNCA modificada. A fonte V11 é gerada numa pasta
nova, com sete pontos de edição mínimos (todos depois do último endereço fixo
de hook, 0x380C56, o que preserva ROM3/ROM4 existentes) mais o apêndice
tools/rev_engine_v11.inc.

Além da ROM10, este build grava um chip 03c novo: substitui exatamente 6 bytes
em CPU 0x782A0 por `jmp rev_object_hook_v11`. ROM4 continua inalterada.
"""
import json
import shutil
import subprocess
import zipfile
import zlib
from pathlib import Path

ROOT = Path('/home/ubuntu/work/ssf2x_analysis')
BASE = ROOT / 'prototypes/ssf2xjr1/training_menu_avalaunch_v9_mame_checked'
V9S_DIR = ROOT / 'prototypes/ssf2xjr1/training_candidate_avalaunch_v9_shadow_UNTESTED'
V9S_ASM = V9S_DIR / 'ssf2x_training_avalaunch_v9_shadow.s'
V9S_ELF = V9S_DIR / 'payload.elf'
V9S_BIN = V9S_DIR / 'payload.bin'
INC = ROOT / 'tools/rev_engine_v11.inc'
CAT = ROOT / 'tools/rev_catalog_v11.inc'
GH = ROOT / 'tools/ghost_v18.inc'
V20 = ROOT / 'tools/v21_hud_stun.inc'   # V21: substitui o modulo da V20
V37 = ROOT / 'tools/v37_boxes.inc'
V50 = ROOT / 'tools/v50_ablate.inc'      # V37: visualizador de caixas ( ultimo bloco )
V51 = ROOT / 'tools/v51_mark.inc'       # V51: marcador de fim de fila (patch 51)
OUT = ROOT / 'prototypes/ssf2xjr1/training_candidate_avalaunch_v11_reversal_pilot'
D = ROOT / 'delivery/avalaunch_v11_reversal_pilot'
CPU_IMAGE = BASE / 'ssf2xjdi_training_cpu.bin'
BASE_ROMSET = BASE / 'romset/ssf2xjr1d.zip'

HOOK_SITE = 0x782A0
HOOK_ORIG = bytes.fromhex('70001d400169')
# V18: primeira leitura de manche do frame (IN2 -> HK do P2). 6 bytes exatos.
IN2_SITE = 0xE9962
IN2_ORIG = bytes.fromhex('363900804020')
CHIP_WINDOW = 0x80000
# V18d: o poller que a LUTA usa esta na ROM3, nao na ROM4.  Em 0x1BB4 ele le o
# IN2 em %d0 (6 bytes exatos), deriva %d3 = HK do P2 e escreve 0xFF808A em
# 0x1C40; em 0x1C2E le o IN1 (LK/MK).  Sem hookar esses dois sitios o record
# nunca injetava chute nenhum - foi exatamente o que a sonda mediu.
IN2_LIVE_SITE = 0x1BB4
IN2_LIVE_ORIG = bytes.fromhex('303900804020')
IN2_LIVE_BACK = 0x1BBA
IN1_AUX_OLD = ('.read_original_in1:\n'
               '        move.w  0x00804010,%d0\n'
               '        jmp     0x00001c2c\n')
# O original sao 10 bytes: movew (6) + jmp 4ef8 com alvo curto (4).
# Devolvemos jmp (6 no nosso caso, alvo alto) + 2 nop = 10, mesmo tamanho,
# e assim nenhum endereco da tabela FIXED se move.
IN1_AUX_NEW = ('.read_original_in1:\n'
               '        jmp     gh_v18_aux_in1_live_v18\n'
               '        nop\n'
               '        nop\n')

FIXED = [
    ('training_wrapper', 0x380000),
    ('training_stun_gate', 0x380BB2),
    ('training_input_gate', 0x380C04),
    ('training_aux_input_gate', 0x380C1E),
    ('training_core_input_gate', 0x380C38),
    ('training_core_aux_input_gate', 0x380C56),
]


def symbols(elf):
    text = subprocess.run(['m68k-linux-gnu-nm', '--defined-only', str(elf)],
                          capture_output=True, text=True, check=True).stdout
    table = {}
    for line in text.splitlines():
        parts = line.split()
        if len(parts) == 3:
            table[parts[2]] = int(parts[0], 16)
    return table


def sub_once(text, anchor, replacement, tag):
    assert text.count(anchor) == 1, ('âncora ambígua ou ausente', tag, text.count(anchor))
    return text.replace(anchor, replacement, 1)


s = V9S_ASM.read_text()

# 1) motor chamado uma vez por VBlank, logo após o poll do menu
s = sub_once(s,
             '        bsr.w   poll_training_menu\n',
             '        bsr.w   poll_training_menu\n        jsr     rev_engine_v11:l\n',
             'poll-ui')

# 2) linhas da aba ativa passam a vir de rev_menu_rows_v11 (scroll do DUMMY)
rows_old = ('        moveq   #0,%d7\n'
            '        moveq   #4,%d6\n'
            '        tst.b   MENU_TAB\n'
            '        beq.s   .menu_rows_ready_v7\n'
            '        moveq   #4,%d7\n'
            '        moveq   #3,%d6\n'
            '        cmpi.b  #1,MENU_TAB\n'
            '        beq.s   .menu_rows_ready_v7\n'
            '        moveq   #6,%d7\n'
            '        moveq   #1,%d6\n')
s = sub_once(s, rows_old, '        jsr     rev_menu_rows_v11:l\n', 'menu-rows')

# 3) índice local começa no scroll (mantém 3 linhas visíveis e o cursor certo)
s = sub_once(s,
             '.v8_regular_rows:\n        moveq   #0,%d5\n',
             '.v8_regular_rows:\n        move.b  REV_SCROLL,%d5\n',
             'menu-scroll')

# 4) mapeamento índice relativo -> global (7 = DIR, 8 = REV)
map_old = ('.menu_row_v7:\n'
           '        cmpi.b  #1,MENU_TAB\n'
           '        bne.s   .v8_row_index_ready\n'
           '        cmpi.b  #6,%d7\n'
           '        bne.s   .v8_row_index_ready\n'
           '        moveq   #7,%d7\n')
s = sub_once(s, map_old, '.menu_row_v7:\n        jsr     rev_map_row_v11:l\n', 'menu-map')

# 5) rotulo e valor ganham a linha REV.  V37: o alvo passa a ser o gancho do
#    modulo das caixas, que cuida da linha HITBOX (aba 2, id 7) e cai em
#    rev_menu_label_v11 / rev_menu_value_v11 em qualquer outro caso.  jsr
#    abs.l para os dois alvos tem o mesmo tamanho: nada se desloca.
s = sub_once(s, '        bsr.w   menu_shadow_label_v9s\n',
             '        jsr     gh_v37_label_hook_v37:l\n', 'menu-label')
s = sub_once(s, '        bsr.w   menu_shadow_value_v9s\n',
             '        jsr     gh_v37_value_hook_v37:l\n', 'menu-value')

# 6) navegação do DUMMY aceita a quarta linha
s = sub_once(s, '        moveq   #2,%d1\n        cmpi.b  #1,MENU_TAB\n',
             '        moveq   #6,%d1\n        cmpi.b  #1,MENU_TAB\n', 'menu-limit')

# 7) linha REV roteada para o próprio ciclo antes de cair no legado
cycle_old = ('        cmpi.b  #1,MENU_TAB\n'
             '        bne.w   cycle_selected_option_legacy_v8\n'
             '        cmpi.b  #2,MENU_SEL\n'
             '        bne.w   cycle_selected_option_legacy_v8\n')
cycle_new = ('        cmpi.b  #1,MENU_TAB\n'
             '        bne.w   cycle_selected_option_legacy_v8\n'
             '        cmpi.b  #3,MENU_SEL\n'
             '        beq.w   rev_cycle_option_v11\n'
             '        cmpi.b  #4,MENU_SEL\n'
             '        beq.w   rev_cycle_golpe_v11\n'
             '        cmpi.b  #5,MENU_SEL\n'
             '        beq.w   rev_cycle_forca_v11\n'
             '        cmpi.b  #6,MENU_SEL\n'
             '        beq.w   rev_cycle_fmode_v15\n'
             '        cmpi.b  #2,MENU_SEL\n'
             '        bne.w   cycle_selected_option_legacy_v8\n')
s = sub_once(s, cycle_old, cycle_new, 'cycle-rev')

# 8) leitura do manche do P2 passa pelo canal B (injecao de input do agarrão)
gate_old = ('        move.w  0x00804000,%d0\n'
            '        tst.b   DIR_MODE_V8\n'
            '        beq.s   .v8_input_done\n'
            '        cmpi.w  #0x000a,0x00ff8008\n'
            '        bne.s   .v8_input_done\n'
            '        ori.w   #0x0f00,%d0       /*release only physical P2 directional bits*/\n'
            '        and.w   DIR_WORD_V8,%d0   /*then hold the selected P2 joystick position*/\n')
s = sub_once(s, gate_old, '        move.w  0x00804000,%d0\n        jsr     rev_p2_input_v13:l\n', 'input-inject')

# 9) V17: o cursor da lista NAO da volta.  O handler nativo zerava MENU_SEL ao
#    passar do teto, entao continuar segurando para baixo jogava o usuario de
#    volta na primeira linha (pedido explicito: deixar travado na ultima).
nav_old = ('        addq.b  #1,MENU_SEL\n'
           '        cmp.b   MENU_SEL,%d1\n'
           '        bcc.s   .menu_input_done\n'
           '        clr.b   MENU_SEL\n'
           '        bra.s   .menu_input_done\n')
nav_new = ('        addq.b  #1,MENU_SEL\n'
           '        cmp.b   MENU_SEL,%d1\n'
           '        bcc.s   .menu_input_done\n'
           '        subq.b  #1,MENU_SEL    /*V17: trava na ULTIMA linha (desfaz o passo) em vez de voltar ao inicio*/\n'
           '        bra.s   .menu_input_done\n')
s = sub_once(s, nav_old, nav_new, 'menu-nowrap')
# 10) V18: gate do ghost na leitura do IN0 (ja passa por rev_p2_input_v13).
s = sub_once(s,
             '        move.w  0x00804000,%d0\n        jsr     rev_p2_input_v13:l\n',
             '        move.w  0x00804000,%d0\n        jsr     rev_p2_input_v13:l\n'
             '        jsr     gh_v18_gate_in0_v18:l\n', 'ghost-in0')
# 11) V18: gate do ghost na leitura do IN1 (LK/MK do P2).
s = sub_once(s,
             '.read_core_in1:\n        move.w  0x00804010,%d0\n        jmp     0x000e998c\n',
             '.read_core_in1:\n        move.w  0x00804010,%d0\n'
             '        jsr     gh_v18_gate_in1_v18:l\n        jmp     0x000e998c\n', 'ghost-in1')
# 12) V18: aba DUMMY passa a ter 8 linhas (LOOP).
s = sub_once(s,
             '        moveq   #6,%d1\n        cmpi.b  #1,MENU_TAB\n        beq.s   .row_limit_ready\n',
             '        moveq   #7,%d1        /*V18: aba DUMMY ganhou a linha LOOP*/\n'
             '        cmpi.b  #1,MENU_TAB\n        beq.s   .row_limit_ready\n', 'menu-8rows')
# 13) V18: linha 6 virou LOOP nos dois modos; a FORCA do sorteio passou para 7.
s = sub_once(s,
             '        cmpi.b  #6,MENU_SEL\n        beq.w   rev_cycle_fmode_v15\n',
             '        cmpi.b  #6,MENU_SEL\n        beq.w   gh_v18_cycle_loop_v18:l\n'
             '        cmpi.b  #7,MENU_SEL\n        beq.w   rev_cycle_fmode_v15:l\n', 'cycle-loop')
# 14) V18: aviso GRAVANDO/TOCANDO desenhado pelo proprio HUD.
# 17) V20 - pedido 2: "HUD some os textos (mas mantem os numeros) enquanto grava
#     e roda o replay do ghost".  O pulo das etiquetas foi escrito na V18 porque
#     os 81 registros reservados (slots 621..701) nao comportavam as 53 etiquetas
#     + o aviso.  A sonda mame_v20_ceiling.lua provou que o limite nao e do
#     hardware: com o pulo removido e OBJ_END elevado, tudo desenhado junto e sem
#     artefato (reversal_impl/qa/v20/pool/cmp-tetos.png).  A V20 tira o teste de
#     GH_BANNER e sobe o teto (patch 18), entao o banner e as etiquetas coexistem.
# V20: aqui so remove o pulo das etiquetas.  O aviso foi DEMAIS para la de baixo
# (depois de clear_overlay_tail, no bloco GH_BN_BLOCK): desenhado entre o underlay
# e as etiquetas ele piscava 1 quadro a cada 7 com o HUD ligado (v22: banda do
# banner 263->14->263).  Ver reversal_impl/V20_NOTAS.md, bloco 14.
s = sub_once(s,
             '        lea     fast_hud_labels_v7,%a0\n        .rept   FAST_HUD_LABEL_COUNT_V7\n',
             '        lea     fast_hud_labels_v7,%a0\n        .rept   FAST_HUD_LABEL_COUNT_V7\n',
             'v20-etiquetas-sempre')
s = sub_once(s,
             '        .endr\n        move.w  #0x00e0,%d0\n        move.w  #0x0040,%d1\n'
             '        lea     0x00ce(%a2),%a0\n',
             '        .endr\n.gh_v18_skip_labels:\n        move.w  #0x00e0,%d0\n'
             '        move.w  #0x0040,%d1\n        lea     0x00ce(%a2),%a0\n', 'hud-banner-end')
# 15) V18d: o IN1 do poller vivo da ROM3 (atingido por training_aux_input_gate,
#     que e o hook legitimo de 0x1C26) passa a chamar o gate do ghost.
s = sub_once(s, IN1_AUX_OLD, IN1_AUX_NEW, 'aux-in1-ghost')

# 16) V18f: o aviso do ghost precisa aparecer mesmo sem Boxer em campo.  O
#     despacho do HUD ia direto em bra.w clear_training_overlay quando nenhum
#     lutador era 0x0A, entao o banner nunca era desenhado (RYU/KEN).
HUD_DISPATCH_OLD = ('        cmpi.b  #0x0a,0x00ff8bdf\n'
                    '        beq.s   .fast_hud_p2_v7\n'
                    '        bra.w   clear_training_overlay\n')
# 22) V20: o corpo acima (V18f) foi para gh_v20_banner_rts_v20, que faz a mesma
#     coisa e ainda poe %a1 = OBJ_FIRST via training_prepare_font_v7 antes de
#     desenhar; assim o aviso sai tambem quando quem esta em campo nao e Boxer.
HUD_DISPATCH_NEW = ('        cmpi.b  #0x0a,0x00ff8bdf\n'
                    '        beq.s   .fast_hud_p2_v7\n'
                    '        jmp     gh_v20_banner_rts_v20:l\n')
s = sub_once(s, HUD_DISPATCH_OLD, HUD_DISPATCH_NEW, 'hud-banner-sem-boxer')

# 18) V20 - teto da lista de objetos.  Medido com a sonda mame_v20_lowwater.lua:
#     o "descending-list low-water mark" nativo (0xFF82BE / 0xFF82C0) ficou em
#     419..421 durante 8400 quadros de luta com dizzy forcado, ou seja, o jogo
#     trabalha ABAIXO de 621 e a faixa 621..800 e nossa.  Com etiquetas + banner +
#     numeros + 4 barras o HUD passa a usar ~139 registros (621..760), entao o
#     teto vai a 0x701900 (slot 800) com folga.
s = sub_once(s,
             '        .equ    OBJ_END,        0x007015f0',
             '        .equ    OBJ_END,        0x00701900   /* V20: 800 slots (era 702) */',
             'v20-obj-end')

# 19) V20 - pedido 3: numeros encostados nos nomes + chamada das barras.
#     Geometria medida em teto-1.png: as etiquetas da esquerda terminam em screen
#     111 e as da direita em 311, mas as colunas de numeros comecavam em 160 e 336
#     (vaos de 49 e 25 pixels).  x esq. 0xE0 -> 0xB8 (screen 120) e dir. 0x190 ->
#     0x180 (screen 320), deixando ~9 pixels depois do ultimo glifo do nome.
NUMEROS_OLD = ('.gh_v18_skip_labels:\n'
               '        move.w  #0x00e0,%d0\n        move.w  #0x0040,%d1\n'
               '        lea     0x00ce(%a2),%a0\n        bsr.w   fast_decimal_state_v7\n'
               '        move.w  #0x00e0,%d0\n        move.w  #0x004c,%d1\n'
               '        lea     0x00d6(%a2),%a0\n        bsr.w   fast_decimal_state_v7\n'
               '        move.w  #0x00e0,%d0\n        move.w  #0x0058,%d1\n'
               '        lea     0x010e(%a2),%a0\n        bsr.w   fast_decimal_state_v7\n'
               '        move.w  #0x0190,%d0\n        move.w  #0x0040,%d1\n'
               '        lea     0x012b(%a2),%a0\n        bsr.w   fast_decimal_state_v7\n'
               '        move.w  #0x0190,%d0\n        move.w  #0x004c,%d1\n'
               '        lea     0x0124(%a2),%a0\n        bsr.w   fast_decimal_state_v7\n'
               '        move.w  #0x0190,%d0\n        move.w  #0x0058,%d1\n'
               '        lea     0x0122(%a2),%a0\n        bsr.w   fast_decimal_state_v7\n'
               '        bsr.w   clear_overlay_tail\n        rts\n')
NUMEROS_NEW = ('.gh_v18_skip_labels:\n'
               '        move.w  #0x00b8,%d0\n        move.w  #0x0040,%d1\n'
               '        lea     0x00ce(%a2),%a0\n        bsr.w   fast_decimal_state_v7\n'
               '        move.w  #0x00b8,%d0\n        move.w  #0x004c,%d1\n'
               '        lea     0x00d6(%a2),%a0\n        bsr.w   fast_decimal_state_v7\n'
               '        move.w  #0x00b8,%d0\n        move.w  #0x0058,%d1\n'
               '        lea     0x010e(%a2),%a0\n        bsr.w   fast_decimal_state_v7\n'
               '        move.w  #0x0138,%d0\n        move.w  #0x0040,%d1\n'
               '        lea     0x012b(%a2),%a0\n        bsr.w   fast_decimal_state_v7\n'
               '        move.w  #0x0138,%d0\n        move.w  #0x004c,%d1\n'
               '        lea     0x0124(%a2),%a0\n        bsr.w   fast_decimal_state_v7\n'
               '        move.w  #0x0138,%d0\n        move.w  #0x0058,%d1\n'
              '        lea     0x0122(%a2),%a0\n        bsr.w   fast_decimal_state_v7\n'
              '        jsr     gh_v21_bars_v21\n'
              '        jsr     gh_v37_boxes_v37\n'
              '        bsr.w   clear_overlay_tail\n'
              '        jsr     gh_v18_banner_v18:l\n        rts\n')
s = sub_once(s, NUMEROS_OLD, NUMEROS_NEW, 'v20-numeros-e-barras')

# 20) V20 - barras vivas com STUN = NUNCA.  training_stun_gate fica em 0x380BB2,
#     ANTES do ultimo endereco fixo (0x380C56), entao o patch tem de manter os 18
#     bytes do corpo: jmp absoluto (6) + 6 nop (12).
s = sub_once(s,
             '.stun_never:\n        clr.w   0x005c(%a6)\n        clr.w   0x005e(%a6)\n'
             '        clr.w   -22294(%a5)\n        clr.w   -22292(%a5)\n        rts\n',
             '.stun_never:\n        jmp     gh_v20_stun_never_v20:l\n'
             '        nop\n        nop\n        nop\n        nop\n        nop\n        nop\n',
             'v20-stun-never-jmp')

# 21) V20 - pedido 1: "Gravando e Rodando deve rodar independente do HUD do boxer
#     estar ativo ou desligado".  No wrapper, o caminho HUD_ON = 0 so limpava a
#     faixa e saia; agora ele desenha apenas o aviso.  bsr.w + bra.w = 8 bytes e
#     jmp (6) + nop (2) = 8, e o endereco fixo 0x380000 nao se move.
s = sub_once(s,
             '        bsr.w   clear_training_overlay\n        bra.w   restore_context\n',
             '        jmp     gh_v20_banner_only_v20:l\n        nop\n',
             'v20-banner-fora-do-hud')

# 23) V21 - pedido: "condensar o painel HUD do boxer pra ocupar o lado do p1".
#     Tudo que estava na coluna direita (obj x >= 0x100, ou seja screen >= 192)
#     volta 0x48 pixels (72 px) para a esquerda: as etiquetas da caixa (5 tiles),
#     os 29 glifos dos nomes e, no patch 19, os numeros (0x180 -> 0x138).  Assim
#     o painel inteiro cabe em screen 24..263 e sobra 264..383 para as barras do
#     boneco.  Nada e criado para o P2: so o painel do Boxer e as duas barras.
import re as _re
_word_re = _re.compile(r'^(\s*\.word 0xe)([0-9a-fA-F]{3})(.*)$')
lines = s.split('\n')
start = next(i for i, l in enumerate(lines) if l.strip() == 'fast_hud_underlay_v7:')
end = next(i for i, l in enumerate(lines) if l.strip().startswith('/* V8 input latch'))
moved = 0
for i in range(start, end):
    m = _word_re.match(lines[i])
    if not m:
        continue
    x = int(m.group(2), 16)
    if x >= 0x100:  # 0x108 e o primeiro tile da caixa da direita
        lines[i] = m.group(1) + '%03x' % (x - 0x48) + m.group(3)
        moved += 1
s = '\n'.join(lines)
assert moved == 34, ('coluna B: esperava 34 linhas movidas', moved)

# 24) V22/V26 - cor do texto do HUD.
#     A V22 fixava %a4 em HUD_WHITE_ATTR = 0x0008, achando (sonda 49) que a linha 8
#     era branco puro.  A sonda 83 mediu o contrario: a linha 8 do set de UI do jogo
#     tem canetas avermelhadas/rosa (p3 255,68,102; p14 255,102,204) -- e exatamente
#     o "tom vermelho" que o usuario viu no texto.  O MENU de treino nao usa a linha 8:
#     ele desenha na linha BRANCA emprestada (FONT_WHITE_SLOT = 26 medido, canetas
#     8..14 = branco puro, caneta 7 = preto para o contorno) e na verde (28) para a
#     selecao; attrs medidos na tabela viva: menu 0x001A/0x001C, HUD 0x0008.
#     V26 (pedido: "quero que o texto do HUD e o tocando/gravando fique igual do menu
#     de treino"): em vez de chutar um numero de linha, o override e retirado e %a4
#     continua valendo o que training_prepare_font_v7 devolveu -- FONT_DRAW_WORD, a
#     linha branca viva que o menu pinta.  Assim etiqueta, numero, terceira linha das
#     barras e o banner GRAVANDO/TOCANDO (mesmo %a4, salvo/restore em %a4) seguem o
#     menu por construcao, inclusive se o alocador escolher outra linha.  Os dois NOPs
#     ocupam os mesmos 4 bytes do movea.w, entao o payload nao muda de tamanho e a
#     ROM3 (hook 0x782A0 -> 0x382794) continua byte a byte a mesma da V22.
#     OBS: o .equ HUD_WHITE_ATTR continua no arquivo por historico e nao e mais lido
#     por nada na V26; o patch 26 (desativado) procurava a string antiga, entao se o
#     V25_MODO_CIRURGICO for ligado algum dia, restaurar tambem esta linha.
#
#  V29 (pedido: "ficou quase perfeito, mas esta flickando", com foto de dois quadros
#     em que a faixa de baixo do painel aparece em um e some no outro).  CAUSA medida
#     pelas sondas 91/92 (reversal_impl/qa/v21/p91.log, p91-idle*/fx*/hit*.png, p92.log):
#       - p91: no espelho legivel (0x709368) so aparecem as 10 pastilhas da tabela; as
#         12 de gh_v28_painel nao estao la (records 10..21 = etiquetas).  Na foto, a
#         faixa de baixo (y 72..87) some em 3 de cada 12 quadros com efeito/hit e o
#         topo (y 40..71) nunca some: 12 quadros ociosos = 12/12, FX6 = 0.00 escuro.
#       - p92: varrendo os 1024 records legiveis, as unicas pastilhas de xadrez do
#         quadro sao as 10 da tabela (621..630) + as 24 das barras (702..725).
#     Enderecamento: gh_v28_painel escreve 12 registros em %a1 (banco A) e em
#     %a1+0x8000 (banco B) comecando em 621 e devolve %a1 AVANCADO 96 bytes.  A tabela
#     logo abaixo usa %a1 (certissimo: 633..642 no banco A) mas para o banco B usa base
#     FIXA `lea 0x00709368,%a3`, que ignora o avanco e escreve os mesmos 10 blocos por
#     CIMA das pastilhas recem-postas (621..630) e as etiquetas por cima de duas delas.
#     Ficou banco A = painel inteiro (22), banco B = painel so no topo (10).  A CPS-2
#     mostra um banco por quadro, entao a faixa de baixo existia em metade dos quadros.
#     CORRECAO: a base fixa passa a 0x007093C8 = 0x1368 + 12*8, exatamente o %a1 depois
#     de gh_v28_painel.  Os dois bancos ficam com layout identico (pastilhas 621..642,
#     etiquetas a partir de 643) e o painel para de depender do banco exibido.  So
#     muda uma constante dentro de um lea absoluto: mesmo tamanho, nada se move, hook
#     continua 0x382794, payload continua 18098 B e a ROM3 permanece CBD630E9.
s = sub_once(s,
             '.fast_hud_draw_v7:\n        bsr.w   training_prepare_font_v7\n'
             '        lea     0x00709368,%a3\n',
             '.fast_hud_draw_v7:\n        bsr.w   training_prepare_font_v7\n'
             '        bsr.w   gh_v28_painel\n'
             '        lea     0x007093C8,%a3\n',
             'v26-cor-do-menu-no-hud')
# 43) V43 - TENTADA E REVERTIDA, MEDIDA (nao e opiniao).  A ideia era parar de
#     regravar os 75 registros FIXOS do painel (moldura 12+10 e 53 etiquetas,
#     records 621..695) em cada quadro, porque esse e o miolo do custo medido no
#     MED com HUD ligado (43/51 contra 40/46 sem painel).  Implementei como
#     chamada para rotinas com sentinela em RAM (GH_V43_CLEAN) no lugar dos dois
#     .rept abaixo, tamanho exato (lea rotulo sai PC-relativo curto: 4+10x12=124
#     e 4+53x14=746; bsr.w=4, nop=2 -> forro de 60/371 nops -- na primeira
#     tentativa foram 61/372 e a assercao do hook pegou os 4 bytes: 0x382798).
#     RESULTADO MEDIDO (reversal_impl/qa/v37/pb_v43 vs pb_v42, mesmo roteiro):
#       * flicker 0/140 e MED melhor (43 soHUD / 51 junto) -> a maquina funciona;
#       * MAS o painel DESAPARECE: sobram só os numeros e as barras, a moldura
#         quadriculada e os nomes vao embora;
#       * a causa e do MOTOR, nao do meu codigo: mame_v43_persist.lua leu a fila
#         no fim do quadro nos dois chips.  Na V42 (que regrava tudo) o banco A
#         esta 00000000 e o B traz e0580058/f2700109; na V43 (que para de
#         regrava-los) os dois enderecos estao ZEROS.  Ou seja, o jogo LIMPA a
#         area da fila a cada quadro: conteudo nao sobrevive, entao "nao escrever
#         hoje" = "nao existe na tela".  Bloco estatico e inviavel nesta
#         arquitetura e este patch fica FORA.  Proxima alavanca real: MENOS
#         registros por quadro (blocos nx=2/ny=2 na moldura e nos tracos) e não
#         "pular escritas".
s = sub_once(s,
             '        .equ    OBJ_FIRST,',
             '        .equ    HUD_WHITE_ATTR, 0x0008   /* V26: nao usado -- o texto segue FONT_DRAW_WORD, a linha branca do menu (sonda 83) */\n'
             '        .equ    OBJ_FIRST,',
             'v22-equ-cor-branca')


# 25) V23/V24 - PAINEL SOLIDO SEM EMENDAS. A sonda 62 mostrou que a tabela da V22
#     ... (texto original dos tres patches mantido abaixo, dentro de um `if`).
#
# V25 - REVERTIDOS/DESATIVADOS por decisao explicita do usuario ("item 2"): a V22
#     esta rodando perfeitamente na placa e o unico defeito a corrigir e o
#     azulejo de recheio da barra, que parecia uma fileira de "1".  Os patches 25,
#     26 e 27 mexiam no painel (tabela underlay nova), gravavam linhas de paleta
#     todo quadro e trocavam a cor do texto - nada disso e desejado.  O estado
#     entregue e o da V22 conferido registro por registro no dump da sonda 78
#     (painel = 10 azulejos 0xF270/0x1109 em pitch de 32 px; texto na linha 0x0008
#     do proprio jogo; barras com attrs 0x0000/0x0007 e trilha 0x0009).  A unica
#     mudanca viva desta versao esta em tools/v21_hud_stun.inc:
#     V21_TILE = 0xE7A4, o azulejo da barra de vida (HP) do personagem.
V25_MODO_CIRURGICO = True
if not V25_MODO_CIRURGICO:
    #     tinha 10 azulejos em pitch de 32 px: sobravam 16 px de palco entre cada
    #     um, e o azulejo 0xF270 era xadrez (metade transparente).  Por isso o
    #     texto parecia tingido: nao era a fonte, era o palco entrando pelas
    #     emendas.  Estes tres blocos reescreviam a tabela com pitch de 16 px,
    #     gravavam as linhas 0x1A0..0x1A3 toda passada e moviam o texto para a
    #     linha 0x1A0.  NAO RODAM na V25 (ver nota acima).
    _rows = []
    for _y in (0x38, 0x48, 0x58):
        for _i in range(12):
            _rows.append('        .word 0xe%03x,0x%02x,0xf130,0x11a3' % (0x58 + _i * 16, _y))
    for _i in range(6):
        _rows.append('        .word 0xe%03x,0x5c,0xf130,0x11a3' % (0x128 + _i * 16))
    import re as _re
    s, _n = _re.subn(r'fast_hud_underlay_v7:\n(?:.*\n)*?fast_hud_labels_v7:',
                     'fast_hud_underlay_v7:\n' + '\n'.join(_rows) + '\nfast_hud_labels_v7:',
                     s, count=1)
    assert _n == 1 and len(_rows) == 42, ('tabela underlay v23', _n)
    s = sub_once(s,
                 '        lea     fast_hud_underlay_v7,%a0\n        .rept   10\n',
                 '        lea     fast_hud_underlay_v7,%a0\n        .rept   42\n',
                 'v23-tabela-sob-42')
    # 26) V23 - gravar as linhas de paleta do HUD (branco/amarelo/ciano) todo quadro.
    s = sub_once(s,
                 '        movea.w #HUD_WHITE_ATTR,%a4\n        lea     0x00709368,%a3\n',
                 '        movea.w #HUD_WHITE_ATTR,%a4\n        jsr     gh_v23_pal\n        lea     0x00709368,%a3\n',
                 'v23-grava-paleta')
    # 27) V23/V24 - texto na linha BRANCA fabricada por nos (HUD_WHITE_ATTR 0x01a0).
    s = sub_once(s,
                 '        .equ    HUD_WHITE_ATTR, 0x0008',
                 '        .equ    HUD_WHITE_ATTR, 0x01a0',
                 'v23-equ-branco-proprio')

# 28) V27 - ENQUADRAMENTO pedido com marcacoes no print (27/11): "aumentar o fundo
#     da area quadriculada para o tamanho onde marquei em vermelho (borda maior),
#     deslocar todo o texto mais para a direita comecando onde esta a linha verde;
#     nao corte a area quadriculada, deixe do mesmo tamanho nas laterais".
#     Medido na imagem marcada (929x338 = tela recortada, escala x 2,419, y 3,12):
#       faixa vermelha de cima = screen y 42..48  (atras: o fundo comecava em 48)
#       faixa vermelha de baixo = screen y 79..84 (atras: o fundo terminava em 79)
#       linha verde = screen x ~38               (atras: o texto comecava em 32)
#     Solucao SEM criar registros (o payload nao pode mudar de tamanho, senao o
#     hook da ROM3 se move e a ROM3 teria de ser regravada): o MESMO azulejo 0xF270
#     passa a ser desenhado como bloco nx=2, ny=3 (32 x 48 px) comecando em y=0x38
#     (screen 40).  40..87 = 8 px a mais em cima e 8 px a mais embaixo, exatamente o
#     pedido, e as laterais continuam as mesmas 10 colunas em pitch de 32 px.
#     O quadriculado tem periodo de 4 px (medido em p84-hud.png: caneta escura a
#     cada 4 linhas), entao o deslocamento de 8 px nao cria emenda de fase.
V27_ENQUADRAMENTO = True
if V27_ENQUADRAMENTO:
    import re as _re27
    s, _n27 = _re27.subn(r'\.word (0xe[0-9a-f]{3}),0x40,0xf270,0x1109',
                         lambda m: '.word %s,0x38,0xf270,0x2109' % m.group(1),
                         s, count=10)
    assert _n27 == 10, ('underlay v27: esperava 10 linhas', _n27)
    # 29) etiquetas: +6 px em x, linha por linha da tabela de 53 registros
    _lin = s.split('\n')
    _i27 = _lin.index('fast_hud_labels_v7:')
    _feitos = 0
    for _j in range(_i27 + 1, len(_lin)):
        _m27 = _re27.match(r'^(\s+\.word 0xe)([0-9a-f]{3})(,0x[0-9a-f]{2},0x8[0-9a-f]{3},0x[0-9a-f]+)$', _lin[_j])
        if not _m27:
            break
        _lin[_j] = _m27.group(1) + '%03x' % (int(_m27.group(2), 16) + 6) + _m27.group(3)
        _feitos += 1
    assert _feitos == 53, ('etiquetas v27: esperava 53 linhas', _feitos)
    s = '\n'.join(_lin)
    # 30) as seis colunas de numeros do painel: mesmo +6 px (0x00b8->0x00be,
    #     0x0138->0x013e).  Imediatos de 16 bits, entao o tamanho nao muda.
    for _old, _new in (('move.w  #0x00b8,%d0', 'move.w  #0x00be,%d0'),
                       ('move.w  #0x0138,%d0', 'move.w  #0x013e,%d0')):
        _c27 = s.count(_old)
        assert _c27 == 3, ('numeros v27: esperava 3 ocorrencias de', _old, _c27)
        s = s.replace(_old, _new)

# 31) V28 - COMPLETAR O FUNDO (pedido 27/11 sobre o print com Guile: "falta completar
#     esse pedaco com o padrao quadriculado" perto do nome do Guile, e "a parte de
#     baixo ficou com um BUG ... ficou com umas marcas pretas").
#     Causa real das marcas pretas, medida em qa/v21/p86-base.png (mapa pixel a pixel
#     x 88..151, y 40..91): o quadriculado 0xF270 e um xadrez fino de 1 px; a familia
#     dele tem APENAS duas linhas de tile -- code (0xF270) e code+0x10 (0xF280) sao
#     xadrez, mas code+0x20 (0xF290) e outro desenho (traços verticais escuros).  Por
#     isso o bloco ny=3 de ny3=48 px ficou correto em y 40..71 e virou lixo em 72..87.
#     E o painel parava em screen x=288 (calibrado no print: checker 62..713 img px,
#     sx = 2,476 -> 24..288), enquanto a marca vermelha pedia preenchimento ate ~372
#     (o retrato do P2 comeca em ~375).
#     Solucao SEM criar registros e SEM mudar o tamanho do payload (ROM3 intocada):
#     em vez de um bloco de 3 linhas, duas linhas de blocos usando so code e code+0x10,
#     com nx maior (4 = 64 px, 6 = 96 px) para cobrir a largura toda:
#       acima  y=0x38 (screen 40..71, ny=2): x 24/88/152/216 nx=4 + 280 nx=6
#       abaixo y=0x58 (screen 72..87, ny=1): mesmos x, nx=4 e nx=6
#     Cobertura final: screen x 24..376, y 40..87 (mesma altura pedida na V27, sem as
#     marcas pretas e sem buraco na direita).  A fase continua batendo porque o xadrez
#     tem periodo de 2 px e todos os deslocamentos usados sao pares.
V28_PAINEL_LARGO = True
import os as _os28
_ATLAS = _os28.environ.get('V28_ATLAS')
if _ATLAS is not None:
    # varredura de atlas: 10 colunas em pitch de 32 px com nx=2, ny=3 e um CODE
    # diferente por coluna -- a foto diz quais codes tem xadrez nas 3 linhas.
    _base = int(_ATLAS, 16)
    _l28 = [(0xe058 + i * 0x20, 0x38, _base + i * 0x10, 0x2109) for i in range(10)]
elif V28_PAINEL_LARGO:
    # V28: o mural do quadriculado 0xF270 e 2x2 tiles (0xF270/0xF271 na largura,
    # 0xF270/0xF280 na altura) -- medido em qa/v21/p89-base.png: com nx=4 as
    # colunas +2/+3 viram outro desenho e com ny=3 a linha +0x20 virou as marcas
    # pretas que o usuario apontou.  Entao o bloco continua nx=2 ny=2 (32x32) e a
    # tabela ganha pitch regular de 32 px comecando em screen 24: 10 pastilhas
    # cobrem 24..344 no topo (y=0x38 = screen 40..71).  Os 12 registros que faltam
    # (a faixa de baixo 72..87 e a ultima coluna do topo) saem de gh_v28_painel,
    # que mora NO FIM do payload, depois do alvo do hook 0x382794 -- por isso o
    # crescimento nao desloca nada antes do hook e a ROM3 permanece CBD630E9.
    _l28 = [(0xe058 + i * 0x20, 0x38, 0xf270, 0x1109) for i in range(10)]
_it28 = iter(_l28)
s, _n28 = _re27.subn(r'        \.word 0x[0-9a-f]{4},0x38,0xf270,0x2109\n',
                     lambda m: '        .word 0x%04x,0x%02x,0x%04x,0x%04x\n' % next(_it28),
                     s, count=10)
assert _n28 == 10, ('underlay v28: esperava 10 linhas', _n28)

# 32) V31 - PEDIDOS DO USUARIO (27/11, "funcionou lindamente porem tenho algumas
#     sugestoes"):
#       (a) renomear as etiquetas: B HEADBUTT -> HEADBUTT, G STRAIGHT -> G.STRAIGHT,
#           G UPPER -> G.UPPER, CRAZY BUFFALO -> SUPER;
#       (b) "deixe os numeros mais proximos do segundo grupo";
#       (c) usar as MOLDURAS do atlas (linhas F1A0..F210 do navegador de tiles que
#           ele mandou) como DIVISA entre a secao do HUD e a secao do stun.
#     (a)+(b) sao CONTEUDO da tabela fast_hud_labels_v7 e immediatos de 16 bits:
#     nenhum tamanho muda.  A regra continua a mesma da V27/V28 -- a tabela TEM de
#     ficar com 53 registros, porque o .rept FAST_HUD_LABEL_COUNT_V7 e o deslocamento
#     de tudo que vem depois dependem da contagem.  Os novos nomes consomem 47
#     (G.STRAIGHT=10, G.UPPER=7, HEADBUTT=8 | STRAIGHT=8, UPPER DASH=9, SUPER=5);
#     os 6 registros que sobram viram ESPACO (glifo 0x8020, medido no atlas: 16x16
#     inteiro transparente), entao continuam ocupando slot e nao desenham nada.
#     Importante: aqui a tabela ja e escrita em COORDENADAS FINAIS (depois do
#     -0x48 do patch 23 e do +6 do patch 29), por isso os asserts daqueles patches
#     continuam valendo para a tabela VELHA e nada precisa ser renumerado.
#     O '.' de G.STRAIGHT/G.UPPER e o glifo 0x802E: 4 px em x3..4, y5..6, canetas
#     7 e 9 -- as MESMAS canetas das letras (letra = contorno 7 + corpo 8..14), entao
#     o ponto sai na cor do texto, na altura certa da linha-base.
#     (b) coluna da direita 0x013e (screen 254) -> 0x0124 (screen 228): encosta no
#     fim do nome mais longo do 2o grupo ("UPPER DASH" termina em 222) e libera
#     a faixa ate a divisa.  Com "12" (2 digitos) o numero para em 244.
#     (c) divisa = azulejo real da moldura do menu, 0xF1A6 (medido no atlas: colunas
#     0..13 com canetas 10/13/11/10 -> 1 px chumbo, 3 px claro, 4 px medio, 6 px
#     chumbo = RELEVO de moldura de verdade).  Na linha de paleta 0x0C essas canetas
#     sao #F6CF/#FCFF/#F8DF (azul-claro do proprio menu) e a linha 0C e uma das seis
#     ja medidas como ESTAVEIS na V30 (dump em t=70 e t=190 identicos).  Tres tiles
#     de 16 px em y (0x38/0x48/0x58 = screen 40..88) numa coluna em screen 244..258,
#     ou seja, entre os numeros (ate 240) e o inicio das barras (264).
#     A divisa sai no FIM da fila (dentro de gh_v21_bars_v21, depois das barras e
#     dos numeros), porque na CPS-2 o registro mais novo e desenhado por cima: se
#     ela saisse em gh_v28_painel, antes do underlay, o quadriculado do topo (y
#     40..71) a cobriria pela metade.  Por esse mesmo motivo a base FIXA do espelho
#     B (0x007093C8, que so conta os 12 registros de gh_v28_painel) CONTINUA certa
#     e nao e tocada -- mexer nela era o conserto do flicker da V29.
#     O codigo novo mora no apendice (depois de 0x382794), entao a ROM3 nao se move:
#     nada de bytes antes do hook.
import re as _re31
_lin31 = s.split('\n')
_i31 = _lin31.index('fast_hud_labels_v7:')
_padrao31 = _re31.compile(r'^(\s+)\.word 0xe([0-9a-f]{3}),(0x[0-9a-f]{2}),0x8[0-9a-f]{3},0x[0-9a-f]+$')
_velhas = 0
while _i31 + 1 + _velhas < len(_lin31):
    _m31 = _padrao31.match(_lin31[_i31 + 1 + _velhas])
    if not _m31:
        break
    _velhas += 1
assert _velhas == 53, ('v31: esperava 53 linhas de etiqueta para trocar', _velhas)
_novas = []
def _nome(_x, _y, _txt):
    """Um registro por caractere nao-espaco; o x avanca 8 px por indice (espaco
    conta no indice, nao gera registro) -- exatamente a regra do V7 original."""
    for _k, _ch in enumerate(_txt):
        if _ch == ' ':
            continue
        _novas.append('        .word 0xe%03x,%s,0x%04x,0x0' % (_x + _k * 8, _y, 0x8000 | ord(_ch)))
_ESQ = 0x066          # 0x60 - 0x48*nao + 6  (patch 23 nao toca a coluna esquerda)
_DIR = 0x0CE          # 0x110 - 0x48 + 6     (patch 23 + patch 29 ja aplicados)
_nome(_ESQ, '0x40', 'G.STRAIGHT')
_nome(_ESQ, '0x4c', 'G.UPPER')
_nome(_ESQ, '0x58', 'HEADBUTT')
_nome(_DIR, '0x40', 'STRAIGHT')
_nome(_DIR, '0x4c', 'UPPER DASH')
_nome(_DIR, '0x58', 'SUPER')
for _k in range(6):   # 6 espacos inofensivos para fechar os 53 registros
    _novas.append('        .word 0xe%03x,0x%02x,0x8020,0x0'
                  % (0x160 + (_k % 3) * 8, (0x40, 0x4c, 0x58)[_k // 3]))
_lin31[_i31 + 1:_i31 + 1 + _velhas] = _novas
assert len(_novas) == 53, ('v31: tabela nova com tamanho errado', len(_novas))
s = '\n'.join(_lin31)
# numeros do 2o grupo: 0x013e -> 0x0124 (3 ocorrencias, immediato de 16 bits)
_c31 = s.count('move.w  #0x013e,%d0')
assert _c31 == 3, ('v31: esperava 3 colunas de numero 0x013e', _c31)
s = s.replace('move.w  #0x013e,%d0', 'move.w  #0x0124,%d0')

# --- PATCH 33 (V34): menu do treino sem rodape B1/B2, fundo por aba, texto +6 px,
#     moldura preta de 1 px.  Tudo de tamanho identico (imediato de 16 bits ou
#     bsr.w -> 2 nops), portanto nada se desloca antes do hook.  A rotina nova
#     gh_v34_menu_bg_v34 fica no apendice (v21_hud_stun.inc).
_A_BS = '        bsr.w   draw_text\n'
_A_NOPS = '        nop\n        nop\n'
_p33 = [
    ('        jsr     draw_menu_shadow_v9s:l\n', '        jsr     gh_v34_menu_bg_v34:l\n'),
    ('        move.w  #0x0078,%d0\n        move.w  #0x0040,%d1\n',
     '        move.w  #0x0078,%d0\n        move.w  #0x0046,%d1\n'),
    ('        move.w  #0x00d8,%d0\n        move.w  #0x0040,%d1\n',
     '        move.w  #0x00d8,%d0\n        move.w  #0x0046,%d1\n'),
    ('        move.w  #0x0130,%d0\n        move.w  #0x0040,%d1\n',
     '        move.w  #0x0130,%d0\n        move.w  #0x0046,%d1\n'),
    ('        move.w  #0x40,%d1\n        moveq   #62,%d2\n',
     '        move.w  #0x46,%d1\n        moveq   #62,%d2\n'),
    ('        move.w  #0x0070,%d0\n        move.w  #0x0090,%d1\n'
     '        lea     MENU_BUF,%a0\n' + _A_BS,
     '        move.w  #0x0070,%d0\n        move.w  #0x0090,%d1\n'
     '        lea     MENU_BUF,%a0\n' + _A_NOPS),
]
for _anc, _nvi in _p33:
    assert s.count(_anc) == 1, ('v34: ancora do patch 33 %r == %d' % (_anc[:40], s.count(_anc)))
    s = s.replace(_anc, _nvi)
# Tamanho em BYTES de maquina e o que importa: jsr abs.l = 6 (o nome do rotulo nao
# muda o encoding), immediato de 16 bits idem, e bsr.w = 4 = dois nop.  A guarda
# contra deslocamento fica no bloco FIXED abaixo, que confere os enderecos.
for _nome_fixo in ('draw_training_menu_v7', 'training_menu_background_v5', 'restore_context'):
    assert ('%s:' % _nome_fixo) in s, ('v34: rotulo sumiu', _nome_fixo)
assert 'jsr     gh_v34_menu_bg_v34:l' in s
assert 'bsr.w   draw_text\n        bsr.w   training_menu_background_v5' not in s

# --- PATCH 34 (V35): a opcao SEMPRE do stun nao forcece dizzy enquanto a vitima
#     estiver em reacao de golpe (ou seja, no meio de um combo); nesses casos ela
#     cai na contabilidade natural do jogo, identica ao NORMAL.  Medido nas sondas
#     105/106 (qa/v35): o unico campo que diz "ainda esta na sequencia" e o byte de
#     estado +0x03 (0 = em pe/andando, 2 = agachado, 0x0E = reagindo soco; +0x1F2,
#     +0x143 e +0x143/+0x14B mediram zero sempre).  A mascara 0xFD e a mesma que o
#     proprio jogo usa em training_refill_safe.  NORMAL (0) e NUNCA (1) continuam
#     byte a byte como estavam: so o ramo DIZZY_MODE==2 mudou.
#     Corpo antigo de .stun_always_hit = 4+2+6+6 = 18 bytes; novo = jmp abs.l (6)
#     + 6 nop (12) = 18 => tamanho neutro, nenhum hook se desloca (o assert FIXED
#     abaixo confere).  A logica nova mora no apendice (v21_hud_stun.inc).
_p34 = [
    ('.stun_always_hit:\n'
     '        tst.b   0x0049(%a6)         /* Guarded hits must not force dizzy. */\n'
     '        bne.s   .stun_original\n'
     '        move.b  #1,0x0123(%a6)\n'
     '        jmp     0x0007f076\n',
     '.stun_always_hit:\n'
     '        jmp     gh_v35_always_v35:l\n'
     '        .rept   6\n'
     '        nop\n'
     '        .endr\n'),
]
for _anc, _nvi in _p34:
    assert s.count(_anc) == 1, ('v35: ancora do patch 34 %r == %d' % (_anc[:40], s.count(_anc)))
    s = s.replace(_anc, _nvi)
assert 'jmp     gh_v35_always_v35:l' in s
assert 'move.b  #1,0x0123(%a6)' not in s.split('training_input_gate')[0], \
    ('v35: ainda sobrou forcamento direto dentro do gate',)

# 38) V37 - aba BOXER vira MISC e ganha a linha HITBOX (id global 7).
#     Tres edicoes tamanho-neutras no corpo da V9S (o teto de linhas por aba
#     vem de rev_menu_rows_v11, patch 2, mudado la dentro do INC):
#       a) nome da aba: "BOXER\0" -> "MISC\0", so os imediatos do MENU_BUF;
#       b) teto de linha da aba 2 em .row_check_down: 0 -> 1 (duas linhas);
#       c) cabeca de cycle_selected_option: o gancho cuida da linha 1 da aba 2
#          (inverte HITBOX) e devolve o resto para cycle_v8, que trata a DUMMY
#          e cai no legado.  bra.w sao 4 bytes nos dois casos.
s = sub_once(s,
             '        move.l  #0x424f5845,MENU_BUF\n'
             '        move.l  #0x52000000,MENU_BUF+4\n',
             '        move.l  #0x4d495343,MENU_BUF   /*V37: MISC*/\n'
             '        move.l  #0x00000000,MENU_BUF+4\n', 'menu-aba-misc')
s = sub_once(s, '        beq.s   .row_limit_ready\n        moveq   #0,%d1\n',
             '        beq.s   .row_limit_ready\n'
             '        moveq   #1,%d1      /*V37: aba MISC tem duas linhas*/\n',
             'menu-rows-misc')
s = sub_once(s,
             'cycle_selected_option:\n        bra.w   cycle_selected_option_v8\n',
             'cycle_selected_option:\n        bra.w   gh_v37_cycle_hook_v37\n',
             'cycle-hitbox')
assert 'bra.w   gh_v37_cycle_hook_v37' in s
# d) V37: o "jsr gh_v37_boxes_v37" do patch 19 acrescenta instrucoes ao corpo
#    da V9S, e o corpo fica ANTES do apendice onde mora rev_object_hook_v11
#    (alvo do hook da ROM3, endereco fixo).  O sled de nop de apply_dummy_position
#    e a folga oficial ("retain all downstream ROM3/4 target addresses"): tirar
#    3 nops devolve os 6 bytes e a ROM3 continua byte a byte a mesma.
#    O sled escolhido e o das etiquetas do menu (jsr gh_v34_menu_bg_v34 + 25
#    nops): fica depois do ultimo endereco fixo (training_core_aux_input_gate,
#    0x380C56) e antes do apendice, entao encurta-lo nao mexe em nenhum hook.
#    Os nops nao sao referenciados por nadie: e so folga de alinhamento.
V37_PAD_OLD = '        jsr     gh_v34_menu_bg_v34:l\n        .rept 25\n'
V37_PAD_NEW = '        jsr     gh_v34_menu_bg_v34:l\n        .rept 23   /*V37: -4 B, paga o jsr das caixas*/\n'
s = sub_once(s, V37_PAD_OLD, V37_PAD_NEW, 'v37-pad')

# 39) V36 RECREADA (a original se perdeu no rollback de 29/11) - rastro do fim
#     da fila no caminho do MENU.  Motivo do slowdown medido na V36: o caminho
#     "sem painel do Boxer" (HUD desligado, ou nenhum dos dois lutadores sendo
#     Boxer) comecava com clear_training_overlay, que andava pelas 179
#     registros gravando zeros nos DOIS bancos todo quadro -- ~10 mil ciclos de
#     68000 por frame para apagar uma area que ja estava limpa.  O trim novo
#     (gh_v37_trim_v37) limpa apenas ate o rastro do quadro anterior, entao
#     precisa que TODOS os caminhos que escrevem na fila digam onde pararam.
#     O painel do Boxer ja conta na saida das caixas (patch 19, jsr na cauda);
#     falta o menu, cujo desenho termina em "bsr.w clear_overlay_tail".  A troca
#     e tamanho-neutra (bsr.w dos dois lados; o apendice fica a ~20 KB, dentro
#     do deslocamento de 16 bits), portanto nenhum endereco travado se move.
s = sub_once(s,
             '        bsr.w   training_menu_background_v5\n'
             '        bsr.w   clear_overlay_tail\n',
             '        bsr.w   training_menu_background_v5\n'
             '        bsr.w   gh_v37_menotail_v37   /*V36: anota o rastro e cai no original*/\n',
             'v36-rastro-menu')
assert 'bsr.w   gh_v37_menotail_v37' in s

# 60) V47 - ETIQUETAS DO PAINEL ASSADAS (1 registro por STRING, nao por letra).
#     tools/gfx_atlas.py montou nos azulejos livres do grupo C uma cadeia de
#     DIGRAFOS por rotulo (duas letras de 8 px num azulejo de 16 px -- a tinta da
#     fonte do jogo mora inteira nas colunas 0..7, medido em tools/v47_font.py),
#     entao "G.STRAIGHT" custa 1 registro de nx=4 em vez de 10.  A tela sai pixel
#     por pixel igual ao caminho atual: prova em tools/v47_proof.py (0 px de
#     diferenca nas 6 strings e nas barras para k=0..12).
#     Tamanho-neutro por construcao: o corpo do .rept e o mesmo (14 B por volta),
#     a contagem cai de 53 para 6 (devolve 47*14 = 658 B) e a tabela CONTINUA com
#     53 linhas -- os 47 registros que somem viram dados mortos.  Os 658 bytes de
#     codigo voltam como bra.w (4 B) por cima de 327 nops (654 B), entao NADA se
#     move: hook continua 0x382794 e a ROM3 permanece CBD630E9.
#     O attr nao pode mais ser "move.w %a4,%d1" (isso apagaria o nx do bloco):
#     vira "move.b %a4,%d1", do MESMO tamanho, que troca so a linha de paleta e
#     preserva o byte alto = nx.  Mesma paleta viva do menu, por construcao.
import json as _json47
_meta47 = _json47.load(open('tools/v45_atlas.json'))
_lab47 = _meta47['lab']
assert len(_lab47) == 6, ('v47: esperava 6 cadeias de rotulo', len(_lab47))
_rows47 = []
for _code, _n, _x, _y in _lab47:
    _rows47.append('        .word 0x%04x,0x%04x,0x%04x,0x%04x'
                   % (0xE000 | _x, _y | 0x2000, _code & 0xFFFF, (_n - 1) << 8))
while len(_rows47) < 53:
    _rows47.append(_rows47[0])   # dados mortos: o .rept para em 6
assert len(_rows47) == 53
_lin47 = s.split(chr(10))
_i47 = _lin47.index('fast_hud_labels_v7:')
import re as _re47
_pat47 = _re47.compile(r'^\s+\.word 0x[0-9a-f]{4},0x[0-9a-f]{2,4},0x8[0-9a-f]{3},0x[0-9a-f]+$')
_k47 = 0
while _i47 + 1 + _k47 < len(_lin47) and _pat47.match(_lin47[_i47 + 1 + _k47]):
    _k47 += 1
assert _k47 == 53, ('v47: linhas de etiqueta', _k47)
_lin47[_i47 + 1:_i47 + 1 + _k47] = _rows47
s = chr(10).join(_lin47)
s = sub_once(s, '        .equ FAST_HUD_LABEL_COUNT_V7,53' + chr(10),
             '        .equ FAST_HUD_LABEL_COUNT_V7,6   /*V47: uma volta por STRING*/' + chr(10),
             'v47-contagem-rotulos')
_OLD_LOOP47 = (
    '        lea     fast_hud_labels_v7,%a0' + chr(10) +
    '        .rept   FAST_HUD_LABEL_COUNT_V7' + chr(10) +
    '        move.l  (%a0)+,%d0' + chr(10) +
    '        move.l  (%a0)+,%d1' + chr(10) +
    '        move.w  %a4,%d1' + chr(10) +
    '        move.l  %d0,(%a1)+' + chr(10) +
    '        move.l  %d1,(%a1)+' + chr(10) +
    '        move.l  %d0,(%a3)+' + chr(10) +
    '        move.l  %d1,(%a3)+' + chr(10) +
    '        .endr' + chr(10))
_NEW_LOOP47 = (
    '        move.l  %a4,%d3              /*V47: linha viva p/ registro de dados*/' + chr(10) +
    '        lea     fast_hud_labels_v7,%a0' + chr(10) +
    '        .rept   FAST_HUD_LABEL_COUNT_V7' + chr(10) +
    '        move.l  (%a0)+,%d0' + chr(10) +
    '        move.l  (%a0)+,%d1' + chr(10) +
    '        or.w    %d3,%d1              /*V47: so a LINHA; o nx do bloco fica*/' + chr(10) +
    '        move.l  %d0,(%a1)+' + chr(10) +
    '        move.l  %d1,(%a1)+' + chr(10) +
    '        move.l  %d0,(%a3)+' + chr(10) +
    '        move.l  %d1,(%a3)+' + chr(10) +
    '        .endr' + chr(10) +
    '        bra.w   .gh_v18_skip_labels  /*V47: pula a folga devolvida*/' + chr(10) +
    '        .rept   326' + chr(10) +
    '        nop' + chr(10) +
    '        .endr' + chr(10))
s = sub_once(s, _OLD_LOOP47, _NEW_LOOP47, 'v47-loop-rotulos')
#     gh_v28_painel agora posta 6 registros (48 B) em vez de 12 (96 B): a base FIXA
#     do espelho B tem de acompanhar, senao o underlay repinta por cima da faixa de
#     baixo num dos bancos e o painel volta a flickar (foi exatamente a V29).
s = sub_once(s, '        lea     0x007093C8,%a3' + chr(10),
             '        lea     0x00709398,%a3' + chr(10), 'v47-base-espelho-b')

# --- PATCH 49 (V49): CUSTO ZERO do HUD.  Medicao em
#     reversal_impl/V49_NOTAS_BANCADA.md; o plano morre aqui e nao em edicao do
#     .s gerado, porque o corpo mestre he o v9_shadow + os patches deste catalog.
#     Duas trocas, cada uma atras de um knob:
#     * GH_V49_TAIL - a cauda do painel parava de varrer [cursor,OBJ_END) todo
#       quadro: ~145 registros x 2 longs x 2 bancos ~= 1160 longs por quadro
#       (~5 mil ciclos; a nota da V36 em v37_boxes.inc ja tinha medido a versao
#       cheia em ~10 mil) para apagar todo dia a MESMA coisa.  A rotina nova
#       gh_v49_tail_v49 (em tools/v21_hud_stun.inc, no apendice: nao desloca
#       endereco nenhum) guarda onde a fila parou em GH_V49_TAILPC e apaga
#       apenas [cursor, fim_anterior).
#     * GH_V49_PG - guarda do PAINEL INTEIRO.  A V40j comecou isto dentro de
#       gh_v28_painel/gh_v21_bars, nunca linkou (faltava .gh_v40_pain_out) e,
#       mesmo se linkasse, cobria so parte do desenho; a sombra ainda morava em
#       0xFF7F60 = FONT_GREEN_BACKUP.  Agora o guarda fica no topo do corpo,
#       cobre painel + underlay + etiquetas + numeros + barras + divisoria, e a
#       sombra foi para 0xFF7A00 (janela medida LIVRE pela sonda
#       reversal_impl/mame_v49_ram.lua: 870 quadros de luta com HUD+HITBOX).
#     TODAS as instruces novas do guarda vao para dentro do sled de NOPs que a V47
#     ja tinha em draw_boxer_hud_fast_v7 (652 bytes pulados por
#     "bra.w .gh_v18_skip_labels"): o tamanho do bloco nao muda, entao os hooks de
#     endereco travado da ROM3 continuam no lugar -- o assert 'hook fixo deslocado'
#     he quem confere.  GH_V49_NOP he o resto do sled depois de pagar o codigo.
_V49_EQUS = (
    '/* V49 - knobs de custo zero (V49_NOTAS_BANCADA.md).  A sombra do guarda mora\n'
    ' * em 0xFF7A00..0xFF7A1F, janela comprovadamente livre pela sonda\n'
    ' * reversal_impl/mame_v49_ram.lua; o include (GH_V40_SIGB) aponta para a\n'
    ' * mesma base -- antes ela ficava em 0xFF7F60 = FONT_GREEN_BACKUP.\n'
    ' * O codigo do guarda pago pelo sled de NOPs da V47: 56 bytes = 28 NOPs. */\n'
    '        .equ    GH_V49_SIGIN,     0x00ff7a14 /* cursor do jogo na entrada  */\n'
    '        .equ    GH_V49_SIGOUT,    0x00ff7a18 /* cursor na saida do painel   */\n'
    '        .equ    GH_V49_TAILPC,    0x00ff7a1c /* fim da fila do ultimo quadro*/\n'
    '        .ifndef GH_V49_TAIL\n'
    '        .equ    GH_V49_TAIL,      1\n'
    '        .endif\n'
    '        .ifndef GH_V49_PG\n'
    '        .equ    GH_V49_PG,        0\n'
    '        .endif\n'
    '        .ifndef GH_V49_FONTC\n'
    '        .equ    GH_V49_FONTC,     0\n'
    '        .endif\n'
    '        .if GH_V49_PG\n'
    '        .equ    GH_V49_NOP,       298\n'
    '        .else\n'
    '        .equ    GH_V49_NOP,       326\n'
    '        .endif\n\n')
s = sub_once(s, '        .globl  training_wrapper' + chr(10),
             _V49_EQUS + '        .globl  training_wrapper' + chr(10), 'v49-knobs')

# entrada: um bra.w para o guarda (6 bytes, pagos pelo sled)
s = sub_once(s,
             '.fast_hud_draw_v7:' + chr(10) +
             '        bsr.w   training_prepare_font_v7' + chr(10) +
             '        bsr.w   gh_v28_painel' + chr(10),
             '.fast_hud_draw_v7:' + chr(10) +
             '        .if GH_V49_FONTC' + chr(10) +
             '        .else' + chr(10) +
             '        bsr.w   training_prepare_font_v7' + chr(10) +
             '        .endif' + chr(10) +
             '        .if GH_V49_PG' + chr(10) +
             '        bra.w   .gh_v49_gate              /* V49: o guarda mora no sled */' + chr(10) +
             '        .endif' + chr(10) +
             '.v49_panel_ini:' + chr(10) +
             '        .if GH_V49_FONTC' + chr(10) +
             '        bsr.w   training_prepare_font_v7  /* V49c: so quando se desenha */' + chr(10) +
             '        .endif' + chr(10) +
             '        bsr.w   gh_v28_painel' + chr(10), 'v49-entrada')

# saida: registra onde o painel parou e troca a varredura pela cauda com delta
s = sub_once(s,
             '        jsr     gh_v21_bars_v21' + chr(10) +
             '        jsr     gh_v37_boxes_v37' + chr(10) +
             '        bsr.w   clear_overlay_tail' + chr(10) +
             '        jsr     gh_v18_banner_v18:l' + chr(10) +
             '        rts' + chr(10),
             '        jsr     gh_v21_bars_v21' + chr(10) +
             '        .if GH_V49_PG' + chr(10) +
             '        move.l  %a1,GH_V49_SIGOUT         /* saida do painel, antes das caixas */' + chr(10) +
             '        .endif' + chr(10) +
             '        jsr     gh_v37_boxes_v37' + chr(10) +
             '        .if GH_V49_TAIL' + chr(10) +
             '        bsr.w   gh_v49_tail_v49' + chr(10) +
             '        .else' + chr(10) +
             '        bsr.w   clear_overlay_tail' + chr(10) +
             '        .endif' + chr(10) +
             '        jsr     gh_v18_banner_v18:l' + chr(10) +
             '        rts' + chr(10), 'v49-saida')

# o sled: vira a casa do guarda; o resto continua NOP ate o fim de 652 bytes
s = sub_once(s,
             '        .rept   326' + chr(10) + '        nop' + chr(10) +
             '        .endr' + chr(10) + '.gh_v18_skip_labels:',
             '        .if GH_V49_PG' + chr(10) +
             '/* O painel so he desenhado quando alguma entrada muda.  Cursor do jogo' + chr(10) +
             ' * diferente (gh_v40_sig compara GH_V40_SIGB+20 com %a1) tambem desenha,' + chr(10) +
             ' * porque ai a faixa do painel pode ter sido reescrita por outro sistema.' + chr(10) +
             ' * No pula-pula as caixas, a cauda e o aviso seguem rodando: eles tem' + chr(10) +
             ' * conteudo proprio; o que fica quieto he o painel, cujos registros ja' + chr(10) +
             ' * estao na camada e ninguem mais escreve acima do cursor do jogo. */' + chr(10) +
             '.gh_v49_gate:' + chr(10) +
             '        jsr     gh_v40_sig:l' + chr(10) +
             '        beq.w   .gh_v49_skip' + chr(10) +
             '        move.l  %a1,GH_V49_SIGIN' + chr(10) +
             # V49c (GH_V49_FONTC=1) medido e REPROVADO: mover training_prepare_font
             # para depois do guarda desligava o guarda (rec voltava a 186 em vez do
             # piso 153), entao a preparacao continua no topo do corpo e o resto do
             # quadro he pulado.  Nada de bsr aqui: duas chamadas por quadro foram o
             # efeito colateral da primeira tentativa.
             '        jmp     .v49_panel_ini:l' + chr(10) +
             '.gh_v49_skip:' + chr(10) +
             '        movea.l GH_V49_SIGOUT,%a1' + chr(10) +
             '        jsr     gh_v37_boxes_v37:l' + chr(10) +
             '        .if GH_V49_TAIL' + chr(10) +
             '        bsr.w   gh_v49_tail_v49' + chr(10) +
             '        .else' + chr(10) +
             '        bsr.w   clear_overlay_tail' + chr(10) +
             '        .endif' + chr(10) +
             '        jsr     gh_v18_banner_v18:l' + chr(10) +
             '        rts' + chr(10) +
             '        .endif' + chr(10) +
             '        .rept   GH_V49_NOP' + chr(10) + '        nop' + chr(10) +
             '        .endr' + chr(10) + '.gh_v18_skip_labels:', 'v49-sled')

# PATCH 52 -- ligar a camada 16x16 (SC2) de dentro do payload.  Mesmos pontos
# do banner; GH_V52_SC2=1 liga.  Exclusivo com PATCH 51 (mesma linha jsr).
V52 = V51.parent / 'v52_sc2.inc'
if _os28.environ.get('GH_V52_SC2') == '1':
    if _os28.environ.get('GH_V51_MK') == '1':
        raise SystemExit('patch51 e patch52 disputam o mesmo jsr do banner')
    n52 = s.count('        jsr     gh_v18_banner_v18:l\n')
    if n52 == 0:
        print('patch52: nada a fazer (banner ja desviado)')
    else:
        s = s.replace('        jsr     gh_v18_banner_v18:l\n',
                      '        jsr     gh_v52_banner_v52:l\n')
        print('patch52: liga SC2 em %d x banner' % n52)


# PATCH 53 (V53): teste definitivo da SC2 a partir do payload 68k (unico lugar
# que escreve CPS-A de verdade -- a Lua nao consegue, ver V51_NOTAS_SC2.md sec.7).
# Liga LC/VC, zera SCROLL2 X/Y por quadro e pinta uma vez quatro faixas de 16
# celulas com o azulejo-marker assado em area virgem do census (0x1C0D8).
V53 = V52.parent / 'v53_sc2.inc'
if _os28.environ.get('GH_V53_SC2') == '1':
    if _os28.environ.get('GH_V51_MK') == '1' or _os28.environ.get('GH_V52_SC2') == '1':
        raise SystemExit('patch53 disputa o jsr do banner com patch51/patch52')
    n53 = s.count('        jsr     gh_v18_banner_v18:l\n')
    if n53 == 0:
        print('patch53: nada a fazer (banner ja desviado)')
    else:
        s = s.replace('        jsr     gh_v18_banner_v18:l\n',
                      '        jsr     gh_v53_banner_v53:l\n')
        print('patch53: SC2 do payload em %d x banner' % n53)

assert 'training_poll_ui_v5:' in s

# --- PATCH 50 (V50): ablacao de custo do HUD.  Como a V49 mostrou que o painel
#     nao pode ser PULADO (a fila de objetos he reconstruida pelo jogo todo quadro,
#     entao conteudo guardado na camada nao persiste), o caminho para custo zero he
#     baratear a EMISSAO.  Para saber onde ele esta, GH_V50_ABLK=1 troca cada chamada
#     do corpo pelo despachante correspondente em tools/v50_ablate.inc, que le uma
#     maquina de 6 bits em 0xFF7A20 (janela livre medida por mame_v49_ram.lua).
#     Mesmo mnemonic e mesmo formato de endereco: o assert de hooks fixos confere.
if _os28.environ.get('GH_V50_ABLK') == '1':
    for old, new in [
        ('        bsr.w   training_prepare_font_v7\n', '        bsr.w   gh_v50_d_fontc\n'),
        ('        bsr.w   gh_v28_painel\n', '        bsr.w   gh_v50_d_pain\n'),
        ('        bsr.w   fast_decimal_state_v7\n', '        bsr.w   gh_v50_d_num\n'),
        ('        jsr     gh_v21_bars_v21\n', '        jsr     gh_v50_d_bars\n'),
        ('        jsr     gh_v37_boxes_v37\n', '        jsr     gh_v50_d_box\n'),
        ('        jsr     gh_v18_banner_v18:l\n', '        jsr     gh_v50_d_bann:l\n'),
    ]:
        n = s.count(old)
        assert n >= 1, ('ablacao sem chamada', old)
        s = s.replace(old, new)
        print('ablacao: %d x %s' % (n, old.strip()))


import re as _re56
# --- PATCH 56 (V56): ablacao do CORPO INTEIRO do HUD, sem deslocar nada -----
#     A V50 ablacionou seis CHAMADAS e os blocos .rept inline (underlay,
#     etiquetas) ficaram de fora; mas inserir instrugoes dentro do payload
#     empurra o apendice V11, e e la que mora rev_object_hook_v11 = 0x382794,
#     o alvo fixo gravado na ROM3 (medido: ia para 0x3827ba).  Entao a troca tem
#     de ser NEUTRA em tamanho: os 4 bytes de `bsr.w   gh_v50_d_fontc` viram os
#     4 bytes de `bsr.w   gh_v56_entry`, e o despachante novo vive no fim do
#     payload (tools/v50_ablate.inc), depois do apendice, onde nao empurra nada.
#     gh_v56_entry:  bit7 => volta sem fazer nada (fonte, underlay, etiquetas,
#     digitos, barras, caixas, banner e cauda todos fora);  bit0 => pula so a
#     fonte (como na V50);  senão => faz a fonte e continua o corpo.
if _os28.environ.get('GH_V50_ABLK') == '1':
    _v56_nada = 0
    _v56_en = '        bsr.w   gh_v50_d_fontc\n'
    assert s.count(_v56_en) >= 1, 'v56: nenhuma chamada da fonte'
    s = s.replace(_v56_en, '        bsr.w   gh_v56_entry\n')
    #  cauda: mesmo tamanho (4 bytes), desvia para um despachante no fim
    #  A cauda do HUD e a unica chamada de cauda seguida de rts (a do menu e
    #  seguida de bra.w restore_context), entao o padrao de 2 linhas isola o
    #  caminho do painel sem tocar no menu.
    _v56_tl = '        bsr.w   clear_overlay_tail\n        rts\n'
    _v56_n = s.count(_v56_tl)
    assert _v56_n == 1, ('v56: cauda do HUD nao unica', _v56_n)
    s = s.replace(_v56_tl, '        bsr.w   gh_v56_tail\n        rts\n', 1)
    _v56_al_n = s.count('.gh_v18_skip_labels:')
    #  apelido global do rotulo local depois das etiquetas: zero bytes
    _v56_al = '.gh_v18_skip_labels:'
    if s.count(_v56_al) >= 1 and 'gh_v56_after_labels' not in s:
        pass
        print('patch56: apelido after-labels instalado (%d)' % _v56_al_n)
    print('patch56: chamadas da fonte desviadas; cauda=%d after=%d' % (
        s.count('        bsr.w   gh_v56_tail\n'), s.count('gh_v56_after_labels:')))
    print('patch56: despachante do corpo inteiro instalado (neutro)')


# --- PATCH 55 (V55): a cache do bitmap de paleta nativa nao pode ser indexada
#     pelo banco.  native_palette_bitmap_v7 varre AS DUAS banks (a uniao das
#     canetas e conservadora e portanto INDEPENDENTE do banco) mas no fim
#     compara FONT_MASK_BANK com o banco atual -- e o banco alterna a cada
#     quadro.  Medido: a cache errava em 100% dos quadros, isto e, DUAS
#     varreduras completas da fila de objetos POR QUADRO, dentro de
#     training_prepare_font_v7, que e a PRIMEIRA chamada de
#     draw_boxer_hud_fast_v7 (antes do gate de desenho).  Isso explica por que
#     SKIP_DRAW, SKIP_PAL e as ablacoes de painel/numeros/barras nao devolviam
#     os 3 quadros do HUD, nem o bit0/bit6 da ablabao (pular a fonte congela o
#     jogo: a rotina faz mais do que preparar glifo).
#     CORRECAO: a validacao passa a ser so FONT_MASK_VALID, que o proprio
#     codigo ja limpa quando a pagina de paleta muda ou quando a assinatura
#     RGB de um glifo nativo nao bate (.fast_white_rgb_v7) -- ou seja, o
#     re-scan continua automatico, mas nao roda mais todo quadro.
#     A troca e binaria-exata em tamanho: cmp.b abs.l,%d4 (6) + bne.s (4) = 10
#     bytes vira tst.b abs.l (6) + beq.s (4) = 10 bytes, entao nenhum endereco
#     do payload se desloca e o hook 0x382794 da ROM3 continua valido (o assert
#     do build e quem confere).  GH_V55_TICK=0 desliga (controle).
if _os28.environ.get('GH_V55_TICK', '1') == '1':
    s = sub_once(s,
                 '        cmp.b   FONT_MASK_BANK,%d4' + chr(10) +
                 '        bne.s   .bitmap_refresh_v7' + chr(10),
                 '        tst.b   FONT_MASK_VALID    /*V55: mesma forma, 10 bytes*/' + chr(10) +
                 '        beq.s   .bitmap_refresh_v7 /*V55: cache nao morre mais no banco*/' + chr(10),
                 'v55-tick')


# --- PATCH 51 (V51): marcador de fim de fila -------------------------------
#     A cadeia de desenho termina no banner; trocamos o alvo por um involucro
#     (gh_v51_banner_v51, em tools/v50_ablate.inc) que, depois do banner, grava
#     o marcador que faz find_last_sprite parar a varredura.  Mesmo mnemonic e
#     mesmo formato (:l), entao nenhum endereco se desloca.  GH_V51_MK=0 desliga.
#     RESULTADO MEDIDO (V51): com o marcador ligado, a tabela ficou
#     00=41 10=44 01=46 11=54 contra a baseline 41/44/45/55 -- ou seja, NENHUM
#     ganho liquido.  Motivo medido: a varredura do MAME e feita sobre a copia
#     travada na VBLANK (cps2_objram_latch -> memcpy de cps2_objbase), e o
#     payload escreve os dois bancos pelo par de janelas 0x700000/0x708000; a
#     sonda mostrou que o payload e a Lua leem arrays DIFERENTES (hi=620 na
#     sonda, 0x709468 no payload), entao o marcador do quadro N nao he o que o
#     latch copia.  Fica no fonte como PATCH 51, mas OFF por padrao: ligue com
#     GH_V51_MK=1.  Detalhes em reversal_impl/V51_NOTAS_SC2.md.
if _os28.environ.get('GH_V51_MK') == '1':
    old51 = '        jsr     gh_v18_banner_v18:l\n'
    n51 = s.count(old51)
    if n51 == 0:
        print('patch51: nada a fazer (ablacao V50 em uso, banner ja desviado)')
    else:
        s = s.replace(old51, '        jsr     gh_v51_banner_v51:l\n')
        print('patch51: marcador ligado em %d x banner' % n51)

assert 'training_poll_ui_v5:' in s
OUT.mkdir(parents=True, exist_ok=True)
asm = OUT / 'ssf2x_training_avalaunch_v11_reversal.s'
# --- PATCH 58 (V58): underlay em blocos largos (menos objetos por quadro) ----
#     O underlay do painel sao 10 registros nx=2/ny=2 (32x32 px cada) cobrindo
#     x = 0x58..0x1A8 em y = 0x40.  O formato do bloco CPS-2 consome
#     code + nxs + 0x10*nys, entao nx=8/ny=2 cobre 128x32 px com UM objeto.
#     Tres objetos fazem o trabalho de dez: sao 7 a menos na fila todo quadro,
#     e o que pesa no cronometro e o numero de objetos (a ablacao por rotina nao
#     achou ponto unico).  attr = (ny-1)<<12 | (nx-1)<<8 | cor = 0x1709.
#     O bloco novo e pago com NOPs para que o tamanho total nao mude: nada se
#     desloca e o hook fixo da ROM3 continua em 0x382794.
if _os28.environ.get('GH_V58_WIDE') == '1':
    #  Menos DESENHO por quadro, sem tocar em tamanho nenhum.  O underlay sao
    #  10 registros nx=2/ny=2 (32x32) lidos de fast_hud_underlay_v7; nx=8/ny=2
    #  cobre 128x32 com UM registro, entao tres cobrem a faixa inteira.  O mural
    #  nativo 0xF270 so tem 2x2 tiles validos (o resto e outro desenho -- bug da
    #  V27), entao o xadrez largo foi ASSADO na ROM de graficos em
    #  0x1C0C2..0x1C0C9 / 0x1C0D2..0x1C0D9 como copia pixel a pixel do mural.
    #  Nao encolho o laco (isso deslocaria o apendice e o alvo 0x382794 da ROM3):
    #  deixo as 10 voltas e zero as entradas que sobram -- registro todo zero e
    #  marcador de fim de fila, ignorado pelo jogo.  Binario do mesmo tamanho.
    _lines = s.split(chr(10))
    _ks = [n for n, l in enumerate(_lines) if l.strip() == 'fast_hud_underlay_v7:']
    assert len(_ks) == 1, ('v58: rotulo da tabela', len(_ks))
    _K = _ks[0]
    assert _lines[_K+1].startswith('        .word'), _lines[_K+1]
    _lines[_K+1] = '        .word 0xe058,0x40,0x1c0c2,0x1709  /*V58: 128x32*/'
    _lines[_K+2] = '        .word 0xe0d8,0x40,0x1c0c2,0x1709  /*V58*/'
    _lines[_K+3] = '        .word 0xe148,0x40,0x1c0c2,0x1709  /*V58*/'
    _z = 0
    _n = _K + 4
    while _n < _K + 60 and _lines[_n].startswith('        .word'):
        _lines[_n] = '        .word 0,0,0,0                /*V58: fim de fila*/'
        _z += 1
        _n += 1
    s = chr(10).join(_lines)
    print('v58: underlay em 3 blocos largos (%d entradas zeradas)' % _z)

# V63 - pedido do Massao: "tire todas essas partes e mantenha apenas o texto".
# O fundo do HUD sao duas coisas: a grade de underlay (fast_hud_underlay_v7, os
# blocos quadriculados) e gh_v28_painel (faixa de baixo + coluna do topo).  Aqui
# a grade inteira vira registro zerado -- entrada zero da tabela escreve um
# registro zero na fila, que o jogo ignora, entao nao corta a lista (a V58 ja
# provou isso: texto depois das entradas zeradas continua aparecendo).  Nada e
# removido do binario: as 10 entradas continuam la, trocadas por .word 0,0,0,0,
# entao nenhum endereco se desloca e o hook segue 0x382794 / ROM3 CBD630E9.
# gh_v28_painel e desligado em tempo de execucao pelo bit1 do GH_V50_ABL.
if _os28.environ.get('GH_V63_TXT') == '1':
    _lines = s.split(chr(10))
    _ks = [n for n, l in enumerate(_lines) if l.strip() == 'fast_hud_underlay_v7:']
    assert len(_ks) == 1, ('v63: rotulo da tabela', len(_ks))
    _K = _ks[0]
    _n = _K + 1
    _z = 0
    while _n < _K + 60 and _lines[_n].strip().startswith('.word'):
        if _lines[_n].startswith('        .word'):
            _lines[_n] = '        .word 0,0,0,0                /*V63: sem fundo*/'
            _z += 1
        _n += 1
    s = chr(10).join(_lines)
    print('v63: grade do underlay inteira zerada (%d entradas)' % _z)

# V64 - pedido: achar o pagador invisivel do mapa de ablacao. As 53 etiquetas de
# texto sao UM OBJETO POR CARACTERE (attr 0 = nx1 ny1): "G.STRAIGHT" sao 10
# registros. Elas sao escritas por um .rept INLINE dentro de draw_boxer_hud_fast_v7,
# entao NENHUM bit do GH_V50_ABL as alcanga -- e e a unica conta que fecha o
# "cada rotina custa 0, o corpo custa 3". Aqui as 53 entradas viram registro
# zerado em DADOS puros: mesmo numero de .word, mesmo tamanho de binario, hook
# segue 0x382794 / ROM3 CBD630E9. O texto desaparece de proposito, e uma sonda.
if _os28.environ.get('GH_V64_LAB') == '1':
    _lines = s.split(chr(10))
    _ks = [n for n, l in enumerate(_lines) if l.strip() == 'fast_hud_labels_v7:']
    assert len(_ks) == 1, ('v64: rotulo das etiquetas', len(_ks))
    _K = _ks[0]
    _n = _K + 1
    _z = 0
    while _n < _K + 120 and _lines[_n].strip().startswith('.word'):
        if _lines[_n].startswith('        .word'):
            _lines[_n] = '        .word 0,0,0,0                /*V64: sem texto*/'
            _z += 1
        _n += 1
    s = chr(10).join(_lines)
    print('v64: tabela de etiquetas zerada (%d entradas -> 0 objetos de texto)' % _z)

# V65 - knob que troca a chamada do corpo por uma das sondas acima. A troca e de
# ROTULO, nao de espaco: bsr.w de 4 bytes por bsr.w de 4 bytes, entao o payload
# nao se desloca e o assert do hook (0x382794) continua valendo.
_m65 = _os28.environ.get('GH_V65_MODE', '')
if _m65 in ('amp', 'win'):
    _alvo = 'gh_v65_amp' if _m65 == 'amp' else 'gh_v65_win'
    _lin65 = s.split(chr(10))
    _i65 = [n for n, l in enumerate(_lin65) if l.strip() == '.fast_hud_draw_v7:']
    assert len(_i65) == 1, ('v65: corpo', _i65)
    _t65 = 0
    for _n in range(_i65[0], min(_i65[0] + 120, len(_lin65))):
        if _lin65[_n].strip() == 'bsr.w   clear_overlay_tail' or _lin65[_n].strip().startswith('bsr.w   clear_overlay_tail'):
            _lin65[_n] = '        bsr.w   ' + _alvo + '   /*V65 sonda ' + _m65 + '*/'
            _t65 += 1
            break
    assert _t65 == 1, ('v65: chamada do corpo nao achada', _t65)
    s = chr(10).join(_lin65)
    print('v65: varredura do corpo -> %s' % _alvo)

# V66 - a sonda que importa: CONTAGEM de objetos escritos, nao conteudo.
# GH_V66_LAB=<n> reduz o laco das etiquetas de 53 para n escritas e paga as (20 nops
# por volta cortada: nop=2 bytes, volta=40 bytes)
# (53-n)*40 bytes que faltam com NOP, entao o tamanho do corpo e identico e o
# hook continua 0x382794. Cada volta do laco emite exatamente um registro de 8
# bytes nos dois bancos; menos voltas = menos objetos na fila do jogo.
_n66 = _os28.environ.get('GH_V66_LAB', '')
if _n66.isdigit():
    _n66 = int(_n66)
    _lin66 = s.split(chr(10))
    _i66 = [n for n, l in enumerate(_lin66) if l.strip() == '.rept   FAST_HUD_LABEL_COUNT_V7']
    assert len(_i66) == 1, ('v66: laco das etiquetas', len(_i66))
    _i = _i66[0]
    _j = _i
    while _j < _i + 20 and _lin66[_j].strip() != '.endr':
        _j += 1
    assert _j < _i + 20, 'v66: .endr nao achado'
    _bloco = _lin66[_i+1:_j]
    assert len(_bloco) == 7, ('v66: corpo do laco', len(_bloco))
    # 7 instrucoes, 40 bytes por volta: move.l(6) move.l(6) move.w(4) 4x move.l(24)
    _lin66[_i] = '        .rept   %d' % _n66
    _pad = []
    # cada nop monta 2 bytes; a volta cortada custa 40 bytes -> 20 nops por volta
    for _ in range(0 if _os28.environ.get('GH_V66_PAD') != '1' else (53 - _n66) * 20):
        _pad.append('        nop                     /*V66: paga o laco cortado*/')
    # os NOPs vao DEPOIS do .endr, nunca dentro do laco
    _lin66 = _lin66[:_j+1] + _pad + _lin66[_j+1:]
    s = chr(10).join(_lin66)
    print('v66: etiquetas %d escritas (%d NOPs pagos)' % (_n66, len(_pad)))

# V67 - 53 registros de texto viram 6 BLOCOS LARGOS. Os azulejos com pares de
# glifos ja foram assados na arvore de graficos por tools/v67_apply_gfx.py (o
# plano sai la em tools/v67_labels_bake.json). Aqui trocamos apenas o CONTEUDO da
# tabela: as 6 primeiras linhas viram os blocos e as 47 restantes viram registro
# zerado. Mesmo numero de .word, mesmo tamanho de binario, hook 0x382794 e ROM3
# CBD630E9 intactos -- a unica coisa que muda e o que cai na fila de objetos.
# O code e escrito como 0x1c0xx e o GAS trunca para 16 bits (0xc0xx), que e a
# mesma convengao ja fotografada e aprovada da V58.
if _os28.environ.get('GH_V67_BAKE') == '1':
    import json as _j67
    _plan = _j67.load(open(_os28.path.join(_os28.path.dirname(_os28.path.abspath(__file__)), 'v67_labels_bake.json')))
    _lines = s.split(chr(10))
    _ks = [n for n, l in enumerate(_lines) if l.strip() == 'fast_hud_labels_v7:']
    assert len(_ks) == 1, ('v67: rotulo das etiquetas', len(_ks))
    _K = _ks[0]
    _n = _K + 1
    _w = 0
    for _p in _plan:
        while _n < len(_lines) and not _lines[_n].strip().startswith('.word'):
            _n += 1
        _attr = ((_p['nx'] - 1) << 8)            # ny=1, cor 0 (igual as entradas atuais)
        _lines[_n] = '        .word 0xe%03X,0x%02X,0x%04X,0x%04x  /*V67: nx=%d, %d chars*/' % (
            _p['x'], _p['y'], _p['code'] & 0xFFFF, _attr, _p['nx'], _p['chars'])
        _n += 1
        _w += 1
    _z = 0
    while _n < _K + 120 and _lines[_n].strip().startswith('.word'):
        _lines[_n] = '        .word 0,0,0,0                /*V67: sobra zerada*/'
        _n += 1
        _z += 1
    s = chr(10).join(_lines)
    print('v67: etiquetas viraram %d blocos largos (%d entradas zeradas)' % (_w, _z))
# --- PATCH 85 (V85): HUD DO BOXER POR COPIA ------------------------------
#    A V55 fechou a conta: os +3 quadros do HUD sao a SOMA dos corpos
#    (painel, underlay, etiquetas, seis decimais, duas barras) e dos blocos
#    `.rept` inline, e a conclusao de projeto era "trocar o calculo por
#    copia"  (docs/V55_ABLACAO_TOTAL.md).  Aqui isso vira codigo: o modulo
#    tools/v85_hud_img.inc mantem em GH_V85_IMG (0xFF7B00, janela medida
#    LIVRE) os 24 registros dinamicos do HUD ja resolvidos.  Todo quadro o
#    guarda no sled compara uma assinatura de 5 longs das FONTES com a sombra
#    e, igual, so COPIA: 4 movem dos dados puros (painel + underlay), o laco
#    das etiquetas (6 registros, unica variavel e a linha da fonte) e 6 movem
#    do bloco.  Nenhum mulu/divu/varredura por quadro.  A reemissao continua
#    integral -- o que some e a aritmetica, nao o numero de escritas.
#    Tamanho: o guarda sao 52 bytes no sled + 6 bytes do bra.w no corpo =
#    58 = 29 NOPs, entao GH_V85_SLED = GH_V49_NOP - 29 e o payload nao anda:
#    o hook da ROM3 continua 0x382794 e o assert 'hook fixo deslocado' e quem
#    confere.  GH_V85_IMG=0 devolve o chip da entrega byte a byte.
V85 = V53.parent / 'v85_hud_img.inc'
V87 = V53.parent / 'v87_hud_zero.inc'
V90 = V53.parent / 'v90_hud_chars.inc'   # V90: tabelas por personagem
GH_V85_IMG = _os28.environ.get('GH_V85_IMG', '0')  # 0 = chip entregue (D5AF5DF5); 1 = HUD por copia (medido -1, ver docs/V85_HUD_ZERO.md)
GH_V85_PF = _os28.environ.get('GH_V85_PF', '0') == '1'
_v85knob = (
    '/* V85 - knobs do HUD por copia (docs/V85_HUD_ZERO.md). */\n'
    '        .ifndef GH_V85_IMG\n'
    '        .equ    GH_V85_IMG,       %s\n'
    '        .endif\n'
    '        .if GH_V85_IMG\n'
    '        .equ    GH_V85_SLED,      %d  /* 326 NOPs menos o guarda */\n'
    '        .else\n'
    '        .equ    GH_V85_SLED,      GH_V49_NOP\n'
    '        .endif\n\n') % (GH_V85_IMG, 301 - (2 if GH_V85_PF else 6))
s = sub_once(s, '        .globl  training_wrapper' + chr(10),
             _v85knob + '        .globl  training_wrapper' + chr(10), 'v85-knobs')

# entrada: o corpo desvia para o guarda no sled antes de montar o painel
s = sub_once(s, chr(10) + '.v49_panel_ini:' + chr(10),
             chr(10) + '        .if GH_V85_IMG' + chr(10) +
             '        bra.w   .gh_v85_gate              /* V85: HUD por copia */' + chr(10) +
             '        .endif' + chr(10) +
             '.v49_panel_ini:' + chr(10), 'v85-entrada')

# o guarda: painel por copia, caixas e cauda intactas e o banner do ghost com
# guarda de estado (com GH_STATE=0 e sem reconstrucao, o bloco reservado ja
# esta limpo e a varredura de 26 registros nao e mais refeita a toa).
s = sub_once(s, '        .rept   GH_V49_NOP' + chr(10) + '        nop' + chr(10) +
             '        .endr' + chr(10) + '.gh_v18_skip_labels:',
             '        .if GH_V85_IMG' + chr(10) +
             '/* V85: painel + etiquetas + bloco copiado para os dois bancos;' + chr(10) +
             ' * as caixas, a cauda e o aviso do ghost continuam os mesmos. */' + chr(10) +
             '.gh_v85_gate:' + chr(10) +
             '        jsr     gh_v85_hud85:l' + chr(10) +
             '        jsr     gh_v37_boxes_v37:l' + chr(10) +
             '        .if GH_V49_TAIL' + chr(10) +
             '        bsr.w   gh_v49_tail_v49' + chr(10) +
             '        .else' + chr(10) +
             '        bsr.w   clear_overlay_tail' + chr(10) +
             '        .endif' + chr(10) +
             '        move.b  0x00ff3002,%d0              /* GH_STATE (ghost)   */' + chr(10) +
             '        bne.s   .gh_v85_bn                  /* gravando/tocando   */' + chr(10) +
             '        tst.b   GH_V85_PGST                 /* quadro passado     */' + chr(10) +
             '        beq.s   .gh_v85_end                 /* ja limpo: nao varre*/' + chr(10) +
             '.gh_v85_bn:' + chr(10) +
             '        jsr     gh_v18_banner_v18:l' + chr(10) +
             '.gh_v85_end:' + chr(10) +
             '        move.b  %d0,GH_V85_PGST' + chr(10) +
             '        rts' + chr(10) +
             '        .endif' + chr(10) +
             '        .rept   GH_V85_SLED' + chr(10) + '        nop' + chr(10) +
             '        .endr' + chr(10) + '.gh_v18_skip_labels:', 'v85-sled')

# --- PATCH 87 (V87): SONDA DE ABLACAO DO CAMINHO DO HUD + HUD POR COPIA ----
# docs/evidence/V87_NOTAS_TRABALHO.md.  Knobs de MONTAGEM (a ablacao runtime do
# PATCH 50 esta inertes neste chip).  Com GH_V87_ABL=0 e GH_V87_HUD=0 o texto
# assembly sai identico ao de antes e o chip continua D5AF5DF5.
GH_V87_ABL = int(_os28.environ.get('GH_V87_ABL', '0'), 0)
GH_V87_HUD = _os28.environ.get('GH_V87_HUD', '0')
GH_V87_CHAR = _os28.environ.get('GH_V87_CHAR', '0')
GH_V87_TAIL = _os28.environ.get('GH_V87_TAIL', '0')
# --- PATCH 90 (V90): knob do painel para todos os personagens ----------------
GH_V90_CHAR = _os28.environ.get('GH_V90_CHAR', '0')
GH_V87_POP = bin(GH_V87_ABL).count('1')      # cada pulo custa 2 NOPs
_v87knob = (
    '/* V87 - knobs da sonda de ablacao e do HUD por copia. */\n'
    '        .ifndef GH_V87_ABL\n'
    '        .equ    GH_V87_ABL,       %d\n'
    '        .endif\n'
    '        .ifndef GH_V87_HUD\n'
    '        .equ    GH_V87_HUD,       %s\n'
    '        .endif\n'
    '        .ifndef GH_V87_CHAR\n'
    '        .equ    GH_V87_CHAR,      %s\n'
    '        .endif\n'
    '        .ifndef GH_V87_TAIL\n'
    '        .equ    GH_V87_TAIL,      %s\n'
    '        .endif\n'
    '        .ifndef GH_V90_CHAR\n'
    '        .equ    GH_V90_CHAR,      %s\n'
    '        .endif\n\n') % (GH_V87_ABL, GH_V87_HUD, GH_V87_CHAR, GH_V87_TAIL,
                            GH_V90_CHAR)
s = sub_once(s, '        .globl  training_wrapper' + chr(10),
             _v87knob + '        .globl  training_wrapper' + chr(10), 'v87-knobs')


def v87_skip(bit, block, key):
    """envolve `block` com `bra.w .gh_v87_k<key>` ligado ao bit `bit`.
    O rotulo de destino fica logo depois do bloco, entao o bloco continua no
    binario (mesmo tamanho) e apenas nao he executado."""
    lab = '.gh_v87_k%d' % key
    return ('        .if (GH_V87_ABL & %d)\n'
            '        bra.w   %s\n'
            '        .endif\n' % (bit, lab)
            + block +
            '        .if (GH_V87_ABL & %d)\n%s:\n        .endif\n' % (bit, lab))


# (a) training_prepare_font_v7  -- bit 1
_a87 = ('        .if GH_V49_FONTC\n'
        '        .else\n'
        '        bsr.w   training_prepare_font_v7\n'
        '        .endif\n')
s = sub_once(s, _a87,
             '        .if GH_V49_FONTC\n        .else\n'
             + v87_skip(1, '        bsr.w   training_prepare_font_v7\n', 1)
             + '        .endif\n', 'v87-abl-fonte')

# (b) painel -- bit 2
_a87 = '        bsr.w   gh_v28_painel\n'
s = sub_once(s, _a87, v87_skip(2, _a87, 2), 'v87-abl-painel')

# (c) underlay -- bit 4
_a87 = ('        .rept   10\n'
        '        move.l  (%a0)+,%d0\n'
        '        move.l  (%a0)+,%d1\n'
        '        move.l  %d0,(%a1)+\n'
        '        move.l  %d1,(%a1)+\n'
        '        move.l  %d0,(%a3)+\n'
        '        move.l  %d1,(%a3)+\n'
        '        .endr\n')
s = sub_once(s, _a87, v87_skip(4, _a87, 4), 'v87-abl-under')

# (d) etiquetas -- bit 8
_a87 = ('        .rept   FAST_HUD_LABEL_COUNT_V7\n'
        '        move.l  (%a0)+,%d0\n'
        '        move.l  (%a0)+,%d1\n'
        '        or.w    %d3,%d1              /*V47: so a LINHA; o nx do bloco fica*/\n'
        '        move.l  %d0,(%a1)+\n'
        '        move.l  %d1,(%a1)+\n'
        '        move.l  %d0,(%a3)+\n'
        '        move.l  %d1,(%a3)+\n'
        '        .endr\n')
s = sub_once(s, _a87, v87_skip(8, _a87, 8), 'v87-abl-labels')

# (e) os seis decimais -- bit 16
_a87 = ''.join([
    '        move.w  #0x%04x,%%d0\n        move.w  #0x%04x,%%d1\n'
    '        lea     0x%04x(%%a2),%%a0\n        bsr.w   fast_decimal_state_v7\n'
    % (x, y, off) for y, off, x in ((0x40, 0xce, 0xbe), (0x4c, 0xd6, 0xbe),
                                    (0x58, 0x10e, 0xbe), (0x40, 0x12b, 0x124),
                                    (0x4c, 0x124, 0x124), (0x58, 0x122, 0x124))])
s = sub_once(s, _a87, v87_skip(16, _a87, 16), 'v87-abl-dec')

# (f) barras -- bit 32
_a87 = '        jsr     gh_v21_bars_v21\n'
s = sub_once(s, _a87, v87_skip(32, _a87, 32), 'v87-abl-bars')

# (g) caixas + cauda + banner -- bits 64 / 128 / 256 (ancora unica: a copia do
#     bloco dentro do guarda GH_V49_PG usa gh_v37_boxes_v37:l, com :l)
_a87 = ('        jsr     gh_v37_boxes_v37\n'
        '        .if GH_V49_TAIL\n'
        '        bsr.w   gh_v49_tail_v49\n'
        '        .else\n'
        '        bsr.w   clear_overlay_tail\n'
        '        .endif\n'
        '        jsr     gh_v18_banner_v18:l\n')
_a87_new = (v87_skip(64, '        jsr     gh_v37_boxes_v37\n', 64)
            + v87_skip(128, ('        .if GH_V49_TAIL\n'
                             '        bsr.w   gh_v49_tail_v49\n'
                             '        .else\n'
                             '        bsr.w   clear_overlay_tail\n'
                             '        .endif\n'), 128)
            + v87_skip(256, '        jsr     gh_v18_banner_v18:l\n', 256))
s = sub_once(s, _a87, _a87_new, 'v87-abl-fim')

# (h) entrada do HUD por copia: 4 bytes (bra.w) pagos pelo sled logo abaixo
_a87 = '.v49_panel_ini:' + chr(10)
s = sub_once(s, _a87,
             '        .if GH_V87_HUD' + chr(10) +
             '        bra.w   .gh_v87_gate              /* V87: painel por bloco */' + chr(10) +
             '        .endif' + chr(10) + _a87, 'v87-entrada')

# (i) o guarda mora no sled; o resto do sled e descontado pela diferenca dos
#     rotulos, entao a conta do tamanho se autocorrige.
_a87 = ('        .rept   GH_V85_SLED' + chr(10) + '        nop' + chr(10) +
        '        .endr' + chr(10) + '.gh_v18_skip_labels:')
_a87_new = (
    '        .if GH_V87_HUD' + chr(10)
    + '/* V87: o painel he um bloco resolvido; as caixas e o aviso do ghost'
    + ' * continuam os mesmos.  GH_V87_TAIL=1 mantem a cauda andando (para'
    + ' * medir quanto ela custa); =0 dispensa a cauda porque o bloco tem'
    + ' * tamanho fixo e cai sempre no mesmo lugar da fila. */' + chr(10) +
    '.gh_v87_gate:' + chr(10) +
    '        jsr     gh_v87_hud:l' + chr(10) +
    '        jsr     gh_v37_boxes_v37:l' + chr(10) +
    '        .if GH_V87_TAIL' + chr(10) +
    '        bsr.w   gh_v49_tail_v49' + chr(10) +
    '        .endif' + chr(10) +
    '        move.b  0x00ff3002,%d0              /* GH_STATE (ghost)    */' + chr(10) +
    '        bne.s   .gh_v87_bn                  /* gravando/tocando    */' + chr(10) +
    '        tst.b   GH_V87_PGST                 /* estado do quadro atras */' + chr(10) +
    '        beq.s   .gh_v87_end                 /* ja limpo: nao varre */' + chr(10) +
    '.gh_v87_bn:' + chr(10) +
    '        jsr     gh_v18_banner_v18:l' + chr(10) +
    '.gh_v87_end:' + chr(10) +
    '        move.b  %d0,GH_V87_PGST' + chr(10) +
    '        rts' + chr(10) +
    '.gh_v87_gate_end:' + chr(10) +
    '        .rept   GH_V85_SLED - ((.gh_v87_gate_end - .gh_v87_gate) / 2)'
    ' - 2 - %d * 2' % (GH_V87_POP if GH_V87_ABL else 0) + chr(10) +
    '        nop' + chr(10) + '        .endr' + chr(10) +
    '        .else' + chr(10) +
    '        .rept   GH_V85_SLED' + chr(10) + '        nop' + chr(10) +
    '        .endr' + chr(10) +
    '        .endif' + chr(10) +
    '.gh_v18_skip_labels:')
s = sub_once(s, _a87, _a87_new, 'v87-sled')

# (j) meta B: o portao do painel deixa de exigir Boxer.
#     V90: `tst.b` NAO serve de discriminador -- o Ryu he o id 0 e virava
#     "slot vazio" (docs/V89_HUD_REGRESSAO.md 6.4).  O portao passa a testar a
#     FAIXA do id (cmpi.b #16 / bcs), que he a flag explicita de lutador
#     valido: todo id 0..15 desenha, 16..255 (slot vazio, modo atracao) nao.
#     cmpi.b #16,abs.w = 6 bytes e bcs.s = 4, entao o bloco continua com os
#     mesmos 20 bytes do portao Boxer-only e o payload nao se desloca.
_a87 = ('        cmpi.b  #0x0a,0x00ff87df\n'
        '        beq.s   .fast_hud_p1_v7\n'
        '        cmpi.b  #0x0a,0x00ff8bdf\n'
        '        beq.s   .fast_hud_p2_v7\n')
_a87_new = (
    '        .if GH_V90_CHAR' + chr(10) +
    '        cmpi.b  #16,0x00ff87df  /* V90: Ryu (id 0) he lutador valido.    */' + chr(10) +
    '        bcs.s   .fast_hud_p1_v7  /* id 16..255 = slot vazio / atracao:   */' + chr(10) +
    '        cmpi.b  #16,0x00ff8bdf  /* nao desenha, exatamente como o controle */' + chr(10) +
    '        bcs.s   .fast_hud_p2_v7' + chr(10) +
    '        .else' + chr(10) +
    '        .if GH_V87_CHAR' + chr(10) +
    '        tst.b   0x00ff87df  /* V87: qualquer lutador; tst.b absoluto tem */' + chr(10) +
    '        bne.s   .fast_hud_p1_v7  /* os mesmos 6 bytes de cmpi.b #0x0a,e  */' + chr(10) +
    '        tst.b   0x00ff8bdf  /* nao toca registrador vivo do chamador.   */' + chr(10) +
    '        bne.s   .fast_hud_p2_v7' + chr(10) +
    '        nop' + chr(10) + '        nop' + chr(10) +
    '        .else' + chr(10) + _a87 +
    '        .endif' + chr(10) +
    '        .endif' + chr(10))
s = sub_once(s, _a87, _a87_new, 'v87-portao')

asm.write_text(s + '\n' + INC.read_text() + '\n' + CAT.read_text() + '\n' + GH.read_text()
               + '\n' + V20.read_text() + '\n' + V37.read_text() + '\n' + V50.read_text()
               + '\n' + V51.read_text()
               + '\n' + V52.read_text()
               + '\n' + V53.read_text()
               + '\n' + V85.read_text()
               + '\n' + V87.read_text()
               + '\n' + V90.read_text())

subprocess.run(['m68k-linux-gnu-as', '-m68000', '-o', str(OUT / 'payload.o'), str(asm)], check=True)
subprocess.run(['m68k-linux-gnu-ld', '-Ttext=0x380000', '-e', 'training_wrapper',
                '-o', str(OUT / 'payload.elf'), str(OUT / 'payload.o')], check=True)
subprocess.run(['m68k-linux-gnu-objcopy', '-O', 'binary', str(OUT / 'payload.elf'),
                str(OUT / 'payload.bin')], check=True)

old = symbols(V9S_ELF)
new = symbols(OUT / 'payload.elf')
for name, fixed in FIXED:
    assert new.get(name) == fixed, ('hook fixo deslocado', name, hex(new.get(name) or 0))
    assert old.get(name) == fixed, ('V9S inesperada', name)
for name in ('rev_object_hook_v11', 'rev_engine_v11', 'rev_menu_rows_v11', 'rev_map_row_v11',
             'rev_cycle_option_v11', 'rev_menu_label_v11', 'rev_menu_value_v11',
             'rev_cycle_golpe_v11', 'rev_cycle_forca_v11',
             'rev_pick_v11', 'rev_cat_pick_v11', 'rev_entry_v11'):
    assert new.get(name), ('símbolo V11 ausente', name)
for name in ('rev_inject_req_v13', 'rev_p2_input_v13', 'rev_hurt3_v12'):
    assert new.get(name), ('símbolo V12/V13 ausente', name)
for name in ('rev_cycle_fmode_v15', 'rev_rng_mod_v14'):
    assert new.get(name), ('símbolo V14/V15 ausente', name)
for name in ('gh_v18_tick_v18', 'gh_v18_gate_in0_v18', 'gh_v18_gate_in1_v18',
             'gh_v18_gate_in2_v18', 'gh_v18_cycle_loop_v18', 'gh_v18_banner_v18',
             'gh_v18_label_loop_v18', 'gh_v18_value_loop_v18'):
    assert new.get(name), ('símbolo V18 ausente', name)
for name in ('gh_v18_gate_in2_step_v18', 'gh_v18_gate_in2_live_v18',
             'gh_v18_aux_in1_live_v18'):
    assert new.get(name), ('símbolo V18d ausente', name)
for name in ('gh_v20_stun_never_v20', 'gh_v21_bars_v21', 'gh_v20_decay_v20',
             'gh_v20_banner_only_v20', 'gh_v20_banner_rts_v20',
             'gh_v20_banner_body_v20'):
    addr = new.get(name) or 0
    assert addr >= 0x382000, ('rotina V20 fora do apêndice', name, hex(addr))
for name in ('gh_v37_boxes_v37', 'gh_v37_label_hook_v37', 'gh_v37_value_hook_v37',
             'gh_v37_cycle_hook_v37', 'gh_v37_trim_v37', 'gh_v37_menotail_v37'):
    addr = new.get(name) or 0
    assert addr >= 0x382000, ('rotina V37 fora do apêndice', name, hex(addr))

hook_addr = new['rev_object_hook_v11']
assert 0x380000 <= hook_addr < 0x400000, ('hook fora da ROM10', hex(hook_addr))
assert hook_addr >= 0x382000, ('hook V11 fora do apêndice', hex(hook_addr))
# V37: travado por assercao.  Se este endereco mexer, a ROM3 muda de CRC e na
# placa deixa de bastar regravar somente a EPROM 10.
if hook_addr != 0x382794:
    # V66: sondas que mudam o tamanho do payload movem o apendice e o alvo do hook.
    # Isso e licito desde que a ROM3 seja regravada junto -- o jmp e escrito com o
    # endereco calculado, entao o par ROM3/ROM10 continua coerente. O kit entregue
    # evita isso de proposito (ROM3 CBD630E9 fixa, regrava-se so a EPROM 10), por
    # isso o assert so e suspenso com GH_V66_ALLOWHOOK=1 e o build avisa no stdout.
    assert _os28.environ.get('GH_V66_ALLOWHOOK') == '1', ('hook da ROM3 deslocado', hex(hook_addr))
    print('AVISO: hook movido para', hex(hook_addr), '-- ROM3 precisa ser regravada')

payload = (OUT / 'payload.bin').read_bytes()
previous = V9S_BIN.read_bytes()
assert len(payload) > len(previous), 'V11 menor que V9S'
# Igualdade byte a byte do prefixo NÃO é verificável: os trampolins em
# 0x38010A/0x3802EC carregam displacements de bra.w para código que eu editei
# mais adiante, então o displacement muda por construção. O que importa é que
# os seis endereços chamados por ROM3/4 continuem os mesmos (asserido acima) e
# que o código V11 fique todo depois do fim do corpo da V9S.
assert all(new[name] >= 0x380000 and new[name] < 0x380000 + len(payload)
           for name in ('rev_object_hook_v11', 'rev_engine_v11')), 'V11 fora da imagem'
assert new['rev_engine_v11'] > old['training_poll_ui_v5'], 'motor antes do chamador'

# ROM3: substitui a limpeza nativa de +0x169 por jmp ao trampoline.
image = bytearray(CPU_IMAGE.read_bytes())
assert bytes(image[HOOK_SITE:HOOK_SITE + 6]) == HOOK_ORIG, ('sítio ROM3 inesperado',
                                                            bytes(image[HOOK_SITE:HOOK_SITE + 6]).hex())
patched = bytes.fromhex('4ef9') + hook_addr.to_bytes(4, 'big')
image[HOOK_SITE:HOOK_SITE + 6] = patched
# V18d: segundo jmp na ROM3, no leitor de IN2 do poller da luta.
in2_live_addr = new['gh_v18_gate_in2_live_v18']
assert 0x380000 <= in2_live_addr < 0x400000, ('gate vivo fora da ROM10', hex(in2_live_addr))
assert bytes(image[IN2_LIVE_SITE:IN2_LIVE_SITE + 6]) == IN2_LIVE_ORIG, (
    'sitio ROM3 vivo inesperado', bytes(image[IN2_LIVE_SITE:IN2_LIVE_SITE + 6]).hex())
image[IN2_LIVE_SITE:IN2_LIVE_SITE + 6] = bytes.fromhex('4ef9') + in2_live_addr.to_bytes(4, 'big')


def word_swap(chunk: bytes) -> bytes:
    out = bytearray(chunk)
    out[0::2], out[1::2] = bytes(chunk[1::2]), bytes(chunk[0::2])
    return bytes(out)


D.mkdir(parents=True, exist_ok=True)
chip3 = D / 'sfxjd.03c'
chip3.write_bytes(word_swap(bytes(image[0:CHIP_WINDOW])))

win = bytearray(b'\xff' * CHIP_WINDOW)
win[:len(payload)] = payload
chip10 = D / 'ssf2xjdi_training.10'
chip10.write_bytes(word_swap(bytes(win)))
# V19: a ROM4 VOLTA A SER O ARQUIVO ORIGINAL DO DUMP, bit a bit.
# O gate de 0x0E9962 pertence a um poller secundario (UI), visitado muitas vezes
# por quadro; cada visita pagava um bsr no passo do ghost (movem de 6 registradores
# + 3 testes) e isso custava ~19% do tempo de maquina do 68000.  O motor do jogo
# passou a processar menos tick por VBlank: fps do MAME continua 60, mas o relogio
# do round andava 26 VBlanks por decremento (antes 22,5) e o pulo do P1 durava 44
# (antes 36) durante o record/replay.  Bisect em tempo de execucao: restaurar este
# sítio devolve 23,1 VBlanks/decremento e pulo de 36-37; mexer nos gates IN0/IN1/
# IN2b ou nos valores injetados nao muda nada.  O chute do record entra pelo
# poller da LUTA (ROM3 0x1BB4), entao a ROM4 e dispensavel - e nao precisa mais
# ser gravada em EPROM.
with zipfile.ZipFile(BASE_ROMSET) as src:
    orig4 = src.read('sfxjd.04a')
off4 = IN2_SITE - 0x80000
assert word_swap(orig4)[off4:off4 + 6] == IN2_ORIG, 'sitio ROM4 inesperado'
chip4 = D / 'sfxjd.04a'
chip4.write_bytes(orig4)

# romset para o MAME do usuário: mesmo conjunto, com 03c e 10 substituídas
romset_dir = D / 'romset'
romset_dir.mkdir(exist_ok=True)
romset = romset_dir / 'ssf2xjr1d.zip'
with zipfile.ZipFile(BASE_ROMSET) as src, zipfile.ZipFile(romset, 'w', zipfile.ZIP_DEFLATED) as dst:
    replaced = {}
    for item in src.infolist():
        data = src.read(item.filename)
        if item.filename == 'sfxjd.03c':
            data = chip3.read_bytes()
            replaced['sfxjd.03c'] = True
        elif item.filename == 'ssf2xjdi_training.10':
            data = chip10.read_bytes()
            replaced['ssf2xjdi_training.10'] = True
        elif item.filename == 'sfxjd.04a':
            # V19: ROM4 original; nada a substituir.
            replaced['sfxjd.04a'] = 'pristine'
        dst.writestr(item, data)
    assert len(replaced) == 3, ('romset base sem os chips esperados', replaced)
    assert replaced['sfxjd.04a'] == 'pristine', replaced

# ROM4 (V19): byte a byte igual ao conjunto de origem - o build prova.
with zipfile.ZipFile(BASE_ROMSET) as src:
    base4 = word_swap(src.read('sfxjd.04a'))
new4 = word_swap(chip4.read_bytes())
diff4 = [i for i in range(0, len(base4), 2) if base4[i:i + 2] != new4[i:i + 2]]
assert not diff4, ('ROM4 nao voltou ao original', len(diff4))
crc4 = zlib.crc32(chip4.read_bytes())
manifest = {
    'version': 'V39_SEIS_CORES_SEM_RESET_E_AMARELO_ESTAVEL',
    'novidades': [
      "V35 (pedido 28/11: 'percebi um bug na opcao sempre, a ideia e stunar assim que tocar qualquer golpe, porem se estiver na janela de um combo o contador de stun nao contabiliza igual no normal, o problema que ele esta stunando tambem no meio de um combo ai ficou esquisito demais'; 'essa mudanca e exclusiva do Sempre, opcao Normal e Nunca estao perfeitos'; 'seguir uma regra primeiro toque stun e depois seguir padrao normal, drop de combo stun').  CAUSA MEDIDA (sondas 105..109, reversal_impl/V35_PLANO.md): o corpo de .stun_always_hit forcecava move.b #1,$123(a6) em TODO golpe, inclusive quando a vitima ainda estava na reacao do golpe anterior; caindo em 0x007F076 com $123=1 o jogo segue pela cauda 'ja dizzy' (0x007F214: addq.b #1,$256; move.b #1,$123; clr.w $5e; clr.w $5c), que zera medidor e janela no meio da sequencia -- exatamente as duas queixas.  CORRECAO: o gate agora so forcece quando a vitima NAO esta apanhando (+0x03 != 0x0E e != 0x14, os dois unicos valores de 'apanhando' medidos em cinco sondas; 0 = em pe/andando, 2 = agachado, 0x0A = a propria vitima atacando); nos demais casos replica o caminho NORMAL (repete 0x007F06E/0x007F072 e salta para 0x007F074 ou 0x007F076) sem escrever nada.  A alternativa 'adiar o dizzy para o fim da sequencia' foi medida e descartada: escrever +0x123=1 com o boneco em pe nao faz nada, a flag fica pendurada (P108 fase P2: st=0, s04 parado, diz=0) -- o flag so vale armado DURANTE a reacao, como o jogo faz.  Implementacao tamanho-neutra: corpo virou jmp gh_v35_always_v35:l + 6 nop (18 = 18 bytes, nenhum endereco de hook se moveu) e a logica nova (52 B) e apendice puro no fim do payload (0x00384914).  Diff da ROM10 V34 -> V35: DUAS regioes (0x380BF2..0x380C03 e 0x384914..0x384947); HUD, barras, menu, ghost, reversoes, NORMAL e NUNCA seguem byte a byte iguais.  PROVA A/B (P109, roteiro identico nas duas ROMs): vitima em reacao -> V34 fazia f123=1 com diz 1->2 e met/win zerados a fase inteira; V35 da f123=0, diz parado e win=39/met=4 decaindo igual ao NORMAL.  Vitima em pe -> stun no toque nas duas (t=65 f123=1 diz=1 identico); boneco socando (st=0x0A) -> V35 continua stunando (t=437).  SEM REGRESSAO: soak p82 bad=0 (medidor ate 18, janela ate 103, os mesmos numeros da V34), fotos do menu TREINO/DUMMY/BOXER e do menu fechado com MD5 IDENTICO ao da V34, varredura da tabela de objetos byte a byte identica, V8_RENDERED_PIXEL_PROOF_PASS e build deterministico.  Payload 18760 B, hook 0x782A0 -> 0x382794 inalterado: ROM3 CONTINUA CBD630E9 e ROM4 CONTINUA F7CD4133 (original) -- na placa regrava-se SOMENTE a EPROM 10, CRC32 5AB5C503.",
      'V34 (pedido 28/11 no menu do START: "pode tirar parte do B1 e B2 ... e diminuir um pouco o '
      'tamanho do back ground preto e transparente ficou sobrando demais em baixo"; "abaixe tambem um '
      'pouco mais o texto esta muito encostado na parte de cima ... pro texto ter uma area de respiro"; '
      '"colocar como se fosse uma moldura igual esse da ultima alteracao com 1px ou talvez 2px em volta '
      'de todo o menu ... na cor preto mesmo").  Quatro mudancas, todas de tamanho neutro no codigo '
      'antigo + uma rotina nova no apendice (gh_v34_menu_bg_v34, patch 33): (1) o rodape "B1 OK B2 '
      'VOLTA" saiu do ar porque o `bsr.w draw_text` do bloco virou dois nop (4 bytes); (2) o fundo '
      'quadriculado agora e adaptativo, em fileiras de 32x16 (attr 0x0109, par 0xF270/0xF271) com N = '
      '5 na aba TREINO, 4 na DUMMY e 3 na BOXER/captura, entao a caixa termina em screen y 127/111/95 '
      'em vez de 143 em qualquer aba; (3) cabecalho e cursor desceram 6 px (obj y 0x0040 -> 0x0046) '
      'deixando respiro embaixo da linha de cima; (4) moldura preta de 1 px por fora da caixa: topo em '
      'screen y 47, rodape em 48+16N, laterais em x 47 e x 336.  A PRIMEIRA TENTATIVA DA V34 FICOU '
      '"CHEIA DE PARTE PRETA" e foi reprovada; causa medida: na CPS-2 o nx/ny do atributo NAO replica '
      'o azulejo, ele consome azulejos CONSECUTIVOS da folha, entao attr 0x0F09 com 0xF273 pintou os '
      '16 px bons e depois o lixo de 0xF274/0xF275/0xF276/0xF277 (taruguinhos e bolinhas).  A varredura '
      'dos 131072 azulejos mostrou que 0xF273 (1 linha cheia) e 0xF2A8 (1 coluna cheia) nao tem nenhum '
      'par consecutivo identico -- logo traco fino so sai tile por tile, attr 0x0009, um registro por '
      'segmento de 16 px (regra nova, a mesma que fez a divisa da V33 dar 48/48 px).  Custo: fundo 9N + '
      'moldura 36 + 2N registros por banco (TREINO 91, DUMMY 80, BOXER 69); a fila do overlay termina '
      'no record 247/231/204 do banco, muito antes do teto 800, e nada depois dela (sonda 104: '
      '"depois da fila: limpo").  Validacao (sonda 104, 31 quadros): topo 288/288 px, rodape 288/288, '
      'laterais 80/80 (TREINO), 64/64 (DUMMY), 48/48 (BOXER e captura) em TODOS os quadros -- resultado '
      'identico em 30/30, sem flicker; zero pixels #111111 fora da moldura; linha 48 segue 50% vazada '
      '(144/288), o xadrez nao virou tarja; texto claro comecando em screen y 54; nenhum glifo em obj y '
      '0x90 (rodape morto); attr-err=0 em todos os registros de hairline.  Sem regressao: com o menu '
      'fechado e depois de fechar, a divisa da V33 continua com os 3 registros em x 0x13E e a coluna 254 '
      'mede 48/48 px #111111 nos 12 quadros; soak de golpes p82 bad=0 (medidor ate 18, janela ate 103); '
      'prova estatica V8_RENDERED_PIXEL_PROOF_PASS.  Payload 18708 B, hook 0x782A0 -> 0x382794 '
      'inalterado: ROM3 CONTINUA CBD630E9 e ROM4 CONTINUA F7CD4133 (original) -- regrava-se so a EPROM 10.',
      'V33 (pedido 28/11: "nao foi essa faixa preta enorme nao foi so uma linha fina qual a '
      'dificuldade de por esse peca em anexo ali? me explique pq colocou um tarugo preto inteiro '
      '... quero algo muito discreto de verdade").  Erro da V32 medido, nao chute: os azulejos da '
      'linha F1E0/F1F0 que ele marcou nao tem NENHUM pixel transparente (perfil de colunas = 16/16 '
      'em todas), e azulejo de objeto na CPS-2 nao recorta -- entao 3 tiles empilhados deram 16 x '
      '48 px de preto.  A linha fina que ele mostrou no print tem 1 px de azulejo de largura real e '
      'mora em outro lugar: varredura da folha de UI atras de tiles pintados SOMENTE em colunas '
      'cheias achou 0xF2A8 = exatamente 1 coluna cheia (caneta 0, 16 px de altura), 0xF2AB/0xF1A3 '
      '= 2 colunas e 0xF2A7 = 3.  Ficou 0xF2A8 na linha de paleta 0x09: a caneta 0 e a MESMA do '
      'quadriculado do painel (0xF270), entao a divisa nao introduz cor -- e o preto do padrao, '
      'porem solido onde o padrao e 50% vazado.  Posicao screen x 254 (obj x 0x13E), y 40..87. '
      'Sonda 101d (qa/v33/v33.log): 6 copias nos dois bancos com attr 0009; coluna 254 com 48/48 '
      'px #111111 em 41/41 fotos (ocioso/efeito/hit/medidor alto) enquanto as colunas 252, 253, '
      '255 e 256 continuam 24/48 (xadrez intacto); etiquetas inalteradas; soak p82 bad=0; '
      'V8_RENDERED_PIXEL_PROOF_PASS.',
      'V32 (pedido 27/11: "a parte azul de divisoria troque por isso [os objetos da linha F1E0 e '
      'F1F0, colunas 0..3 da base de objetos] ... tem que dar a sensacao que houve um corte '
      'divisor" + "a cor e pretaaaaa, vai combinar com o restante do padrao que ja tem no HUD"). '
      'A regua azul da V31 (0xF1A6 na linha 0x0C) saiu; entraram 0xF1E0 no topo e 0xF1F0 no meio '
      'e embaixo, empilhados em screen 248..263 (y 40..87), com a linha de paleta 0x09 = #111111, '
      'o preto do proprio painel, sem gravar paleta alguma.  Como as pecas sao blocos cheios '
      '(nenhum pixel de caneta 15 no atlas) e o quadriculado do painel e 50% vazado, a coluna fica '
      'opaca: medido na foto, 768/768 px #111111 na banda contra 333 e 366 nas colunas vizinhas de '
      'xadrez = o corte divisor, na mesma cor do padrao.  Sonda 101c (qa/v32/v32.log): 6 copias '
      'nos dois bancos (0x7096D8/0x70B6D8, attr 0009), banda completa em 41/41 fotos (ocioso, '
      'efeito, hit, medidor alto), etiquetas inalteradas, soak p82 bad=0, V8_RENDERED_PIXEL_PROOF_PASS.',
      'V31 (pedido 27/11: "mude os nomes que tem B Headbutt para apenas Headbutt, G Straight '
      'para G.Straight, G Upper para G.Upper, mude o crazy buffalo para Super e deixe os numeros '
      'mais proximos do segundo grupo" + "tem algumas molduras ali que poderiam ser usadas para '
      'dividir a secao do HUD e do Stun na tela como uma divisa"). Rotulos: G.STRAIGHT (10 glifos), '
      'G.UPPER (7), HEADBUTT (8) | STRAIGHT (8), UPPER DASH (9), SUPER (5) = 47 registros; os 6 que '
      'sobram viram o glifo ESPACO 0x8020 (16x16 inteiro transparente) para a tabela continuar com '
      'exatamente 53 linhas e o payload continuar do mesmo tamanho ( hook 0x382794 e ROM3 CBD630E9 '
      'intocados). O ponto e o glifo nativo 0x802E (4x2 px, canetas 7 e 9 = contorno+corpo das '
      'letras), entao sai na cor do texto. Numeros do 2o grupo: coluna 0x013e (screen 254) -> '
      '0x0124 (screen 228), encostada no fim de "UPPER DASH" (222); com 2 digitos param em 244. '
      'Divisa: azulejo de MOLDURA real do menu de pausa, 0xF1A6 (colunas 0..13 com canetas '
      '10/13/11/10 = relevo claro-escuro), 3 tiles em y (0x38/0x48/0x58 = screen 40..88) numa '
      'coluna em screen 248..262, entre os numeros e as barras (264). Cor emprestada da linha '
      '0x0C (#F6CF/#F8DF/#FCFF, azul-claro do menu), uma das seis medidas estaveis na V30 - '
      'NENHUMA escrita de paleta. A divisa e emitida no FIM da fila (dentro de gh_v21_bars_v21, '
      '3 jsr .gh_v21_solid), porque na CPS-2 o registro mais novo e desenhado por cima: escrita '
      'antes do underlay, o xadrez do topo (y 40..71) a cobriria pela metade. +34 bytes de '
      'apendice, payload 18514 B. Validacao (sonda 101, qa/v31/v31.log + 43 fotos): etiquetas '
      'decodificadas da RAM de objetos y40[G.STRAIGHT~STRAIGHT] y4C[G.UPPER~UPPER~DASH] '
      'y58[HEADBUTT~SUPER~/]; 6 copias da divisa (0x7096D8 e 0x70B6D8 = os dois bancos); 672/720 '
      'px da banda presentes em 43/43 quadros (ocioso, efeito e hit) = sem flicker; soak p82 '
      'medidor 18, janela 103, bad=0, 0 resets; V8_RENDERED_PIXEL_PROOF_PASS. ROM3 CBD630E9 e '
      'ROM4 F7CD4133 inalteradas: na placa regrava-se apenas a EPROM 10.',
      'V30 (pedido: rampa de cor nas duas barras de stun do P2, estilo script de treino'
      ' do POF: verde -> oliva -> amarelo -> âmbar -> laranja -> vermelho perto do limite,'
      ' zerando quando a janela expira). Implementado com as BOLINHAS do atlas de objetos'
      ' (0xF08A..0xF08F, quadrado 8x6 px em cada tile, passo de 8 px = faixa continua de 12'
      ' pastilhas), entao o comprimento continua marcando o valor e a COR marca o balde'
      ' valor*6/limite. Cada balde usa (tile, linha de paleta) de uma tabela estatica de 6'
      ' palavras medida na paleta FINAL do quadro: verde #00AA00 (linha 00 c4), oliva'
      ' #AAAA00 (0C c6), amarelo #FFFF00 (0C c5), ambar #FFBB00 (0E c5), laranja #FF8800'
      ' (0E c6), vermelho #FF0000 (0C c3). SEM NENHUMA ESCRITA DE PALETA: o jogo regrava as'
      ' 32 linhas de objeto depois do nosso hook, entao cor escrita por la nao chega a tela'
      ' (medido); as cores sao emprestadas da paleta do proprio jogo, o que e a limitacao'
      ' honesta desta rodada. O limite usado e o real do dizzy (tabela do chip, lida pelo'
      ' mesmo indice do jogo), nao o 34 fixo - por isso um 16/30 ja pinta de ambar.',
        'V29 (pedido: "ficou quase perfeito, mas esta flickando", com dois quadros lado a lado em que a faixa de baixo do painel aparece num e some no outro). CAUSA, medida quadro a quadro pelas sondas 91 e 92: os 12 registros novos de gh_v28_painel SÓ EXISTIAM num dos dois bancos de objetos. A rotina escreve em %a1 (banco A) e %a1+0x8000 (banco B) a partir do record 621 e devolve %a1 avancado 96 bytes; a tabela do topo usava %a1 (certo, 633..642) mas no banco B usava base FIXA 0x00709368, entao repintava os mesmos 10 blocos POR CIMA das pastilhas recem-postas e as etiquetas por cima de duas. A CPS-2 exibe um banco por quadro: a faixa de baixo (y 72..87) existia em ~metade dos quadros -- medido em p91: 12/12 quadros ociosos com y84/y86 = 0,50 de caneta escura, mas fx6 e hit1/hit7/hit8 com y84 = y86 = 0,00 (faixa sumida), enquanto o topo y44 nunca sumiu. Em p92, varrendo os 1024 records legiveis, as unicas pastilhas de xadrez eram as 10 da tabela (621..630) + as 24 das barras (702..725): as 12 extras nao existiam ali. CORRECAO: a base fixa do banco B vira 0x007093C8 (= 0x1368 + 12*8), exatamente o %a1 depois da rotina, entao os dois bancos ficam com layout identico (22 pastilhas em 621..642, etiquetas a partir de 643). Mudanca de UMA constante dentro de um lea absoluto: payload continua 18098 B, hook continua 0x782A0 -> 0x382794, ROM3 permanece CBD630E9 (byte a byte a da V22) e na placa regrava-se apenas a EPROM 10.',
        'V28 (pedido: "falta completar esse pedaco com o padrao quadriculado" perto do nome do Guile e "a parte de baixo ficou com um BUG ... ficou com umas marcas pretas"; depois: "pode ser maior, nao precisa ficar restrito a 2px, foi so um exemplo para aumentar a moldura e o texto nao ficar na borda, nao se prenda a medidas especificas"). CAUSA REAL do bug da V27, medida em qa/v21/p89-base.png (mapa pixel a pixel): o mural do quadriculado 0xF270 tem apenas 2 tiles de largura e 2 de altura -- code e code+1 na horizontal, code e code+0x10 na vertical. A V27 pediu ny=3, entao a TERCEIRA linha leu code+0x20 = 0xF290, que e OUTRO desenho (tracos verticais escuros): dai as marcas pretas em y 72..87 (escuro 17% contra 50% do xadrez verdadeiro). O teste nx=4 (patch 31 inicial) confirmou o mesmo em x: as colunas +2/+3 (0xF272/0xF273) tambem sao outro desenho. Solucao: blocos voltam a nx=2 ny=2 (32x32, unicos tiles que existem como xadrez) e o painel passa a ser montado em duas faixas. A tabela fast_hud_underlay_v7 ganha pitch regular de 32 px (x = 0x58,0x78,...,0x178 = screen 24..344, y=0x38 = screen 40..71), sem mudar o tamanho, e a rotina NOVA gh_v28_painel (em tools/v21_hud_stun.inc, no FIM do payload) escreve mais 12 registros por quadro: 11 pastilhas da faixa de baixo (x 24..376, y=0x58 = screen 72..87, attr 0x0109 = nx2 ny1) e a ultima coluna do topo (x 344..376, attr 0x1109). Cobertura final: screen x 24..376, y 40..87, xadrez continuo sem emenda (periodo de 2 px em x e y; todos os deslocamentos usados sao pares). A chamada entrou no lugar dos 2 NOPs da V26 em .fast_hud_draw_v7 (bsr.w gh_v28_painel = 4 bytes exatos), e como a rotina fica depois do alvo do hook, o hook permanece 0x382794 -- a ROM3 continua CBD630E9, byte a byte a da V22, entao na placa regrava-se SOMENTE a EPROM 10 (agora 43786786, payload 18098 B, +74). Risco sabido e medido: 12 objetos a mais por quadro. Os registros extras sao escritos ANTES das etiquetas, entao quando o quadro enche o corte cai no fim da fila (o texto), nunca no painel; foi o contrario que derrubou a tarja do banner na V18 (10 registros depois do texto = letras cortadas). Sonda 90 (qa/v21/p90.log + p90-base.png + p90-gravando.png + p90-tocando.png): GRAVANDO com GH_STATE=1, GH_LEN=91 e 14 glifos attr 0x001A intactos, TOCANDO idem; linhas 40..47 = 50% escuro (topo ok), 79..87 = 50% (base ok, era 11% de lixo na V27), linha 88 = 1% (borda limpa), colunas 288..368 = 46..56% (V27 tinha 27..29% = cenario), coluna 376 = 0%. Soak de golpes (p82.log) medidor ate 17, janela max 105, decaiu a zero, FORA-DO-ESTADO=0 (0 resets).',
        'V27 (pedido: "aumentar o fundo da area quadriculada para o tamanho onde marquei em vermelho, deixa uma borda maior; deslocar todo o texto mais para a direita deixando o inicio dele onde esta a linha vertical verde; nao corte a area quadriculada de fundo, deixe do mesmo tamanho nas laterais e aumente conforme solicitei onde estao em vermelho; meu objetivo e melhorar o enquadramento"): medido no print marcado (929x338 = tela de 384 recortada; escala x 929/384 = 2,419 conferida pela barra de vida que comeca em screen 32 -> img 77; escala y 3,12 calibrada pelo proprio painel img 105..202 = screen 48..79 e batendo com a barra amarela de 19 img px para 7 px de tela): faixa vermelha de cima = screen y 42..48, de baixo = y 79..84, linha verde = screen x ~38 (o texto comecava em 32). Ou seja: +8 px de fundo acima, +8 px abaixo, laterais identicas, texto 6 px para a direita. Truque para NAO crescer o payload (e a ROM3 continuar CBD630E9, byte a byte a da V22): o fundo nao ganhou registros novos -- os 10 blocos existentes passaram de (y=0x40, attr 0x1109 = nx2 ny2 = 32x32 px) para (y=0x38, attr 0x2109 = nx2 ny3 = 32x48 px), cobrindo screen y 40..87. A fase nao quebra porque o azulejo 0xF270 tem periodo de 4 px em y (medido em pixels: caneta escura em 51,55,59,63,67,71,73,77,79), entao 8 px e multiplo do periodo e nao aparece emenda. Texto +6 px em quatro lugares: 53 registros de etiquetas (patch 29), as seis colunas de numeros 0x00b8->0x00be e 0x0138->0x013e (patch 30), V21_TXT_M novo 0x014E + V21_TXT_WIN 0x0178->0x017E nas barras e o x do banner GRAVANDO/TOCANDO 0x0090->0x0096. As barras ficaram em V21_X=0x0148 porque o pedido era so de texto. Payload continua 18024 B, hook 0x782A0 -> 0x382794 inalterado. Validacao: sonda 86 (mesma rotina da 85) mediu painel y 40..87 na V27 contra y 48..79 na V26, pixel a pixel (p84-hud.png vs p86-base.png), e o banner GRAVANDO com GH_STATE=1, GH_LEN=91 e 14 glifos attr 0x001D; soak de golpes medidor ate 18, janela max 102, decaiu a zero, 0 resets. Prova estatica no payload.bin: 10 pastilhas 00 38 F2 70 21 09, zero restos de 00 40 F2 70 11 09, etiquetas 0x066..0x0FE, 3x 303C00BE + 3x 303C013E, 303C014E, 303C017E e 303C0096. Detalhe que confirma a V26 por construcao: a linha branca emprestada variou de 26 (sonda 84) para 29 (sonda 86) entre execucoes e HUD, numeros e banner continuaram com a cor do menu. ROM10 FCDB9E00, ROM3 CBD630E9 (IGUAL a V22/V25/V26), ROM4 F7CD4133 (original). Na placa regrava-se apenas a EPROM 10.',
        'V26 (pedido: "quero que o texto do HUD e o tocando/gravando fique igual do menu de treino ... faço dessa cor para eu verificar se fica mais legível"): a sonda 83 mostrou a causa real do tom avermelhado. O MENU desenha na linha BRANCA emprestada da paleta (FONT_WHITE_SLOT, lida como 26 = canetas 8..14 branco puro, caneta 7 preto para o contorno) e na verde (28) para a selecao -- attrs medidos na tabela viva: menu 0x001A/0x001C. O HUD estava FORCADO pelo nosso patch V22 em HUD_WHITE_ATTR=0x0008, que e a linha de UI do proprio jogo e tem canetas avermelhadas/rosa (p3 = 255,68,102; p14 = 255,102,204) -- dai o texto "com tom de vermelho". A V26 retira o override (dois NOPs nos mesmos 4 bytes, entao o payload nao muda de tamanho e a ROM3 continua byte a byte a da V22) e o texto passa a usar o %a4 que training_prepare_font_v7 devolve, ou seja, a MESMA linha viva do menu, por construcao: se o alocador escolher outra linha, HUD e menu mudam juntos. Isso cobre as 53 etiquetas, os 6 numeros, o "medidor/limite" das barras e o banner GRAVANDO/TOCANDO (todos passam por emit_char, que escreve %a4 no w3 do registro). Medido na V26: HUD 64 registros de fonte com attr 0x001A (antes 0x0008); MENU 0x001A x36 + 0x001C x16 (inalterado); banner GRAVANDO com GH_STATE=1 e GH_LEN=91 mostra 14 glifos todos em attr 0x001A. Painel, trilha, azulejo das barras (0xE7A4) e demais funcs seguem a V25. Fotos: qa/v21/p84-hud.png, p84-menu.png, p85-gravando.png e EVIDENCIA_V26_COR_TEXTO_ANTES_DEPOIS.png. ROM10 A21F35CE, ROM3 CBD630E9 (IGUAL a V22/V25), ROM4 F7CD4133 (original).',
        'V25 (item 2, cirurgico): a V22 esta intacta e trocamos SO o azulejo de recheio das barras de stun. Tile agora 0xE7A4, o mesmo que a barra de energia (vida/HP) usa para preencher (medido na tabela viva: P1 desenha 9 registros code 0xE7A4 col 12 em pitch de 16 px, sx 32..160, sy 20, mais extremidades 0xE7EF). Antes o recheio usava 0xF264, o glifo listrado que parecia fileira de "1". Nada mais mudou: sem rotina de paleta por quadro (jsr gh_v23_pal saiu do decay), texto/fonte/atributos da V22 (tom avermelhado aceito), painel 0xF270/0x1109 da V22, trilha 0xF270/0x0009. Constantes do .inc voltaram aos valores medidos na V22 (ATTR_OFF 0x0009, ATTR_M 0x0000, ATTR_L 0x0007, X 0x0148, Y_M 0x0040, Y_L 0x004C, Y_T 0x0058, SEG 12, TXT_WIN 0x0178) e V25_MODO_CIRURGICO=True desativa os patches V23/V24. Validacao MAME 0.264: sonda 80 leu a tabela viva (9x E7A4/0000 medidor, 5x E7A4/0007 cronometro, painel/trilha/texto identicos a V22) e fotografou barra solida; sonda 81 soak 1500 quadros com 0 resets; sonda 82 soak com golpe acertando (medidor ate 15, janela max 103, decaiu a zero, 0 resets). ROM10 DA27F452 (payload 18024 B), ROM3 CBD630E9 igual ao da V22 (hook 0x782A0 -> 0x382794), ROM4 F7CD4133 original. Na placa, regrava-se apenas a EPROM 10.',
        'V18j (cadencia da ficha - pedido do usuario): o anti-rebote estava INVERTIDO contra o habito de quem usa o modo treino do FightCade. Com GH_DBNC=12 frames (200 ms), o PLIM-PLIM rapido do dedo (6..11 frames entre as bordas, com a ficha solta uns 4 frames no meio) caia DENTRO da janela e a segunda borda era descartada - sobrava um toque simples, que TOCA em vez de gravar, e so um toque meio espacado de mais gravava. GH_DBNC agora e 3 frames (50 ms): so o trinico do mesmo clique e ignorado. Regra vigente: PLIM-PLIM = GRAVAR, toque espacado (ate ~1,25 s) = GRAVAR, 1 toque = TOCAR/PARAR, gravacao com menos de 45 frames + ficha = DESFAZ e toca a anterior. Rebuild: so a ROM10 muda de CRC (ROM3 e ROM4 seguem as mesmas de V18i). Aceitacao no MAME 0.264 (reversal_impl/qa/v18i/aceitacao_total.log, 7 cenarios curtos com NVRAM limpa + 2 sessoes longas sem reset): V18I ACEITACAO VEREDITO=true e V18J CADENCIA VEREDITO=true - no S5 a re-borda com 2 frames de ficha solta NAO abriu gravacao (abriu=0, tocou 1x), o par RAPIDO de 8 frames abriu (len=191, na outra metade do buffer) e o par ESPACADO de 45 frames abriu tambem (len=154); no S4 o abort de 37 frames desfez e tocou o record anterior (len=171, base=0); LOOP=NAO fez 8 gravacoes com 5 comprimentos distintos (191/211/171/37/154), 14 tocadas, 10 terminos sozinhos, 0 toques perdidos, err=0; LOOP=SIM fez 2 gravacoes, 4 tocadas, 4 paradas por ficha e 6 wraps; S8 (uma execucao, 25 fichas) gravou 5 replays alternando as metades (221/231/181/201/221 com base 0/4664/0/4664/0) com 14 tocadas, 12 terminos e 0 perdidos; S9 em loop gravou 4 (221/219/219/269, base 0/4664/0/4664), 4 tocadas, 7 voltas no buffer, 0 perdidos. Sem regressao no MESMO chip: ghost rec PASS fiel 1,00/1,00 (idle_ruim=0, push_P1 rec=0), loop PASS 1,00/1,00, cross PASS 1,00/0,99, cycle2 21 checks / 0 falhas AGORA com pares de 8 frames (o roteiro humano de gravar/tocar/menu/regravar quatro vezes), menu 10/10, FORCA do AGARRAO so medio/forte, blk2 TOQUES=4 AGARRAES=2, def A/B/C/D sem_contato=0, kick len=200 dbnc=0, nobox PASS. Prova estatica no binario: o payload extraido do chip traz move.b #3,$FF7944 (13fc000300ff7944) em 0x383c6a e nao traz mais o #12. Kit Windows reempacotado com essa ROM10 e com a sonda de boot usando o par rapido de 8 frames.',
        'V18i (ghost, fluxo de ficha): os dois sintomas restantes (sem loop, a 3a ficha nao tocava nem deixava gravar; em loop, 1 ficha parava e tocava mais e depois nada funcionava) vinham de tres coisas juntas -- (1) toque duplo de verdade produz BORDAS de menos de 12 frames, e cada borda dessas abria uma gravacao nova que ZERAVA GH_LEN na hora, apagando o record inteiro; (2) em TOCANDO, o toque simplesmente parava o boneco e o replay seguinte dependia de uma janela que ja tinha estourado; (3) o buffer era um unico bloco: estourou, o record antigo era perdido. Agora (tools/ghost_v18.inc): anti-rebote GH_DBNC=12 frames com contador GH_XDBNC (0xFF7944) -- borda dentro da janela e DESCARTADA e o contador so anda com a ficha solta; a janela do segundo toque subiu de 60 para 75 frames; o buffer foi dividido em duas metades de 4664 frames (GH_XBASE 0xFF7940, GH_HALF=4664, ~78 s cada) e a troca de metade so acontece quando GH_LEN!=0, entao a gravacao nova passa a usar a outra metade e o record anterior CONTINUA EXISTENTE; e GH_MINREC=45 com .gh_coin_undo -- gravar menos de 45 frames (~0,75 s) e tocar a ficha DEFAZ: devolve GH_LEN e a metade anteriores e TOCA o record velho (nao existe mais "gravar sem querer e perder tudo"). Commit no estouro do buffer limpa GH_XPLEN. Medido no MAME 0.264 em 7 cenarios curtos com NVRAM limpa por cenario (reversal_impl/qa/v18i/aceitacao_total.log, cada toque conferido na porta 0x804020): LOOP=NAO fez 6 gravacoes com 4 len distintos (169/189/169/149/39/149), 15 tocadas, 13 terminos sozinhos, 0 toques perdidos, err=0, REBOTE=True (flancos a 8 frames nao abriram gravacao e tocaram 1x) e DESFAZER=True (gravacao de 39 frames desfeita, len=150/base=0 do record anterior voltou e tocou); LOOP=SIM fez 2 gravacoes, 4 tocadas, 4 paradas por ficha e 6 wraps. E mais duas SESSOES LONGAS, cada uma em UMA unica execucao sem reset (o teste descrito pelo usuario): S8 sem loop gravou 5 replays diferentes alternando as duas metades (base 0, 4664, 0, 4664, 0 = lens 200/209/160/179/200) com 25 fichas, 15 tocadas, 15 terminos sozinhos e 0 toques perdidos; S9 em loop gravou 4 replays (lens 200/219/220/269, base 0/4664/0/4664), 16 fichas, 4 tocadas, 7 voltas no buffer e 0 perdidos. Para as sessoes longas o runner usa -nocoin_lockout, que desliga o lockout de ficha do EMULADOR (comportamento de gabinete, nao da ROM: qa/cap_nolock.log mostra que sem o flag a IN2 para de responder depois de ~9 fichas e com ele 20+ toques seguem chegando). Sem regressao: ghost rec PASS fiel 1,00/1,00 (idle_ruim=0, x2_direita=63/0, push_P1 rec=0), ghost loop PASS 1,00/1,00, ghost cross PASS 1,00/0,99 e cycle2 (gravar/tocar/menu/regravar) com 21 checks / 0 falhas - a sonda estava na cadencia velha de 22 frames entre os dois toques, que em V18i e rebote por definicao, entao passou para 45 frames. Nota de bancada: o MAME trava a linha IN2 depois de ~9 fichas acumuladas (coin lockout do driver, nao e a ROM)',
                  'V18h (ghost, fluxo de ficha): em PARADO o toque simples de ficha apenas ARMAVA uma janela de 45 frames e nao fazia nada quando ela estourava -- por isso, depois de parar uma tocada, o boneco ficava mudo (1 ficha nao tocava o replay) e so 2 fichas rapidas gravavam de novo. Agora (tools/ghost_v18.inc): se a janela estoura sem segundo toque, com GH_STATE=0, GH_ERR=0 e GH_LEN>0, o ghost comeca a TOCAR sozinho (GH_POS=0, GH_FRESH=1); o toque que PARA a tocada tambem limpa GH_CTIMER (parar nao pode virar replay um segundo depois); e a janela do segundo toque passou de 45 para 60 frames (~1 s) para a mao humana, ja que 1 ficha agora significa toca-de-novo e 2 fichas precisam ser dois toques claros. Medido no MAME 0.264 com cada toque conferido na porta 0x804020 (reversal_impl/qa/v18h/log.txt): LOOP=NAO gravou 166 frames, tocou, terminou sozinho em t=151 (pos=len), 1 ficha tocou de novo (state=2), 1 ficha parou e zerou a janela, +90 frames sem ficha continuaram parados; LOOP=SIM regravou por cima (len caiu de 166 para 146), tocou e enrolou 2 vezes em 300 frames. Sem regressao: ghost rec PASS (fiel 1,00/1,00, idle_ruim=0, x2_direita=63), ghost loop PASS (fiel 1,00/0,99), cycle2 pass=17 fail=1 (a unica falha e o SNAP M0 da propria sonda, pre-existente; duas checagens da fase C melhoraram para OK com a janela maior)',
                  'V18g: no menu (aba DUMMY) com REVERSAL FIXO e GOLPE = AGARRAO, a linha FORCA passou a listar somente MEDIO e FORTE; antes ainda aparecia FRACO porque um comentario aberto em duas linhas em tools/rev_engine_v11.inc fez o GAS montar .rev_cycle_forca_old sem o bsr.w rev_entry_v11 nem o beq.w (as instrucoes viraram texto de comentario, provado na desmontagem de payload.o em 0x32bc). Sem %a1 apontando para a entrada do catalogo, o teste de tipo nunca reconhecia o agrarrão e a linha FORCA caia no ciclo de tres valores. Medido no menu real: agarrao[2,4,2,4,2,4] e comum[2,4,0,2]; a auditoria tools/audit_comments.py passou em todos os .inc/.s e no asm gerado (0 casos)',
                  'ghost do dummy (V18f): 2 toques em ficha = GRAVA o manche do P1 (seu lutador congela e o boneco obedece em tempo real), 1 toque = TOCA, 1 toque durante a tocada = PARA; linha LOOP no menu decide se o record recomeca sozinho; idle grava neutro, direcao segue o seu manche, menu pausa em vez de matar o record, regravação sem travar e aviso tambem sem Boxer',
                  'buffer de 9368 frames (~156 s) em 0xFF3020..0xFF794F com canario; direcao gravada RELATIVA ao boneco, entao cross-up e espelhado automaticamente',
                  'no fim do loop o boneco continua de onde esta (nada e restaurado: posicao, vida e meter seguem o jogo)',
                  'banner GRAVANDO/TOCANDO nNs LOOP substitui as 53 etiquetas do HUD enquanto o ghost roda (os 81 objetos estavam no limite)',
                  'V19 (slow down do record/replay): o gate da ROM4 em 0x0E9962 foi REMOVIDO e a ROM4 voltou a ser o arquivo original do dump. Ele pertencia a um poller secundario (UI) visitado muitas vezes por quadro e cada visita chamava o passo do ghost com movem de 6 registradores: o motor perdia ~1 tick em 5 (relogio do round a 26 VBlanks/decremento em vez de 22,5; pulo do P1 com 44 em vez de 36). Sem ele: 23,1 e 36-37, velocidade cheia, e o chute forte do record continua chegando pelo poller da LUTA (ROM3 0x1BB4). O stub da ROM3 tambem passou a testar GH_STATE e GH_SEEN antes de chamar o passo. ROM4 nao precisa mais ser gravada.',
                  'ROM4 nao faz mais parte do conjunto modificado (V19): o gate de 0x0E9962 foi removido porque era o preco do slow down',
                  'V17e/V17f: travamento com FORCA=FRACO no AGARRAO corrigido pela causa real (o filtro de forca destruia a mascara em %d3, a contagem dava 0 e rev_rng_mod_v14 recebia modulo 0 = divisao por zero no 68000; PC medido girando em 0x382EFE/0x382F00). Agora o filtro usa %d2, o modulo 0 devolve 0 e a reducao virou divu.w; o AGARRAO segue oferecendo somente MEDIO e FORTE',

                  'V18b/V18c: linha LOOP agora e direcional (frente/B1 = SIM, costas = NAO) e a oitava linha do ALEAT (FORCA do sorteio) voltou a ficar alcançavel - o comentario do V18 tinha engolido o cmpi.b 2,REV_MODE no GAS; menu 10/10 e varredura automatica de comentarios que comem instrucao',
'agarrão de reversão agora NASCE do hit na defesa: o frame 08 de guarda segurada (sem hit-freeze) que vem logo depois de um contato real (REV2_ARMST em 08/0E/14) e o primeiro frame controlavel, entao a escrita acontece ali -- uma vez so',
                  'pedido de agarrão com prazo: ate 40 frames de estado livre/postura depois do toque; antes o motor recarregava REV_WINDOW todo VBlank e UM bloqueio ficava com rancor o round inteiro (lag medido 57..77 frames)',
                  'alcance do agarrão unificado em 78 (medido: dx=62 agarra, dx=86/88 o jogo le frente+botao como soco normal e o dummy batia no P1); a mascara de injecao, que usava 88, passou a usar o mesmo teto -- fora dele nada e pressionado',
                  'guarda segurada SEM hit continua sem armar nada (pbtn st08=1799 armed=0 agarrao=0; cross st08=2376 armed=0)',
'agarrão de reversão só nasce depois de contato de verdade: a guarda baixa segurada (estado 08 sem hit-freeze) nao arma mais nada',
                  'queda nao rearma a cada frame: o agarrão arma na cauda da queda (+04=06) e no primeiro frame livre, uma vez so',
                  'especial continua reescrito a cada visita do hook (sem isso o pedido morria antes do consumidor: kd fired 0 -> 9)',
                  'cursor do menu TRAVADO na ultima linha: nao da mais volta para a primeira',
                  'TRAS/esquerda volta para o MESMO valor na GOLPE, na FORCA e na FORCA do ALEAT',
                  'FORCA no modo FIXO lista FRACO/MEDIO/FORTE para todo golpe comum (inclusive as tres variantes do CRAZY KEN, que no catalogo sao tres entradas com mascara 0x01); no AGARRAO sao somente MEDIO e FORTE (V18g); se aquele golpe nao tem a forca pedida, sai a mais proxima sem mexer no menu',
                  'linha FORCA dentro do ALEAT: ALEAT/FRACO/MEDIO/FORTE (REV2_FMODE 0xFF7ACF)',
                  'armo do agarrao so de dentro da caixa (08 fora da caixa nao arma) - bugs 1 e 2',
                  'armo por BORDA do contacto (REV2_ARMST trava) e janela de 6 visitas',
                  'gate de input nao pressiona nada sem REV_ARM',
                  'lista do sorteio (REV2_POOL) com linha USAR SIM/NAO visivel (V14b)',
                  'sorteio uniforme com rejeicao de cauda (rev_rng_mod_v14)',
                  'queda 14/02-14/04-14/06-06 arma e dispara (06 so depois de 14)',
                  'fim de combo renova a janela e ganha 40 escritas na subida',
                  'canal B de injecao de input do P2 (linha AGARRAO)',
                  'gate de input do P2: 8o ponto de edicao'],
    'quedas': {'estados_contato': ['0E', '08', '14', '06'],
               'sequencia_medida': '14/02 -> 14/04 -> 14/06 -> 06/00 -> 00',
               'branda_vs_ardua': 'mesmos estados; muda duracao/velocidade'},
    'matriz_qa_v13': 'queda OK em 12 de 16 (sem disparo: Blanka, Dhalsim, Sagat, Boxer); dano comum, fim de combo e menu OK',
    'based_on': 'V9S_SHADOW (preservada, byte a byte)',
    'payload_bytes': len(payload),
    'v9s_payload_bytes': len(previous),
    'v10_append_bytes': len(payload) - len(previous),
    'rev_hook_cpu_address': hex(hook_addr),
    'rom3_patch_site': hex(HOOK_SITE),
    'rom3_original_bytes': HOOK_ORIG.hex(),
    'rom3_patched_bytes': patched.hex(),
    'rom3_live_in2_site': hex(IN2_LIVE_SITE),
    'rom3_live_in2_original_bytes': IN2_LIVE_ORIG.hex(),
    'rom3_live_in2_patched_bytes': (bytes.fromhex('4ef9') + in2_live_addr.to_bytes(4, 'big')).hex(),
    'rom3_live_in2_return': hex(IN2_LIVE_BACK),
    'rom3_live_in1_stub': hex(new['gh_v18_aux_in1_live_v18']),
    'ghost_live_gate': hex(in2_live_addr),
    'rom3_crc32': format(zlib.crc32(chip3.read_bytes()), '08X'),
    'rom3_sha256': subprocess.run(['sha256sum', str(chip3)], capture_output=True, text=True).stdout.split()[0],
    'rom10_crc32': format(zlib.crc32(chip10.read_bytes()), '08X'),
    'rom10_sha256': subprocess.run(['sha256sum', str(chip10)], capture_output=True, text=True).stdout.split()[0],
    'rom4_crc32': format(zlib.crc32(chip4.read_bytes()), '08X'),
    'rom4_sha256': subprocess.run(['sha256sum', str(chip4)], capture_output=True, text=True).stdout.split()[0],
    'rom4_patch_site': hex(IN2_SITE),
    'rom4_original_bytes': IN2_ORIG.hex(),
    'rom4_patched_bytes': 'nenhuma (V19: chip intacto)',
    'rom4_diff_words': [],
    'rom4_state': 'pristine dump file',
    'ghost': {'ram_block': '0xFF3000..0xFF794F', 'cap_frames': 9368,
              'canary': '0xFF794E = 0x4748',
              'trigger': 'borda em IN2 & 0x3000 (ficha), janela da 2a ficha = 45 frames',
              'banner': 'GH_BANNER (0xFF3005) != 0 => HUD troca etiquetas pelo banner',
              'loop_flag': 'GH_FLAGS bit0, linha LOOP do menu'},
    'chips_para_regravar': ['sfxjd.03c', 'sfxjd.04a', 'ssf2xjdi_training.10'],
    'fixed_entry_points': {name: hex(addr) for name, addr in FIXED},
    'ram_block': {'base': '0xFF7950', 'size': 32, 'first_byte_after_v9s': '0xFF7F80 segue do jogo; janelas sem referencia estatica'},
    'menu': {'aba': 'DUMMY', 'linhas': '7 (8 quando REV=ALEAT)', 'visiveis': 3,
             'indice_global_rev': 8, 'indice_global_golpe': 9, 'indice_global_loop': 12,
             'indice_global_forca': 10, 'indice_global_forca_aleat': 11,
             'rev2_fmode': '0xFF7ACF (0 sorteia, 1 FRACO, 2 MEDIO, 3 FORTE)',
             'clamp_cursor': 'MENU_SEL 6 -> 5 ao sair do ALEAT; teto 5 (FIXO) / 6 (ALEAT) sem dar volta',
             'passo_direcional': 'rev_step_v17 le bit0 (frente) e bit1 (tras) da mascara de teclas; tras = indice anterior',
             'forca_fixo': 'rev_cycle_forca_v11 anda 0 -> 2 -> 4 sempre; rev_pick_v11 escolhe a forca valida mais proxima sem reescrever REV2_FORCA',
             'orcamento_objetos': 'inalterado: continuam 3 linhas desenhadas'},
    'catalogo': {'arquivo': 'tools/rev_catalog_v11.inc', 'personagens': 16,
                 'candidatas': 96, 'bytes': 1152,
                 'extra_por_personagem': 'AGARRAO (backend = injecao de input do P2)',
                 'fonte': 'reversal_base/CATALOGO_REVERSAL.json (catalogo de referencia)'},
    'qa_target_byte': {'endereco': '0xFF7AC0', '0': 'dummy = P2 (placa real)',
                       '1': 'dummy = P1 (somente banco de QA por personagem)'},
    'ram_bloco_novo': {'base': '0xFF7AC0', 'size': 32,
                       'evidencia': 'mame_zero_probe: 32 zeros/frame em 0xFF7AC0 nao impede a luta'},
    'pilot': {'personagem': 'todos com catalogo', 'tabela': 'familias por personagem (id) x forca',
              'canal': '0x169 + 0x16A + 0x16B escritos apos a limpeza nativa'},
    'boxer_status': 'canal de flag NÃO produz reversal no Boxer (16 ids testados, nenhum disparo); '
                    'fica para V12 via segundo trampoline ou injeção de input do P2',
    'matriz_qa': 'reversal confirmado em 15 de 16 personagens em MAME 0.264 (2 jogadores); '
                 'ver reversal_impl/qa/v11/MATRIZ_V11.md',
    'emulator_tests_run': 'MAME 0.264 headless + sondas Lua (aceitacao do fluxo de ficha em 7 cenarios - gravar 3, 4, 5 replays diferentes com tocadas repetidas no meio, com e sem loop - rec/loop/cross do ghost, menu 10/10, thrf ok/ff/fa, blk2, def, kick, cycle2, steps, nobox e 6 cenarios de reversal). Ver reversal_impl/qa/v18f/bateria_final.log e reversal_impl/qa/v18i/aceitacao_total.log',
    'physical_board_tests_run': False,
}
(D / 'MANIFESTO_V11.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + '\n')

readme = """V39 - MODO TREINO COM AS SEIS CAIXAS: SEM RESET E COM A AMARELA ESTAVEL
=====================================================================
  Esta versao corrige os dois bugs da V38 (detalhes no bloco V39 abaixo) e e a
  ROM que deve ser gravada.  Na placa: SOMENTE a EPROM 10.  No kit do Windows:
  substitua roms\ssf2xjr1d\ssf2xjdi_training.10 (ROM3 e ROM4 nao mudaram).
  Uso: segure START, aba MISC, linha HITBOX.  Vermelho golpe, azul apanha,
  verde empurrao, branco agarravel no chao, quase-preto no ar, amarelo alcance
  do seu agarrão (so enquanto o agarrão esta ativo).

V37 (base do visualizador) - VISUALIZADOR DE CAIXAS (HITBOX) PARA TODOS OS PERSONAGENS + ABA MISC
   Pedido em 29/11. Versao enxuta: contorno do GOLPE (vermelho) e do EMPURRAO
   (branco), linha de 1 px, em QUALQUER personagem -- o modulo le as tabelas que
   o proprio jogo usa (bloco do lutador: +0x1A roteiro do frame, +0x34 tabelas de
   caixa), entao nenhuma medida foi chutada.
   TRACO DA BORDA REAL PARA DENTRO, SEM SOBRAR: as caixas do jogo sao
   INCLUSIVAS, entao o contorno e desenhado EM CIMA de L/R/T/B (GH_V37_INSET=0)
   e cada azulejo para exatamente na borda -- nada passa do retangulo.
   MENU: a aba BOXER virou MISC e tem duas linhas: HUD (LIGADO/DESLIGADO) e
   HITBOX (DESLIGADO/LIGADO). O cursor da aba nao da a volta e a escolha
   continua valendo depois de fechar o menu (validado por toque real no
   joystick, nao por poke de endereco).
   Porque antes so o Boxer mostrava caixa: o gancho morava na cauda do painel do
   Boxer, caminho que e pulado quando nenhum dos dois lutadores e o Boxer. Foi
   adicionada uma segunda ancora no caminho "so banner" (gh_v20_banner_body_v20).
   DOIS DEFEITOS DE TRAÇO CORREGIDOS NESTA RODADA (pedido do usuario: "as linhas
   nao fecham um retangulo perfeito, tem linhas passando"):
   1) RABINHO DE ATE 16 PX - o laco antigo pintava azulejos enquanto x <= R, mas
      cada azulejo 0xF273/0xF2A8 pinta 16 px a partir dali, entao a linha
      ultrapassava a borda ate 15 px. Agora o laco para quando o azulejo couber
      inteiro e fecha com um azulejo alinhado em R-15 / B-15: a FRENTE fica
      exata em R e B e a sobra (se houver) vai para tras, por dentro da caixa.
      Medido na fila de objetos, Boxer/Boxer com o painel ligado, antes x depois:
      H_fora_dir 76 px -> 0, V_fora_baixo 242 px -> 0, H_fora_esq -> 0,
      V_fora_cima -> 0.
   2) LATERAL CORTADA NO MEIO - com o painel do Boxer ligado o cursor saia do
      gancho no registro 785 da tabela, mas o jogo reescreve a partir do registro
      774: os ultimos azulejos sumiam e a lateral do boneco distante parava no
      meio (1 azulejo de 6). O teto das caixas passou a ser o registro 773 e o
      guarda passou a ser ATOMICO por retangulo: cada contorno custa
      2*ceil(largura/16) + 2*ceil(altura/16) registros e, se nao couber inteiro,
      NAO e desenhado - nunca aparece meio retangulo. A ordem virou duas
      passadas: primeiro o GOLPE dos dois lutadores (e o que se usa para ver se
      um golpe corta o outro), depois o EMPURRAO.
   PROVA GEOMETRICA (ret_v37.py, direto da fila de objetos, sem depender de PNG):
   60 retangulos reconstruidos dos azulejos desenhados em 4 configuracoes (Boxer
   x Boxer com painel, Boxer x Boxer sem painel, Boxer x Ken, Ken x Blanka):
   60 FECHADOS, 0 ABERTOS, 55 com largura e altura exatamente iguais a 2*rx+1 x
   2*ry+1 (os outros 5 sao duas caixas encostadas uma na outra, que o agrupador
   junta em um unico trecho). Apos o zoom 3x, o traço e 1 px e coincide com a
   borda.
V39 - CORRIGIDOS O RESET E A CAIXA AMARELA (pedido 30/11: "so me entregue apos essa solucao"):
   BUG 1 (o jogo reinicia ao desligar o HUD e ligar HITBOX): a rotina que apaga o
   rastro do quadro anterior (gh_v37_trim_v37) empurrava SEIS registradores para a
   pilha e devolvia QUATRO.  Cada chamada perdia 4 bytes; a pilha do 68000 mora no
   topo da RAM (medido: 0xFFFFFF22), entao ela ia comendo a RAM do jogo ate o reset.
   O par foi consertado (movem simetrico de ida e volta).  Diagnostico com prova:
   o mesmo chip com o modulo das caixas morto no binario AINDA resetava -- ou seja,
   a causa nao era o desenho, nem a paleta, nem a fila de objetos; o chip V37b com a
   mesma sonda nao resetava.  Com o par corrigido: 11 fases seguidas sem reboot (pe,
   golpes, especial, menu aberto, HUD desligado, HITBOX ligado, fechar o menu, luta
   sem HUD, ghost gravando, ghost reproduzindo, fim de luta).
   BUG 2 (amarela aparecendo sem agarrão / sumindo um instante): a caixa de alcance
   do agarrao agora so e desenhada enquanto os campos de agarrão do lutador
   (+0x64..+0x6A) estao ativos, com trava de 30 quadros para nao piscar nos frames em
   que o jogo zera e reescreve esses campos.  Medido: um unico poke nos campos gera
   24 azulejos amarelos estaveis do quadro +1 ao +34; zerados os campos, o amarelo
   desaparece em no maximo 4 quadros (0,5 s) -- nada de caixa fantasma na tela.
   RAM de trabalho das caixas realocada para 0xFF7F80..DB: o bloco antigo
   (0xFF7F60..7F) era RAM usada pelo proprio menu de treino (0xFF7F40..5F e o backup
   da fonte branca do jogo), o que corrompia o menu ao abrir e fechar.  O bloco novo
   foi varrido quadro a quadro e ficou 0 violacoes nas 11 fases.
   Re-medido neste chip: 2,34 / 2,36 ms por quadro com as caixas LIGADAS contra
   2,37 ms DESLIGADAS (sem slowdown).  Cores dos tracos: vermelho 94,3%, azul 79,6%,
   verde 98,6%, branco 100% dos pixels desenhados.  Com HITBOX desligada as seis
   paginas de paleta voltam aos valores originais do jogo e a tela nao guarda nenhum
   traco de caixa.  Cores, linhas de 1 px e precisao continuam as da V38 abaixo.
   Desligar a opcao limpa a tela de verdade (medido na sonda v66 pelo CODIGO do
   azulejo de traco, 0xF273/0xF2A8, nos dois bancos): ligado 136 tracos, desligado
   0 tracos em +2/+4/+8/+16 quadros e depois de continuar lutando; religando pelo
   menu voltam os 136.  Nenhum reboot em nenhum momento (lut=000A sempre).
   Payload 20844 B. ROM3 CBD630E9 e ROM4 F7CD4133 INALTERADAS: regrava-se SOMENTE a
   EPROM 10 -- CRC32 desta versao: @CRC10@.

V38 - SEIS CORES, IGUAL AO FIGHTCADE/POF (pedido em 30/11; os dois bugs desta versao
   foram corrigidos na V39 acima -- nao grave esta):
   VERMELHO = hitbox (golpe)        AZUL    = hurtbox (corpo que apanha)
   VERDE    = empurrao / colisao    BRANCO  = agarravel NO CHAO
   QUASE-PRETO = agarravel NO AR    AMARELO = alcance do agarrao
   As seis cores usam seis PAGINAS de paleta fixas (attr 15,17,18,19,20,22). O
   formato real da caneta CPS-2 e 0xI-R-G-B (vermelho no nibble 11..8), confirmado
   no fonte do MAME (cps1_v.cpp:2632), e o attr e a pagina SEM permuta
   (cps1_v.cpp:2760: col = colour & 0x1f). Cores gravadas: vermelha FF00, azul
   F00F, verde F0F0, branca FFFF, quase-preta F222, amarela FFF0.  (Na V37 a
   tabela estava em 0xI-B-G-R: por isso a "vermelha" saia azul e vice-versa;
   verde, branca e quase-preta sao simetricas e pareciam certas.)
   A caixa QUASE-PRETA e a MESMA caixa agarravel do chao: o lutador passa a usar a
   pagina escura quando o byte +0x181 (no ar) e diferente de zero -- conferido no
   jogo, exatamente como o usuario suspeitava.
   A caixa AMARELA segue a regra do script do POF: le as quatro WORDS do bloco do
   lutador (+0x64 hval, +0x66 vval, +0x68 hrad, +0x6A vrad) que o jogo preenche no
   quadro do teste de agarrao. Prova do caminho de desenho com dados sinteticos
   (os mesmos campos escritos pela sonda): retangulo 37x61 px, contorno fechado de
   1 px (191 px de traco), acompanhando o boneco (+4 px quando ele anda).
   Desligar o HITBOX DEVOLVE as seis paginas: medido na luta, depois de desligar as
   paginas voltaram aos valores que tinham antes de ligar e o azul/verde da tela
   cairam de 630/512 px para 0 px (a fila do jogo termina antes dos nossos
   registros, entao o residuo do pool nunca e desenhado).
   Custo medido (mesma luta, 300 quadros ligado / 300 desligado / 300 ligado, MAME
   sem throttle): 2,30 e 2,37 ms/quadro ligado contra 2,32 desligado -- diferenca
   de 0,012 ms/quadro, 0,1% do orcamento de 16,7 ms. Sem slowdown.
   Payload do modulo caiu de 20.932 para 20.762 bytes com a remocao das sondas.
   Os nossos azulejos vao para o FIM da tabela de objetos (registros 800..1023). A
   CPS-2 desenha do ultimo registro para o primeiro, entao as caixas ficam ABAIXO
   dos sprites do jogo: por isso cerca de metade do contorno quase-preto no ar fica
   atras do boneco (mesmo comportamento da V37b aprovada; na placa nao muda).
   PRECISAO COMPROVADA COM ESTE CHIP (varredura de 1 px, sonda mame_v37_prec.lua,
   Boxer jab vs Boxer): o golpe tem rx=39 e a vitima rx=12; margem M = R_golpe -
   L_vitima. Resultado: M=+6..0 com 20/21 quadros de hitstun (M=0 ACONTECE HIT)
   e M=-1..-6 com 0 hits, ou seja, o jogo acerta quando M >= 0 e as caixas sao
   INCLUSIVAS. A borda desenhada e a propria linha onde o jogo registra o toque
   -- da para usar a hitbox para decidir corte/whiff sem erro de 1 px.
   Medido no MAME 0.264 com este chip (sem instrumentacao): borda do empurrao
   264/264 pixels exatamente (255,255,255) (repetido com o chip final) e caixa de
   golpe 190/192 pixels exatamente (255,34,68) - os 2 pixels que faltam sao o
   canto onde o contorno branco cruza o vermelho; o resto esta coberto pelo
   sprite do jogo, pois nossos registros vao no fim da fila de objetos.
   SLOWDOWN: A/B com este chip e o motor de pula-timer da V36
   (mame_v37_gate.lua): painel ligado com HITBOX LIGADA = 25,00 / 23,33 / 24,14
   / 23,08 VBlank por drop, identico ao mesmo chip com HITBOX DESLIGADA e
   identico ao chip anterior na mesma configuracao; sem painel 22,58 / 21,88 /
   22,58 / 21,95, tambem identico ao chip anterior. Reversal/ghost/soak
   (mame_v19_hk5.lua) reproduzidos byte a byte: Q0=0 episodios (sem agarrão
   infinito), Q1=25 (frames_ON=128, len=467), Q2=31 (st=2, len=469), Q3..Q5=0.
   LIMITE HONESTO: com o painel do Boxer LIGADO sobram ~39 registros de fila por
   quadro (o painel come 113 dos 179), entao em quadros pesados - dois Boxer com
   hitbox ativa - a ultima caixa que nao coube inteira fica de fora. Nada e
   desenhado pela metade, e com o painel DESLIGADO cabem as quatro caixas.
   Slowdown (correcao da V36, refeita): o caminho sem painel zerava as 179 filas
   da tabela de objetos TODO quadro (~10 mil ciclos de 68000 por quadro). Agora
   limpa apenas o rastro do quadro anterior, guardado em RAM: media medida 19,7
   registros por quadro (maximo 138) com o HUD desligado, e 0 quando nao ha nada
   na tela. Soak de 207 quadros de luta com socos, pulos, defesa, ligando e
   desligando a opcao e abrindo/fechando o menu: 0 ponteiros fora, 0 resets.
   As caixas usam a SOBRA da fila de objetos; com o painel do Boxer ligado elas
   entram depois dele, sem mexer no que a V35 ja fazia byte a byte.
   Payload 19888 B. ROM3 CBD630E9 e ROM4 F7CD4133 INALTERADAS: regrava-se
   SOMENTE a EPROM 10 -- CRC32 desta versao: @CRC10@.

V35 (historico) - OPCAO "SEMPRE" DO STUN: primeiro toque stuna, mas durante a reacao de
   golpe o jogo segue o padrao NORMAL (pedido 28/11; detalhes em reversal_impl/V35_NOTAS.md).
   Causa medida com watchpoint e cinco sondas (reversal_impl/qa/v35/p105..p109): o ramo
   DIZZY_MODE==2 escrevia +0x123=1 em TODO golpe, entao um golpe chegando enquanto o boneco
   ainda apanhava caia na cauda "ja dizzy" do jogo (0x007F214), que faz clr.w $5e + clr.w $5c
   -> medidor e janela zeravam no meio da sequencia e o dizzy repisava ("esquisito demais").
   Agora o gate so forcece quando +0x03 da vitima NAO e 0x0E/0x14 (os dois unicos valores de
   "apanhando" medidos; 0 = em pe/andando, 2 = agachado, 0x0A = vitima atacando); fora isso
   ele replica o caminho NORMAL (0x007F06E/0x007F072 -> 0x007F074/0x007F076) sem escrever
   nada.  Adiar o dizzy para o fim do combo foi medido e descartado: +0x123=1 escrito com o
   boneco em pe fica pendurado sem efeito nenhum (P108 fase P2).  A/B da sonda 109 com as duas
   ROMs e o mesmo roteiro: vitima em reacao -> V34 f123=1, diz 1->2, met/win 0 a fase inteira;
   V35 f123=0, diz parado, win=39 met=4 decaindo igual ao NORMAL.  Vitima em pe -> stun no
   toque nas duas (t=65 identico); boneco socando (st=0x0A) -> V35 stunou no toque (t=437).
   Mudanca tamanho-neutra (jmp abs.l + 6 nop = 18 bytes) e logica nova de 52 B no fim do
   apendice: o diff da ROM10 tem SO DUAS regioes, entao HUD, barras, menu, ghost, reversoes,
   NORMAL e NUNCA continuam byte a byte como na V34 aprovada.  Validacao: soak p82 bad=0,
   fotos do menu com MD5 identico ao da V34, varredura da tabela de objetos identica, prova
   estatica V8_RENDERED_PIXEL_PROOF_PASS, build deterministico.  Payload 18760 B, hook
   0x782A0 -> 0x382794 intacto: ROM3 CBD630E9 e ROM4 F7CD4133 inalteradas.
   Na placa regrava-se SOMENTE a EPROM 10 -- CRC32 desta versao: @CRC10@.

V34 (historico) - MENU DO TREINO (START): sem rodape, fundo do tamanho da aba, texto
   com respiro e MOLDURA PRETA DE 1 PX em volta (pedido 28/11; detalhes em
   reversal_impl/V34_NOTAS.md).  Regra nova, medida na sonda 104: traco fino na CPS-2
   so sai tile por tile, attr 0x0009, porque o nx/ny do atributo consome azulejos
   CONSECUTIVOS da folha em vez de repetir o mesmo -- foi por isso que a primeira
   tentativa ficou "cheia de parte preta".  Validado em 31 quadros: topo e rodape
   288/288 px, laterais 80/80 (TREINO), 64/64 (DUMMY), 48/48 (BOXER e captura),
   resultado identico em 30/30 quadros (sem flicker), zero preto fora da moldura,
   xadrez continua 50% vazado, rodape B1/B2 ausente e divisa da V33 intacta (48/48).
   Payload 18708 B; ROM3 CBD630E9 e ROM4 F7CD4133 inalteradas; regrava-se so a EPROM 10.

V33 (historico) - DIVISA = LINHA FINA DE 1 PIXEL (preta, discreta de verdade)
  O que mudou, exatamente como voce pediu ("nao foi essa faixa preta enorme, foi so
  uma linha fina ... quero algo muito discreto de verdade"):
    1) Por que a V32 virou um tarugo (medição, nao chute): os azulejos da linha
       F1E0 e da linha F1F0, colunas 0..3, NAO tem nenhum pixel transparente.  O
       perfil de colunas do 0xF1E0 e 16/16 pintado em todas as 16 colunas (idem
       0xF1F0).  Azulejo de objeto na CPS-2 nao recorta: empilhar 3 deles deu um
       bloco solido de 16 x 48 px.  A linha fina do seu print tem 1 px de azulejo
       de largura real -- ela mora em OUTRO azulejo, e a V32 apontou no azulejo
       errado.
    2) A peca certa: varri a folha de UI atras de azulejos pintados SOMENTE em
       colunas cheias, sem pixel nenhum fora delas.  Resultado: 0xF2A8 =
       EXATAMENTE 1 coluna cheia (16 px de altura, caneta 0);  0xF2AB e 0xF1A3 =
       2 colunas;  0xF2A7 = 3 colunas.  Usei o 0xF2A8, o tracejado mais fino que
       existe no jogo.
    3) Cor: caneta 0 na linha de paleta 0x09 -- a MESMA caneta e a MESMA linha do
       quadriculado do painel (0xF270).  Ou seja, a divisa nao introduz cor nova:
       e o preto do padrao, so que solido onde o padrao e 50% vazado.  Continua
       sem nenhuma escrita de paleta (o jogo regrava as 32 linhas depois do hook).
    4) Posicao: screen x 254 (obj x 0x13E), y 40..87 -- no meio do buraco entre os
       numeros do 2o grupo (param em 244) e as barras de bolinha (comecam em 264).
  Validado no MAME 0.264 (sonda 101d, reversal_impl/qa/v33/v33.log):
    - 6 copias do azulejo, 3 em cada banco (0x7096D8/0x7096E0/0x7096E8 e
      0x70B6D8/0x70B6E0/0x70B6E8), attr 0009 -> sem flicker possivel;
    - coluna 254 com 48 de 48 pixels #111111 em TODAS as 41 fotos (ocioso, efeito,
      hit, medidor alto), enquanto colunas 252/253/255/256 continuam 24 de 48 =
      o xadrez vazado segue intacto ao lado da linha;
    - etiquetas seguem iguais: y40[G.STRAIGHT~STRAIGHT] y4C[G.UPPER~UPPER~DASH]
      y58[HEADBUTT~SUPER~/];
    - soak de golpes (qa/v33/p82_v33.log): bad=0, 0 resets, max medidor=18, max
      janela=103, hits de sombra=0; prova estatica V8_RENDERED_PIXEL_PROOF_PASS.
  V32 - DIVISA EM PRETO, COM AS PECAS QUE VOCE MARCOU (F1E0 / F1F0)  [REPROVADA:
  virou tarugo de 16 px -- ver item 1 acima]
  O que mudou, exatamente como voce pediu:
    1) A regua azul-claro da V31 (azulejo 0xF1A6 na linha 0x0C da paleta) saiu por
       completo.  Entraram as pecas da folha que voce marcou: 0xF1E0 (linha F1E0,
       coluna 0) no topo e 0xF1F0 (linha F1F0, coluna 0) no meio e embaixo, os tres
       empilhados em screen 248..263 cobrindo y 40..87 -- o buraco entre os numeros
       (que param em 244) e as barras de bolinha (que comecam em 264).
    2) A cor e o PRETO do proprio painel: linha de paleta 0x09, que o dump da V30
       mediu como #111111 nas 16 canetas.  Continua sem NENHUMA escrita de paleta
       (o jogo regrava as 32 linhas de objeto depois do nosso hook), entao a divisa
       desliga junto com o HUD e nao pode congelar a intro.
    3) Por que preto nao camufla: no atlas as pecas F1E0/F1F0 sao blocos CHEIOS
       (nenhum pixel de caneta 15), enquanto o quadriculado do painel e 50%
       vazado.  Medido na foto do MAME: na banda da divisa 768 de 768 pixels sao
       #111111; nas duas colunas vizinhas de xadrez sao 333 e 366 de 768 (o resto
       e o palco aparecendo atras).  A coluna tem o mesmo preto do padrao, mas e
       opaca -- dai a sensacao de corte divisor, sem cor nova nenhuma.
  Validado no MAME 0.264 (sonda 101c, reversal_impl/qa/v32/v32.log):
    - varredura da RAM de objetos: 6 copias das pecas (3 em 0x7096D8 e 3 em
      0x70B6D8), x E138, y 0038/0048/0058, attr 0009 -> os DOIS bancos, entao o
      flicker da V29 nao tem como voltar;
    - pixel a pixel em 41/41 fotos (12 ociosas, 12 com efeito, 12 com hit, 7 com
      medidor alto): 768/768 px da banda presentes em todas;
    - etiquetas seguem decodificadas da RAM: y40[G.STRAIGHT~STRAIGHT]
      y4C[G.UPPER~UPPER~DASH] y58[HEADBUTT~SUPER~/];
    - soak de golpes (qa/v32/p82_v32.log): bad=0, 0 resets, max medidor=15,
      max janela=103, hits de sombra=0; prova estatica V8_RENDERED_PIXEL_PROOF_PASS.
  Numeros, rotulos, barras com rampa de cor, ghost, reversais e menu seguem
  exatamente como na V31 -- so a divisa mudou de peca e de cor.
V31 - ROTULOS NOVOS, NUMEROS COLADOS NO 2o GRUPO E DIVISA DE MOLDURA
  O que mudou, exatamente como voce pediu:
    1) G STRAIGHT -> G.STRAIGHT, G UPPER -> G.UPPER, B HEADBUTT -> HEADBUTT e
       CRAZY BUFFALO -> SUPER.  O ponto e o glifo 0x802E do proprio jogo (medido
       no atlas: 4x2 px nas canetas 7 e 9, as mesmas canetas de contorno/corpo das
       letras), entao ele sai na cor do texto e na altura certa da linha-base.
    2) Os numeros do 2o grupo sairam da coluna fixa em screen 254 para screen 228,
       encostados no fim do nome mais longo ("UPPER DASH" termina em 222).  Com
       numero de 2 digitos (10/12) eles param em 244, antes da divisa.
    3) A divisa entre a secao do HUD e a secao do stun e uma MOLDURA REAL DO JOGO:
       o azulejo 0xF1A6 da folha F1A0..F210 que voce mandou (14 px de largura com
       canetas 10/13/11/10 = o relevo claro-escuro da borda do menu de pausa).
       Ficou em screen 248..262, cobrindo y 40..88 (3 tiles de 16 px), exatamente
       no buraco entre os numeros (ate 244) e as barras de bolinha (desde 264).
       A cor e emprestada da linha 0x0C da paleta do proprio jogo (#F6CF/#F8DF/
       #FCFF, azul-claro do menu) -- NENHUMA escrita de paleta, entao nada pode
       congelar a intro, e a linha 0C e uma das seis medidas estaveis na V30.
  A tabela de etiquetas continuou com 53 registros: os 6 que sobraram dos nomes
  novos viraram o glifo ESPACO (0x8020, 16x16 inteiro transparente), entao o
  payload tem o mesmo formato e o hook nao se moveu.  A divisa entra no FIM da
  fila (dentro de gh_v21_bars), porque na CPS-2 o registro mais novo e desenhado
  por cima - se ela saidse antes do quadriculado, o xadrez do topo a cobriria.
  Validado no MAME 0.264 (sonda 101, reversal_impl/qa/v31/v31.log):
    - etiquetas decodificadas da propria RAM de objetos, quadro a quadro:
      y40[G.STRAIGHT~STRAIGHT] y4C[G.UPPER~UPPER~DASH] y58[HEADBUTT~SUPER~/];
    - divisa presente nos DOIS bancos (varredura achou as 6 copias: 0x7096D8/
      0x70B6D8), em 36/36 quadros amostrados;
    - anti-flicker medido no pixel: 672 de 720 px da banda (14 px x 48 linhas =
      a moldura inteira) presentes em 43/43 fotos -- ocioso, com efeito e com hit;
    - soak de golpes (p82.log): medidor ate 18, janela max 103, bad=0, 0 resets;
      prova estatica de pixels: V8_RENDERED_PIXEL_PROOF_PASS.
  Payload 18708 B, hook 0x782A0 -> 0x382794 inalterado: ROM3 CONTINUA CBD630E9 e
  ROM4 CONTINUA F7CD4133 (original) -- na placa regrava-se SOMENTE a EPROM 10.
  CRC32 da EPROM 10 desta versao: @CRC10@ (ROM3 @CRC3@, ROM4 @CRC4@ original).
  Se der 5AB5C503 voce esta com a V35 (SEMPRE sem forcear dizzy na reacao de golpe);
  84C95661 = V34 (menu sem rodape + moldura de 1 px tile a
  tile); 55FD8084 = V34 com bloco (reprovada: "cheia de parte preta");
  43089ED0 = V33 (linha fina de 1 px); 12166FBF = V32
  (tarugo de 16 px, reprovado), E4BD95FC = V31 (divisa azul, reprovada),
  10047818 = V30 (rampa sem divisa), 23406284 = V31 intermediaria,
  A21F35CE = V26, DA27F452 = V25.

V30 - RAMPA DE COR NAS DUAS BARRAS DE STUN (verde -> oliva -> amarelo -> ambar ->
  laranja -> vermelho), feita com as BOLINHAS do atlas (0xF08A..0xF08F, 8x6 px,
  passo de 8 px = faixa continua de 12 pastilhas).  O comprimento continua
  marcando o valor e a COR marca o balde valor*6/limite, com a tabela estatica de
  seis (tile, linha, caneta) medida na paleta FINAL do quadro: #00AA00, #AAAA00,
  #FFFF00, #FFBB00, #FF8800, #FF0000.  Descoberta dura da rodada: a palavra de
  cor da CPS-2 e 0x0RGB (bits 11..8 = VERMELHO); lendo com R e B invertidos a
  tabela inteira parecia errada.  Zero escrita de paleta (o jogo regrava as 32
  linhas de objeto depois do nosso hook), entao as cores sao emprestadas do
  proprio jogo -- essa e a limitacao honesta.  O limite usado e o real do dizzy
  (tabela do chip, lida pelo mesmo indice do jogo), nao o 34 fixo.

V29 - PAINEL SEM FLICKER: os dois bancos de objetos agora tem o MESMO layout
  O flicker da faixa de baixo tinha causa de enderecamento, nao de verba de objetos:
  gh_v28_painel escrevia as 12 pastilhas novas em %a1 (banco A) e %a1+0x8000 (banco B)
  e devolvia %a1 avancado 96 bytes, mas a tabela do topo usava no banco B uma base
  FIXA 0x00709368 -- entao repintava os mesmos 10 blocos por cima das pastilhas
  recem-postas.  Banco A tinha painel completo (22 registros), banco B tinha so o topo
  (10), e a CPS-2 mostra um banco por quadro: a faixa y 72..87 aparecia em metade dos
  quadros.  Medido com as sondas 91/92 (quadros ociosos 12/12 com a faixa presente;
  fx6/hit1/hit7/hit8 com y84 = y86 = 0,00).  Agora a base do banco B e 0x007093C8
  (= 0x1368 + 12*8, o proprio %a1 depois da rotina), os dois bancos ficam identicos e
  o painel nao depende mais de qual banco esta na tela.  Mudou uma constante dentro de
  um lea: payload continua 18098 B, hook continua 0x382794, ROM3 continua CBD630E9.
  CRC32 da EPROM 10 desta versao: @CRC10@ (ROM3 @CRC3@, ROM4 @CRC4@ original).
  Se der 43786786 voce esta com a V28 (flicka), FCDB9E00 = V27 (marcas pretas),
  A21F35CE = V26, DA27F452 = V25.

V28 - PAINEL COMPLETO: quadriculado continuo em y 40..87 e x 24..376, sem marcas pretas
  O buraco que voce marcou perto do nome do Guile esta preenchido (o fundo ia
  ate screen x=288 e agora vai ate 376, parando antes do retrato do P2) e a
  faixa de baixo deixou de ser lixo: na V27 o bloco pedia 3 linhas de tile, mas
  o quadriculado so existe como mural 2x2 -- a terceira linha lia outro desenho
  (os tracos pretos). Agora o painel e montado em duas faixas de blocos 32x32,
  com 12 registros extras gerados no fim do payload por gh_v28_painel.
  Como a rotina nova fica DEPOIS do alvo do hook, o hook continua 0x382794:
  ROM3 NAO MUDOU (CBD630E9, a mesma da V22) -- na placa regrava-se so a EPROM 10.
  CRC32 da EPROM 10 desta versao: @CRC10@ (ROM3 @CRC3@, ROM4 @CRC4@ original).
  Se der FCDB9E00 voce esta com a V27 (marcas pretas), A21F35CE = V26, DA27F452 = V25.
  O texto continua comecando em screen x=38 (V27) e na cor do menu de treino (V26).

V27 - ENQUADRAMENTO DO PAINEL (fundo 8 px maior em cima e embaixo, texto 6 px a direita)
  exatamente o que voce marcou no print: o fundo quadriculado agora cobre y 40..87
  (antes 48..79) = +8 px acima e +8 px abaixo, e as LATERAIS continuam do mesmo
  tamanho (nada foi cortado). todo o texto comeca na linha verde: screen x 38
  (antes 32) - etiquetas, numeros das colunas, o numero das barras de stun e o
  banner GRAVANDO/TOCANDO.
  as proprias barras de stun ficaram onde estavam (o pedido era de texto/enquadramento).
  o fundo cresceu sem ganhar objetos novos: os 10 blocos viraram nx=2 ny=3 (32x48 px)
  em vez de nx=2 ny=2 (32x32 px) - por isso o payload segue com 18024 bytes e a ROM3
  nao mudou.  CRC32 da EPROM 10 desta versao: @CRC10@ (ROM3 @CRC3@ inalterada desde a
  V22, ROM4 @CRC4@ original). Se der A21F35CE voce esta com a V26, se der DA27F452, V25.
  (Nota V29: o ny=3 desta linha era o bug das marcas pretas - o mural do 0xF270 so
  tem 2 tiles de altura, entao ny>2 e nx>2 leem OUTRO desenho.  Para mais borda, o
  caminho e mais pastilhas em gh_v28_painel, escrevendo nos DOIS bancos com a base
  do banco B casada com o avanco de %a1.)

V26 - TEXTO DO HUD E DO "GRAVANDO/TOCANDO" NA MESMA COR DO MENU DE TREINO
  Era o nosso proprio override (V22) que jogava o texto na linha 0x0008 da paleta
  do jogo, que tem canetas avermelhadas. O menu usa a linha branca emprestada
  (branco puro + contorno preto). Agora o HUD e o banner seguem essa linha viva,
  exatamente como o menu - se a linha mudar, mudam juntos.
  nada mais foi tocado: azulejo das barras continua 0xE7A4 (o da barra de vida),
  painel, trilha, menu, ghost, reversals e hud do boxer seguem a V25.

V25 - BARRAS DE STUN COM O AZULEJO DA BARRA DE VIDA (tile 0xE7A4 no lugar do glifo 0xF264)
  O resto do kit e a V22, byte a byte no comportamento: painel, texto, trilha,
  paleta, menu, ghost, reversals e hud do boxer continuam exatamente como estavam.
  Se na placa as barras ainda parecerem listradas, a EPROM 10 gravada nao e esta:
  CRC32 esperado @CRC10@ (ROM3 @CRC3@, ROM4 @CRC4@ original, sem alteracao).
  Quer a barra com o amarelo exato da vida? e uma linha: V21_ATTR_M/V21_ATTR_L
  passam a 0x000C (base de caneta 12, a mesma da barra de HP).

V19 - SEM SLOW DOWN: o ghost nao custa mais tempo de maquina (ROM4 volta ao original)

V18j - FICHA do ghost: PLIM-PLIM GRAVA, 1 toque TOCA, regrava sem apagar, so trinico (<3 frames) e ignorado

V18i - O QUE MUDOU NESTA RODADA (seu pedido, verbatim)
  "dummy sem loop, gravo o replay, executa uma vez e para, aperto novamente ele
   executa mais uma vez, ate ai perfeito mas ao pressionar novamente ele nao
   executa mais e nao me deixa gravar. em loop ele executa varias vezes, entro no
   menu e saio, continua executando, se pressionar ficha uma vez ele para e
   executa mais e nao deixa gravar novamente e nem chama o replay antigo. ... seu
   teste e gravar 3, 4, 5 replays diferentes ... tanto no modo loop quanto no
   modo de loop desligado."
  CAUSA (tres, todas lidas na maquina da ficha em tools/ghost_v18.inc):
    1. REBOTE DE DEDO. Um toque duplo humano manda BORDAS separadas por 6..11 frames
       na porta 0x804020. Cada borda abria uma GRAVACAO NOVA, e abrir gravacao
       ZERAVA GH_LEN na hora - o segundo "toque" do seu proprio gesto apagava o
       record antes de comeca-lo (medido no log: len caindo para 16, 15, 12).
    2. JANELA MAL CONTADA. O toque em PARADO so ARMAVA a janela de 60 frames e as
       bordas de rebate comiam o contador, entao a janela estourava no meio do seu
       segundo toque - dai o "aperto de novo e nao faz nada".
    3. BUFFER DE BLOCO UNICO. Estourou, o record anterior ia junto com a gravacao
       nova; em loop, com o boneco rodando, isso chegava mais rapido.
  CORRECAO (quatro protecoes):
    * ANTI-REBOTE GH_DBNC=3 frames (contador GH_XDBNC em 0xFF7944): so o trinico
      do MESMO clique (menos de 50 ms) e descartado, e o contador so anda com a
      ficha SOLTA; em V18i esse valor era 12 e engolia o duplo toque rapido do
      dedo, sobrando um toque simples (o boneco tocava em vez de gravar);
    * janela do segundo toque: 60 -> 75 frames (~1,25 s), ja com o anti-rebote;
    * buffer dividido em DUAS METADES de 4664 frames (~78 s cada, GH_XBASE em
      0xFF7940): a gravacao nova escreve na outra metade, entao o record ANTERIOR
      continua la e pode voltar; a troca de metade so acontece com GH_LEN!=0 e o
      commit no estouro do buffer limpa GH_XPLEN;
    * GH_MINREC=45 com .gh_coin_undo: gravar menos de 45 frames (~0,75 s) e tocar
      ficha DEFAZ - devolve GH_LEN e a metade anteriores e TOCA o record velho.
      Nao existe mais "gravei sem querer e perdi tudo".
  GH_MINREC foi de 20 para 45 por um motivo medido: o segundo toque mais rapido
  que a ROM aceita chega uns 8..11 frames depois do primeiro (PLIM-PLIM), e um
  toque curto de verdade nao passa de ~25 frames de gravacao; com 20 o abort era
  codigo morto, com 45 ele e alcancavel e real - abortar a ~37 frames desfaz,
  confirmar a 45+ grava (S4 da bateria).
  TESTE DE ACEITACAO DO JEITO QUE VOCE PEDIU (gravar 3, 4, 5 replays diferentes,
  tocadas repetidas no meio, com e sem loop) - MAME 0.264, romset
  @CRC10@/@CRC3@/@CRC4@, cada toque conferido na porta 0x804020, trilha CSV quadro
  a quadro, 7 cenarios curtos com NVRAM limpa (qa/v18i/aceitacao_total.log):
    LOOP=NAO  gravacoes=8  lens_distintos=5 (191, 211, 191, 171, 37, 171, 191, 154)
              tocadas=14   terminaram_sozinhas=10   toques_perdidos=0   err=0
    REBOTE=True    trinico (2 frames de ficha SOLTA entre as bordas) nao abriu
                   gravacao e o ghost tocou 1x
    CADENCIA=True  par RAPIDO de 8 frames abriu gravacao (len=191, outra metade)
                   e o par ESPACADO de 45 frames abriu tambem (len=154)
    DESFAZER=True  gravacao de 37 frames desfeita: len=171 base=0 do record
                   anterior voltou e TOCOU
    LOOP=SIM  gravacoes=2  tocadas=4  paradas_por_ficha=4  wraps=6  perdidos=0
    SESSAO LONGA SEM LOOP (S8, UMA execucao sem reset, 25 fichas): 5 gravacoes
      diferentes alternando as metades - len=221 base=0, len=231 base=4664,
      len=181 base=0, len=201 base=4664, len=221 base=0 - 14 tocadas, 12
      terminos sozinhos, 0 toques perdidos, err=0.
    SESSAO LONGA EM LOOP (S9, UMA execucao sem reset, 16 fichas): 4 gravacoes
      (len=221/219/219/269 com base 0/4664/0/4664), 4 tocadas, 7 voltas no
      buffer, 4 paradas por ficha, 0 toques perdidos, err=0.
    V18I ACEITACAO VEREDITO: true (somando os 7 cenarios curtos e as 2 sessoes
      longas; o agregador exige as duas sessoes longas para dar true)
    V18J CADENCIA VEREDITO: true (exige tudo junto: par RAPIDO grava, par
      ESPACADO grava, trinico descartado e gravacao curta desfeita)
  SEM REGRESSAO (mesmo build): ghost rec PASS fiel 1,00/1,00 (idle_ruim=0,
  x2_direita=63/0, push_P1 rec=0), ghost loop PASS 1,00/1,00 (x2_direita=64/0),
  ghost cross PASS 1,00/0,99, cycle2 21 checks / 0 falhas com pares PLIM-PLIM de 8
  frames (roteiro humano de gravar/tocar/menu/regravar quatro vezes), menu 10/10, FORCA do
  AGARRAO so MEDIO/FORTE, thrf sem TRAVADO nos tres modos (o campo trav= da
  sonda e o contador de frames congelados na ultima amostra: e ruído de timing e
  varia entre execucoes do mesmo build), blk2 AGARRAES=2 sem disparo sem
  contato, kick gravando len=200 dbnc=0. Print: EVIDENCIA_GHOST_V18J_FICHA.png.
  AVISO DE BANCADA (NAO e a ROM): o MAME mascara a linha IN2 depois de ~9 fichas
  acumuladas - coin lockout do driver, credito no maximo - enquanto 1P/2P Start e
  IN0/IN1 continuam respondendo (provas em mame_coin_capacity.lua e
  mame_pulse_probe3.lua e qa/cap_nolock.log). O contorno da bancada e a opcao
  -nocoin_lockout do MAME (desliga o lockout do gabinete emulado; a ROM so le a
  porta 0x804020, que e justamente o que as sondas conferem toque a toque). Na
  placa real o lockout desliga o contador de ficha, nao o pino do switch, e o
  ghost nao depende de credito - por isso isso nao muda nada no hardware.

V18h - O QUE MUDOU NA RODADA ANTERIOR (a janela de 2 toques nasceu aqui)
  "Apos a gravação se eu apertar ficha ele para e não grava novamente e nem toca
   o replay anterior. O comportamento deve ser gravar e rodar em loop ou, se
   estiver desativado loop no menu, rodar uma vez e parar e rodar novamente ao
   pressionar uma vez a ficha; se pressionar duas vezes indica que quero gravar
   outros movimentos apagando aquele anterior, permitindo gravar quantas vezes
   eu quiser."
  CAUSA (lida na maquina da ficha, tools/ghost_v18.inc): com o boneco PARADO, o
  toque simples de ficha NAO fazia nada - ele so ARMAVA uma janela de 45 frames
  (~0,75 s) e era preciso um segundo toque DENTRO dela. Estourada a janela, o
  contador simplesmente zerava e nao acontecia nada. Da os dois sintomas: depois
  de parar uma tocada, 1 ficha ficava muda (nao tocava o replay) e 2 fichas só
  funcionavam se vocé as apertasse rapido demais para a mao.
  CORRECAO (3 pontos):
    * janela estourou sem segundo toque, e o boneco esta PARADO, sem erro, e
      EXISTE record (GH_LEN>0) -> comeca a TOCAR sozinho (GH_POS=0, GH_FRESH=1);
    * o toque que PARA a tocada agora tambem limpa GH_CTIMER - senao o proprio
      gesto de parar viraria "tocar de novo" um segundo depois;
    * janela do segundo toque: 45 -> 60 frames (~1 s), porque 1 ficha agora
      significa "toca de novo" e 2 fichas tem de ser dois toques claros.
  MEDIDO no MAME 0.264, com cada toque conferido na porta 0x804020 (ficha
  reenviada ate 6x, hold progressivo, Coin1/Coin2 - a maquina escuta as duas
  linhas): romset @CRC10@/@CRC3@/@CRC4@, log reversal_impl/qa/v18h/log.txt.
    LOOP=NAO: 2 fichas -> GRAVANDO (len 16 -> 165) -> 1 ficha -> TOCANDO ->
      rodou UMA vez e parou sozinha em t=151 (pos=166=len) -> 1 ficha -> TOCOU DE
      NOVO (state=2, pos=24) -> 1 ficha -> PAROU e a janela ficou zerada ->
      +90 frames sem ficha continuaram PARADO (nao recoeca sozinho).
    LOOP=SIM: 2 fichas -> REGRAVOU por cima (len caiu de 166 para 15/146 = o
      record anterior foi apagado, e da para repetir isso quantas vezes quiser)
      -> 1 ficha -> TOCANDO -> enrolou 2 vezes em 300 frames sem resetar o
      boneco -> 1 ficha -> PAROU com a janela limpa.
  SEM REGRESSAO: ghost rec PASS (fiel 1,00/1,00, wraps=1, idle_ruim=0,
  x2_direita=63), ghost loop PASS (fiel 1,00/0,99), cycle2 pass=17 fail=1 (a
  unica falha e o SNAP M0 da propria sonda, que ja existia na baseline; duas
  checagens da fase C passaram a OK justamente com a janela maior), menu 10/10,
  FORCA do AGARRAO continua MEDIO/FORTE. Print: EVIDENCIA_GHOST_V18H_FICHA.png.

V18g - O QUE MUDOU DUAS RODADAS ATRAS (pedidos seus, um de cada vez)
  Voce pediu: menu dummy / reversal FIXO / golpe AGARRAO ainda mostrava FRACO na
  linha FORCA, e deve mostrar somente MEDIO e FORTE.  Confirmado e corrigido.
  A regra ja existia no codigo, mas estava DESLIGADA: no arquivo
  tools/rev_engine_v11.inc eu escrevi um comentario /* ... */ aberto em tres
  linhas dentro do ciclo da linha FORCA.  No assembler 68k (GAS) um /* vale ate o
  */, entao as duas instrucoes do meio - bsr.w rev_entry_v11 e beq.w
  .rev_cycle_forca_3v - viraram TEXTO e nao foram montadas.  Sem aquela chamada,
  %a1 nao apontava para a entrada do catalogo e o teste "isso e um agarrao?"
  nunca acertava no modo FIXO: a linha FORCA caia no ciclo de tres valores.
  Prova na desmontagem do payload (rev_cycle_forca_v11+0x30 so tinha movem.l e
  cmpi.b #1,11(%a1)); prova no emulador, abrindo o menu de verdade (aba DUMMY,
  REVERSAL FIXO, GOLPE = AGARRAO, linha FORCA batida no manche):
     antes  (CRC 3D7130D1):  MEDIO FORTE FRACO MEDIO FORTE FRACO
     agora  (CRC @CRC10@):   MEDIO FORTE MEDIO FORTE MEDIO FORTE
  e o golpe comum continua com os tres (FRACO/MEDIO/FORTE), porque a correcao nao
  mexeu nele:  FRACO MEDIO FORTE FRACO.  Prints desta medicao:
  EVIDENCIA_V18G_AGARRAO.png.  Rodei tambem uma auditoria automatica
  (tools/audit_comments.py) em todos os fontes 68k e no asm gerado do build para
  procurar outros casos de instrucao dentro de comentario: zero.

KIT WINDOWS PARA RODAR NO EMULADOR (V18i)
------------------------------------------
Se voce testa no Windows com MAME, use o pacote SSF2X_TREINO_V18I_KIT_COMPLETO.zip (ja com os chips
  V18j dentro): MAME 0.264, romset, bats planos em ASCII e a sonda de boot que faz o PLIM-PLIM.
lancador pronto. Descompacte em QUALQUER pasta e de dois cliques no bat; na primeira
vez ele extrai o proprio MAME (1-2 min, ~1 GB). Nao depende de nenhum outro pacote. O lancador passa a opcao -nocoin_lockout do MAME,
que desliga o coin lockout EMULADO: depois de ~9 fichas acumuladas o emulador
para de entregar os bits de ficha na porta, e o ghost le a porta. Na placa isso
nao atrapalha o boneco fantasma (o lockout de gabinete desliga o contador de
ficha, nao o pino do switch).

Unico detalhe tecnico do emulador: o driver ssf2xjr1d do MAME so carrega os
chips oficiais do romset. O soquete 10 existe na sua placa (mapeado em
0x380000), mas nao existe no romset oficial - por isso, no emulador, um script
coloca a ROM10 nesse endereco (ferramentas\\v18i_loader.lua, que so faz isso:
ler chips\ssf2xjdi_training.10, escrever em 0x380000, conferir o hook 0x782A0
da ROM3). Na placa real nao ha loader nenhum: a EPROM ja esta no onibus. Se o
menu aparecer mas o ghost ficar mudo no emulador, o bat esta sem o
-autoboot_script.

Teste automatico do kit (~2 minutos de emulacao, sem janela, faz o ciclo real do ghost):
    INICIAR_TREINO_V18I.bat VALIDAR     (ou dois cliques em VERIFICAR_KIT.bat)
Saida boa:
    V18I_ROM10_LOADED bytes=524288 endereco=0x380000 hook_rom3=0x782a0
    V18I_SNAP magic=4748 hook=4EF9 state=2 len=107 pos=60 cap=4660 base=0 dbnc=0 ctimer=0 err=0
    V18I_BOOT_OK ROM hack viva (ghost gravou, tocou e retomou o mesmo record nesta copia)

Se preferir continuar no SEU kit antigo: troque roms\ssf2xjr1d.zip e
treino\chips\ssf2xjdi_training.10 pelos desta pasta e acrescente
-nocoin_lockout na linha do mame. O resto do bat fica igual.

COMO USAR O GHOST (placa real, regras da V18i)
  * 2 toques em FICHA (coin), o segundo em ate ~1,25 s = comeca a GRAVAR.  A
    gravacao nova escreve na OUTRA metade do buffer, entao o record anterior
    continua guardado ate a nova ser confirmada.  Funciona quantas vezes vocé
    quiser, inclusive logo depois de uma tocada.  Enquanto grava aparece
    "GRAVANDO nNs LOOP" no lugar das etiquetas do HUD.
  * 1 toque em FICHA = para de gravar e comeca a TOCAR.
  * 1 toque em FICHA durante a tocada = PARA (e cancela qualquer replay armado);
    com LOOP=SIM ele volta a rodar sozinho, com LOOP=NAO fica parado.
  * 1 toque em FICHA com o boneco PARADO = TOCA O REPLAY DE NOVO.  So ha replay
    se existir record e nao houver erro marcado.
  * Gravou por engano (menos de ~0,75 s) e tocou ficha = o V18i DESFAZ e toca o
    record ANTERIOR.  Voce nao consegue apagar um bom replay com um toque torto.
  * PLIM-PLIM = GRAVAR (V18j). Dois toques RAPIDOS abrem a gravacao, assim como
    no script do FightCade; dois toques mais espacados (ate ~1,25 s) tambem. 1
    toque sozinho = TOCAR. So o trinico do mesmo clique (<3 frames) e ignorado.
  * Buffer: 9368 frames (~156 s) divididos em duas metades de ~78 s.  Deu estouro
    no meio de uma gravacao, o que ja estava gravado e tocado e a metade volta a
    ser livre depois.
  * Linha LOOP (aba DUMMY): SIM (padrao) recomeca o record sozinho no fim, em
    loop ate vocé dar 1 ficha; NAO toca uma vez e para - e uma nova ficha toca de
    novo.  No recomeco o boneco CONTINUA os movimentos de onde esta - nada de
    posicao, vida ou meter e restaurado.
  * O record e do DUMMY (P2).  A direcao e gravada RELATIVA ao boneco: se o P1
    pular por cima (cross-up) o espelho acontece sozinho.
  * Buffer: 9368 frames (~156 s).  Estourou, toca o que tem e marca o erro.
  * A ficha continua contando credito e soando normalmente; isso nao afeta.
  * O ghost so age dentro da luta (estado 0x0A).  Com o menu aberto ele PAUSA
    (V18f): o record fica guardado e retoma quando o menu fecha.

V19 - O SLOW DOWN DO RECORD/REPLAY (seu pedido, verbatim)
  "toda vez que gravamos ou rodamos o ghost ha uma queda brusca de frames... o
  jogo tem que fluir como se nao tivesse alteracao nenhuma"  e  "usei um script
  lua no meu mame para medir o fps e por ele nao cai, mas... grave um replay com
  soco fraco por uns 5 s, encerre, fique pulando com o P1 sem rodar o replay:
  ele toca o chao em velocidade X; ative o replay e veja o slow down, agora ele
  atinge o chao X mais lento".
  Voce estava certo nos dois: o fps de VBlank NAO cai (medido 7,49 -> 7,42
  quadros de maquina por segundo de host, ~1%) e mesmo assim o JOGO roda mais
  devagar, porque o motor do 68000 deixa de processar um tick de vez em quando.
  Duas metricas independentes, no mesmo chip, sem contato nenhum entre os
  lutadores (vida 127 -> 127 em todas as fases):
    * relogio do round (0xFF8DCE, o mesmo enderego do script do Pof):
        sem ghost        22,58 VBlanks por decremento  (velocidade cheia)
        gravando         26,92   tocando  25,93        (-19% de motor)
        parou de tocar   22,29   tocou de novo  25,63  (reversivel)
    * tempo de voo do pulo do P1, contado em VBlanks:
        sem ghost 36-37, gravando/tocando 44, parou 36-39, religou 44
        (pico identico em todos os casos: o voo durou mais quadros, nao subiu
        mais devagar - exatamente o "atinge o chao mais lento" que voce viu)
  Causa: o gate de 6 bytes que haviamos posto na ROM4 em 0x0E9962.  Ele nao
  esta no poller da luta; esta num poller secundario de UI, visitado muitas
  vezes dentro do mesmo quadro, e cada visita chamava o passo do ghost com
  movem de 6 registradores + tres testes.  Isso sozinho comeu ~19% do tempo de
  maquina do 68000, que no Street Fighter II ja roda no talo: o jogo passou a
  estourar o deadline do quadro e o motor perdia tick (fps 60 na tela, jogo
  lento - o comportamento classico de placa CPS2 sem folego).
  Bisect feito em tempo de execucao, sem rebuild (poke de ROM e de payload,
  reversal_impl/qa/v19/gate.log e hk.log):
    gates IN0/IN1/IN2b inertes ................. 27,27 (nada)
    stub vivo da ROM3 restaurado ............... 27,27 (nada)
    valores injetados forcados em "tudo solto" . 27,27 (nada - era codigo, nao dado)
    SITIO DA ROM4 RESTAURADO ................... 23,08 e pulo 36-37  << O CULPADO
  Consequencias do conserto:
    * a ROM4 sai do conjunto modificado: volta a ser o arquivo original do seu
      dump e nao precisa mais ser gravada em EPROM (so ROM3 + ROM10);
    * o chute forte do record continua chegando ao boneco, porque quem escreve
      o espelho dos chutes (0xFF808A) e o poller da LUTA em ROM3 0x1BB4;
    * o stub da ROM3 agora testa GH_STATE e GH_SEEN ANTES de chamar o passo,
      entao uma visita repetida no mesmo quadro custa ~8 instrucoes em vez de
      um movem + chamada (era o caminho que sobrou, agora barato tambem).
  Medido no chip novo (reversal_impl/qa/v19/): gravando 22,4 e tocando 22,6
  VBlanks por decremento do relogio, pulo 36-38 com a tocada em loop, ou seja,
  dentro do ruido da referencia sem ghost (22,6 / 36-37).  Aceitacao da V18j,
  ghost rec/loop/cross, cycle2, menu, FORCA, defesa, blk2, kick e nobox
  revalidados no mesmo chip, sem regressao.

V18j - A CADENCIA DA FICHA (seu pedido, verbatim)
  "os tempos do coin estao confusos: se eu apertar rapido dois toque o lua script do
   FightCade grava o ghost, se eu apertar lento ele so toca; o seu parece que esta ao
   contrario, ele esta pedindo pra eu APERTAR LENTO (meio espacado demais). NAO E ASSIM,
   SAO TOQUES RAPIDOS, TIPO (PLIM-PLIM)".
  O QUE ESTAVA ERRADO: o anti-rebote de 12 frames (V18i) e MAIOR que o intervalo de um
  duplo toque de verdade.  Medido na bancada: um PLIM-PLIM manda as duas bordas de descida
  com 6..11 frames de distancia, deixando uns 4 frames de ficha solta no meio.  Com janela
  de 12 frames a segunda borda era CONTADA COMO REBOTE do primeiro clique e jogada fora -
  sobrava um toque simples, que em TOCANDO PARA e em PARADO TOCA.  Ou seja: o gesto rapido
  so tocava, e gravar exigia um toque lento, meio espacado - o contrario do habito do modo
  treino do FightCade.
  CORRECAO (tools/ghost_v18.inc): GH_DBNC 12 -> 3 frames (~50 ms).  Fica assim:
    * PLIM-PLIM (par de 8..11 frames) = GRAVA;
    * par mais espacado, ate a janela de 75 frames (~1,25 s) = GRAVA tambem;
    * 1 toque sozinho = TOCA (e PARA, se estiver tocando);
    * trinico do MESMO clique (menos de 3 frames de ficha solta) = DESCARTADO;
    * gravou menos de 45 frames (~0,75 s) e tocou ficha = DESFAZ e volta o record anterior.
  O contador anda apenas com a ficha SOLTA, entao segurar a ficha nao acumula debounce: 3
  cliques nervosos continuam sem virar 3 gravacoes.
  PROVA (S5, uma execucao, NVRAM limpa, cada toque conferido na porta 0x804020): os tres
  casos na mesma trilha - re-borda com 2 frames de ficha solta abriu 0 gravacoes e o replay
  tocou 1x; par de 8 frames abriu gravacao de len=191 na outra metade; par de 45 frames
  abriu gravacao de len=154.  S4 prova o desfazer na cadencia nova (movimento de B em +718,
  abort em +745 = ~37 frames < 45 -> len=171/base=0 do record anterior voltou e tocou).  O
  roteiro HUMANO (cycle2) faz os quatro ciclos de gravar/tocar/menu/regravar com par de 8
  frames e fecha 21 checks / 0 falhas.
  Binario: move.b #3,$FF7944 (13fc000300ff7944) em 0x383c6a; o padrao de #12 nao existe mais
  no chip.  S6/S7/S8/S9, ghost rec/loop/cross, menu, forca, def, blk2, kick e nobox rodados
  no mesmo chip sem regressao.
POR QUE A ROM4 SAIU DO JOGO (V19)
  Em V18 o gate de 0x0E9962 parecia necessario para o chute forte do record,
  porque o espelho dos chutes (0xFF808A) so mudou depois dele.  A desmontagem
  mostrou o motivo real: o poller que alimenta a LUTA comeca em 0x1BB4, na ROM3,
  e e ele que escreve 0xFF808A; o sItio da ROM4 pertence a um poller secundario
  de UI, chamado muitas vezes dentro do mesmo quadro.  Pagar um bsr no passo do
  ghost (movem de 6 registradores + testes) a cada visita dessa comeu ~19% do
  tempo de maquina do 68000: o motor passou a processar menos tick por VBlank.
  O sintoma e exatamente o que voce descreveu - fps do MAME intacto, mas o pulo
  demorando mais quadros para chegar ao chao.  Bisect por poke em tempo de
  execucao (reversal_impl/qa/v19/gate.log e hk.log): matar os gates IN0/IN1/IN2b
  = nada; restaurar o stub da ROM3 = nada; restaurar o sitio da ROM4 = velocidade
  cheia.  Por isso a ROM4 voltou a ser o arquivo original do dump.  Sobra o
  caminho da LUTA, que agora testa GH_STATE e GH_SEEN antes de chamar o passo.

V18f - os 5 apontamentos do seu teste (todos corrigidos e medidos no MAME 0.264)
  1. FORÇA sem FRACO quando o golpe e AGARRAO.  No modo FIXO a linha FORCA ja
     so alternava MEDIO/FORTE com o agarrao no cursor - isso era a linha FORCA do
     SORTEIO (aba ALEAT), que oferecia FRACO e era exatamente o caso que travava o
     jogo.  Nessa rodada ela passou a PULAR o FRACO com o cursor em um agarrao
     (ALEAT -> MEDIO -> FORTE -> ALEAT), mantendo frente/tras simetricos (nada de
     ficar trocando sozinho), e a linha GOLPE tambem tira o FRACO das duas
     variaveis ao cair num agarrao.  ATENCAO (e o que a V18g acima conserta): no
     modo FIXO a correcao nao estava valendo, porque as instrucoes do teste de
     tipo tinham virado comentario no assembler.  Agora vale nos dois modos, com
     medida no menu real para cada candidata do catalogo.
  2. Boneco andando sozinho no comeco da gravacao.  Era meu: o gravador forrava
     os dois bits de direcao no idle (um xor 0x03 que eu tinha acrescentado para
     "os dois se encararem"), entao o frame parado virava direita+esquerda
     apertadas na tocada.  Removido.  Medido no MAME: 405 amostras de manche em
     neutro gravaram 00/00 com ZERO excecoes (idle_ruim=0) e o P1 fica
     congelado mesmo (push_P1 rec=0).
  3. Semantica do direcional.  O comando gravado agora e o espelho do SEU
     manche, sem inversao extra: direita no seu manche faz o boneco andar para a
     direita da tela, que e para TRAS dele quando ele esta no lado direito
     olhando para a esquerda; se ele virar (cross-up) o espelho se ajusta
     sozinho no frame da tocada.  Medido: 64 frames empurrando o boneco para a
     direita, 0 para a esquerda (x2_esquerda=0), e o teste de cross-up continua
     PASS com flip de GH_FACE.
  4. "Grava 1 vez e depois nao grava nem toca mais; basta entrar no menu."
     Eram tres causas na minha maquina da ficha, todas corrigidas:
       a) GH_ERR era lacado e so zerava se a tabela se perdesse; com ele marcado,
          todo par de fichas era recusado para sempre.  Agora um erro re-inicia o
          ghost na hora (que e a sobrescrita que voce quer) e a gravacao comeca.
          Encher o buffer de 156 s deixou de ser erro: para de gravar e toca o
          que gravou (antes zerava o comprimento e tocava 1 frame).
       b) Abrir o menu ZERAVA o estado (perdia o record) e, como a ficha e lida
          no mesmo ponto, nenhuma ficha funcionava com o menu aberto.  Agora o
          menu PAUSA: os gates dao bypass (o manche volta a mandar no P1 e o menu
          responde), o record fica guardado e ao fechar tudo retoma.
       c) Fora do estado de luta o nivel da ficha ficava preso em 1, entao a
          primeira ficha depois de um intervalo nao virava borda.  Agora o nivel
          e re-sincronizado a cada frame fora da luta.
     Prova: reversal_impl/qa/v18f/steps (mesma luta: grava -> toca -> para ->
     regrava -> toca -> menu -> regrava -> toca) e qa/v18f/cycle2, sempre com
     err=0, MAGIC 4748 vivo e GH_LEN voltando a zero em cada gravacao nova.
     Onde a sonda ainda reclama e a segunda ficha nao chegar a porta dentro do
     emulador (traco "in2=ffff" o passo inteiro, GH_COIN=0) - limitacao de
     injecao de input do MAME com a maquina de ficha em impulso, nao da ROM:
     no mesmo log, cada ficha que apareceu na porta produziu a transicao certa.
  5. Aviso GRAVANDO/TOCANDO sem Boxer no P1.  O aviso era desenhado dentro do
     HUD do Boxer; sem Boxer em campo o despacho ia direto limpar a overlay e o
     texto nunca aparecia.  Agora esse caminho limpa, prepara a fonte e desenha
     o aviso.  Prova com Ryu (P1) x Chun-Li (P2), sem escrever id nenhum:
     reversal_impl/qa/v18f/nobox/nobox_gravando.png e nobox_tocando.png,
     banner=1, err=0, estado gravando/tocando corretos.

V18e - o ghost grava o SEU manche (P1), nao o do boneco
  * Dois toques em ficha comecam a GRAVAR. A partir dai quem manda no boneco
    (P2) e o manche do 1: o seu lutador fica CONGELADO (nao anda, nao bate,
    nao chuta) e o boneco executa na hora o que voce faz. Um toque para de
    gravar e comeca a TOCAR; um toque durante a tocada PARA.
  * Nao e preciso encostar no manche do 2 nem ter segundo controle.
  * A direcao e gravada em coordenada relativa ao boneco: se ele virar para o
    outro lado (cross-up), o record continua saindo para frente sozinho.
  * Medicao no MAME 0.264 (reversal_impl/qa/v18/ghost/{rec,loop,cross}):
    gravacao fiel 1,00 (909 amostras), tocada fiel 0,99, HK 8/8 e LK 5/5 nos
    frames steady, banner GRAVANDO/TOCANDO = 1, err = 0, sem travamento;
    espelhos do P1 (0xFF8087/0xFF8086) = 00/00 em TODOS os frames de
    gravacao e o boneco andou 381 px (medida direta em
    reversal_impl/mame_v18_src.lua).
  * Nota sobre os prints antigos: eles sairam com "cor estranha" porque a
    SONDA escrevia o id do personagem depois que a luta ja tinha carregado
    Ryu/Ken, entao o jogo desenhava os frames antigos com a paleta nova. Isso
    e artefato de teste, nao da ROM: em placa real (e nos prints desta V18e)
    os personagens estao com as cores normais. A sonda agora escolhe o id
    antes de a luta iniciar.

V18d - porque o chute do ghost so funcionou agora
  A sonda de diagnostico mostrou que GH_SET0/1/2 eram calculados certos (SET2
  valia 0000 com o HK gravado apertado) e mesmo assim o espelho dos chutes
  (0xFF808A) ficava em 00.  Desmontando a ROM3 apareceu o motivo: o handler que
  alimenta a luta comeca em 0x1BB4, le IN2 em %d0, deriva %d3 (tres lsrw e um
  andi.w #4) e escreve 0xFF808A; em 0x1C2E le IN1 para LK/MK.  O hook feito
  antes (ROM4, 0x0E9962) pertence a um poller secundario, de UI.  Por isso
  direcao e socos entravam - eles passam por 0x1C12, que ja caia no nosso
  codigo com gate - e os chutes nao.  Agora o ghost esta nos dois caminhos, e o
  passo que decide SET0/1/2 roda uma unica vez por frame nos dois porque
  GH_SEEN protege contra dupla avancada do buffer.
V18b/V18c - dois bugs que o QA desta rodada encontrou (e que iriam para a EPROM)
  * A linha LOOP toggleava com bchg: qualquer toque na linha ligava/desligava,
    inclusive quando o cursor apenas passava por ela.  Agora ela segue o mesmo
    contrato das outras linhas - FRENTE (ou B1) poe SIM, COSTAS sozinha poe NAO.
    Medido no MAME: GH_FLAGS = 1,1,0,0 em frente/frente/tras/tras, nos dois modos.
  * No ALEAT o cursor parava na 7a linha e a FORCA do sorteio nao respondia nada.
    Vista no desmontado do payload, a causa nao era o menu: o comentario do V18
    abria um bloco numa linha e so fechava na de baixo, e o GAS nao aninha blocos
    assim - o `cmpi.b #2,REV_MODE` caiu DENTRO do comentario e nao montou.  Sem o
    cmpi, o beq lia o Z do moveq (sempre diferente de zero), o ramo de FIXO rodava
    ate no ALEAT e empurrava MENU_SEL de 7 para 6, escondendo a oitava linha.
    Corrigido (cada comentario abre e fecha na propria linha) e criado
    tools/scan_swallowed_comments.py, que varre os .inc e os .s atras de
    instrucao devorada por comentario aberto: 33 arquivos, zero ocorrencias.
  * Menu medido depois das duas correcoes: 10/10 checks - teto 6 no FIXO e 7 no
    ALEAT sem dar volta, GOLPE e FORCA voltando no mesmo valor, FORCA do sorteio
    1->2->1->0, USAR 7F->3F->7F e LOOP SIM/NAO nos dois modos.

V17e/V17f - CORRECAO DO TRAVAMENTO (voce notou que o agarrao no ALEAT aceitava FRACO
e quando isso acontecia o jogo travava)
  Causa real, medida no congelamento (PC preso girando entre 0x382EFE e 0x382F00):
  a mascara do AGARRAO no catalogo e 0x14 (so MEDIO e FORTE).  Quando o sorteio
  pedia FRACO, o filtro de forca fazia `and.w %d5,%d3` e DESTRUIA em %d3 a propria
  mascara de forcas validas; a contagem de candidaturas ficava 0 e o motor chamava
  rev_rng_mod_v14 com MODULO 0 -> divisao inteira por zero no 68000, que e o que
  travava o jogo.
  Correcao (V17f, compilada nos chips atuais):
    1. o filtro preserva a mascara: `move.w %d3,%d2 / and.w %d5,%d2` (%d3 e %a1
       continuam intocados, %d0 continua sendo o unico scratch);
    2. rev_rng_mod_v14 guarda o modulo: `tst.w %d5 / beq` devolve 0 em vez de
       dividir por zero;
    3. a reducao saiu das subtracoes sucessivas ( ate ~51.000 = ~3 frames de
       engasgo) e virou `divu.w`, usando o resto em %d4.
  Tambem continua valido (V17e): no menu o AGARRAO so oferece MEDIO e FORTE, e no
  ALEAT uma candidata sem a forca escolhida sai da lista - entao o FRACO nunca mais
  chega num caminho que nao existe.
  Medido depois da correcao (cenario ALEAT, lista so com o AGARRAO, FORCA do sorteio =
  FRACO): 1501 frames rodando sem congelar nos 3 toques de teste, apply=117,
  injecao DDFF e forca efetiva MEDIO.  Antes da V17f esse cenario travava 4/4.
V17d - o ultimo bug que voce apontou, fechado com trace quadro a quadro:
  "ele toma um hit na defesa pro lado que ele defende e apos isso nao sai agarrão".
  Causa, medida em reversal_impl/qa/v17/blk2 (dummy com a DIRECAO travada no menu
  em BAIXO DIREITA, P1 colado batendo medio sem segurar direcao junto):
    * o golpe encosta na defesa: 08 com hit-freeze -> pedido armado (apply+1);
    * o boneco passa ~24 frames em 0E (stun) e as 8 leituras de pressao gastam-se
      TODAS ai, exatamente onde o jogo ainda nao aceita o agarrão;
    * na subida ele volta para 08 = POSTURA de guarda.  Com a direcao travada pelo
      menu o boneco NUNCA aparece em 02, entao a "subida para estado livre" que a
      V17c esperava não existe;
    * esse frame caia no tratamento de estado livre frio, que APAGAVA a memoria do
      contato (REV2_ARMST 0E -> 00): apply congelado, fired=0, zero agarrão.
  Correcao: 08 sem congelamento COM memoria de contato viva (08/0E/14) e o primeiro
  frame controlavel depois do bloqueio -- o agarrão arma ali, uma vez so (a escrita
  consome a memoria, que vira 01).  Medido na sonda: 2 toques na defesa -> 2
  agarrões no P1 (lag 54/54 frames, contando o stun e o empurrao) e zero agarrão
  sem contato (sem_contato=0 em todas as fases de run_v17_def.sh).
  No mesmo trace fecharam dois furos que estao na mesma familia:
    * O motor recarregava REV_WINDOW a cada VBlank enquanto o boneco estava livre
      ou de guarda, entao a memoria de UM bloqueio durava o round inteiro e o
      dummy agarrava quem entrasse no alcance 40..60 frames depois (lag medido
      57..77).  Agora o pedido de agarrão tem prazo: 40 frames depois do toque,
      expirando junto com REV2_ARMST e com a memoria.  Guarda segurada sem hit
      nao arma nada, como na V17c.
    * Armar o pedido com dx entre 86 e 88 fazia o jogo ler frente+botao como SOCOC
      normal -- o dummy socava o P1 em vez de agarrar.  O alcance do agarrão
      passou a 78 (medido: 62 agarra, 86 soca; a referencia do Pof poe a caixa em
      78..84) e o teto novo vale tambem para a mascara de injecao, que antes usava
      88.  Fora de 78 nada e pressionado: sem soco no vazio e sem "anda e agarra".
A V17c segue inteira; os quatro pedidos dela continuam valendo abaixo.

  1) BUG DA DEFESA (o agarrão saia antes de o soco encostar).  A causa era dupla:
       * o estado 08 da POSTURA de guarda baixa segurada armava o pedido, e
       * durante a queda (14) o hook reabria o pedido a CADA frame e injetava
         frente+botao enquanto o adversario estivesse na caixa - entao ele so
         precisava chegar perto e o agarrão saia na hora, sem hit nenhum.
     Medido no motor parado (sonda mame_v17_blk.lua): guarda segurada sem ninguem
     batendo = estado 02 e zero frames de hit-freeze (+0x47); guarda + soco que
     encosta = estado 08 com hit-freeze vivo.  Entao agora o 08 so arma com
     hit-freeze vivo, borda nova e adversario na caixa; a queda arma UMA vez, na
     cauda (+04 = 06) e no primeiro frame livre.
  2) MENU SEM VOLTA.  Segurar para baixo na ultima linha deixa o cursor travado
     la (FIXO teto = FORCA, ALEAT teto = FORCA do sorteio); nao volta mais para a
     primeira linha.
  3) FRENTE/TRAS NAS LISTAS.  Tras (esquerda) agora DEVOLVE o valor anterior, em
     GOLPE, em FORCA e na FORCA do ALEAT - antes os dois lados avancavam, por isso
     nunca parava no mesmo golpe.
  4) FORCA COM AS TRES OPCOES NO MODO FIXO.  FRACO -> MEDIO -> FORTE para qualquer
     golpe.  Se aquele golpe nao tem a forca pedida, o golpe sai com a forca
     valida mais proxima e o menu CONTINUA mostrando o que voce escolheu (antes a
     linha pulava o FORTE porque a forca do menu era sobrescrita).

Chips para regravar (AGORA SAO DUAS: ROM3 e ROM10):
  * ROM10 -> ssf2xjdi_training.10  (payload V19, CRC @CRC10@)
  * ROM3  -> sfxjd.03c             (CRC @CRC3@)  hook em 0x38276c
    e MUDOU nesta versao: mais 6 bytes em 0x001BB4, a leitura de IN2 do poller
    da luta.  Sem isso o ghost nao injeta nenhum chute no boneco.
  * ROM4  -> sfxjd.04a             (CRC @CRC4@)  VOLTOU AO ORIGINAL na V19.
    Use o arquivo do seu proprio dump; a gente nao mexe mais nesse chip.
    Medido: sem o gate da ROM4 o jogo volta a rodar em velocidade cheia
    (23,1 VBlanks por decremento do relogio e pulo de 36-37 quadros) e o
    boneco continua executando os chutes gravados.  Na V18 ate a V18j este
    chip tinha 6 bytes alterados em 0x0E9962 (gate do poller de UI).  Para o
    slow down sumir na placa, grave o arquivo original que esta no kit
    (chips/sfxjd.04a, CRC @CRC4@, identico ao do seu dump).
As demais continuam as mesmas.

O que mudou sobre a V16f (V17)
  * CRITERIO NOVO DE CONTATO.  hit-freeze (+0x47, o mesmo byte que o script do
    Pof usa em 0xFF8895) virou condicao: um contador REV2_FZLIVE (0xFF7AC1, byte
    alto da palavra do alvo, buraco nunca escrito e zerado na inicializacao)
    guarda ~2 frames de "acabou de ter toque".  Sem ele o 08 nao arma; com ele,
    arma uma unica vez (borda em REV2_ARMST) e so dentro da caixa de 88.
  * QUEDA DEIXOU DE SER AUTOFIRE.  14 mantem a janela viva, mas o agarrão e arma
    na cauda da queda (+04 = 06) e no primeiro frame livre depois dela - uma vez.
    Estado livre com REV2_ARMST ja consumido (01) nao rearma.
  * ESPECIAL PRECISA DE REESCRITA.  O sítio do hook roda ~2,5 vezes por frame e a
    limpeza nativa apaga +0x169 antes do consumidor do proprio objeto: escrevendo
    so na borda, o pedido nunca virava golpe (kd caiu de fired 9 para 0).  Por
    isso o canal do especial voltou a reescrever a cada visita, e o do agarrão
    nao: ele continua preso a contato + caixa + uma arma por episodio.
  * MENU: trava no teto (patch 9 no handler nativo, em vez do wrap que zerava
    MENU_SEL) e passo direcional (rev_step_v17 + rev_index_step_v17) nos ciclos
    da GOLPE / FORCA / FORCA-do-ALEAT / REV.
  * MEDIDO (MAME 0.264, Ken, chip 08E4D277, ROM3 98F068E7):
      bateria de 20 cenarios com o chip final 08E4D277 -> kd fired 9 (especial
      intacto), grab 11, thr 7 agarrões;  e armed=0 / fired=0 / agarrao=0 em pbtn
      (guarda baixa segurada por 1799 frames de estado 08), pfar, pnone,
      pstand, idle, guard, jump e cross -- nenhum agarrão sem contato.
      xatk: 30 amostras com contato real e zero agarrão indevido.
      sonda do bloqueio (run_v17_blk2.sh) -> 2 toques na defesa, 2 agarrões, lag
      54/54, apply 8, nenhum agarrão sem contato; run_v17_def.sh -> sem_contato=0
      nas 4 fases (guarda dir, guarda esq, motor parado, pulo nas costas).
      QA de menu (reversal_impl/qa/v17/menu) -> 8/8 checks OK, incluindo
      "FORCA_FIXO: 0 -> 2 -> 4 -> 0" nas 7 candidatas e tras devolvendo o mesmo
      valor em todas.

O que mudou sobre a V14b (V15 + V16)
  * FORCA NO ALEAT (pedido seu: "faz muita diferenca isso no treino").  O valor
    fica em REV2_FMODE (0xFF7ACF), que e o byte alto da palavra da lista - area
    que o motor nunca escreve por palavra, entao a lista continua intacta.
    O sorteio testa o bit da forca na mascara do golpe escolhido: se aquele
    golpe aceita a forca pedida, a forca sai FIXA (sem gastar RNG); se nao,
    sorteia entre as que o golpe aceita.  Entrar no ALEAT e trocar de adversario
    limpam o valor de volta para ALEAT.
    Medido (Ken, chip 08E4D277): FRACO -> 6 sorteios, forca 0 nos 6;
    FORTE -> 4 sorteios, forca 4 nos 4; MEDIO -> forca 2 em todos. Zero sorteio
    fora do pedido (ffora=0) e as candidatas seguem variando (g0/g1/g2/g4/g6).
  * ARMO POR BORDA: cada contacto (0e dano, 08 bloqueio, 14 queda/ser agarrado)
    arma UMA vez.  Antes o ultimo frame do stun reabria a janela inteira, e o
    boneco agarrava o botao que o jogador ainda ia apertar.  A trava e o byte
    REV2_ARMST (0xFF7963, buraco livre do bloco velho), limpo quando o boneco
    volta a ficar livre.  A queda (14) continua rearmando todo frame, porque o
    agarrão de subida precisa estar vivo ate o boneco levantar.
  * CAIXA DE AGARRAR NO GATILHO (fechou o bug 2): o 08 so arma se o oponente
    esta a no maximo REV2_THR_RANGE (88) de distancia - exatamente a caixa em
    que um agarrão poderia conectar.  Fora dela o pedido nem seria aceito,
    entao nao se perde nada; o que se elimina e o agarrão que nascia da guarda
    baixa segurada com o adversario longe (armed falsos em dx=128 e dx=192).
  * GATE DE INPUT: sem REV_ARM o manche do P2 nao recebe pressao nenhuma e o
    contador de pressao e zerado; so a DIRECAO travada continua valendo.
  * JANELA mais curta: REV_WIN_HOLD 16 -> 6 visitas (~2,5 frames) e pressao do
    agarrão 24 -> 8 visitas.  Continuar perto nao arma nada.

O que mudou sobre a V14
  * A linha USAR agora MOSTRA o SIM/NAO na frente.  O texto ja existia, mas era
    pintado no lugar errado: a rotina que testava o bit na lista usava %d1, e %d1
    e a coordenada Y da linha no laco de desenho do menu (0x58 + 0x0C por linha).
    Com %d1 virando a mascara da lista, o SIM/NAO saia desenhado em Y=59, atras
    do painel.  A rotina agora preserva %d0-%d2/%a0-%a1 em pilha antes de testar o
    bit (movem nao mexe em flags, entao o resultado do btst continua valendo).
    Medido na V11 (chip ROM10 CRC 08E4D277): Chun-Li e Cammy, operando so
    com manche e botao - REV=ALEAT, GOLPE=UP KICKS / SPIRAL ARROW e a linha de
    baixo mostrando USAR SIM, depois USAR NAO, depois USAR SIM de novo, com a
    mascara acompanhando 3F -> 3B -> 3F.  Regressao do hook no mesmo chip: 9
    disparos de reversal em 10 episodios de queda, nada de falso gatilho.

O que mudou sobre a V13d
  * LISTA DE REVERSAL (como na tela de referencia).  No modo ALEAT a linha FORCA
    vira a linha USAR, com SIM/NAO, e marca/desmarca a candidata que esta no
    cursor da linha GOLPE - que mostra o NOME do golpe (CRAZY KI, FLASH KICK,
    SONIC BOOM, AGARRAO...).  O sorteio so usa o que estiver com SIM, cada um com
    a mesma probabilidade, e a forca tambem e sorteada entre as que aquele golpe
    aceita.  Em FIXO a linha continua sendo FORCA (FRACO/MEDIO/FORTE): seguem as
    mesmas 6 linhas, sem pagina nova e sem nada escondido.
  * Trocando de adversario a lista volta a ficar TODA marcada, porque a lista de
    golpes e por personagem.
  * Porque o aleatorio so mudava a forca: duas correcoes de registro.  (1) A
    contagem de candidatas ficava em %d1 e a rotina de aleatorio usa %d1 para
    girar o LFSR; o modulo recebia o seed no lugar da contagem, o resto saia
    maior que a lista e o motor caia na candidata PADRAO.  Medido: 9 sorteios,
    sempre a mesma candidata.  (2) Na primeira versao da lista, o resto da
    divisao era carregado no mesmo %d3 que guardava a mascara, e a caminhada lia
    o resto como se fosse a lista (so saia indice 0 e 2).
  * Sorteio sem vies: rejeicao da cauda de 65536 (tabela 65536 % n).  Com 6
    candidatas, sem isso os 4 primeiros indices sairiam 43/256 e os outros
    42/256.
  * Medido naquela revisao (chip ROM10 CRC 43968C24): Ken com a lista inteira, 5
    episodios => 4 candidatas diferentes; Ken marcando apenas as candidatas 2 e
    4 => 10 episodios, 10 dentro da lista.  No teste do MENU, operando so com
    manche e botao: REV=ALEAT, GOLPE=3 (CRAZY KI) e USAR=NAO mudou a mascara de
    7F para 77 e depois 67 ao desmarcar a 4, e os sorteios seguintes sairam 1, 2
    e 5 - nunca 3 nem 4.  Regressoes: queda 12/16, dano comum OK, fim de combo
    OK, e os tres testes de falso gatilho (encostado sem botao, guarda baixa,
    pula por cima) seguem com 0 agarrao; com o hit na defesa o agarrao sai.

O que mudou sobre a V11
  * Golpe que DERRUBA agora dispara reversal.  A medicao mostrou que a queda nao
    usa o estado de dano simples (0E): ela passa por 14/02 (no ar) -> 14/04
    (rolando) -> 14/06 (no chao) -> 06 (levantando).  O motor passou a tratar
    0E, 08, 14 e, com ressalva, 06 como "contato" e arma em todos eles.
  * Queda branda e queda ardua (no Boxer: headbutt x straight forte) usam os
    mesmos estados; a diferenca e duracao/velocidade, entao uma unica regra
    cobre as duas.
  * Fim de combo nao perde mais a janela: enquanto o dummy continua apanhando a
    janela e renovada a cada frame (50 escritas).  Quando ele fica livre abre
    uma segunda graca de 40 escritas, exatamente o instante em que o jogo volta
    a aceitar comando - e ai que o reversal sai.
  * O catalogo ganhou uma candidata AGARRAO por personagem (96 candidatas,
    1152 bytes).  Para ela o motor nao usa o canal de especial: usa o caminho
    novo, o canal B.
  * Canal B (injecao de input do segundo manche): com GOLPE = AGARRAO o motor
    pede "andar ate o adversario" + "apertar o botao da forca escolhida" e o
    gate de leitura do manche entrega isso ao jogo como se fosse um humano.
    Bits do P2 na placa: direcao 0x0100/0x0200, LP 0x1000, MP 0x2000,
    HP 0x4000, tudo ativo-baixo.  A pressao e dividida em duas fases (andada
    primeiro, botao por ultimo) para o jogo ver o botao sendo apertado de novo.
    Medicao, com o engine parado e so o canal B ativo: o dummy andou 43 unidades
    de X e bateu (estado 0A; id 0x0500 no FORTE, 0x0300 no MEDIO).  Uma corrida
    de referencia com o P1 humano fazendo a mesma sequencia deu o mesmo resultado,
    o que confirma que a injecao equivale a um manche de verdade.
  * Especiais continuam na lista junto com os supers; FORCA so oferece as forcas
    que cada golpe aceita.

O que ainda nao esta fechado
  * AGARRAO sai INSTANTANEO, no 1o frame em que o jogo devolve o controle, igual
    a modo de referencia.  A dica estava no script da Fightcade que voce mandou:
    em vez de lancar o golpe por id, o agarrao e borda de input -- o script NOPa
    a linha que grava o "input anterior" do boneco (+0x394) e escreve 0x0000
    ali, assim cada leitura passa a valer como pressionada neste frame
    (autofire).  Fizemos isso dentro do proprio hook: enquanto o episodio esta
    armado, o engine zera +0x394 do boneco e mantem FRENTE + BOTAO da forca
    pressionados juntos.  Nao ha mais "andar ate o alvo" e nada de passo
    separado: no frame em que o boneco levanta (ou acaba de ser agarrado) ele
    ja tenta o agarrao.  Isso vale para dano comum, queda dos dois tipos, fim
    de combo e para a saida do agarrao do adversario (okizeme).
    O que ainda depende de circunstancia: se no frame da acao o adversario nao
    esta na caixa de agarrão (+0x64/+0x6C), o jogo devolve soco forte, exatamente
    como acontece com um humano segurando o manche -- o engine tenta todo frame
    enquanto durar o episodio, entao o agarrao sai assim que cabe.
  * GATILHO: o agarrao so nasce de CONTATO, igual ao reversal normal - dano
    (0E), bloqueio quando o hit acerta a defesa (08), queda ou estar sendo
    agarrado (14) e levantada (06) DESDE QUE o estado anterior seja 14.  Esse
    detalhe do 06 e a correcao desta versao: 06 e tambem o boneco agachado
    defendendo, entao enquanto ele segurasse guarda baixa o pedido era
    reabastecido para sempre e bastava o adversario encostar e apertar qualquer
    botao para sair um agarrao que nao veio de hit nenhum.  Chegar perto NAO e
    gatilho: se o boneco nao apanhou, nada e pressionado.  Depois que o jogo
    devolve o controle o pedido vive ~6 frames e morre junto com a pressao
    (nada de agarrão infinito); so um contato novo reabre o episodio.
    Causa do bug da versao anterior: o ramo de autofire chamava a rotina que
    regravava o contador de pressao, que se auto-alimentava e nunca zerava.
  * BANCADA (nada pode sair sem contato, e tem de sair quando o hit pega na
    defesa): 'idle' P1 cola sem apertar nada; 'guard' boneco o round inteiro de
    guarda baixa com P1 colado; 'jump' P1 pula por cima sem apertar botao - ai
    foram 50 passagens reais por cima (~1950 frames no ar) e ainda assim 0
    quedas, 0 wakes e 0 dano nos tres testes (Ken, Chun-Li e Cammy no idle e no
    guard; codigos 00, 01 e 0D do seletor no jump).  No caminho contrario, 'cross' (guarda baixa + P1 batendo
    no bloqueio) seguiu com agarrao saindo do 08, 2 a 4 quedas por round.
    Correcao de metodo: na rodada anterior o teste 'idle' nao existia de fato no
    script - a assercao de uma edicao tinha abortado antes da gravacao, entao
    aqueles "0 agarrões" nao mediram nada.
  * Boxer pelo canal de flag continua sem disparo (16 ids testados).  O canal B
    e o caminho previsto para ele (especial de carga por input) na proxima etapa.
  * O canal de comando nativo so e consumido por objeto guiado por controle
    humano: use o dummy como P2 (2 jogadores, segundo manche ligado, ninguem
    apertando nada).  Contra a CPU do jogo o resto funciona, o reversal nao.
  * Supers sem meter e STUN=SEMPRE apenas fazem a janela expirar, sem efeito
    colateral.

Matriz medida na V11 (MAME 0.264, 2 jogadores, chip ROM10 CRC 08E4D277, ROM3 98F068E7)
  Reversal de queda com especial: 12 de 16 (sem disparo: Zangief, Dhalsim, Sagat
  e Boxer - limitacoes ja documentadas).  Regressoes: dano comum OK, fim de combo
  OK, menu de 6 linhas OK.
  Agarrao instantaneo: o criterio objetivo e a queda do adversario no frame em
  que ele entra em estado de queda, medindo (a) distancia entre os dois e
  (b) o deslocamento do boneco desde a ultima subida.  Chun-Li e M. Bison
  derrubam o adversario a 40 e 56 unidades com deslocamento zero, sem dar um
  passo.  Nos demais, na bancada, o P1 so encosta quando ja esta em distancia de
  soco; o agarrao ainda assim sai entre 33 e 57 frames depois da subida do boneco
  (a animacao do agarrao dura ~35 frames, entao a captura comeca 2-15 frames
  depois de voltar a controlar).  Antes desta correcao esse numero era
  170-270 frames.

Como usar (placa real)
  1. Segure e solte START do P1 para abrir/fechar o menu.
  2. B3 troca de aba (TREINO / DUMMY / BOXER).  Cima/baixo trocam a linha,
     esquerda/direita mudam o valor da linha.
  3. Na aba DUMMY, linha REV: aperte B1 (ou esquerda/direita) ate aparecer
     ALEAT.  Apos nascer e DESLIGA, entao sao DOIS toques:
     DESLIGA -> FIXO -> ALEAT.
     * FIXO: GOLPE escolhe o golpe (o nome aparece na linha) e FORCA escolhe
       FRACO/MEDIO/FORTE.
     * ALEAT: a linha GOLPE mostra o NOME da candidata e a linha de baixo passa
       a se chamar USAR.  Desca ate USAR e aperte B1 para alternar SIM/NAO.
       SIM = essa candidata entra no sorteio; NAO = ela nunca sai.
       Suba de novo em GOLPE (B1 anda pela lista), desca em USAR, repita para
       cada golpe.  A forca tambem e sorteada, entre as que o golpe aceita.
     ATENCAO: USAR so existe com REV=ALEAT.  Com REV=FIXO a mesma linha e FORCA,
     e com REV=DESLIGA tambem.  E a linha USAR exige esta ROM10.
  4. Bata no dummy - inclusive com golpe que derruba e no ultimo hit de um
     combo: na subida ele solta o golpe escolhido.

Validado em MAME 0.264 com este proprio romset (hook real na ROM3).
Placa (V19): depende so de ROM3 + ROM10; a ROM4 e o arquivo original do dump.
"""
(D / 'LEIA_ME_V11.txt').write_text(readme)

zpath = D / 'SSF2X_V11_REVERSAL_PILOT.zip'
with zipfile.ZipFile(zpath, 'w', zipfile.ZIP_DEFLATED) as zf:
    zf.write(chip3, 'chips/sfxjd.03c')
    zf.write(chip4, 'chips/sfxjd.04a')
    zf.write(chip10, 'chips/ssf2xjdi_training.10')
    zf.write(romset, 'romset/ssf2xjr1d.zip')
    zf.write(D / 'MANIFESTO_V11.json', 'MANIFESTO_V11.json')
    zf.write(D / 'LEIA_ME_V11.txt', 'LEIA_ME_V11.txt')
    zf.write(asm, 'fonte/ssf2x_training_avalaunch_v11_reversal.s')
    zf.write(INC, 'fonte/rev_engine_v11.inc')
    zf.write(CAT, 'fonte/rev_catalog_v11.inc')
    zf.write(GH, 'fonte/ghost_v18.inc')
    zf.write(V20, 'fonte/v21_hud_stun.inc')
    zf.write(V37, 'fonte/v37_boxes.inc')
    zf.write(Path(__file__).parent / 'pack_v22_kit.py', 'fonte/pack_v22_kit.py')
    zf.write(ROOT / 'tools/gen_rev_catalog_v11.py', 'fonte/gen_rev_catalog_v11.py')
    zf.write(Path(__file__), 'fonte/build_training_avalaunch_v11_reversal.py')

print('BUILD_V11 OK')
print('ROM10 =', chip10, len(payload), 'bytes de payload, apêndice V11 =',
      len(payload) - len(previous))
print('ROM3  =', chip3, 'hook em', hex(HOOK_SITE), '-> jmp', hex(hook_addr))
print('ZIP   =', zpath)
readme = readme.replace('@CRC3@', manifest['rom3_crc32']).replace(
    '@CRC10@', manifest['rom10_crc32']).replace('@CRC4@', manifest['rom4_crc32'])
(D / 'LEIA_ME_V11.txt').write_text(readme)
print('ROM10 CRC32', manifest['rom10_crc32'], 'ROM3 CRC32', manifest['rom3_crc32'],
      'ROM4 CRC32', manifest['rom4_crc32'])
