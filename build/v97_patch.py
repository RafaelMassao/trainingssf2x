#!/usr/bin/env python3
# tools/v97_patch.py
# Sonda V97: bypass HONESTO do cache de pose.  GH_V97_FMISS:
#   0 = nada (gate 063E2518 preservado)
#   1 = .v86_try cai sempre em .v86_t_miss SEM montar .v86_key nem rodar os
#       sete cmp.l (rebuild todo quadro, espelho/.v86_store continua)
#   2 = 1 + pula o .v86_store (rebuild puro, zero cache: o desenho e sempre o
#       caminho original de .v37_lutador)
# Motivo: ZD provou que a ESCRITA nao vale quadro; o diff por quadro (V86_SEQ)
# provou que o ZD2 corrompe um banco a cada dois quadros (alternancia
# 141d1768/208c1e78) => a escrita tem de acontecer todo quadro.  Resta a CHAVE.
import sys, re
P = '/home/ubuntu/work/ssf2x_analysis/tools/v37_boxes.inc'
src = open(P).read()
if 'GH_V97_FMISS' in src:
    print('patch V97 ja aplicado'); sys.exit(0)

# 1) .equ padrao junto dos outros .ifndef
anchor = '        .ifndef GH_V88_KEY'
assert anchor in src, 'ancora .ifndef GH_V88_KEY sumiu'
src = src.replace(anchor, """        .ifndef GH_V97_FMISS
        .equ    GH_V97_FMISS,   0
        .endif
""" + anchor, 1)

# 2) .v86_try: cair no miss sem montar a chave
a2 = """        moveq   #0,%d0
        move.w  GH_V86_FLAG(%a2),%d1         /* assinatura do bloco (0xA5xx)      */"""
assert a2 in src, 'ancora do topo de .v86_try sumiu'
src = src.replace(a2, """        .if     GH_V97_FMISS
/* V97 - SONDA: nunca tenta o cache.  Reconstruir todo quadro e o caminho
   ORIGINAL (caixa sempre fresca); o que sai daqui e a chave e os cmp.l. */
        bra.w   .v86_t_miss
        .endif
""" + a2, 1)

# 3) .v86_um: FMISS==2 tambem nao espelha
a3 = """        clr.b   GH_V86_BB+GH_V86_ACT         /* desliga o coletor                */
        jmp     .v86_store"""
assert a3 in src, 'ancora do jmp .v86_store sumiu'
src = src.replace(a3, """        clr.b   GH_V86_BB+GH_V86_ACT         /* desliga o coletor                */
        .if     GH_V97_FMISS == 2
        jmp     .v86_um_fim
        .else
        jmp     .v86_store
        .endif""", 1)

open(P, 'w').write(src)
print('patch V97 aplicado')
