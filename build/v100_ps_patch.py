#!/usr/bin/env python3
# tools/v100_ps_patch.py — insere o cache com carimbo POR PASSADA (V100-PS)
# no tools/v37_boxes.inc.  Idempotente: o marcador GH_V100_PSFIX desiste se ja
# aplicado.  Com GH_V100_PS=0 o chip continua byte-a-byte 063E2518.
import sys, os

A = "/home/ubuntu/work/ssf2x_analysis"
BK = os.path.join(A, "tools/v37_boxes.inc")
src = open(BK, encoding="utf-8").read()
if "GH_V100_PSFIX" in src:
    print("GH_V100_PSFIX: ja aplicado")
    sys.exit(0)

# ---------- A) equates (logo apos GH_V100_PROBE) ----------
EQ = """        .equ    GH_V100_PS,     0           /* GH_V100_PSFIX KNOB: 1 = carimbo por passada */
        .equ    GH_V100_RAM,    0x00ff7100  /* base v2 == base historica; P2 = +GH_V86_BLK */
        .equ    GH_V100_STAMP,  8           /* v2: 10 longs unicos K0..K4,FL,PU,MO,AM,K6   */
        .equ    GH_V100_CNTS1,  48          /* 5 bytes: registros por passada              */
        .equ    GH_V100_BBOX1,  52
        .equ    GH_V100_CNT1,   60
        .equ    GH_V100_FLAG1,  62
        .equ    GH_V100_HDR,    64          /* registros comecam aqui (cap 102)            */
        .equ    GH_V100_NREC,   102
        .equ    GH_V100_KB15,   0x00ff7bc0  /* 4 longs: mascaras de K5 (FL,PU,MO,AM)       */
        .equ    GH_V100_SCR,    0x00ff7800  /* 768B: segmentos a preservar no parcial      */
        .equ    GH_V100_OFFS,   0x00ff7b00  /* 6 longs de prefixo + variaveis do emit      */
        .equ    GH_V100_DX,     0x00ff7b18
        .equ    GH_V100_DY,     0x00ff7b1c
        .equ    GH_V100_DLT,    0x00ff7b20
        .equ    GH_V100_EMASK,  0x00ff7b24
        .equ    GH_V100_SCRP,   0x00ff7b28
        .equ    GH_V100_MSAV,   0x00ff7b2c
        .equ    GH_V100_PFX,    0x00ff7b30
        .equ    GH_V100_MARK,   0x00ff7b34  /* word 0x7fff = rebuild cheio (sem uniao)     */
        .equ    GH_V100_PART1,  0x00ff7b40  /* sondas: parciais/cheios por lutador         */
        .equ    GH_V100_PART2,  0x00ff7b44
        .equ    GH_V100_FULL1,  0x00ff7b48
        .equ    GH_V100_FULL2,  0x00ff7b4c
        .equ    GH_V100_FLD,    0x00ff7b50  /* sonda: vetor de campos que divergiram */
        .equ    GH_V100_HIS,    0x00ff7b60  /* 12 longs: diffs por campo + m31/outros */
"""
anchor = "        .equ    GH_V100_PROBE, 0\n"
assert src.count(anchor) == 1, "A: ancorador PROBE"
src = src.replace(anchor, anchor + EQ)

# ---------- B) chamada no caminho quente ----------
OLD = """        movea.l #GH_V86_RAM,%a2
        movea.l #GH_V37_PL1,%a6
        jsr     .v86_um
        movea.l #GH_V86_RAM+GH_V86_BLK,%a2
        movea.l #GH_V37_PL2,%a6
        jsr     .v86_um
"""
NEW = """        .if     GH_V100_PS
        movea.l #GH_V100_RAM,%a2
        movea.l #GH_V37_PL1,%a6
        jsr     .v100_um
        movea.l #GH_V100_RAM+GH_V86_BLK,%a2
        movea.l #GH_V37_PL2,%a6
        jsr     .v100_um
        bra.w   .v37_saida_draw
        .else
""" + OLD + """        .endif
"""
assert src.count(OLD) == 1, "B: bloco de chamada"
src = src.replace(OLD, NEW)

