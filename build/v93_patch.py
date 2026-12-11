#!/usr/bin/env python3
"""tools/v93_patch.py — sondas V93 de atribuicao do quadro da fase 0100.

Cada knob e guardado pelo proprio simbolo (sem saida antecipada), entao o
script pode rodar sobre um fonte ja parcialmente patcheado.  Com os quatro
knobs em 0 o fonte tem de montar 063E2518 (gate do tools/v93_build.sh).

  GH_V93_FORCE   a conferencia dos sete longs nunca manda refazer (usa o bloco
                 gravado com o delta da posicao)
  GH_V93_HALFSH  emite apenas 2^-n dos registros do bloco (6 => zero registros)
  GH_V93_OFF     os registros vao para fora da tela: existem na lista, nao
                 desenham nenhum pixel
"""
import pathlib
import sys

P = pathlib.Path('/home/ubuntu/work/ssf2x_analysis/tools/v37_boxes.inc')
src = P.read_text()

# ---------------------------------------------------------------- knobs
KNOB_TXT = """        .ifndef GH_V93_FORCE
        .equ    GH_V93_FORCE,   0           /* V93: conferencia nunca refaz     */
        .endif
        .ifndef GH_V93_OFF
        .equ    GH_V93_OFF,     0           /* V93: registros fora da tela       */
        .endif
        .ifndef GH_V93_HALFSH
        .equ    GH_V93_HALFSH,  0           /* V93: 0=tudo 1=metade 6=zero       */
        .endif
"""
if 'GH_V93_FORCE' not in src:
    anc = "        .ifndef GH_V88_KEY"
    if src.count(anc) != 1:
        sys.exit('ANCORA dos knobs nao encontrada')
    src = src.replace(anc, KNOB_TXT + anc, 1)

# ---------------------------------------------------------------- FORCE
if '.v93_for:' not in src:
    anc = """        bne.w   .v86_t_miss
        dbra    %d5,.v86_t_k"""
    if src.count(anc) != 1:
        sys.exit('ANCORA (laco .v86_t_k) encontrada %d vezes' % src.count(anc))
    novo = """        .if     GH_V93_FORCE
        bne.w   .v93_for
        .else
        bne.w   .v86_t_miss
        .endif
        dbra    %d5,.v86_t_k
        .if     GH_V93_FORCE
/* V93 - SONDA: nunca refaz pelo caminho da conferencia.  Reusa o bloco gravado
   deslocado pela diferenca de posicao, exatamente como o acerto com delta faz,
   e sai por .v86_t_vivo.  Um .v86_k_ruim (pose fora da faixa) continua caindo no
   rebuild de verdade, entao KBUF sempre esta inteiro quando .v93_for roda. */
.v93_for:
        move.l  GH_V86_KBUF,%d2              /* posx de tela agora                */
        sub.l   GH_V86_X0(%a2),%d2           /* dx                                */
        move.l  GH_V86_KBUF+4,%d3            /* base_y agora                      */
        sub.l   GH_V86_Y0(%a2),%d3           /* dy                                */
        move.l  %d2,%d6                      /* dx: 16 voltas para o word de cima  */
        lsl.l   #8,%d6
        lsl.l   #8,%d6
        and.l   #0x0000ffff,%d3
        or.l    %d3,%d6
        bra.w   .v86_t_vivo
        .endif"""
    src = src.replace(anc, novo, 1)

# ---------------------------------------------------------------- HALFSH
anc2 = "        move.w  GH_V86_CNT(%a2),%d5          /* n registros gravados                */\n"
if 'GH_V93_HALFSH,%d5' not in src:
    if src.count(anc2) != 1:
        sys.exit('ANCORA CNT encontrada %d vezes' % src.count(anc2))
    src = src.replace(anc2, anc2 + """        .if     GH_V93_HALFSH
/* V93 - SONDA DE INCLINACAO: emite apenas 2^-GH_V93_HALFSH dos registros do
   bloco (com 6, zero).  Menos traco na tela, mesmo caminho de copia: %d3 e %d5
   vao juntos, entao o contador do quadro e o cursor fecham certos.  Com o
   harness corrigido (cfg/nvram zerados) DIAG=2, DIAG=56, GH_V92_HIT, RAW e
   HALFSH=1/2 deram todos 42 => o quadro nao esta na chave nem no rebuild. */
        lsr.l   #GH_V93_HALFSH,%d5
        .endif
""", 1)

# ---------------------------------------------------------------- OFF
if 'GH_V93_OFF,(%a1)' not in src and '#0x00e00180,(%a1)' not in src:
    anc3 = """        move.l  (%a0)+,%d1                   /* long de coordenada                  */
        add.l   %d6,%d1                    /* translada (dx<<16 | dy)              */
        move.l  %d1,(%a1)+
"""
    if src.count(anc3) != 1:
        sys.exit('ANCORA copia encontrada %d vezes' % src.count(anc3))
    src = src.replace(anc3, """        move.l  (%a0)+,%d1                   /* long de coordenada                  */
        add.l   %d6,%d1                    /* translada (dx<<16 | dy)              */
        .if     GH_V93_OFF
/* V93 - SONDA DA LISTA: o registro entra no pool com o mesmo codigo e o mesmo
   atributo, mas empurrado para fora da area visivel (x=384, y=224).  Se a fase
   0100 voltar a 41, o quadro e o que o JOGO faz com os objetos; se continuar
   42, o preco esta no nosso caminho quente.  Medido: OFF=1 -> 42, entao nao sao
   os pixels, e a emissao em si. */
        move.l  #0x00e00180,(%a1)+
        .else
        move.l  %d1,(%a1)+
        .endif
""", 1)

P.write_text(src)
print('patch V93 aplicado (FORCE/HALFSH/OFF)')
