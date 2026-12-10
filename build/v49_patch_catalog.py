#!/usr/bin/env python3
# Reescreve o PATCH 49 do catalog: nada de inserir codigo no corpo (os hooks da
# ROM3 tem endereco fixo e o catalog reclama); o guarda novo mora no SLED de NOPs
# que a V47 ja tinha dentro de draw_boxer_hud_fast_v7, entao o tamanho do bloco
# nao muda.  Rodar de novo substitui o bloco anterior.
from pathlib import Path
import re

P = Path('/home/ubuntu/work/ssf2x_analysis/tools/build_training_avalaunch_v11_catalog.py')
t = P.read_text()

ini = t.find('\n# --- PATCH 49 (V49)')
fim = t.find("assert 'training_poll_ui_v5:' in s", ini if ini > 0 else 0)
assert ini == -1 or fim > ini, (ini, fim)

BLOCO = '''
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
    '/* V49 - knobs de custo zero (V49_NOTAS_BANCADA.md).  A sombra do guarda mora\\n'
    ' * em 0xFF7A00..0xFF7A1F, janela comprovadamente livre pela sonda\\n'
    ' * reversal_impl/mame_v49_ram.lua; o include (GH_V40_SIGB) aponta para a\\n'
    ' * mesma base -- antes ela ficava em 0xFF7F60 = FONT_GREEN_BACKUP.\\n'
    ' * O codigo do guarda pago pelo sled de NOPs da V47: 62 bytes = 31 NOPs. */\\n'
    '        .equ    GH_V49_SIGIN,     0x00ff7a14 /* cursor do jogo na entrada  */\\n'
    '        .equ    GH_V49_SIGOUT,    0x00ff7a18 /* cursor na saida do painel   */\\n'
    '        .equ    GH_V49_TAILPC,    0x00ff7a1c /* fim da fila do ultimo quadro*/\\n'
    '        .ifndef GH_V49_TAIL\\n'
    '        .equ    GH_V49_TAIL,      1\\n'
    '        .endif\\n'
    '        .ifndef GH_V49_PG\\n'
    '        .equ    GH_V49_PG,        0\\n'
    '        .endif\\n'
    '        .if GH_V49_PG\\n'
    '        .equ    GH_V49_NOP,       295\\n'
    '        .else\\n'
    '        .equ    GH_V49_NOP,       326\\n'
    '        .endif\\n\\n')
s = sub_once(s, '        .globl  training_wrapper' + chr(10),
             _V49_EQUS + '        .globl  training_wrapper' + chr(10), 'v49-knobs')

# entrada: um bra.w para o guarda (6 bytes, pagos pelo sled)
s = sub_once(s,
             '.fast_hud_draw_v7:' + chr(10) +
             '        bsr.w   training_prepare_font_v7' + chr(10) +
             '        bsr.w   gh_v28_painel' + chr(10),
             '.fast_hud_draw_v7:' + chr(10) +
             '        bsr.w   training_prepare_font_v7' + chr(10) +
             '        .if GH_V49_PG' + chr(10) +
             '        bra.w   .gh_v49_gate              /* V49: o guarda mora no sled */' + chr(10) +
             '        .endif' + chr(10) +
             '.v49_panel_ini:' + chr(10) +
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

'''

if ini != -1:
    t = t[:ini] + BLOCO + t[fim:]
else:
    t = t.replace("assert 'training_poll_ui_v5:' in s", BLOCO + "assert 'training_poll_ui_v5:' in s", 1)
P.write_text(t)
print('PATCH 49 reescrito')
