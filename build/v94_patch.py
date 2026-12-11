#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""V94 - sonda da COPIA MAGRA no caminho quente das caixas.

Medido em 2026-12-11 (docs/V93_FILA_E_CURVA.md): o quadro das caixas acompanha o
NUMERO DE REGISTROS emitidos (10 = gratis, 20/40/80 = +1 quadro), nao a fila, nao
o pixel, nao a chave.  O laco `.v86_t_vivo` custa ~58 ciclos por registro porque
escreve os DOIS longs (coordenada + code/attr).  O par code/attr NAO muda enquanto
o bloco esta em cache, e o pool baixo nao e varrido por quadro -- a V40 limpa
somente a SOBRA (`old > new`, docs em tools/v37_boxes.inc:903) -- entao reescreve-
lo e trabalho puro.

  GH_V94_SLIM=1  escreve so o long de coordenada, com deslocamento imediato e
                 4 registros por volta: 58 -> ~34 ciclos/registro.
  GH_V94_ZD=1    delta zero => nenhuma escrita, o cursor apenas avanca (boneco
                 parado: o quadro das caixas sai de graca).
  Os dois desligados montam 063E2518 byte a byte (gate do builder).
"""
import sys

P = '/home/ubuntu/work/ssf2x_analysis/tools/v37_boxes.inc'
src = open(P).read()
orig = src

# ---------------------------------------------------------------- knobs
if '.equ    GH_V94_SLIM' not in src:
    anchor = "        .ifndef GH_V93_HALFSH"
    assert anchor in src, 'ancora dos knobs V93 sumiu'
    src = src.replace(anchor, """        .ifndef GH_V94_SLIM
        .equ    GH_V94_SLIM,    0           /* V94: copia so da coordenada       */
        .endif
        .ifndef GH_V94_ZD
        .equ    GH_V94_ZD,      0           /* V94: delta zero pula a copia      */
        .endif
""" + anchor, 1)

# ---------------------------------------------------------------- ZD
a2 = """        lea     GH_V86_HDR(%a2),%a0          /* primeiros 8 bytes do HDR = registros*/
        tst.l   %d5
        beq.w   .v86_t_done
        subq.l  #1,%d5
"""
assert a2 in src, 'ancora do cabeca de copia sumiu'
src = src.replace(a2, """        lea     GH_V86_HDR(%a2),%a0          /* primeiros 8 bytes do HDR = registros*/
        tst.l   %d5
        beq.w   .v86_t_done
        .if     GH_V94_ZD
/* V94 - translacao nula: os registros do quadro anterior ainda valem (o pool
   baixo nao e varrido, so a sobra).  %a1 precisa avancar igual, senao o cursor
   devolvido ao jogo sai errado e a fila pisa o overlay. */
        tst.l   %d6
        bne.s   .v94_zsegue
        move.l  %d5,%d2
        lsl.l   #3,%d2
        adda.l  %d2,%a1
        bra.w   .v94_zfim
.v94_zsegue:
        .endif
        subq.l  #1,%d5
""", 1)

a3 = """        dbra    %d5,.v86_t_cp
        .endif
        add.w   %d3,%d4"""
assert a3 in src, 'ancora do fim do laco sumiu'
src = src.replace(a3, """        dbra    %d5,.v86_t_cp
        .endif
        .endif
.v94_zfim:
        add.w   %d3,%d4""", 1)

# ---------------------------------------------------------------- SLIM
old_loop = """        subq.l  #1,%d5
.v86_t_cp:
        .if     GH_V88_DIAG & 1
"""
assert old_loop in src, 'ancora do laco de copia sumiu'
src = src.replace(old_loop, """        subq.l  #1,%d5
.v86_t_cp:
        .if     GH_V94_SLIM
/* V94 - COPIA MAGRA: so o long de coordenada e escrito (o par code/attr ja esta
   no pool desde o ultimo rebuild e o bloco em cache nao muda de azulejo).
   %d5 = n-1.  Grupos de 4 com deslocamento imediato + resto de 1:
     n=4 -> 0 grupos + 4 singles | n=5 -> 1 grupo + 1 single | n=8 -> 1 + 4.
   Registradores vivos que NAO podemos tocar: %d3 (=n, usado no add.w de baixo),
   %d4 (contador de azulejos do quadro), %d6 (delta), %a2 (base do bloco). */
        move.l  %d5,%d2                    /* %d2 = n-1                          */
        lsr.l   #2,%d2                     /* %d2 = (n-1)>>2 = grupos de 4       */
        beq.s   .v94_sing
        move.l  %d2,%d0                    /* %d0 = voltas do laco de 4          */
        subq.l  #1,%d0
.v94_slp:
        move.l  0(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,0(%a1)
        move.l  8(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,8(%a1)
        move.l  16(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,16(%a1)
        move.l  24(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,24(%a1)
        adda.w  #32,%a0
        adda.w  #32,%a1
        dbra    %d0,.v94_slp
.v94_sing:
        move.l  %d5,%d0                    /* resto = ((n-1) & 3) + 1 registros  */
        and.l   #3,%d0
        addq.l  #1,%d0
        subq.l  #1,%d0                     /* dbra faz n-1 voltas                */
        bmi.s   .v94_sfim
.v94_srlp:
        move.l  (%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,(%a1)
        adda.w  #8,%a0
        adda.w  #8,%a1
        subq.l  #1,%d0
        bne.s   .v94_srlp
.v94_sfim:
        .else
        .if     GH_V88_DIAG & 1
""", 1)

if src == orig:
    print('patch V94: nada mudado (ja aplicado?)')
    sys.exit(3)
open(P, 'w').write(src)
print('patch V94 aplicado (SLIM/ZD)')
