#!/usr/bin/env python3
# tools/v98_patch.py
# Sonda V98: encurtar o ACERTO do caminho entregue (GH_V88_KEY=0).
#   GH_V98_UNRL=1 -> troca o laco .v86_t_k (7 iteracoes de move.l/cmp.l/dbra,
#     ~38 ciclos cada) por sete cmp.l diretos endereçados por deslocamento:
#     mesmo testado, mesma saida .v86_t_miss, nenhuma semantica a menos.
#   Empilha com GH_V92_RAW (packing cru de K0/emp/K6, ja honesto no fonte).
import sys
P = '/home/ubuntu/work/ssf2x_analysis/tools/v37_boxes.inc'
src = open(P).read()
if 'GH_V98_UNRL' in src:
    print('patch V98 ja aplicado'); sys.exit(0)

anchor = '        .ifndef GH_V97_FMISS'
assert anchor in src, 'ancora .ifndef GH_V97_FMISS sumiu'
src = src.replace(anchor, '        .ifndef GH_V98_UNRL\n        .equ    GH_V98_UNRL,   0\n        .endif\n' + anchor, 1)

loop = """        jsr     .v86_key                     /* monta KBUF (posx, base_y, K0..K6) */
        movea.l #GH_V86_KBUF+8,%a5
        lea     GH_V86_KEY(%a2),%a4
        moveq   #6,%d5
.v86_t_k:
        move.l  (%a4)+,%d1
        cmp.l   (%a5)+,%d1
        .if     GH_V93_FORCE
        bne.w   .v93_for
        .else
        bne.w   .v86_t_miss
        .endif
        dbra    %d5,.v86_t_k
"""
assert loop in src, 'laco .v86_t_k mudou de forma'
unr = """        jsr     .v86_key                     /* monta KBUF (posx, base_y, K0..K6) */
        .if     GH_V98_UNRL
/* V98 - CONFERENCIA DESTACADA: mesmos sete long, sem indexador nem dbra.
   Nao mexe em %a5 apos a chamada (o laco mexia; quem usa %a5 depois da
   conferencia so e o caminho do miss, que recomeca tudo). */
        cmp.l   GH_V86_KEY+0(%a2),GH_V86_KBUF+8
        bne.w   .v86_t_miss
        cmp.l   GH_V86_KEY+4(%a2),GH_V86_KBUF+12
        bne.w   .v86_t_miss
        cmp.l   GH_V86_KEY+8(%a2),GH_V86_KBUF+16
        bne.w   .v86_t_miss
        cmp.l   GH_V86_KEY+12(%a2),GH_V86_KBUF+20
        bne.w   .v86_t_miss
        cmp.l   GH_V86_KEY+16(%a2),GH_V86_KBUF+24
        bne.w   .v86_t_miss
        cmp.l   GH_V86_KEY+20(%a2),GH_V86_KBUF+28
        bne.w   .v86_t_miss
        cmp.l   GH_V86_KEY+24(%a2),GH_V86_KBUF+32
        bne.w   .v86_t_miss
        .else
        movea.l #GH_V86_KBUF+8,%a5
        lea     GH_V86_KEY(%a2),%a4
        moveq   #6,%d5
.v86_t_k:
        move.l  (%a4)+,%d1
        cmp.l   (%a5)+,%d1
        .if     GH_V93_FORCE
        bne.w   .v93_for
        .else
        bne.w   .v86_t_miss
        .endif
        dbra    %d5,.v86_t_k
        .endif
"""
src = src.replace(loop,
    """        jsr     .v86_key                     /* monta KBUF (posx, base_y, K0..K6) */
        .if     GH_V98_UNRL
/* V98 - CONFERENCIA DESTACADA: mesmos sete long, sem indexador nem dbra.
   So compare: %a5 nao e usado depois da conferencia no caminho do acerto. */
        move.l  GH_V86_KBUF+8,%d1
        cmp.l   GH_V86_KEY(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+12,%d1
        cmp.l   GH_V86_KEY+4(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+16,%d1
        cmp.l   GH_V86_KEY+8(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+20,%d1
        cmp.l   GH_V86_KEY+12(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+24,%d1
        cmp.l   GH_V86_KEY+16(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+28,%d1
        cmp.l   GH_V86_KEY+20(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+32,%d1
        cmp.l   GH_V86_KEY+24(%a2),%d1
        bne.w   .v86_t_miss
        .else
""" + """        movea.l #GH_V86_KBUF+8,%a5
        lea     GH_V86_KEY(%a2),%a4
        moveq   #6,%d5
.v86_t_k:
        move.l  (%a4)+,%d1
        cmp.l   (%a5)+,%d1
        .if     GH_V93_FORCE
        bne.w   .v93_for
        .else
        bne.w   .v86_t_miss
        .endif
        dbra    %d5,.v86_t_k
        .endif
""", 1)
open(P, 'w').write(src)
print('patch V98 aplicado')
