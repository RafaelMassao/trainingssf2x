#!/usr/bin/env python3
"""Aplica as correcoes V17E (agarrao nunca com fraco / fallback com sinal) e a
fiação da linha LOOP + tick do ghost V18 em tools/rev_engine_v11.inc.
Cada âncora precisa aparecer exatamente uma vez; senão o script aborta."""
from pathlib import Path

P = Path('/home/ubuntu/work/ssf2x_analysis/tools/rev_engine_v11.inc')
s = P.read_text()
edits = []

def rep(tag, old, new):
    edits.append((tag, old, new))

# 1) tick do ghost uma vez por VBlank
rep('tick',
    "rev_engine_v11:\n        movem.l %d0-%d2/%a0-%a1,-(%sp)\n",
    "rev_engine_v11:\n        movem.l %d0-%d2/%a0-%a1,-(%sp)\n"
    "        jsr     gh_v18_tick_v18             /* V18: ghost do dummy */\n")

# 2) fallback da forca com comparacao SINAL (era bcs, nunca setado pelo add.b)
rep('fb-sinal',
    "        move.w  %d0,%d3\n"
    "        add.b   0(%a0,%d2.w),%d3              /* pedida + offset */\n"
    "        bcs.s   .rev_pick_fb_step             /* ficou negativa */\n"
    "        cmpi.w  #6,%d3\n"
    "        bcc.s   .rev_pick_fb_step             /* passou do FORTE */\n",
    "        move.w  %d0,%d3\n"
    "        add.b   0(%a0,%d2.w),%d3              /* pedida + offset */\n"
    "        bmi.s   .rev_pick_fb_step             /* V17E: ficou negativa. Antes era bcs,\n"
    "                                                 que o add.b nunca setava: com FORCA =\n"
    "                                                 FRACO e a mascara sem o bit 0 (unica-\n"
    "                                                 mente o AGARRAO, 0x14) o passo -2 caia\n"
    "                                                 no lsl.w com contagem 0xFFFE, que e\n"
    "                                                 INDEFINIDO no 68000 e entregava byte de\n"
    "                                                 botao lixo na injecao: o travamento do\n"
    "                                                 agarrao com forca fraca. */\n"
    "        cmpi.w  #6,%d3\n"
    "        bge.s   .rev_pick_fb_step             /* passou do FORTE (comparado com sinal) */\n")

# 3) cinto de seguranca: agarrao so MP/HP
rep('clamp-kind1',
    ".rev_pick_forca_ok:\n"
    "        move.b  %d0,REV_STR\n"
    "        move.b  %d0,REV2_STRNOW\n"
    ".rev_pick_none:\n",
    ".rev_pick_forca_ok:\n"
    "        move.b  %d0,REV_STR\n"
    "        move.b  %d0,REV2_STRNOW\n"
    "/* V17E: no AGARRAO a injecao so sabe pressionar MP ou HP. */\n"
    "        tst.b   REV2_KIND\n"
    "        beq.s   .rev_pick_none\n"
    "        cmpi.b  #2,REV_STR\n"
    "        bcs.s   .rev_pick_thr_str\n"
    "        bra.s   .rev_pick_none\n"
    ".rev_pick_thr_str:\n"
    "        move.b  #2,REV_STR\n"
    "        move.b  #2,REV2_STRNOW\n"
    "        bra.s   .rev_pick_none\n"
    ".rev_pick_none:\n")

# 4) indice da tabela de botoes nunca fora de 0..2
rep('clamp-idx',
    "        move.b  REV_STR,%d1\n"
    "        lsr.w   #1,%d1                        /* forca 0/2/4 -> indice 0/1/2 */\n"
    "        add.w   %d1,%d1\n",
    "        move.b  REV_STR,%d1\n"
    "        lsr.w   #1,%d1                        /* forca 0/2/4 -> indice 0/1/2 */\n"
    "        cmpi.w  #2,%d1                        /* V17E: nunca indexar fora da tabela */\n"
    "        bls.s   .rev_inj_idx_ok\n"
    "        moveq   #1,%d1\n"
    ".rev_inj_idx_ok:\n"
    "        add.w   %d1,%d1\n")

# 5) GOLPE: ao parar no agarrao, FORCA FRACO vira MEDIO
rep('golpe-forca',
    ".rev_cycle_golpe_store:\n"
    "        move.b  %d2,REV2_GOLPE\n"
    "        movem.l (%sp)+,%d1-%d3\n"
    "        bra.w   rev_rearm_v11\n",
    ".rev_cycle_golpe_store:\n"
    "        move.b  %d2,REV2_GOLPE\n"
    "        movem.l (%sp)+,%d1-%d3\n"
    "        movem.l %d1/%a0-%a1,-(%sp)            /* V17E: AGARRAO nao aceita FRACO */\n"
    "        bsr.w   rev_entry_v11\n"
    "        beq.s   .rev_cycle_golpe_go\n"
    "        cmpi.b  #1,11(%a1)\n"
    "        bne.s   .rev_cycle_golpe_go\n"
    "        tst.b   REV2_FORCA\n"
    "        bne.s   .rev_cycle_golpe_go\n"
    "        move.b  #2,REV2_FORCA\n"
    ".rev_cycle_golpe_go:\n"
    "        movem.l (%sp)+,%d1/%a0-%a1\n"
    "        bra.w   rev_rearm_v11\n")

