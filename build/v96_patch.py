#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""V96 - "NAO ESCREVER" HONESTO (GH_V96_ZD2).

A familia "nao escrever" (RAW, FORCE, OFF, ZD, HALFSH) mediu 41/42 porque PAROU DE
DESENHAR: a prova de conteudo (`tools/v94_dump.sh`, hash posicional dos 224
registros do pool no instante do desenho) mostrou ZD com 40 registros nao-zero
contra 80 do controle e HALFSH com 80 registros mas conteudo diferente (fantasma).
O determinismo da sonda foi provado hoje: duas rodadas do MESMO chip dão
B=141d1768/80 e pool_acumulado=d4e56530 byte a byte.

Entao "nao escrever" so vale se for possivel PROVAR, no proprio quadro, que os
bytes que estao no destino sao os que escreveriamos.  Duas coisas dão essa prova:

  1. delta zero  -> a geometria em cache nao mudou desde o ultimo write;
  2. destino igual ao do ultimo write completo DESTE BLOCO e mesma contagem
     -> os registros continuam nas mesmas posicoes da fila.

Com as duas ligadas, pular a copia e exatamente equivalente a escrever: mesma
fila, mesmos pixels, mesmo hash de pool.  Se qualquer uma cair (o cursor do jogo
mudou, o painel cresceu, o round virou, o lutador trocou de pose), cai no caminho
cheio e escreve tudo.  Terceira guarda: `GH_V40_COLL` (o jogo encostou no pool)
invalida os dois blocos no quadro seguinte.

Custo do teste no caminho quente: ~6 instruces por bloco no quadro pulado, contra
~58 ciclos POR REGISTRO escrito (40 registros por bloco).

GH_V96_ZD2 = 0 precisa montar 063E2518 byte a byte (gate do builder).
"""
import sys

P = '/home/ubuntu/work/ssf2x_analysis/tools/v37_boxes.inc'
src = open(P).read()
orig = src

# ---------------------------------------------------------------- knobs/equates
if "GH_V96_ZD2_SENT" not in src:
    # O bloco de seed abaixo cresce o caminho ate .v37_vivo para mais de 127
    # bytes; o deslocamento curto estoura (medido: 156).  Branch de palavra
    # SOMENTE com o knob ligado: com ZD2=0 o chip continua montando 063E2518
    # byte a byte (o gate do builder exige).  Custo: +2 ciclos por quadro.
    src = src.replace("""        cmpi.b  #0xa5,GH_V37_SENT
        beq.s   .v37_vivo""", """        cmpi.b  #0xa5,GH_V37_SENT           /* GH_V96_ZD2_SENT: seed mais longo   */
        .if     GH_V96_ZD2
        beq.w   .v37_vivo
        .else
        beq.s   .v37_vivo
        .endif""", 1)
if '.equ    GH_V96_ZD2' not in src:
    anchor = "        .ifndef GH_V95_PALDIV"
    assert anchor in src, 'ancora dos knobs V95 sumiu (rode v95_patch antes)'
    src = src.replace(anchor, """        .ifndef GH_V96_ZD2
        .equ    GH_V96_ZD2,     0           /* V96: pula a copia com prova        */
        .endif
""" + anchor, 1)

if 'GH_V96_ST1,' not in src:
    anchor = "        .equ    GH_V95_PALCNT,  0x00ff7a3c  /* V95: conta quadros entre repintas */"
    assert anchor in src, 'ancora GH_V95_PALCNT sumiu'
    # O buraco de RAM esta medido: os dois blocos de cache vao de 0xFF7100 ate
    # 0xFF77EF (2 x GH_V86_BLK = 1760) e o proximo dono declarado e GH_V87_R3 em
    # 0xFF7800.  Nenhum fonte do projeto menciona 0xFF77xx => 16 bytes nossos.
    src = src.replace(anchor, anchor + """
        .equ    GH_V96_ST1,     0x00ff77f0  /* V96: long destino do ultimo write P1   */
        .equ    GH_V96_ST1N,    0x00ff77f4  /*      n daquele write                   */
        .equ    GH_V96_ST1V,    0x00ff77f5  /*      0xA5 = o destino ainda vale       */
        .equ    GH_V96_SKIPS,   0x00ff77f6  /*      word: blocos pulados na fase      */
        .equ    GH_V96_ST2,     0x00ff77f8  /*      idem, bloco do P2                 */
        .equ    GH_V96_ST2N,    0x00ff77fc
        .equ    GH_V96_ST2V,    0x00ff77fd
        .equ    GH_V96_COLL,    0x00ff77fe  /*      word: espelho de GH_V40_COLL      */""", 1)

# ---------------------------------------------------------------- guarda COLLOSSO
a = """        movea.l #GH_V38_LOW,%a1
        movea.l #GH_V38_LOWB,%a2
        move.l  #GH_V38_LOWM,GH_V38_LIM"""
