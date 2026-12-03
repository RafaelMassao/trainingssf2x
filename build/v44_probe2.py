#!/usr/bin/env python3
# V44-sonda2: marca cada estagio de gh_v34_menu_bg_v34 e o indice de fila usado.
#   GH_V44_MBCAL (0xff7d10): 0x11 fundo, 0x22 linha de cima, 0x33 linha de baixo,
#                            0x44 laterais, 0x5a terminou
#   GH_V44_R0    (0xff7d12): registro onde %a1 comecou (word)
#   GH_V44_R1    (0xff7d14): registro onde %a1 terminou (word)
#   GH_V44_CLIP  (0xff7d11): 0xff = WREC2M bateu no teto OBJ_END
# Edita a partir do fonte COM O ESPELHO (/tmp/v21_hud_v44fix.inc) e escreve em tools/.
import pathlib
import re

SRC = pathlib.Path('/tmp/v21_hud_v44fix.inc')
DST = pathlib.Path('/home/ubuntu/work/ssf2x_analysis/tools/v21_hud_stun.inc')
t = SRC.read_text()
assert 'WREC2M' in t and 'GH_V44' not in t

t = t.replace('.macro  WREC2M', '''        .ifndef GH_V44_MBCAL
        .equ    GH_V44_MBCAL,   0x00ff7d10
        .equ    GH_V44_CLIP,    0x00ff7d11
        .equ    GH_V44_R0,      0x00ff7d12
        .equ    GH_V44_R1,      0x00ff7d14
        .endif
.macro  WREC2M''', 1)

# CLIP dentro do teto do WREC2M  (substitui o rotulo, nao acrescenta: wg\@ duas vezes
# dentro da mesma macro = "symbol already defined" no gas)
assert 'wg\\@:\n.endm' in t, 'fim do WREC2M nao achado'
t = t.replace('wg\\@:\n.endm', 'wg\\@:   move.b  #0xff,GH_V44_CLIP\n.endm', 1)

ini = t.index('gh_v34_menu_bg_v34:')
cab = 'gh_v34_menu_bg_v34:\n        movem.l %d0-%d7/%a0/%a2-%a4,-(%sp)\n'
assert t[ini:ini + len(cab)] == cab
t = t[:ini + len(cab)] + (
    '        move.l  %a1,%d0\n'
    '        subi.l  #OBJ_FIRST,%d0\n'
    '        lsr.l   #3,%d0\n'
    '        move.w  %d0,GH_V44_R0               /* sonda: 1o registro         */\n'
    '        moveq   #0,%d0\n'
) + t[ini + len(cab):]

for marco, alvo in (('0x11', '        /* ---- 2) moldura horizontal de cima'),
                    ('0x22', '        /* ---- 3) moldura horizontal de baixo'),
                    ('0x33', '        /* ---- 4) laterais'),
                    ('0x44', '        movem.l (%sp)+,%d0-%d7/%a0/%a2-%a4\n        rts')):
    assert alvo in t, alvo[:40]
    if marco == '0x44':
        t = t.replace(alvo, '        move.b  #0x44,GH_V44_MBCAL\n'
                            '        move.l  %a1,%d0\n'
                            '        subi.l  #OBJ_FIRST,%d0\n'
                            '        lsr.l   #3,%d0\n'
                            '        move.w  %d0,GH_V44_R1               /* sonda: fim    */\n'
                            '        moveq   #0,%d0\n' + alvo, 1)
    else:
        t = t.replace(alvo, f'        move.b  #{marco},GH_V44_MBCAL\n' + alvo, 1)

# o cabecalho usa %d0 logo apos o movem? nao: %d6 e escrito depois. confere ordem
DST.write_text(t)
print('sonda2 aplicada em', DST)
print('GH_V44 no arquivo:', len(re.findall('GH_V44', t)))
