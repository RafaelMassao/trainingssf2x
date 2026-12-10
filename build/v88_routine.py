#!/usr/bin/env python3
"""V88 v2: troca o par .v88_ck/.v88_fill do tools/v37_boxes.inc pela chave
'ponteiro primeiro', ajusta o layout do cabecalho do bloco e move a conferencia
de translado/trava da amarela para dentro da chave.

Idempotente: marca por 'PONTEIRO PRIMEIRO' no arquivo.
"""
import sys
from pathlib import Path

BK = Path('/home/ubuntu/work/ssf2x_analysis/tools/v37_boxes.inc')
txt = BK.read_text()
if 'PONTEIRO PRIMEIRO' in txt:
    print('v88v2 ja aplicado')
    sys.exit(0)

# ---------------------------------------------------------------- 1) layout
old_eq = """        .if     GH_V88_KEY
        .equ    GH_V86_BBOX,    40          /* 4 words: minL maxR minT maxB        */
        .equ    GH_V86_CNT,     48          /* word: registros gravados (0 = vazio)*/
        .equ    GH_V86_FLAG,    50          /* word: 0xA500 = pode deslocar        */
        .equ    GH_V86_HDR,     52
        .else"""
new_eq = """        .if     GH_V88_KEY
        .equ    GH_V86_RNG,     44          /* 4 longs: dxlo spanx dylo spany      */
        .equ    GH_V86_CNT,     60          /* word: registros gravados (0 = vazio)*/
        .equ    GH_V86_FLAG,    62          /* word: 0xA500 = pode deslocar        */
        .equ    GH_V86_YPTR,    64          /* long: endereco da trava do lutador  */
        .equ    GH_V86_HDR,     68
        .else"""
assert txt.count(old_eq) == 1, 'layout .equ nao achado'
txt = txt.replace(old_eq, new_eq, 1)

# ------------------------------------------------- 2) ramo quente de .v86_try
old_try = """        .if     GH_V88_KEY
/* V88 - chave crua: compara campo por campo com saida antecipada.  Devolve
   %d0=0 no erro (mesmo rotulo da ablacao abaixo) e %d0=1 com o bloco valendo;
   nao existe laco de comparacao nem espelho de nove longs. */
        jsr     .v88_ck
        tst.l   %d0
        beq.w   .v86_t_miss
        .else"""
new_try = """        .if     GH_V88_KEY
/* V88 - chave crua v2: devolve %d0=1 com %d6 = delta empacotado ja pronto para a
   copia (e a trava da amarela ja descontada).  Nao existe laco de comparacao,
   nao existe espelho no KBUF e nao existe leitura de ROM no caminho rapido. */
        jsr     .v88_ck
        tst.l   %d0
        beq.w   .v86_t_miss
        bra.w   .v86_t_vivo
        .else"""
assert txt.count(old_try) == 1, 'ramo KEY de .v86_try nao achado'
txt = txt.replace(old_try, new_try, 1)

# ------------------------------- 3) tick da amarela so no caminho da V86 old
i = txt.index('.v86_t_vivo:\n')
j = txt.index('.v86_t_tick0:', i)
seg = txt[i:j]
assert 'GH_V38_YTMR' in seg, 'bloco do tick nao encontrado'
txt = txt[:i] + ('.v86_t_vivo:\n'
                 '        .if     GH_V88_KEY == 0\n'
                 + seg.replace('.v86_t_vivo:\n', '', 1)
                 + '        .endif\n') + txt[j:]

# ------------------------------------------------- 4) novo par de rotinas

# ------------------- 4a) regiao do translado da V86 so com o knob desligado
a1 = txt.index('/* Chave igual: o que muda e a posicao.')
a2 = txt.index('.v86_t_vivo:\n', a1)
txt = txt[:a1] + ('        .if     GH_V88_KEY == 0\n' + txt[a1:a2]
                  + '        .endif\n') + txt[a2:]

# --------------------------- 4b) os dois stores de BBOX so no layout da V86
assert txt.count("""        move.l  GH_V86_BB+0,GH_V86_BBOX+0(%a2)
        move.l  GH_V86_BB+4,GH_V86_BBOX+4(%a2)
""") == 1, 'stores de BBOX nao achados'
txt = txt.replace("""        move.l  GH_V86_BB+0,GH_V86_BBOX+0(%a2)
        move.l  GH_V86_BB+4,GH_V86_BBOX+4(%a2)
""", """        .if     GH_V88_KEY == 0
        move.l  GH_V86_BB+0,GH_V86_BBOX+0(%a2)
        move.l  GH_V86_BB+4,GH_V86_BBOX+4(%a2)
        .endif
""", 1)

