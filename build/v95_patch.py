#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""V95 - SONDA DA PALETA PeriODICA (e do resto do caminho de paleta).

Medido em 2026-12-11 com o cinto corrigido (3 rodadas, tag por fase):

  fase 1100 (HUD+caixas)  = 43
  fase 1101 (... +SKIP_DRAW) = 41   -> todo o custo esta em GEOMETRIA+ESCRITA
  fase 1110 (... +SKIP_PAL)  = 42   -> a chamada de .v38_pal custa QUADRO

Ou seja: alem da escrita dos registros, existe um quadro inteiro gasto na rotina
de paleta -- e ela, desde a V38.1, nao varre mais nada: pinta seis canetas fixas
(de forma IDEMPOTENTE) e devolve.  Chamar isso todo quadro e trabalho repetido.

GH_V95_PALDIV = N  -> so chama .v38_pal 1 quadro a cada N, e somente quando nao
ha nada a decidir: HITBOX ligado, menu fechado, luta em andamento e a paleta ja
pintada (GH_V38_EST=1).  Nos tres quadros de transicao (liga, desliga, abre
menu, muda de round) um dos gates cai e a chamada acontece na hora, entao o jogo
nunca fica com as canetas presas na gente.

GH_V95_PALDIV = 0 montam 063E2518 byte a byte (gate do builder).
"""
import sys

P = '/home/ubuntu/work/ssf2x_analysis/tools/v37_boxes.inc'
src = open(P).read()
orig = src

# ---------------------------------------------------------------- knob
if '.equ    GH_V95_PALDIV' not in src:
    anchor = "        .ifndef GH_V94_SLIM"
    assert anchor in src, 'ancora dos knobs V94 sumiu'
    src = src.replace(anchor, """        .ifndef GH_V95_PALDIV
        .equ    GH_V95_PALDIV,  0           /* V95: repinta a paleta 1 em N      */
        .endif
""" + anchor, 1)

if 'GH_V95_PALCNT,' not in src:
    anchor = "        .equ    GH_V38_EST,     0x00ff7f8b  /* byte: HITBOX estava ligado?      */"
    assert anchor in src, 'ancora GH_V38_EST sumiu'
    # A janela 0xFF7A20..3F e o deposito de sondas declarado livre no fonte
    # (GH_V57_TICK mora em 0xFF7A25).  0xFF7A3C nao e lido por nenhuma sonda da
    # casa, entao o contador nao briga com ninguem.
    src = src.replace(anchor, anchor + """
        .equ    GH_V95_PALCNT,  0x00ff7a3c  /* V95: conta quadros entre repintas */""", 1)

# ---------------------------------------------------------------- chamada
a = """.v40_pal_on:
        move.b  #2,GH_V40_BREAD             /* indo para a rotina de paleta      */
        jsr     .v38_pal
        move.b  #3,GH_V40_BREAD             /* paleta devolveu OK                */"""
assert a in src, 'ancora da chamada de paleta sumiu'
b = """.v40_pal_on:
        move.b  #2,GH_V40_BREAD             /* indo para a rotina de paleta      */
        .if     GH_V95_PALDIV
/* V95 - paleta periodica.  Os tres gates abaixo sao os MESMOS testados logo
   abaixo (.v40_pal_off): se qualquer um deles cair, a rotina precisa rodar
   AGORA porque e ela que devolve as canetas ao jogo.  Com os tres ligados e a
   paleta ja pintada (EST=1), o que .v38_pal faz e repintar o mesmo valor --
   entao podemos esperar N quadros sem mudar um pixel da tela. */
        tst.b   GH_V37_HIT_ON
        beq.s   .v95_palvai
        tst.b   MENU_OPEN
        bne.s   .v95_palvai
        cmpi.w  #0x000a,0x00ff8008
        bne.s   .v95_palvai
        tst.b   GH_V38_EST
        beq.s   .v95_palvai
        subq.b  #1,GH_V95_PALCNT
        bne.s   .v95_palomit
        move.b  #GH_V95_PALDIV,GH_V95_PALCNT
.v95_palvai:
        jsr     .v38_pal
.v95_palomit:
        .else
        jsr     .v38_pal
        .endif
        move.b  #3,GH_V40_BREAD             /* paleta devolveu OK                */"""
src = src.replace(a, b, 1)

# ---------------------------------------------------------------- seed
c = """        clr.w   GH_V38_PLOW                 /* idem: sem rastro no pool baixo   */"""
assert c in src, 'ancora do seed de PLOW sumiu'
src = src.replace(c, c + """
        .if     GH_V95_PALDIV
        move.b  #1,GH_V95_PALCNT            /* V95: 1o quadro chama na hora     */
        .endif
""", 1)

if src == orig:
    print('patch V95: nada mudado (ja aplicado?)')
    sys.exit(3)
open(P, 'w').write(src)
print('patch V95 aplicado (PALDIV)')