# ---------- C) espelho de carimbos no fim de .v86_key ----------
KC = """        move.l  %d0,GH_V86_KBUF+32           /* K6 porteiros do agarravel           */
        .endif
"""
assert src.count(KC) == 1, "C: fim de .v86_key"
KMASK = KC + """        .if     GH_V100_PS
/* V100 - espelho das mascaras de K5 (4 longs: FL,PU,MO,AM).  O bloco v2 guarda
   os campos UNICOS e a conferencia deriva a mascara de passadas por OR de
   dependencias, entao nao ha duplicata de long nem no bloco nem no espelho. */
        move.l  GH_V86_KBUF+28,%d0
        andi.l  #0x0000ff00,%d0
        move.l  %d0,GH_V100_KB15+0
        move.l  GH_V86_KBUF+28,%d0
        andi.l  #0xff000000,%d0
        move.l  %d0,GH_V100_KB15+4
        move.l  GH_V86_KBUF+28,%d0
        andi.l  #0x000000ff,%d0
        move.l  %d0,GH_V100_KB15+8
        move.l  GH_V86_KBUF+28,%d0
        andi.l  #0x00ff0000,%d0
        move.l  %d0,GH_V100_KB15+12
        .endif
"""
src = src.replace(KC, KMASK)

# ---------- D) limpeza no boot ----------
BC = "        clr.w   GH_V86_RAM+GH_V86_BLK+GH_V86_FLAG\n"
assert src.count(BC) == 1, "D: boot clear"
src = src.replace(BC, BC + """        .if     GH_V100_PS
        clr.w   GH_V100_RAM+GH_V100_FLAG1
        clr.w   GH_V100_RAM+GH_V86_BLK+GH_V100_FLAG1
        .endif
""")

