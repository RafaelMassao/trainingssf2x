#!/usr/bin/env python3
# V102 g8 = g7 com sondagem dobrada:
#  - posx+posy viram UM cmp.l (6(a6) e a(a6) sao adjacentes: FP+8=posx, FP+12=posy,
#    o long em 6(a6) cobre os dois em big-endian);
#  - COLL vira cmp.w no word baixo (GH_V40_COLL+2): os dois bancos do pool
#    (0x700000/0x708000) diferem no bit 15 do word baixo, entao word baixo igual
#    NUNCA esconde troca de banco;
#  - gravador espelha os dois dobs (stores 24 -> 20 instrucoes).
import sys, re

p = "/tmp/inc_g8.inc"
src = open(p, encoding="utf-8").read()

# ---------- probe P1 ----------
old_p1 = """        movea.l #GH_V37_PL1,%a6
        move.w  0x000a(%a6),%d0
        cmp.w   GH_V102_FP1+12,%d0
        bne.w   .v102_normal
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),%d0
        cmp.l   GH_V102_FP1,%d0
        bne.w   .v102_normal
        move.w  0x000c(%a0),%d0
        cmp.w   GH_V102_FP1+4,%d0
        bne.w   .v102_normal
        move.w  0x0006(%a6),%d0
        cmp.w   GH_V102_FP1+8,%d0
        bne.w   .v102_normal
        move.b  0x0012(%a6),%d0"""
new_p1 = """        movea.l #GH_V37_PL1,%a6
        move.l  0x0006(%a6),%d0             /* g8: posx+posy num long so       */
        cmp.l   GH_V102_FP1+8,%d0
        bne.w   .v102_normal
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),%d0
        cmp.l   GH_V102_FP1,%d0
        bne.w   .v102_normal
        move.w  0x000c(%a0),%d0
        cmp.w   GH_V102_FP1+4,%d0
        bne.w   .v102_normal
        move.b  0x0012(%a6),%d0"""
assert src.count(old_p1) == 1, "P1 probe nao encontrado"
src = src.replace(old_p1, new_p1)

# ---------- probe P2 ----------
old_p2 = """        movea.l #GH_V37_PL2,%a6
        move.w  0x000a(%a6),%d0
        cmp.w   GH_V102_FP2+12,%d0
        bne.w   .v102_normal
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),%d0
        cmp.l   GH_V102_FP2,%d0
        bne.w   .v102_normal
        move.w  0x000c(%a0),%d0
        cmp.w   GH_V102_FP2+4,%d0
        bne.w   .v102_normal
        move.w  0x0006(%a6),%d0
        cmp.w   GH_V102_FP2+8,%d0
        bne.w   .v102_normal
        move.b  0x0012(%a6),%d0"""
new_p2 = """        movea.l #GH_V37_PL2,%a6
        move.l  0x0006(%a6),%d0             /* g8: posx+posy num long so       */
        cmp.l   GH_V102_FP2+8,%d0
        bne.w   .v102_normal
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),%d0
        cmp.l   GH_V102_FP2,%d0
        bne.w   .v102_normal
        move.w  0x000c(%a0),%d0
        cmp.w   GH_V102_FP2+4,%d0
        bne.w   .v102_normal
        move.b  0x0012(%a6),%d0"""
assert src.count(old_p2) == 1, "P2 probe nao encontrado"
src = src.replace(old_p2, new_p2)

# ---------- probe COLL ----------
old_c = """        move.l  GH_V40_COLL,%d0
        cmp.l   GH_V102_FP1+24,%d0
        bne.w   .v102_normal"""
new_c = """        move.w  GH_V40_COLL+2,%d0           /* g8: word baixo basta (bancos   */
        cmp.w   GH_V102_FP1+24,%d0          /* diferem no bit 15 do baixo)     */
        bne.w   .v102_normal"""
assert src.count(old_c) == 1, "COLL probe nao encontrado"
src = src.replace(old_c, new_c)

# ---------- gravador ----------
old_g = """        movea.l #GH_V37_PL1,%a6
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),GH_V102_FP1
        move.w  0x000c(%a0),GH_V102_FP1+4
        move.w  0x0006(%a6),GH_V102_FP1+8
        move.w  0x000a(%a6),GH_V102_FP1+12
        move.b  0x0012(%a6),GH_V102_FP1+16
        move.b  0x0003(%a6),GH_V102_FP1+20
        movea.l #GH_V37_PL2,%a6
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),GH_V102_FP2
        move.w  0x000c(%a0),GH_V102_FP2+4
        move.w  0x0006(%a6),GH_V102_FP2+8
        move.w  0x000a(%a6),GH_V102_FP2+12
        move.b  0x0012(%a6),GH_V102_FP2+16
        move.b  0x0003(%a6),GH_V102_FP2+20
        move.l  GH_V40_COLL,GH_V102_FP1+24
        move.l  GH_V40_COLL,GH_V102_FP2+24"""
new_g = """        movea.l #GH_V37_PL1,%a6
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),GH_V102_FP1
        move.w  0x000c(%a0),GH_V102_FP1+4
        move.l  0x0006(%a6),GH_V102_FP1+8   /* g8: posx+posy juntos            */
        move.b  0x0012(%a6),GH_V102_FP1+16
        move.b  0x0003(%a6),GH_V102_FP1+20
        movea.l #GH_V37_PL2,%a6
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),GH_V102_FP2
        move.w  0x000c(%a0),GH_V102_FP2+4
        move.l  0x0006(%a6),GH_V102_FP2+8   /* g8: posx+posy juntos            */
        move.b  0x0012(%a6),GH_V102_FP2+16
        move.b  0x0003(%a6),GH_V102_FP2+20
        move.w  GH_V40_COLL+2,GH_V102_FP1+24
        move.w  GH_V40_COLL+2,GH_V102_FP2+24"""
assert src.count(old_g) == 1, "gravador nao encontrado"
src = src.replace(old_g, new_g)

open(p, "w", encoding="utf-8").write(src)
print("g8 aplicado em", p)
