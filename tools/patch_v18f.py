#!/usr/bin/env python3
# V18f: corrige idle/direcao (eori), regravação (ERR latch / coin latch),
# estouro de buffer e clamp de FORCA-do-ALEAT sem FRACO no agarrao.
import io, sys

def patch(path, pairs):
    s = io.open(path, encoding='utf-8').read()
    for old, new in pairs:
        if s.count(old) != 1:
            sys.exit("FALHOU (%dx) em %s:\n%s" % (s.count(old), path, old[:160]))
        s = s.replace(old, new)
    io.open(path, 'w', encoding='utf-8').write(s)
    print("ok", path)

GHOST = 'tools/ghost_v18.inc'
REV = 'tools/rev_engine_v11.inc'

# ---- ITEM 2+3: sem XOR, neutro fica 0x00 e o direcional segue o manche ----
g1_old = """        move.w  GH_PORT_IN0,%d0
        not.w   %d0
        andi.w  #0x007f,%d0                    /* bits 0..6 = P1 */
        bsr.w   gh_v18_mirror_dir_v18          /* tela -> relativo do boneco */
        eori.b  #0x03,%d0                      /* P1 e boneco se encaram */
        move.b  %d0,0(%a1)"""
g1_new = """        move.w  GH_PORT_IN0,%d0
        not.w   %d0
        andi.w  #0x007f,%d0                    /* bits 0..6 = P1 */
        bsr.w   gh_v18_mirror_dir_v18          /* tela -> relativo do boneco */
        /* V18f: sem o eori.b #0x03.  Ele forçava os dois bits de direcao no
         * idle (0x00 virava 0x03), e na tocada 0x03 => SET0=0xFC00, ou seja
         * direita E esquerda "apertadas": o boneco andava sozinho no começo da
         * gravacao.  Tambem invertia o sentido: agora o que o P1 aperta vira o
         * mesmo movimento de tela para o P2, entao direita no meu manche faz o
         * boneco ir para tras dele, como o usuario pediu. */
        move.b  %d0,0(%a1)"""

# ---- ITEM 4: erro de gravacao nunca bloqueia uma gravacao nova ----
g2_old = """.gh_coin_start:
        clr.b   GH_CTIMER
        bsr.w   gh_v18_canary_v18
        tst.b   GH_ERR
        bne.w   .gh_coin_out
        clr.w   GH_LEN
        clr.w   GH_POS
        move.b  #1,GH_STATE
        bra.w   .gh_coin_out"""
g2_new = """.gh_coin_start:
        clr.b   GH_CTIMER
        bsr.w   gh_v18_canary_v18
        tst.b   GH_ERR
        beq.w   .gh_coin_fresh
        /* V18f: GH_ERR so era limpo em gh_v18_init_v18, que roda quando o MAGIC
         * se perde - ou seja, um erro (canario/buffer) matava o ghost ate
         * desligar a placa: gravava uma vez e depois nao gravava nem tocava.
         * Agora qualquer erro vira re-inicio: o record antigo e perdido (que e
         * a sobrescrita que o usuario quer) e a gravacao comeca. */
        move.b  GH_FLAGS,%d1
        bsr.w   gh_v18_init_v18
        move.b  %d1,GH_FLAGS
        move.b  #1,GH_COIN                     /* a ficha continua apertada */
        move.b  #1,GH_STATE
        bra.w   .gh_coin_out
.gh_coin_fresh:
        clr.b   GH_ERR
        clr.w   GH_LEN
        clr.w   GH_POS
        move.b  #1,GH_FRESH
        move.b  #1,GH_STATE
        bra.w   .gh_coin_out"""

# ---- ITEM 4: menu aberto nao pode prender a borda da ficha ----
g3_old = """        tst.b   MENU_OPEN
        beq.w   .gh_tick_coin
        clr.b   GH_STATE
        clr.b   GH_CTIMER
.gh_tick_coin:"""
g3_new = """        tst.b   MENU_OPEN
        beq.w   .gh_tick_coin
        clr.b   GH_STATE
        clr.b   GH_CTIMER
        clr.b   GH_COIN                        /* V18f: ver nota acima */
.gh_tick_coin:"""