assert a in src, 'ancora do inicio do pool baixo sumiu'
src = src.replace(a, a + """
        .if     GH_V96_ZD2
/* V96 - se o cursor do jogo entrou no nosso pool em algum quadro desde o ultimo
   teste, o conteudo de la nao e mais nosso: os dois blocos perdem a validade e
   o proximo quadro escreve tudo de novo.  `GH_V40_COLL` so cresce, entao basta
   comparar a palavra de baixo com o espelho. */
        move.w  GH_V40_COLL,%d0
        cmp.w   GH_V96_COLL,%d0
        beq.s   .v96_col_ok
        move.w  %d0,GH_V96_COLL
        move.b  #0,GH_V96_ST1V
        move.b  #0,GH_V96_ST2V
.v96_col_ok:
        .endif""", 1)

# ---------------------------------------------------------------- o salto
b = """.v94_zsegue:
        .endif
        subq.l  #1,%d5
.v86_t_cp:"""
assert b in src, 'ancora do bloco ZD sumiu (rode v94_patch antes)'
src = src.replace(b, """.v94_zsegue:
        .endif
        .if     GH_V96_ZD2
/* V96 - SALTO PROVO.  %d3 = n, %a1 = destino deste bloco, %a2 = base do bloco
   (P1 = GH_V86_RAM).  Os tres requisitos do salto:
     delta zero, mesmo destino do ultimo write, mesmo n do ultimo write, valido.
   Nao tocar em %d0 (cursor no fim), %d1 (scratch do laco), %d3, %d4 (azulejos),
   %d5 (=n-1 depois), %d6 (delta), %a0 (fonte), %a2 (base), %a6 (lutador). */
        tst.l   %d6
        bne.w   .v96_escreve
        cmpa.l  #GH_V86_RAM,%a2
        bne.w   .v96_p2
        cmp.l   GH_V96_ST1,%a1
        bne.w   .v96_escreve
        cmp.b   GH_V96_ST1N,%d3
        bne.w   .v96_escreve
        cmpi.b  #0xa5,GH_V96_ST1V
        bne.w   .v96_escreve
        bra.s   .v96_pula
.v96_p2:
        cmp.l   GH_V96_ST2,%a1
        bne.w   .v96_escreve
        cmp.b   GH_V96_ST2N,%d3
        bne.w   .v96_escreve
        cmpi.b  #0xa5,GH_V96_ST2V
        bne.w   .v96_escreve
.v96_pula:
        addq.w  #1,GH_V96_SKIPS
        move.l  %d3,%d2                     /* n*8: %a1 precisa avancar igual ao   */
        lsl.l   #3,%d2                      /* laco, senao o cursor devolvido ao   */
        adda.l  %d2,%a1                     /* jogo sai curto e a fila pisa o pool */
        bra.w   .v94_zfim
.v96_escreve:
        cmpa.l  #GH_V86_RAM,%a2
        bne.s   .v96_w2
        move.l  %a1,GH_V96_ST1
        move.b  %d3,GH_V96_ST1N
        move.b  #0xa5,GH_V96_ST1V
        bra.s   .v96_laco
.v96_w2:
        move.l  %a1,GH_V96_ST2
        move.b  %d3,GH_V96_ST2N
        move.b  #0xa5,GH_V96_ST2V
.v96_laco:
        .endif
        subq.l  #1,%d5
.v86_t_cp:""", 1)

# ---------------------------------------------------------------- seed do reset
c = "        clr.w   GH_V38_PLOW                 /* idem: sem rastro no pool baixo   */"
assert c in src, 'ancora do seed de PLOW sumiu'
src = src.replace(c, c + """
        .if     GH_V96_ZD2
        clr.l   GH_V96_ST1                  /* V96: nenhum destino vale ainda      */
        clr.l   GH_V96_ST2
        move.b  #0,GH_V96_ST1V
        move.b  #0,GH_V96_ST2V
        clr.w   GH_V96_SKIPS
        move.w  GH_V40_COLL,GH_V96_COLL
        .endif
""", 1)

# ------------------------------------------------- invalida no quadro sem desenho
# Medido em 2026-12-11 (1a rodada do ZD2): o hash FINAL do pool bate com o do
# controle (B=141d1768/80), o salto acende (skips=1088, st1=701900/40/0xa5,
# st2=701a40/40/0xa5, coll=0), mas o ACUMULADO por quadro nao bate
# (b3c4cdc8 vs d4e56530): em algum quadro amostrado o rastro foi APAGADO por fora
# -- a saida sem desenho limpa o pool uma vez -- e o salto continuou pulando a
# escrita por cima do buraco.  .v37_saida_off e exatamente ali: invalidar la.
d = """.v37_saida_off:
        move.b  #5,GH_V40_BREAD             /* quadro sem desenho (off/menu/fora)*/"""
assert d in src, 'ancora da saida sem desenho sumiu'
src = src.replace(d, d + """
        .if     GH_V96_ZD2
        move.b  #0,GH_V96_ST1V              /* V96: o rastro foi apagado: os     */
        move.b  #0,GH_V96_ST2V              /*      destinos gravados nao valem  */
        .endif""", 1)

if src == orig:
    print('patch V96: nada mudado (ja aplicado?)')
    sys.exit(3)
open(P, 'w').write(src)
print('patch V96 aplicado (ZD2)')