# ---------- E) codigo PS no fim do arquivo ----------
src += """
        .if     GH_V100_PS
/* =====================================================================
   V100-PS (GH_V100_PSFIX) — cache com carimbo POR PASSADA.
   Evidencia da sonda (docs/V94_ESTADO_SESSAO.md): os misses do pulo mudam
   apenas K0 (frame de anim) e K5 (modo/flip/amarela/empurrao); registros por
   passada = [golpe 0, vulneros 24, empurrao 8, agarravel 8, alcance 0].  O
   SK234 (rebuild so das passadas 0/1) fechou 0100=41 => o quadro restante do
   0100 e o burst dos rebuilds de 40 registros.  Aqui o bloco guarda 5
   carimbos (15 longs, GH_V100_KB15) e, no miss, refaz apenas as passadas cujo
   carimbo divergiu; as demais saem do proprio bloco transladadas por %d6
   (kernel de copia — provadamente barato).  Todas divergem => rebuild cheio
   (comportamento V91).  Acerto = mesmos 15 cmp.l; translado identico a
   .v86_t_move.  Contagem por passada mora no 4o long de cada grupo (byte
   baixo), entao o emit nao precisa recompor offsets.
   ===================================================================== */
        .align  2
.v100_try:
/* %d0=1 => fila preenchida por copia.  %d0=0 => refazer; mascara dos grupos
   divergentes (bit i = passada i) fica em GH_V100_EMASK.  Proibidos: %d4,
   %a1, %a2 (base do bloco), %a3, %a6. */
        moveq   #0,%d0
        move.w  GH_V100_FLAG1(%a2),%d1
        andi.w  #0xff00,%d1
        cmpi.w  #0xa500,%d1
        beq.w   .v100_tr_ok
        addq.l  #1,GH_V100_HIS+48            /* sonda: FLAG invalido               */
        move.l  #0x1f,GH_V100_EMASK          /* nunca gravado/invalido: cheio      */
        move.w  #0x7fff,GH_V100_MARK
        jsr     .v86_key                     /* KB15 tem de valer para o store     */
        bra.w   .v100_t_no
.v100_tr_ok:
        jsr     .v86_key                     /* KBUF + mascaras KB15               */
        moveq   #0,%d5                       /* mascara de passadas a refazer      */
        moveq   #0,%d1                       /* mascara de CAMPOS divergentes      */
        move.l  GH_V100_STAMP+0(%a2),%d0
        cmp.l   GH_V86_KBUF+8,%d0            /* K0: g0,g1,g2                        */
        beq.s   .v100_c1
        ori.l   #7,%d5
        addq.l  #1,GH_V100_HIS+0
.v100_c1:
        move.l  GH_V100_STAMP+4(%a2),%d0
        cmp.l   GH_V86_KBUF+12,%d0           /* K1: g0,g1,g2                        */
        beq.s   .v100_c2
        ori.l   #7,%d5
        addq.l  #1,GH_V100_HIS+4
.v100_c2:
        move.l  GH_V100_STAMP+8(%a2),%d0
        cmp.l   GH_V86_KBUF+16,%d0           /* K2: g4                              */
        beq.s   .v100_c3
        ori.l   #16,%d5
        addq.l  #1,GH_V100_HIS+8
.v100_c3:
        move.l  GH_V100_STAMP+12(%a2),%d0
        cmp.l   GH_V86_KBUF+20,%d0           /* K3: g4                              */
        beq.s   .v100_c4
        ori.l   #16,%d5
        addq.l  #1,GH_V100_HIS+12
.v100_c4:
        move.l  GH_V100_STAMP+16(%a2),%d0
        cmp.l   GH_V86_KBUF+24,%d0           /* K4: g3                              */
        beq.s   .v100_c5
        ori.l   #8,%d5
        addq.l  #1,GH_V100_HIS+16
.v100_c5:
        move.l  GH_V100_STAMP+20(%a2),%d0
        cmp.l   GH_V100_KB15+0,%d0           /* FLIP: g0,g1                         */
        beq.s   .v100_c6
        ori.l   #3,%d5
        addq.l  #1,GH_V100_HIS+20
.v100_c6:
        move.l  GH_V100_STAMP+24(%a2),%d0
        cmp.l   GH_V100_KB15+4,%d0           /* EMPURRAO: g0,g2                     */
        beq.s   .v100_c7
        ori.l   #5,%d5
        addq.l  #1,GH_V100_HIS+24
.v100_c7:
        move.l  GH_V100_STAMP+28(%a2),%d0
        cmp.l   GH_V100_KB15+8,%d0           /* MODO: g0,g3                         */
        beq.s   .v100_c8
        ori.l   #9,%d5
        addq.l  #1,GH_V100_HIS+28
.v100_c8:
        move.l  GH_V100_STAMP+32(%a2),%d0
        cmp.l   GH_V100_KB15+12,%d0          /* AMARELA: g0,g4                      */
        beq.s   .v100_c9
        ori.l   #17,%d5
        addq.l  #1,GH_V100_HIS+32
.v100_c9:
        move.l  GH_V100_STAMP+36(%a2),%d0
        cmp.l   GH_V86_KBUF+32,%d0           /* K6: g3                              */
        beq.s   .v100_g5
        ori.l   #8,%d5
        addq.l  #1,GH_V100_HIS+36
.v100_g5:
        move.l  %d1,GH_V100_FLD
        tst.l   %d5
        beq.s   .v100_g6
        cmpi.l  #0x1f,%d5
        bne.s   .v100_g7
        addq.l  #1,GH_V100_HIS+40
        bra.s   .v100_g6
.v100_g7:
        addq.l  #1,GH_V100_HIS+44
.v100_g6:
        tst.l   %d5
        bne.w   .v100_t_bad
/* tudo igual: translado legitimo? (mesmas guardas de .v86_t_move) */
        move.l  GH_V86_KBUF+0,%d2
        move.l  GH_V86_KBUF+4,%d3
        sub.l   GH_V86_X0(%a2),%d2           /* dx                                 */
        sub.l   GH_V86_Y0(%a2),%d3           /* dy                                 */
        tst.b   GH_V100_FLAG1+1(%a2)         /* clamp => so posicao identica       */
        bne.w   .v100_bad1f
        move.w  GH_V100_BBOX1+0(%a2),%d1
        ext.l   %d1
        add.l   %d2,%d1
        bmi.w   .v100_bad1f
        move.w  GH_V100_BBOX1+2(%a2),%d1
        ext.l   %d1
        add.l   %d2,%d1
        cmpi.l  #383,%d1
        bgt.w   .v100_bad1f
        move.w  GH_V100_BBOX1+4(%a2),%d1
        ext.l   %d1
        add.l   %d3,%d1
        bmi.w   .v100_bad1f
        move.w  GH_V100_BBOX1+6(%a2),%d1
        ext.l   %d1
        add.l   %d3,%d1
        cmpi.l  #223,%d1
        bgt.w   .v100_bad1f
        move.l  %d2,%d6                      /* delta empacotado (dx<<16 | dy)     */
        lsl.l   #8,%d6
        lsl.l   #8,%d6
        and.l   #0x0000ffff,%d3
        or.l    %d3,%d6
        bra.w   .v100_t_vivo
.v100_bad1f:
        addq.l  #1,GH_V100_HIS+52            /* sonda: clamp/bbox rejeitou         */
        moveq   #0x1f,%d5
.v100_t_bad:
        addq.l  #1,GH_V86_STAT+8             /* miss (comparacao de carimbos)      */
        move.l  %d5,GH_V100_EMASK
        moveq   #0,%d0
        rts
.v100_t_no:
        moveq   #0,%d0
        rts
/* ---- copia integral (mesma de .v86_t_vivo, enderecos v2) ---- */
        .align  2
.v100_t_vivo:
/* Amarela presa por trava: desconta o timer tambem no caminho de copia
   (identico a .v86_t_vivo default, que le KBUF). */
        move.l  GH_V86_KBUF+16,%d1           /* K2 = campo 0x64                    */
        or.l    GH_V86_KBUF+20,%d1           /* K3 = campo 0x68                    */
        bne.w   .v100_tick0
        move.l  GH_V86_KBUF+28,%d1           /* K5: bit 16 = amarela desenhada     */
        and.l   #0x00ff0000,%d1
        beq.w   .v100_tick0
        move.l  %a6,%d1
        sub.l   #GH_V37_PL1,%d1
        lsr.l   #8,%d1
        lsr.l   #2,%d1
        lsl.l   #4,%d1
        movea.l #GH_V38_YSAV,%a0
        adda.l  %d1,%a0
        subq.b  #1,GH_V38_YTMR(%a0)
.v100_tick0:
        moveq   #0,%d5
        move.w  GH_V100_CNT1(%a2),%d5        /* n registros gravados               */
        move.l  %d5,%d3
        tst.l   %d6
        bne.w   .v100_st1
        addq.l  #1,GH_V86_STAT+0
        bra.w   .v100_st2
.v100_st1:
        addq.l  #1,GH_V86_STAT+4
.v100_st2:
        lea     GH_V100_HDR(%a2),%a0
        tst.l   %d5
        beq.w   .v100_t_done
        subq.l  #1,%d5
.v100_cp:
        move.l  (%a0)+,%d1
        add.l   %d6,%d1
        move.l  %d1,(%a1)+
        move.l  (%a0)+,(%a1)+
        dbra    %d5,.v100_cp
        add.w   %d3,%d4
.v100_t_done:
        moveq   #1,%d0
        rts
/* ---- um lutador ---- */
        .align  2
.v100_um:
/* Entrada/saida iguais a .v86_um: %a1 cursor da fila, %a2 base do bloco, %a6
   lutador.  No miss refaz so as passadas marcadas; o resto copia do bloco. */
        jsr     .v100_try
        tst.l   %d0
        bne.w   .v100_um_fim
        move.l  #0x7fff8000,GH_V86_BB        /* minL=+inf, maxR=-inf               */
        move.l  #0x7fff8000,GH_V86_BB+4      /* minT=+inf, maxB=-inf               */
        move.b  #1,GH_V86_BB+GH_V86_ACT      /* liga o coletor de bbox             */
        move.l  %a2,GH_V86_CURBLK
        move.l  GH_V100_EMASK,%d5
        cmpi.l  #0x1f,%d5
        beq.w   .v100_full
/* ---- parcial: o translado das partes mantidas tem de ser legitimo ---- */
        tst.b   GH_V100_FLAG1+1(%a2)
        bne.w   .v100_full
        move.w  GH_V100_CNT1(%a2),%d1
        beq.w   .v100_full
        move.l  GH_V86_KBUF+0,%d2            /* dx agora - X0 gravado              */
        move.l  GH_V86_KBUF+4,%d3
        sub.l   GH_V86_X0(%a2),%d2
        sub.l   GH_V86_Y0(%a2),%d3
        move.w  GH_V100_BBOX1+0(%a2),%d1
        ext.l   %d1
        add.l   %d2,%d1
        bmi.w   .v100_full
        move.w  GH_V100_BBOX1+2(%a2),%d1
        ext.l   %d1
        add.l   %d2,%d1
        cmpi.l  #383,%d1
        bgt.w   .v100_full
        move.w  GH_V100_BBOX1+4(%a2),%d1
        ext.l   %d1
        add.l   %d3,%d1
        bmi.w   .v100_full
        move.w  GH_V100_BBOX1+6(%a2),%d1
        ext.l   %d1
        add.l   %d3,%d1
        cmpi.l  #223,%d1
        bgt.w   .v100_full
        move.l  %d2,GH_V100_DX
        move.l  %d3,GH_V100_DY               /* dy assinado ANTES da mascara       */
        move.l  %d2,%d6
        lsl.l   #8,%d6
        lsl.l   #8,%d6
        and.l   #0x0000ffff,%d3
        or.l    %d3,%d6
        move.l  %d6,GH_V100_DLT
        move.w  #0,GH_V100_MARK              /* store faz uniao do bbox            */
        cmpa.l  #GH_V100_RAM,%a2
        bne.s   .v100_pa2
        addq.l  #1,GH_V100_PART1
        bra.s   .v100_pa0
.v100_pa2:
        addq.l  #1,GH_V100_PART2
.v100_pa0:
/* prefixos old: OFFS[i] = registros das passadas 0..i-1 (longs) */
        movea.l #GH_V100_OFFS,%a4
        movea.l GH_V86_CURBLK,%a5
        moveq   #0,%d7
        movea.l #0,%a3
.v100_p1:
        move.l  %a3,%d0
        lsl.l   #2,%d0
        move.l  %d7,(%a4,%d0.w)
        move.l  %a3,%d1
        move.b  GH_V100_CNTS1(%a5,%d1.w),%d2
        andi.l  #0xff,%d2
        add.l   %d2,%d7
        addq.l  #1,%a3
        cmpa.l  #5,%a3
        bcs.s   .v100_p1
        move.l  %a3,%d0
        lsl.l   #2,%d0
        move.l  %d7,(%a4,%d0.w)              /* OFFS[5] = total velho              */
/* copia para o scratch as passadas a manter (na ordem) */
        movea.l #GH_V100_SCR,%a5
        movea.l #0,%a3
.v100_p2:
        move.l  %a3,%d0
        lsl.l   #2,%d0
        move.l  (%a4,%d0.w),%d2
        addq.l  #4,%d0
        move.l  (%a4,%d0.w),%d1
        sub.l   %d2,%d1                      /* n_i velho                          */
        beq.s   .v100_p2n
        move.l  %a3,%d0
        btst    %d0,%d5
        bne.s   .v100_p2n
        movea.l GH_V86_CURBLK,%a0
        lea     GH_V100_HDR(%a0),%a0
        move.l  %d2,%d0
        lsl.l   #3,%d0
        adda.l  %d0,%a0
        subq.l  #1,%d1
.v100_p3:
        move.l  (%a0)+,(%a5)+
        move.l  (%a0)+,(%a5)+
        dbra    %d1,.v100_p3
.v100_p2n:
        addq.l  #1,%a3
        cmpa.l  #5,%a3
        bcs.s   .v100_p2
/* emite na ordem 0..4: refaz via .v37_lutador ou copia do scratch transladando.
   .v37_lutador destroi %d0..%d7 e %a0/%a4/%a5 => tudo que atravessa o jsr
   mora em GH_V100_OFFS. */
        lea     GH_V100_HDR(%a2),%a2         /* %a2 = cursor do espelho (PWRITE)   */
        movea.l #GH_V100_SCR,%a5
        move.l  %a5,GH_V100_SCRP
        move.l  #0,GH_V100_PFX
        movea.l #0,%a3
.v100_e1:
        movea.l GH_V100_SCRP,%a5
        movea.l GH_V86_CURBLK,%a0
        move.l  %a3,%d1
        move.b  GH_V100_CNTS1(%a0,%d1.w),%d2
        andi.l  #0xff,%d2                    /* n velho da passada                */
        move.l  %d2,%d3
        move.l  GH_V100_EMASK,%d5
        move.l  %a3,%d0
        btst    %d0,%d5
        bne.s   .v100_ere
        tst.l   %d2
        beq.s   .v100_ew                     /* nada a copiar nesta passada       */
        add.l   %d3,GH_V100_PFX
        move.l  GH_V100_DLT,%d6
        subq.l  #1,%d2
.v100_e2:
        move.l  (%a5)+,%d0
        add.l   %d6,%d0
        move.l  %d0,(%a1)+
        move.l  %d0,(%a2)+
        move.l  (%a5)+,(%a1)+
        move.l  (%a5)+,(%a2)+
        dbra    %d2,.v100_e2
        bra.s   .v100_ew
.v100_ere:
        move.l  %a2,GH_V100_MSAV
        jsr     .v37_lutador                 /* usa %a6 e %a3, avanca %a1 e %d4    */
        move.l  %a2,%d3
        sub.l   GH_V100_MSAV,%d3
        lsr.l   #3,%d3                       /* n novo desta passada              */
        add.l   %d3,GH_V100_PFX
        movea.l GH_V86_CURBLK,%a0
        move.l  %a3,%d1
.v100_ew:
        move.l  %a5,GH_V100_SCRP
        move.b  %d3,GH_V100_CNTS1(%a0,%d1.w)   /* contagem nova (byte baixo)   */
        addq.l  #1,%a3
        cmpa.l  #5,%a3
        bcs.w   .v100_e1
        move.l  GH_V100_PFX,%d0
        add.w   %d0,%d4                      /* copia nao roda .v46_*: soma a mao  */
        bra.w   .v100_um_fecho
/* ---- rebuild cheio (comportamento V91) ---- */
        .align  2
.v100_full:
        cmpa.l  #GH_V100_RAM,%a2
        bne.s   .v100_fu2
        addq.l  #1,GH_V100_FULL1
        bra.s   .v100_fu0
.v100_fu2:
        addq.l  #1,GH_V100_FULL2
.v100_fu0:
        move.l  #0x1f,GH_V100_EMASK
        move.w  #0x7fff,GH_V100_MARK
        lea     GH_V100_HDR(%a2),%a2
        movea.l #0,%a3
.v100_fp:
        move.l  %a2,GH_V100_OFFS+56          /* snapshot do cursor                 */
        jsr     .v37_lutador
        move.l  %a2,%d0
        sub.l   GH_V100_OFFS+56,%d0
        lsr.l   #3,%d0                       /* registros desta passada           */
        movea.l GH_V86_CURBLK,%a0
        move.l  %a3,%d1
        move.b  %d0,GH_V100_CNTS1(%a0,%d1.w)
        addq.l  #1,%a3
        cmpa.l  #5,%a3
        bcs.s   .v100_fp
.v100_um_fecho:
        clr.b   GH_V86_BB+GH_V86_ACT         /* desliga o coletor                  */
        jmp     .v100_store
.v100_um_fim:
        rts
/* ---- fecha o bloco v2 ---- */
        .align  2
.v100_store:
/* O emit ja escreveu registros (fila+espelho) e as contagens por passada.
   Aqui: nrec, carimbos vivos -> bloco, X0/Y0, bbox (no parcial, uniao com o
   velho transladado, porque as partes mantidas nao passaram pelo coletor) e a
   assinatura. */
        movea.l GH_V86_CURBLK,%a4
        move.l  %a2,%d5
        sub.l   %a4,%d5
        sub.l   #GH_V100_HDR,%d5
        lsr.l   #3,%d5
        movea.l %a4,%a2                      /* %a2 := base do bloco               */
        cmpi.l  #GH_V100_NREC,%d5
        bls.w   .v100_sgo
        addq.l  #1,GH_V86_STAT+16            /* estourou a capacidade              */
.v100_soff:
        clr.w   GH_V100_FLAG1(%a2)
        rts
.v100_sgo:
        tst.l   %d5
        beq.w   .v100_soff
        move.w  %d5,GH_V100_CNT1(%a2)
        cmpi.l  #64,%d5
        bls.s   .v100_sn0
        addq.l  #1,GH_V86_STAT+12
.v100_sn0:
        tst.w   GH_V100_MARK
        bne.w   .v100_sbb                    /* cheio: nada mantido, bbox fresco   */
        move.l  GH_V100_DX,%d0
        move.l  GH_V100_DY,%d1
        move.w  GH_V100_BBOX1+0(%a2),%d2     /* minL = min(oldL+dx, BB)            */
        ext.l   %d2
        add.l   %d0,%d2
        move.w  GH_V86_BB+0,%d3
        ext.l   %d3
        cmp.l   %d3,%d2
        bls.s   .v100_u0
        move.l  %d3,%d2
.v100_u0:
        move.w  GH_V100_BBOX1+2(%a2),%d3     /* maxR = max(oldR+dx, BB)            */
        ext.l   %d3
        add.l   %d0,%d3
        move.w  GH_V86_BB+2,%d6
        ext.l   %d6
        cmp.l   %d6,%d3
        bge.s   .v100_u1
        move.l  %d6,%d3
.v100_u1:
        move.w  GH_V100_BBOX1+4(%a2),%d6     /* minT = min(oldT+dy, BB)            */
        ext.l   %d6
        add.l   %d1,%d6
        move.w  GH_V86_BB+4,%d7
        ext.l   %d7
        cmp.l   %d7,%d6
        bls.s   .v100_u2
        move.l  %d7,%d6
.v100_u2:
.v100_u2:
        move.w  GH_V100_BBOX1+6(%a2),%d7     /* maxB = max(oldB+dy, BB)            */
        ext.l   %d7
        add.l   %d1,%d7
        move.w  GH_V86_BB+6,%d0              /* dx nao serve mais: %d0 livre       */
        ext.l   %d0
        cmp.l   %d0,%d7
        bge.s   .v100_u3
        move.l  %d0,%d7
.v100_u3:
        move.w  %d2,GH_V86_BB+0
        move.w  %d3,GH_V86_BB+2
        move.w  %d6,GH_V86_BB+4
        move.w  %d7,GH_V86_BB+6
.v100_sbb:
/* carimbos vivos -> bloco (passo 12 -> 16; o byte +12 de cada grupo ja contem
   a contagem gravada pelo emit e nao e tocada aqui) */
        move.l  GH_V86_KBUF+8,GH_V100_STAMP+0(%a2)
        move.l  GH_V86_KBUF+12,GH_V100_STAMP+4(%a2)
        move.l  GH_V86_KBUF+16,GH_V100_STAMP+8(%a2)
        move.l  GH_V86_KBUF+20,GH_V100_STAMP+12(%a2)
        move.l  GH_V86_KBUF+24,GH_V100_STAMP+16(%a2)
        move.l  GH_V100_KB15+0,GH_V100_STAMP+20(%a2)
        move.l  GH_V100_KB15+4,GH_V100_STAMP+24(%a2)
        move.l  GH_V100_KB15+8,GH_V100_STAMP+28(%a2)
        move.l  GH_V100_KB15+12,GH_V100_STAMP+32(%a2)
        move.l  GH_V86_KBUF+32,GH_V100_STAMP+36(%a2)
        move.l  GH_V86_KBUF+0,GH_V86_X0(%a2)
        move.l  GH_V86_KBUF+4,GH_V86_Y0(%a2)
/* BUG (heranca v1->v2): a copia BB -> BBOX do bloco sumiu quando o
   layout virou STAMP; o try le GH_V100_BBOX1 e nunca ninguem gravou ali.
   Gravamos agora, com o BB FINAL (depois da uniao do parcial). */
        move.l  GH_V86_BB+0,GH_V100_BBOX1+0(%a2)
        move.l  GH_V86_BB+4,GH_V100_BBOX1+4(%a2)
/* assinatura: mesmo teste da V86 (bbox dentro da tela e C2==C3) */
        move.w  GH_V86_BB+0,%d1
        ext.l   %d1
        bmi.w   .v100_snosh
        move.w  GH_V86_BB+2,%d1
        ext.l   %d1
        cmpi.l  #383,%d1
        bgt.w   .v100_snosh
        move.w  GH_V86_BB+4,%d1
        ext.l   %d1
        bmi.w   .v100_snosh
        move.w  GH_V86_BB+6,%d1
        ext.l   %d1
        cmpi.l  #223,%d1
        bgt.w   .v100_snosh
        move.b  GH_V38_C2,%d1
        cmp.b   GH_V38_C3,%d1
        bne.w   .v100_snosh
        addq.l  #1,GH_V100_HIS+56            /* sonda: stores a500                 */
        move.w  #0xa500,GH_V100_FLAG1(%a2)
        bra.w   .v100_sfim
.v100_snosh:
        addq.l  #1,GH_V100_HIS+60            /* sonda: stores a501                 */
        move.w  #0xa501,GH_V100_FLAG1(%a2)
.v100_sfim:
        addq.l  #1,GH_V86_STAT+20            /* stores concluidos                  */
        rts
        .endif
"""
src = src.rstrip("\n") + "\n"
open(BK, "w", encoding="utf-8").write(src)
print("GH_V100_PSFIX: aplicado")