# 6) FORCA no FIXO: para o agarrao a linha so lista MEDIO/FORTE
rep('forca-thr',
    "        movem.l %d1-%d3,-(%sp)\n"
    "        bsr.w   rev_step_v17\n"
    "        moveq   #0,%d2\n"
    "        move.b  REV2_FORCA,%d2\n"
    "        lsr.w   #1,%d2                      /* forca 0/2/4 -> indice 0/1/2 */\n",
    "        movem.l %d1-%d3/%a0-%a1,-(%sp)      /* V17E: no AGARRAO a linha FORCA so\n"
    "        bsr.w   rev_entry_v11               /* tem MEDIO e FORTE (pedido do usuario\n"
    "        beq.s   .rev_cycle_forca_3v            depois do travamento com fraco) */\n"
    "        cmpi.b  #1,11(%a1)\n"
    "        bne.s   .rev_cycle_forca_3v\n"
    "        bsr.w   rev_step_v17                /* so mexe em %d1, preservado acima */\n"
    "        moveq   #0,%d2\n"
    "        move.b  REV2_FORCA,%d2\n"
    "        cmpi.b  #2,%d2\n"
    "        bne.s   .rev_cycle_forca_med\n"
    "        move.b  #4,%d2\n"
    "        bra.s   .rev_cycle_forca_store\n"
    ".rev_cycle_forca_med:\n"
    "        move.b  #2,%d2\n"
    ".rev_cycle_forca_store:\n"
    "        move.b  %d2,REV2_FORCA\n"
    "        movem.l (%sp)+,%d1-%d3/%a0-%a1\n"
    "        bra.w   rev_rearm_v11\n"
    ".rev_cycle_forca_3v:\n"
    "        movem.l (%sp)+,%d1-%d3/%a0-%a1\n"
    "        movem.l %d1-%d3,-(%sp)\n"
    "        bsr.w   rev_step_v17\n"
    "        moveq   #0,%d2\n"
    "        move.b  REV2_FORCA,%d2\n"
    "        lsr.w   #1,%d2                      /* forca 0/2/4 -> indice 0/1/2 */\n")

# 7) contagem de linhas da aba DUMMY com a linha LOOP
rep('rows',
    "        moveq   #4,%d2                      /* ALEAT tem 7 linhas (USAR + FORCA): */\n"
    "        cmpi.b  #2,REV_MODE                 /* teto do scroll = 7 - 3 = 4 */\n"
    "        beq.s   .rev_rows_win_calc\n"
    "        moveq   #3,%d2                      /* FIXO/DESLIGA tem 6: teto 3 */\n"
    "        cmpi.b  #6,MENU_SEL                 /* e o cursor nao pode ficar na 7a */\n"
    "        bne.s   .rev_rows_win_calc\n"
    "        move.b  #5,MENU_SEL\n",
    "        moveq   #5,%d2                      /* V18: ALEAT tem 8 linhas (USAR + LOOP +\n"
    "        cmpi.b  #2,REV_MODE                 /* FORCA do sorteio): teto 8 - 3 = 5 */\n"
    "        beq.s   .rev_rows_win_calc\n"
    "        moveq   #4,%d2                      /* FIXO/DESLIGA tem 7: teto 4 */\n"
    "        cmpi.b  #7,MENU_SEL                 /* e o cursor nao pode ficar na 8a */\n"
    "        bne.s   .rev_rows_win_calc\n"
    "        move.b  #6,MENU_SEL\n")

# 8) mapa linha relativa -> id global aceita a oitava linha
rep('map',
    "        cmpi.w  #6,%d0\n        bls.w   .rev_map_ok\n",
    "        cmpi.w  #7,%d0                      /* V18: oitava linha */\n        bls.w   .rev_map_ok\n")

# 9) tabela de ids: LOOP (12) antes da FORCA do sorteio (11) para o indice 6
#    ser o LOOP nos dois modos
rep('ids',
    "        .byte 4,5,7,8,9,10,11               /* STUN POS DIR REV GOLPE USAR FORCA\n",
    "        .byte 4,5,7,8,9,10,12,11            /* STUN POS DIR REV GOLPE USAR LOOP FORCA-ALEAT\n"
    "                                               V18: LOOP vem antes da FORCA do sorteio para\n"
    "                                               ficar no mesmo indice relativo nos dois modos\n")

# 10) rotulo da linha LOOP
rep('label',
    "        cmpi.b  #11,%d7                     /* V15: 7a linha do ALEAT */\n"
    "        beq.w   .rev_label_forca_normal\n"
    "        bra.w   menu_shadow_label_v9s\n",
    "        cmpi.b  #11,%d7                     /* V15: 7a linha do ALEAT */\n"
    "        beq.w   .rev_label_forca_normal\n"
    "        cmpi.b  #12,%d7                     /* V18: linha LOOP */\n"
    "        beq.w   .rev_label_loop_v18\n"
    "        bra.w   menu_shadow_label_v9s\n"
    ".rev_label_loop_v18:\n"
    "        jsr     gh_v18_label_loop_v18\n"
    "        bra.w   copy_menu_string_v8\n")

# 11) valor da linha LOOP
rep('value',
    "        cmpi.b  #11,%d7\n"
    "        beq.w   .rev_value_fmode\n"
    "        bra.w   menu_shadow_value_v9s\n",
    "        cmpi.b  #11,%d7\n"
    "        beq.w   .rev_value_fmode\n"
    "        cmpi.b  #12,%d7                     /* V18: SIM/NAO do LOOP */\n"
    "        beq.w   .rev_value_loop_v18\n"
    "        bra.w   menu_shadow_value_v9s\n"
    ".rev_value_loop_v18:\n"
    "        jsr     gh_v18_value_loop_v18\n"
    "        bra.w   copy_menu_string_v8\n")

for tag, old, new in edits:
    n = s.count(old)
    assert n == 1, ('ancora', tag, n)
    s = s.replace(old, new, 1)
P.write_text(s)
print('motor V17E/V18 aplicado:', len(edits), 'edicoes')
