#!/usr/bin/env python3
# tools/v99_patch.py
# Sonda V99: CHAVE FUSA DA (GH_V99_INLINE). No caminho do ACERTO, cada campo da
# chave e lido cru, comparado direto contra o bloco e descartado: zero KBUF,
# zero laco, zero jsr/rts. O rebuild (raro) nao perde nada: .v86_store ja chama
# .v86_key sozinho para espelhar a chave nova.  Exige GH_V92_RAW=1 no build,
# porque o packing de K0/empurrao do inline e o do ramo RAW de .v86_key.
#
# Regras de honestidade mantidas:
#   - ranges de ROM da anim e do hbox: fora => miss (iguais ao .v86_k_ruim)
#   - amarela: bit K5 == gravado e o tick de YTMR no quadro de acerto (a variante
#     do bloco le KEY+8/+12/+20, que no acerto Valem os campos vivos)
#   - FLAG byte baixo (clamp), 4 bbox e o mesmo .v86_t_move de sempre
#   - delta != 0 => translacao real; jamais a "posicao gravada" do d2
import sys
P = '/home/ubuntu/work/ssf2x_analysis/tools/v37_boxes.inc'
src = open(P).read()
if 'GH_V99_INLINE' in src:
    print('patch V99 ja aplicado'); sys.exit(0)

anchor = '        .ifndef GH_V98_UNRL'
assert anchor in src, 'ancora .ifndef GH_V98_UNRL sumiu'
src = src.replace(anchor, '        .ifndef GH_V99_INLINE\n        .equ    GH_V99_INLINE, 0\n        .endif\n' + anchor, 1)

A_old = """        jsr     .v86_key                     /* monta KBUF (posx, base_y, K0..K6) */
        .if     GH_V98_UNRL
"""
assert A_old in src, 'regiao A (jsr .v86_key + UNRL) mudou'
INLINE = """        .if     GH_V99_INLINE
/* V99 - chave fusa da: le, compara, descarta.  Sem KBUF no caminho do acerto.
   Packing identico ao ramo RAW de .v86_key (o build liga GH_V92_RAW=1 junto).
   Livres aqui: %d0..%d3, %d5..%d7, %a0, %a4, %a5.  Vivos proibidos: %d4, %a1,
   %a2, %a3, %a6.  Ao sair: %d2=dx, %d3=dy assinados; %d6=delta ja no zero-delta. */
        move.l  0x001a(%a6),%a5              /* roteiro do frame de animacao       */
        move.l  %a5,%d0
        sub.l   #0x00100000,%d0
        cmp.l   #0x00300000,%d0
        bcc.w   .v86_t_miss                  /* anim fora da ROM: refaz sempre     */
        move.l  8(%a5),%d0                   /* K0 = 8,9,A,C (packing RAW)         */
        move.b  0x0c(%a5),%d0
        cmp.l   GH_V86_KEY(%a2),%d0
        bne.w   .v86_t_miss
        move.l  0x0034(%a6),%d1              /* K1 = tabelas do personagem         */
        move.l  %d1,%d0
        sub.l   #0x00100000,%d0
        cmp.l   #0x00300000,%d0
        bcc.w   .v86_t_miss                  /* hbox fora da ROM                   */
        cmp.l   GH_V86_KEY+4(%a2),%d1
        bne.w   .v86_t_miss
        move.l  0x0064(%a6),%d3              /* K2 = hval/vval do agarrao          */
        cmp.l   GH_V86_KEY+8(%a2),%d3
        bne.w   .v86_t_miss
        move.l  0x0068(%a6),%d5              /* K3 = hrad/vrad do agarrao          */
        cmp.l   GH_V86_KEY+12(%a2),%d5
        bne.w   .v86_t_miss
        move.l  0x006c(%a6),%d0              /* K4 = hrad/vrad do agarravel        */
        cmp.l   GH_V86_KEY+16(%a2),%d0
        bne.w   .v86_t_miss
        moveq   #0,%d0
        move.b  0x0003(%a6),%d0              /* K5: modo                           */
        moveq   #0,%d1
        move.b  0x0012(%a6),%d1              /*      flip_x                        */
        lsl.l   #8,%d1
        or.l    %d1,%d0
        move.l  %d3,%d1
        or.l    %d5,%d1
        bne.w   .v99_am1                     /* campo vivo: amarela desenhada      */
        move.l  %a6,%d1
        sub.l   #GH_V37_PL1,%d1
        lsr.l   #8,%d1
        lsr.l   #2,%d1
        lsl.l   #4,%d1
        movea.l #GH_V38_YSAV,%a0
        adda.l  %d1,%a0
        tst.b   GH_V38_YTMR(%a0)
        beq.w   .v99_am0
.v99_am1:
        moveq   #1,%d1
        bra.w   .v99_ams
.v99_am0:
        moveq   #0,%d1
.v99_ams:
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        move.l  0x000a(%a5),%d1              /* empurrao: RAW (ror + mascara)      */
        ror.l   #8,%d1
        andi.l  #0xff000000,%d1
        or.l    %d1,%d0
        cmp.l   GH_V86_KEY+20(%a2),%d0
        bne.w   .v86_t_miss
        move.b  0x0143(%a6),%d0              /* K6: quatro porteiros, byte a byte  */
        cmp.b   GH_V86_KEY+24(%a2),%d0
        bne.w   .v86_t_miss
        move.b  0x0181(%a6),%d0
        cmp.b   GH_V86_KEY+25(%a2),%d0
        bne.w   .v86_t_miss
        move.b  0x01a1(%a6),%d0
        cmp.b   GH_V86_KEY+26(%a2),%d0
        bne.w   .v86_t_miss
        move.b  0x01bf(%a6),%d0
        cmp.b   GH_V86_KEY+27(%a2),%d0
        bne.w   .v86_t_miss
        move.w  0x0006(%a6),%d0              /* posx de tela agora                 */
        sub.w   GH_V37_ESQ,%d0
        ext.l   %d0
        move.l  %d0,%d2
        move.w  0x000a(%a6),%d0              /* base_y agora                       */
        neg.w   %d0
        addi.w  #239,%d0
        add.w   GH_V37_TOP,%d0
        ext.l   %d0
        move.l  %d0,%d3
        sub.l   GH_V86_X0(%a2),%d2           /* dx                                 */
        sub.l   GH_V86_Y0(%a2),%d3           /* dy                                 */
        bra.w   .v99_dxdy
        .else
""" + A_old
src = src.replace(A_old, INLINE, 1)

