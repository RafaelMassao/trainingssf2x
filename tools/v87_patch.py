#!/usr/bin/env python3
"""V87: injeta o PATCH 87 no tools/build_training_avalaunch_v11_catalog.py.

Dois knobs de MONTAGEM:

  GH_V87_ABL   mascara de bits que PULA trechos do caminho do HUD, para
               provar onde moram os ~3 quadros do painel.  A ablacao antiga
               (V38_ABL / 0xff7a20, PATCH 50) esta inertes neste chip (medido:
               8 e 16 nao mudaram nada), entao o knob tem de ser de montagem.
               Cada pulo he um `bra.w` de 4 bytes colocado na frente do
               trecho; o sled de NOPs do proprio HUD paga os bytes, entao o
               tamanho do payload NAO muda e o alvo fixo 0x382794 (que mora no
               apendice V11, depois daqui) continua no lugar.  O .rept do sled
               e calculado pela diferenca de rotulos, entao nao tem conta de
               cabeca solta: se algum dia nao fechar, o assert do build quebra.

  GH_V87_HUD   1 = o painel passa a ser um bloco de registros resolvido em RAM
               copiado para a fila todo quadro (docs/V87_HUD_ZERO.md).

  GH_V87_CHAR  1 = o portao do personagem aceita qualquer lutador (meta B).

Idempotente: roda de novo e nao faz nada.
"""
import os
import sys
from pathlib import Path

CAT = Path('/home/ubuntu/work/ssf2x_analysis/tools/build_training_avalaunch_v11_catalog.py')
MARK = '# --- PATCH 87 (V87)'

PATCH = r'''
# --- PATCH 87 (V87): SONDA DE ABLACAO DO CAMINHO DO HUD + HUD POR COPIA ----
# docs/evidence/V87_NOTAS_TRABALHO.md.  Knobs de MONTAGEM (a ablacao runtime do
# PATCH 50 esta inertes neste chip).  Com GH_V87_ABL=0 e GH_V87_HUD=0 o texto
# assembly sai identico ao de antes e o chip continua D5AF5DF5.
GH_V87_ABL = int(_os28.environ.get('GH_V87_ABL', '0'), 0)
GH_V87_HUD = _os28.environ.get('GH_V87_HUD', '0')
GH_V87_CHAR = _os28.environ.get('GH_V87_CHAR', '0')
GH_V87_TAIL = _os28.environ.get('GH_V87_TAIL', '0')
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
    '        .endif\n\n') % (GH_V87_ABL, GH_V87_HUD, GH_V87_CHAR, GH_V87_TAIL)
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

# (j) meta B: o portao do painel deixa de exigir Boxer
_a87 = ('        cmpi.b  #0x0a,0x00ff87df\n'
        '        beq.s   .fast_hud_p1_v7\n'
        '        cmpi.b  #0x0a,0x00ff8bdf\n'
        '        beq.s   .fast_hud_p2_v7\n')
_a87_new = (
    '        .if GH_V87_CHAR' + chr(10) +
    '        tst.b   0x00ff87df  /* V87: qualquer lutador; tst.b absoluto tem */' + chr(10) +
    '        bne.s   .fast_hud_p1_v7  /* os mesmos 6 bytes de cmpi.b #0x0a,e  */' + chr(10) +
    '        tst.b   0x00ff8bdf  /* nao toca registrador vivo do chamador.   */' + chr(10) +
    '        bne.s   .fast_hud_p2_v7' + chr(10) +
    '        nop' + chr(10) + '        nop' + chr(10) +
    '        .else' + chr(10) + _a87 +
    '        .endif' + chr(10))
s = sub_once(s, _a87, _a87_new, 'v87-portao')
'''


def main():
    txt = CAT.read_text()
    if MARK in txt:
        print('PATCH 87 ja presente (remova o bloco para reinjetar)')
        return 0
    anchor = "asm.write_text(s + '\\n' + INC.read_text()"
    assert txt.count(anchor) == 1, 'ancora do write_text ausente'
    txt = txt.replace(anchor, PATCH.strip('\n') + '\n\n' + anchor, 1)
    old = "               + '\\n' + V85.read_text())"
    assert txt.count(old) == 1, 'ancora do append V85 ausente'
    txt = txt.replace(old,
                      "               + '\\n' + V85.read_text()\n"
                      "               + '\\n' + V87.read_text())", 1)
    old2 = "V85 = V53.parent / 'v85_hud_img.inc'"
    assert txt.count(old2) == 1, 'ancora V85 ausente'
    txt = txt.replace(old2, old2 + "\nV87 = V53.parent / 'v87_hud_zero.inc'", 1)
    CAT.write_text(txt)
    print('PATCH 87 injetado')
    return 0


if __name__ == '__main__':
    sys.exit(main())
