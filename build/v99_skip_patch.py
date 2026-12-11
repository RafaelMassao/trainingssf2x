#!/usr/bin/env python3
# tools/v99_skip_patch.py
# GH_V99_SKIP (so com GH_V99_INLINE=1; SONDA DESONESTA de atribuicao de custo):
#   bit1 pula os 4 porteiros | bit2 pula K1..K4 | bit4 pula amarela+empurrao
# Aplica sobre o fonte ja patcheado pelo v99_patch.py.
import sys
P = '/home/ubuntu/work/ssf2x_analysis/tools/v37_boxes.inc'
src = open(P).read()
if 'GH_V99_SKIP' in src:
    print('patch v99_skip ja aplicado'); sys.exit(0)
if 'GH_V99_INLINE' not in src:
    print('ERRO: rode v99_patch.py antes'); sys.exit(2)

src = src.replace('        .ifndef GH_V99_INLINE\n',
    '        .ifndef GH_V99_SKIP\n        .equ    GH_V99_SKIP,    0\n        .endif\n        .ifndef GH_V99_INLINE\n', 1)

a = """        move.l  0x0034(%a6),%d1              /* K1 = tabelas do personagem         */"""
assert a in src
src = src.replace(a, "        .if     GH_V99_SKIP & 2\n        .else\n" + a, 1)
b = """        move.l  0x006c(%a6),%d0              /* K4 = hrad/vrad do agarravel        */
        cmp.l   GH_V86_KEY+16(%a2),%d0
        bne.w   .v86_t_miss
"""
assert b in src
src = src.replace(b, b + "        .endif\n", 1)

c = """        move.l  %d3,%d1
        or.l    %d5,%d1
        bne.w   .v99_am1                     /* campo vivo: amarela desenhada      */"""
assert c in src
src = src.replace(c, "        .if     GH_V99_SKIP & 4\n        ori.l   #0x00010000,%d0              /* amarela fixa: so atribui custo */\n        .else\n" + c, 1)
d = """        move.l  0x000a(%a5),%d1              /* empurrao: RAW (ror + mascara)      */
        ror.l   #8,%d1
        andi.l  #0xff000000,%d1
        or.l    %d1,%d0
"""
assert d in src
src = src.replace(d, d + "        .endif\n", 1)

e = """        move.b  0x0143(%a6),%d0              /* K6: quatro porteiros, byte a byte  */"""
assert e in src
src = src.replace(e, "        .if     GH_V99_SKIP & 1\n        .else\n" + e, 1)
f = """        move.b  0x01bf(%a6),%d0
        cmp.b   GH_V86_KEY+27(%a2),%d0
        bne.w   .v86_t_miss
"""
assert f in src
src = src.replace(f, f + "        .endif\n", 1)
open(P, 'w').write(src)
print('patch v99_skip aplicado')
