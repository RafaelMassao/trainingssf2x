#!/usr/bin/env python3
# V102 g6 = f8 EXATO (41 no 0100) + tres cirurgias:
#  1) gate do painel no topo do probe: HUD ligado => nunca congelar
#     (causa raiz do flicker real: painel reescrito todo quadro pelo PS-cache;
#      congelar deixava o painel atras => mediana 17.9 vs 4.0 do ps9).
#  2) guarda de colisao no probe: COLL long em FP+24 gravado pelo gravador.
#     Efeitos/supers empurram a fila do jogo para dentro do pool; o contador
#     GH_V40_COLL muda no quadro da invasao => probe erra => redesenha
#     (era isso que amarrava a caixa amarela congelada no f8).
#  3) unroll da copia vira knob GH_V102_UNRL: o f9 provou que o bloco
#     desenrolado custa +1 MED no 1100 quando o painel roda (copia pesada);
#     o g6 usa unroll=1 no 0100 (onde ele valia) e pode medir unroll=0.
# Tambem: FP2 sai de 0xff7dd8 para 0xff7de8 (FP1 passa a usar +24).
import re
A='/home/ubuntu/work/ssf2x_analysis/tools/v37_boxes.inc'
lines=open(A).read().split('\n')

def sub1(pat, rep, frm=0, to=None, name=''):
    for i in range(frm, to or len(lines)):
        if re.search(pat, lines[i]):
            lines[i]=lines[i].replace(pat and rep[0], rep[1]) if False else rep
            return i
    raise SystemExit('nao achei: '+name)

# .equ FP2 novo + knobs
for i,l in enumerate(lines):
    if re.match(r'\s+\.equ\s+GH_V102_FP2,', l):
        lines[i]='        .equ    GH_V102_FP2,    0x00ff7de8  /* V102: P2 idem (FP1 usa +24)       */'
        break
else: raise SystemExit('sem FP2 equ')
for i,l in enumerate(lines):
    if re.match(r'\s+\.equ\s+GH_V37_HIT_ON,', l):
        lines.insert(i,'        .equ    GH_V37_HUDON,   0x00ff7f06  /* 0xff7f06: painel boxer ligado    */')
        lines.insert(i,'        .equ    GH_V102_UNRL,   1           /* 1 = copia desenrolada x4         */')
        break
else: raise SystemExit('sem HIT_ON equ')

# 1) gate HUD antes do tst.b OK
for i,l in enumerate(lines):
    if re.match(r'\s+tst\.b\s+GH_V102_OK\s*$', l):
        lines[i:i]='        tst.b   GH_V37_HUDON                /* painel ligado: nunca congele */\n        bne.w   .v102_normal'.split('\n')
        break
else: raise SystemExit('sem tst OK')

# 2) COLL no probe: antes do addq HIS+68
for i,l in enumerate(lines):
    if 'addq.l  #1,GH_V100_HIS+68' in l:
        lines[i:i]=['        move.l  GH_V40_COLL,%d0',
                    '        cmp.l   GH_V102_FP1+24,%d0',
                    '        bne.w   .v102_normal']
        break
else: raise SystemExit('sem addq HIS+68')

# 2b) COLL no gravador + guarda HUD
i0=None
for i,l in enumerate(lines):
    if re.match(r'\s+\.if\s+GH_V102_FAST\s*$', l) and i>1000:
        i0=i; break
if i0 is None: raise SystemExit('sem .if FAST do gravador')
lines[i0+1:i0+1]=['        tst.b   GH_V37_HUDON              /* com painel o snapshot nao vale */',
                  '        bne.w   .v102_gwfim']
for i,l in enumerate(lines):
    if i>i0 and re.match(r'\s+move\.b\s+#1,GH_V102_OK\s*$', l):
        lines[i:i]=['        move.l  GH_V40_COLL,GH_V102_FP1+24',
                    '        move.l  GH_V40_COLL,GH_V102_FP2+24',
                    '        move.b  #1,GH_V102_OK',
                    '.v102_gwfim:']
        break
else: raise SystemExit('sem OK=1')

# 3) unroll condicional: envolve cp4..cpfim em .if GH_V102_UNRL
s=e=None
for i,l in enumerate(lines):
    if re.match(r'\s+move\.l\s+%a0,%a3\s*/\* V102D', l): s=i
    if s is not None and re.match(r'\s*\.v100_cpfim:\s*$', l): e=i; break
if s is None or e is None: raise SystemExit('sem bloco V102D')
lines[e+1:e+1]=['        .else',
                '.v100_cp:',
                '        move.l  (%a0)+,%d1',
                '        add.l   %d6,%d1',
                '        move.l  %d1,(%a1)',
                '        move.l  4(%a0),(%a1)+',
                '        dbra    %d5,.v100_cp',
                '        .endif']
# o bloco .else precisa fechar com .endif ANTES do original; reorganizo:
# .if UNRL / cp4..cp0..cpfim / .else / cp simples / .endif
lines[s:s]=['        .if     GH_V102_UNRL']
open(A,'w').write('\n'.join(lines))
print('g6 aplicado')
