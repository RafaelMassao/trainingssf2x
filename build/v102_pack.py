#!/usr/bin/env python3
# V102 v5.1: reempacota os snapshots FP1/FP2 em 40 B por lutador.
# Causa do fast=0: FP1 tinha crescido para 48 B e invadia FP2 (0xff7de8):
# o gravador escrevia P1+40 (YTMR) e P1+44 (COLL) e logo depois P2+0 (long)
# e P2+4 (word) por CIMA -- o probe lia lixo todo quadro.
# Layout novo (offsets por lutador):
#   +0 L8(l)  +4 w0C(w)  +8 posx(w)  +12 posy(w)
#   +16 flip(b) +17 modo(b) +18 ytmr(b) (+19 pad)
#   +20 L34(l) +24 L64(l) +28 L68(l) +32 L6C(l) +36 COLL(l)
import re, sys
A='/home/ubuntu/work/ssf2x_analysis/tools/v37_boxes.inc'
src=open(A).read()

PROBE_NEW = r"""        tst.b   GH_V102_OK
        beq.w   .v102_normal
        movea.l #GH_V37_PL1,%a6
        move.w  0x000a(%a6),%d0
        cmp.w   GH_V102_FP1+12,%d0
        bne.w   .v102_normal
        move.w  0x0006(%a6),%d0
        cmp.w   GH_V102_FP1+8,%d0
        bne.w   .v102_normal
        move.l  GH_V40_COLL,%d0
        cmp.l   GH_V102_FP1+36,%d0
        bne.w   .v102_normal
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),%d0
        cmp.l   GH_V102_FP1+0,%d0
        bne.w   .v102_normal
        move.w  0x000c(%a0),%d0
        cmp.w   GH_V102_FP1+4,%d0
        bne.w   .v102_normal
        move.b  0x0012(%a6),%d0
        cmp.b   GH_V102_FP1+16,%d0
        bne.w   .v102_normal
        move.b  0x0003(%a6),%d0
        cmp.b   GH_V102_FP1+17,%d0
        bne.w   .v102_normal
        move.b  GH_V38_YSAV+GH_V38_YTMR,%d0
        cmp.b   GH_V102_FP1+18,%d0
        bne.w   .v102_normal
        move.l  0x0034(%a6),%d0
        cmp.l   GH_V102_FP1+20,%d0
        bne.w   .v102_normal
        move.l  0x0064(%a6),%d0
        cmp.l   GH_V102_FP1+24,%d0
        bne.w   .v102_normal
        move.l  0x0068(%a6),%d0
        cmp.l   GH_V102_FP1+28,%d0
        bne.w   .v102_normal
        move.l  0x006c(%a6),%d0
        cmp.l   GH_V102_FP1+32,%d0
        bne.w   .v102_normal
        movea.l #GH_V37_PL2,%a6
        move.w  0x000a(%a6),%d0
        cmp.w   GH_V102_FP2+12,%d0
        bne.w   .v102_normal
        move.w  0x0006(%a6),%d0
        cmp.w   GH_V102_FP2+8,%d0
        bne.w   .v102_normal
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),%d0
        cmp.l   GH_V102_FP2+0,%d0
        bne.w   .v102_normal
        move.w  0x000c(%a0),%d0
        cmp.w   GH_V102_FP2+4,%d0
        bne.w   .v102_normal
        move.b  0x0012(%a6),%d0
        cmp.b   GH_V102_FP2+16,%d0
        bne.w   .v102_normal
        move.b  0x0003(%a6),%d0
        cmp.b   GH_V102_FP2+17,%d0
        bne.w   .v102_normal
        move.b  GH_V38_YSAV+16+GH_V38_YTMR,%d0
        cmp.b   GH_V102_FP2+18,%d0
        bne.w   .v102_normal
        move.l  0x0034(%a6),%d0
        cmp.l   GH_V102_FP2+20,%d0
        bne.w   .v102_normal
        move.l  0x0064(%a6),%d0
        cmp.l   GH_V102_FP2+24,%d0
        bne.w   .v102_normal
        move.l  0x0068(%a6),%d0
        cmp.l   GH_V102_FP2+28,%d0
        bne.w   .v102_normal
        move.l  0x006c(%a6),%d0
        cmp.l   GH_V102_FP2+32,%d0
        bne.w   .v102_normal
        addq.l  #1,GH_V100_HIS+68"""

WRITER_NEW = r"""        move.l  GH_V40_COLL,%d2
        movea.l #GH_V37_PL1,%a6
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),GH_V102_FP1+0
        move.w  0x000c(%a0),GH_V102_FP1+4
        move.w  0x0006(%a6),GH_V102_FP1+8
        move.w  0x000a(%a6),GH_V102_FP1+12
        move.b  0x0012(%a6),GH_V102_FP1+16
        move.b  0x0003(%a6),GH_V102_FP1+17
        move.b  GH_V38_YSAV+GH_V38_YTMR,GH_V102_FP1+18
        move.l  0x0034(%a6),GH_V102_FP1+20
        move.l  0x0064(%a6),GH_V102_FP1+24
        move.l  0x0068(%a6),GH_V102_FP1+28
        move.l  0x006c(%a6),GH_V102_FP1+32
        move.l  %d2,GH_V102_FP1+36
        movea.l #GH_V37_PL2,%a6
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),GH_V102_FP2+0
        move.w  0x000c(%a0),GH_V102_FP2+4
        move.w  0x0006(%a6),GH_V102_FP2+8
        move.w  0x000a(%a6),GH_V102_FP2+12
        move.b  0x0012(%a6),GH_V102_FP2+16
        move.b  0x0003(%a6),GH_V102_FP2+17
        move.b  GH_V38_YSAV+16+GH_V38_YTMR,GH_V102_FP2+18
        move.l  0x0034(%a6),GH_V102_FP2+20
        move.l  0x0064(%a6),GH_V102_FP2+24
        move.l  0x0068(%a6),GH_V102_FP2+28
        move.l  0x006c(%a6),GH_V102_FP2+32
        move.l  %d2,GH_V102_FP2+36
        move.b  #1,GH_V102_OK"""

lines=src.split('\n')
def find(pat, frm=0):
    for i in range(frm,len(lines)):
        if re.search(pat,lines[i]): return i
    raise SystemExit('nao achei '+pat)

# bloco probe: da linha "tst.b GH_V102_OK" ate a linha do addq HIS+68
p0=find(r'^\s+tst\.b\s+GH_V102_OK\s*$')
p1=find(r'^\s+addq\.l\s+#1,GH_V100_HIS\+68\b',p0)
lines[p0:p1+1]=PROBE_NEW.split('\n')

# gravador: do "move.l GH_V40_COLL,%d2" apos .v100_noumfim ate "move.b #1,GH_V102_OK"
w0=find(r'^\s+move\.l\s+GH_V40_COLL,%d2\s*$')
w1=find(r'^\s+move\.b\s+#1,GH_V102_OK\s*$',w0)
lines[w0:w1+1]=WRITER_NEW.split('\n')

out='\n'.join(lines)
# sanidade: nenhum offset velho >36 sobrando nos blocos FP
bad=re.findall(r'GH_V102_FP[12]\+(4[0-9]|5[0-9])',out)
if bad: raise SystemExit('offsets velhos sobrando: '+str(set(bad)))
open(A,'w').write(out)
print('v5.1 aplicado: FP compacto 40B/lutador')
