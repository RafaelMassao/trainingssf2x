#!/usr/bin/env python3
# V49: instala o guarda do painel (GH_V49_PG) e a cauda com delta (GH_V49_TAIL)
# no caminho vivo draw_boxer_hud_fast_v7 do fonte mestre.  Idempotente: se o
# guarda ja estiver no arquivo, sai sem fazer nada.
from pathlib import Path

P = Path('/home/ubuntu/work/ssf2x_analysis/prototypes/ssf2xjr1/training_candidate'
         '_avalaunch_v11_reversal_pilot/ssf2x_training_avalaunch_v11_reversal.s')
src = P.read_text()
if '.fast_hud_skip_v49' in src:
    print('ja aplicado')
    raise SystemExit(0)

lines = src.splitlines(keepends=True)
i = next(n for n, l in enumerate(lines) if l.startswith('.fast_hud_draw_v7:'))
j = next(n for n in range(i, i + 200) if lines[n].strip() == 'rts')
assert lines[i + 1].strip() == 'bsr.w   training_prepare_font_v7', lines[i + 1]
assert lines[i + 2].strip() == 'bsr.w   gh_v28_painel', lines[i + 2]
assert lines[j - 4].strip() == 'jsr     gh_v21_bars_v21', lines[j - 4]
assert lines[j - 3].strip() == 'jsr     gh_v37_boxes_v37', lines[j - 3]
assert lines[j - 2].strip() == 'bsr.w   clear_overlay_tail', lines[j - 2]
assert lines[j - 1].strip() == 'jsr     gh_v18_banner_v18:l', lines[j - 1]
body = ''.join(lines[i + 3:j - 4])      # do underlay ate o ultimo numero
rest = ''.join(lines[j + 1:])

novo = '''.fast_hud_draw_v7:
        bsr.w   training_prepare_font_v7
        .if GH_V49_PG
/* V49 - GUARDA DO PAINEL INTEIRO.  gh_v40_sig (tools/v21_hud_stun.inc) assina as
 * entradas exatas do painel e, desde esta versao, tambem o cursor que o jogo
 * entregou: igual, ninguem desenha e %a1 volta onde parou no ultimo quadro
 * desenhado.  training_prepare_font fica FORA do guarda de proposito: a linha de
 * paleta do fonte he emprestada do jogo a cada quadro e precisa ser
 * re-emprestada mesmo quando nenhum pixel muda. */
        jsr     gh_v40_sig
        beq.w   .fast_hud_skip_v49
        move.l  %a1,GH_V49_SIGIN        /* cursor desta quadragem vale ate mudar */
        .endif
''' + body + '''        jsr     gh_v21_bars_v21
        .if GH_V49_PG
        move.l  %a1,GH_V49_SIGOUT       /* saida do painel, antes das caixas */
        .endif
        jsr     gh_v37_boxes_v37
        .if GH_V49_TAIL
        bsr.w   gh_v49_tail_v49         /* V49: apaga so a sobra do quadro anterior */
        .else
        bsr.w   clear_overlay_tail
        .endif
        jsr     gh_v18_banner_v18:l
        rts
        .if GH_V49_PG
/* Nada mudou: caixas, cauda e aviso seguem rodando (tem conteudo proprio), mas o
 * painel inteiro -- 6 pastilhas, 10 de underlay, 6 etiquetas, 6 numeros, 2 barras
 * e a divisoria -- fica quieto na camada, que he persistente. */
.fast_hud_skip_v49:
        movea.l GH_V49_SIGOUT,%a1
        jsr     gh_v37_boxes_v37
        .if GH_V49_TAIL
        bsr.w   gh_v49_tail_v49
        .else
        bsr.w   clear_overlay_tail
        .endif
        jsr     gh_v18_banner_v18:l
        rts
        .endif
'''
P.write_text(''.join(lines[:i]) + novo + rest)
print('aplicado: guarda + cauda em', P.name)