# fecha o .if INLINE depois do .endif do UNRL + .endif do KEY==0 existente
A_close = """        dbra    %d5,.v86_t_k
        .endif
        .if     GH_V93_FORCE
"""
assert A_close in src, 'regiao de fechamento do laco mudou'
src = src.replace(A_close, """        dbra    %d5,.v86_t_k
        .endif
        .endif
        .if     GH_V93_FORCE
""", 1)

B_old = """        move.l  GH_V86_KBUF,%d2              /* posx de tela agora                */
        move.l  GH_V86_KBUF+4,%d3            /* base_y agora                      */
        sub.l   GH_V86_X0(%a2),%d2           /* dx                                */
        sub.l   GH_V86_Y0(%a2),%d3           /* dy                                */
        move.l  %d2,%d1
        or.l    %d3,%d1
        bne.w   .v86_t_move
"""
assert B_old in src, 'regiao B (delta) mudou'
src = src.replace(B_old, """        .if     GH_V99_INLINE
.v99_dxdy:
        .else
        move.l  GH_V86_KBUF,%d2              /* posx de tela agora                */
        move.l  GH_V86_KBUF+4,%d3            /* base_y agora                      */
        sub.l   GH_V86_X0(%a2),%d2           /* dx                                */
        sub.l   GH_V86_Y0(%a2),%d3           /* dy                                */
        .endif
        move.l  %d2,%d1
        or.l    %d3,%d1
        bne.w   .v86_t_move
""", 1)

C_old = """        move.l  GH_V86_KBUF+16,%d1           /* K2 = campo 0x64 (hval,vval)         */
        or.l    GH_V86_KBUF+20,%d1           /* K3 = campo 0x68 (hrad,vrad)         */
        bne.w   .v86_t_tick0
        move.l  GH_V86_KBUF+28,%d1           /* K5: bit 16 = amarela desenhada      */
        and.l   #0x00ff0000,%d1
        beq.w   .v86_t_tick0
"""
assert C_old in src, 'regiao C (tick da amarela) mudou'
src = src.replace(C_old, """        .if     GH_V99_INLINE
/* No acerto fuso, KBUF nao foi montado: os campos vivos do bloco Valem, porque
   bateram agora mesmo com a chave gravada. */
        move.l  GH_V86_KEY+8(%a2),%d1
        or.l    GH_V86_KEY+12(%a2),%d1
        bne.w   .v86_t_tick0
        move.l  GH_V86_KEY+20(%a2),%d1
        and.l   #0x00ff0000,%d1
        beq.w   .v86_t_tick0
        .else
        move.l  GH_V86_KBUF+16,%d1           /* K2 = campo 0x64 (hval,vval)         */
        or.l    GH_V86_KBUF+20,%d1           /* K3 = campo 0x68 (hrad,vrad)         */
        bne.w   .v86_t_tick0
        move.l  GH_V86_KBUF+28,%d1           /* K5: bit 16 = amarela desenhada      */
        and.l   #0x00ff0000,%d1
        beq.w   .v86_t_tick0
        .endif
""", 1)

open(P, 'w').write(src)
print('patch V99 aplicado')