a = txt.index('.v88_ck:')
b = txt.index('        .endif\n\n        .align  2\n        .if     GH_V88_KEY == 0')
NEW = r'''.v88_ck:
/* =====================================================================
   V88 - CHAVE CRUA v2 (GH_V88_KEY=1): PONTEIRO PRIMEIRO.

   Atribuicao medida nesta sessao (docs/V88_CAIXAS_ZERO.md, sondas
   GH_V88_DIAG 1/2/4/8/16/32/56 e orcamento calibrado com GH_V88_SPIN): com o
   cache da V86 ligado o +1 que sobra na fase 0100 esta na CONSTRUCAO DA CHAVE,
   e dentro dela pesam tres coisas -- a leitura do frame de animacao em ROM, os
   quatro bytes porteiros e a conta+conferencia do translado.  Cada uma sozinha
   nao compra nada; as tres juntas compram (DIAG=56 -> 41).  Esta chave ataca as
   tres:

     1. PONTEIRO ANTES DOS IDS.  O frame de animacao mora em ROM e ROM nao muda
        nunca: se o ponteiro 0x1a do lutador e o mesmo do quadro gravado, os ids
        sao iguais por construcao e NENHUMA leitura de ROM acontece.  Quando o
        ponteiro mudou, leem-se os dois longs do frame (8..B e C..F); se os ids
        casarem, o ponteiro novo e adotado no bloco e o proximo quadro cai no
        caminho rapido.  Mantem a taxa de acerto da chave-ponteiro da V86c sem
        pagar ROM em ~3/4 dos quadros.
     2. CAMPO POR CAMPO, 1 BYTE ONDE BASTA 1 BYTE, com saida antecipada: nada de
        empacotar com `lsl.l #8` e nada de espelho de nove longs no KBUF.
     3. TRANSLADO EM DUAS CONTAS.  No lugar de quatro conferencias assinadas de
        borda, o assar guarda dxlo/spanx/dylo/spany e o quadro quente faz
        `sub.l` + `cmp.l` + `bhi` por eixo: delta negativo vira gigante sem
        sinal e cai fora junto.
     4. A TRAVA DA AMARELA DESCONTA AQUI, UMA VEZ.  A V86 recalculava o endereco
        da trava duas vezes por quadro; aqui o endereco vem pronto no bloco
        (GH_V86_YPTR) e so e tocado quando a amarela do bloco esta viva e o
        campo do jogo morreu.

   Devolve %d0=1 com %d6 = (dx<<16 | dy) pronto para a copia, ou %d0=0 (quem
   conta o miss e o rotulo .v86_t_miss de .v86_try, como na V86).  Scratch:
   %d0..%d3, %d5, %d6, %a0, %a4, %a5.  Nao toca %a1, %a3, %d4 nem %a2.
   ===================================================================== */
        move.w  0x0006(%a6),%d2
        sub.w   GH_V37_ESQ,%d2
        ext.l   %d2
        sub.l   GH_V86_X0(%a2),%d2           /* dx agora                           */
        move.w  0x000a(%a6),%d3
        neg.w   %d3
        addi.w  #239,%d3
        add.w   GH_V37_TOP,%d3
        ext.l   %d3
        sub.l   GH_V86_Y0(%a2),%d3           /* dy agora                           */
        move.l  0x001a(%a6),%d1
        cmp.l   GH_V86_KEY+16(%a2),%d1
        beq.s   .v88_ck_ram                  /* mesmo frame de ROM: ids iguais     */
        .if     GH_V88_DIAG & 8
        bra.w   .v88_ck_no
        .endif
        move.l  %d1,%d5
        sub.l   #0x00100000,%d5
        cmp.l   #0x00300000,%d5
        bcc.w   .v88_ck_no                   /* pose fora da ROM: refaz sempre     */
        movea.l %d1,%a4
        move.l  8(%a4),%d5
        cmp.l   GH_V86_KEY+20(%a2),%d5
        bne.w   .v88_ck_no
        move.l  0x000c(%a4),%d5
        cmp.l   GH_V86_KEY+24(%a2),%d5
        bne.w   .v88_ck_no
        move.l  %d1,GH_V86_KEY+16(%a2)       /* adota o ponteiro novo              */
.v88_ck_ram:
        move.l  0x0034(%a6),%d1
        cmp.l   GH_V86_KEY+0(%a2),%d1
        bne.w   .v88_ck_no
        move.l  0x0064(%a6),%d1
        cmp.l   GH_V86_KEY+4(%a2),%d1
        bne.w   .v88_ck_no
        move.l  0x0068(%a6),%d5
        cmp.l   GH_V86_KEY+8(%a2),%d5
        bne.w   .v88_ck_no
        or.l    %d5,%d1                      /* %d1 vivo => campo do agarrao vivo  */
        move.l  0x006c(%a6),%d6
        cmp.l   GH_V86_KEY+12(%a2),%d6
        bne.w   .v88_ck_no
        move.b  0x0003(%a6),%d6
        cmp.b   GH_V86_KEY+28(%a2),%d6
        bne.w   .v88_ck_no
        move.b  0x0012(%a6),%d6
        cmp.b   GH_V86_KEY+29(%a2),%d6
        bne.w   .v88_ck_no
        .if     GH_V88_DIAG & 16
/* V88 - ablacao 16: pula os quatro bytes porteiros. */
        bra.w   .v88_ck_port
        .endif
        move.b  0x0143(%a6),%d6
        cmp.b   GH_V86_KEY+30(%a2),%d6
        bne.w   .v88_ck_no
        move.b  0x0181(%a6),%d6
        cmp.b   GH_V86_KEY+31(%a2),%d6
        bne.w   .v88_ck_no
        move.b  0x01a1(%a6),%d6
        cmp.b   GH_V86_KEY+32(%a2),%d6
        bne.w   .v88_ck_no
        move.b  0x01bf(%a6),%d6
        cmp.b   GH_V86_KEY+33(%a2),%d6
        bne.w   .v88_ck_no
.v88_ck_port:
/* amarela viva (0/1): mesma regra da V86 -- campo vivo OU trava viva. */
        moveq   #1,%d5
        tst.l   %d1
        bne.s   .v88_ck_ams
        movea.l GH_V86_YPTR(%a2),%a0
        tst.b   GH_V38_YTMR(%a0)
        bne.s   .v88_ck_ams
        moveq   #0,%d5
.v88_ck_ams:
        cmp.b   GH_V86_KEY+34(%a2),%d5
        bne.w   .v88_ck_no
/* translado em duas contas sem sinal */
        move.l  %d2,%d5
        or.l    %d3,%d5
        beq.w   .v88_ck_igual
        tst.b   GH_V86_FLAG+1(%a2)           /* gravado com clamp: so posicao idem */
        bne.w   .v88_ck_no
        move.l  %d2,%d5
        sub.l   GH_V86_RNG+0(%a2),%d5
        cmp.l   GH_V86_RNG+4(%a2),%d5
        bhi.w   .v88_ck_no
        move.l  %d3,%d5
        sub.l   GH_V86_RNG+8(%a2),%d5
        cmp.l   GH_V86_RNG+12(%a2),%d5
        bhi.w   .v88_ck_no
        move.l  %d2,%d6
        lsl.l   #8,%d6
        lsl.l   #8,%d6                       /* LICAO 68000: shift imediato 1..8   */
        and.l   #0x0000ffff,%d3
        or.l    %d3,%d6
        bra.s   .v88_ck_tick
.v88_ck_igual:
        moveq   #0,%d6
.v88_ck_tick:
/* Se o bloco gravou a amarela e o campo do jogo morreu, o caminho cheio teria
   descontado a trava neste quadro.  Descontar aqui, uma vez so, para a amarela
   nao virar eterna no cache. */
        tst.l   %d1
        bne.s   .v88_ck_fim
        tst.b   GH_V86_KEY+34(%a2)
        beq.s   .v88_ck_fim
        movea.l GH_V86_YPTR(%a2),%a0
        subq.b  #1,GH_V38_YTMR(%a0)
.v88_ck_fim:
        moveq   #1,%d0
        rts
.v88_ck_no:
        moveq   #0,%d0
        rts

        .align  2
.v88_fill:
/* V88 - assa a chave crua no bloco no caminho cheio (~0,7% dos quadros).  %a2 =
   base do bloco; %d5 (nrec) e %a1/%a3 NAO sao tocados.  %a6 e recarregado a
   partir de GH_V86_CURBLK porque .v37_lutador nao promete preserva-lo.  Pose
   fora da ROM grava 0xFFFFFFFF no ponteiro: nenhum frame de dentro da ROM vale
   isso, entao o bloco nunca casa (a V86 forçava o mesmo pelo teste de faixa). */
        move.l  GH_V86_CURBLK,%d0
        cmpi.l  #GH_V86_RAM,%d0
        bne.s   .v88_f_p2
        movea.l #GH_V37_PL1,%a6
        move.l  #GH_V38_YSAV,GH_V86_YPTR(%a2)
        bra.s   .v88_f_lut
.v88_f_p2:
        movea.l #GH_V37_PL2,%a6
        move.l  #GH_V38_YSAV+16,GH_V86_YPTR(%a2)
.v88_f_lut:
        move.w  0x0006(%a6),%d0
        sub.w   GH_V37_ESQ,%d0
        ext.l   %d0
        move.l  %d0,GH_V86_X0(%a2)
        move.w  0x000a(%a6),%d0
        neg.w   %d0
        addi.w  #239,%d0
        add.w   GH_V37_TOP,%d0
        ext.l   %d0
        move.l  %d0,GH_V86_Y0(%a2)
        move.l  0x0034(%a6),GH_V86_KEY+0(%a2)
        move.l  0x0064(%a6),%d0
        move.l  %d0,GH_V86_KEY+4(%a2)
        move.l  0x0068(%a6),%d1
        move.l  %d1,GH_V86_KEY+8(%a2)
        move.l  0x006c(%a6),GH_V86_KEY+12(%a2)
        move.b  0x0003(%a6),GH_V86_KEY+28(%a2)
        move.b  0x0012(%a6),GH_V86_KEY+29(%a2)
        move.b  0x0143(%a6),GH_V86_KEY+30(%a2)
        move.b  0x0181(%a6),GH_V86_KEY+31(%a2)
        move.b  0x01a1(%a6),GH_V86_KEY+32(%a2)
        move.b  0x01bf(%a6),GH_V86_KEY+33(%a2)
        move.l  0x001a(%a6),%d2
        move.l  %d2,GH_V86_KEY+16(%a2)
        movea.l %d2,%a4
        sub.l   #0x00100000,%a4
        cmp.l   #0x00300000,%a4
        bcs.s   .v88_f_anim
        move.l  #0xffffffff,GH_V86_KEY+16(%a2)
        bra.s   .v88_f_am
.v88_f_anim:
        move.l  8(%a4),GH_V86_KEY+20(%a2)
        move.l  0x000c(%a4),GH_V86_KEY+24(%a2)
.v88_f_am:
        move.l  GH_V86_KEY+4(%a2),%d0
        or.l    GH_V86_KEY+8(%a2),%d0
        bne.s   .v88_f_am1
        movea.l GH_V86_YPTR(%a2),%a5
        tst.b   GH_V38_YTMR(%a5)
        beq.s   .v88_f_am0
.v88_f_am1:
        move.b  #1,GH_V86_KEY+34(%a2)
        bra.s   .v88_f_rng
.v88_f_am0:
        clr.b   GH_V86_KEY+34(%a2)
.v88_f_rng:
/* dxlo = -minL e spanx = 383 - (maxR - minL); dylo = -minT e
   spany = 223 - (maxB - minT).  Boxe encostado na borda foi rejeitado la em
   .v37_rect, entao os dois spans sao >= 0 quando a assinatura diz "pode
   deslocar"; se algum for negativo, nenhuma delta passa e o bloco refaz. */
        move.w  GH_V86_BB+0,%d0
        ext.l   %d0
        move.l  %d0,%d1
        neg.l   %d1
        move.l  %d1,GH_V86_RNG+0(%a2)
        move.w  GH_V86_BB+2,%d1
        ext.l   %d1
        sub.l   %d1,%d0
        addi.l  #383,%d0
        move.l  %d0,GH_V86_RNG+4(%a2)
        move.w  GH_V86_BB+4,%d0
        ext.l   %d0
        move.l  %d0,%d1
        neg.l   %d1
        move.l  %d1,GH_V86_RNG+8(%a2)
        move.w  GH_V86_BB+6,%d1
        ext.l   %d1
        sub.l   %d1,%d0
        addi.l  #223,%d0
        move.l  %d0,GH_V86_RNG+12(%a2)
        rts
'''
txt = txt[:a] + NEW + txt[b:]
BK.write_text(txt)
print('v88v2 aplicado')