# ---- estouro de buffer deixa de ser erro ----
g4_old = """        bcs.w   .gh_g2_reallive
        bset    #1,GH_ERR
        clr.w   GH_LEN                         /* cheio: toca o buffer inteiro */
        move.b  #2,GH_STATE"""
g4_new = """        bcs.w   .gh_g2_reallive
        /* V18f: encher o buffer nao e erro.  Antes lacava GH_ERR (que bloqueava
         * toda gravacao futura) e zerava GH_LEN (a tocada viria 1 frame).
         * Agora so para de gravar e toca o buffer inteiro. */
        move.b  #2,GH_STATE"""

# ---- parada limpa: err nunca fica preso ----
g5_old = """.gh_coin_stop:
        clr.b   GH_STATE
        bra.w   .gh_coin_out"""
g5_new = """.gh_coin_stop:
        clr.b   GH_STATE
        clr.b   GH_ERR                         /* V18f */
        bra.w   .gh_coin_out"""

patch(GHOST, [(g1_old, g1_new), (g2_old, g2_new), (g3_old, g3_new),
              (g4_old, g4_new), (g5_old, g5_new)])

# ---- ITEM 1: FORCA do ALEAT sem FRACO quando o cursor esta no agarrao ----
r1_old = """.rev_cycle_fmode_v15:
        /* V15/V17: linha 7 do ALEAT (FORCA do sorteio), chamada com MENU_SEL=6.
           ALEAT -> FRACO -> MEDIO -> FORTE, e tras volta um passo.  So limita:
           se o golpe sorteado nao aceita a forca, o motor sorteia entre as dele. */
        movem.l %d1-%d3,-(%sp)
        bsr.w   rev_step_v17
        moveq   #0,%d2
        move.b  REV2_FMODE,%d2
        moveq   #4,%d3
        bsr.w   rev_index_step_v17
        move.b  %d2,REV2_FMODE
        movem.l (%sp)+,%d1-%d3
        bra.w   rev_rearm_v11"""
r1_new = """.rev_cycle_fmode_v15:
        /* V15/V17: linha 7 do ALEAT (FORCA do sorteio), chamada com MENU_SEL=6.
           ALEAT -> FRACO -> MEDIO -> FORTE, e tras volta um passo.  So limita:
           se o golpe sorteado nao aceita a forca, o motor sorteia entre as dele.
           V18f: o AGARRAO nao tem forca fraca (mascara 0x14), entao quando o
           cursor da lista esta em um agarrao a linha nao pode parar em FRACO. */
        movem.l %d1-%d3,-(%sp)
        bsr.w   rev_step_v17
        moveq   #0,%d2
        move.b  REV2_FMODE,%d2
        moveq   #4,%d3
        bsr.w   rev_index_step_v17
        move.b  %d2,REV2_FMODE
        cmpi.b  #1,%d2
        bne.w   .rev_cycle_fmode_done
        movem.l %d0/%a0-%a1,-(%sp)
        moveq   #0,%d0
        move.b  REV2_GOLPE,%d0
        bsr.w   rev_entry_v11
        beq.w   .rev_cycle_fmode_rel
        cmpi.b  #1,11(%a1)
        bne.w   .rev_cycle_fmode_rel
        move.b  #2,REV2_FMODE                  /* pula FRACO -> MEDIO */
.rev_cycle_fmode_rel:
        movem.l (%sp)+,%d0/%a0-%a1
.rev_cycle_fmode_done:
        movem.l (%sp)+,%d1-%d3
        bra.w   rev_rearm_v11"""

patch(REV, [(r1_old, r1_new)])
print("todas as edicoes aplicadas")
